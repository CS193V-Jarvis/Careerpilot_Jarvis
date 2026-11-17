// The agent's request handling, shared by the Neon Function (index.ts) and the Vercel function
// (api/). Each host passes in how to count requests for the rate limit.
//
//   POST …/ai/<task>   Signed-in users only (a Neon Auth token). <task> is one of
//                      assistant, top_picks, brief, daily_focus, suggest_tasks.
//   GET  …/            Whether Hermes is set up, for checking it's working.

import { createRemoteJWKSet, jwtVerify } from "jose";
import { configured, HermesError } from "./hermes.ts";
import { BadRequest, run } from "./tasks.ts";

/** Counts one request for `user`. Returns null if it's allowed, or the 429 answer if it's over a limit. */
export type Limiter = (user: string) => Promise<Response | null>;

/** The same caps as the Neon version (index.ts and server/shared/rateLimit.ts). */
export const dailyLimit = 300;
export const dailyLimitAll = 2000;

const maxBodyBytes = 64 * 1024;
export const hourlyLimit = Number(process.env.AGENT_HOURLY_LIMIT || 60);

const authBase = process.env.NEON_AUTH_BASE_URL ?? "";
const jwks = createRemoteJWKSet(new URL(process.env.NEON_AUTH_JWKS_URL || `${authBase.replace(/\/+$/, "")}/.well-known/jwks.json`));
const issuer = new URL(authBase).origin;

async function userID(request: Request): Promise<string | null> {
  const auth = request.headers.get("authorization");
  if (!auth?.toLowerCase().startsWith("bearer ")) return null;
  try {
    const { payload } = await jwtVerify(auth.slice(7), jwks, { issuer });
    return typeof payload.sub === "string" && payload.sub ? payload.sub : null;
  } catch {
    return null;
  }
}

/**
 * The three limits kept in memory: each account per hour and per day, and everyone together per
 * day. Good enough on one server, but each copy of a serverless function counts on its own, so
 * it's looser than the database version. Used on Vercel, where there's no database.
 */
export function memoryLimiter(): Limiter {
  const counts = new Map<string, { window: number; count: number }>();
  const bump = (key: string, seconds: number) => {
    const window = Math.floor(Date.now() / (seconds * 1000));
    const entry = counts.get(key);
    const count = entry && entry.window === window ? entry.count + 1 : 1;
    counts.set(key, { window, count });
    return { count, retryAfter: (window + 1) * seconds - Math.floor(Date.now() / 1000) };
  };
  return async (user) => {
    const checks = [
      { ...bump(`hour:${user}`, 3600), max: hourlyLimit },
      { ...bump(`day:${user}`, 86400), max: dailyLimit },
      { ...bump("day:*", 86400), max: dailyLimitAll },
    ];
    const over = checks.find((c) => c.count > c.max);
    if (!over) return null;
    return Response.json({ error: "Too many AI requests. Try again later." },
      { status: 429, headers: { "Retry-After": String(over.retryAfter) } });
  };
}

const json = (body: unknown, status = 200) => Response.json(body, { status });

export async function handle(request: Request, allowed: Limiter): Promise<Response> {
  const url = new URL(request.url);
  const task = url.pathname.match(/\/ai\/([a-z_]+)\/?$/)?.[1];

  if (!task) {
    return request.method === "GET" ? json({ hermes: configured() }) : json({ error: "Not found." }, 404);
  }
  if (request.method !== "POST") return json({ error: "Use POST." }, 405);

  const user = await userID(request);
  if (!user) return json({ error: "Sign in first." }, 401);
  const blocked = await allowed(user);
  if (blocked) return blocked;

  const raw = await request.text();
  if (raw.length > maxBodyBytes) return json({ error: "Too much data." }, 413);
  let body: Record<string, unknown>;
  try {
    const parsed = JSON.parse(raw);
    if (!parsed || typeof parsed !== "object" || Array.isArray(parsed)) throw new Error();
    body = parsed;
  } catch {
    return json({ error: "Not valid JSON." }, 400);
  }

  try {
    return json(await run(task, body));
  } catch (error) {
    if (error instanceof BadRequest) return json({ error: error.message }, 400);
    if (error instanceof HermesError) return json({ error: error.message }, error.status);
    console.error("agent", task, error);
    return json({ error: "Something went wrong." }, 500);
  }
}
