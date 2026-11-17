// The agent's request handling, shared by the Neon Function (index.ts) and the Vercel function
// (api/). Each host passes in how to count requests for the rate limit.
//
//   POST …/ai/<task>   Signed-in users only (a Neon Auth token). <task> is one of
//                      assistant, top_picks, brief, daily_focus, suggest_tasks.
//   GET  …/            Whether Hermes is set up, for checking it's working.

import { createRemoteJWKSet, jwtVerify } from "jose";
import { configured, HermesError } from "./hermes.ts";
import { BadRequest, run } from "./tasks.ts";

/** Counts one request for `user`; false if they're over the limit. */
export type Limiter = (user: string) => Promise<boolean>;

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
 * A rate limit kept in memory: good enough on one server, but each copy of a serverless function
 * counts on its own, so it's looser than the database one. Used when there's no DATABASE_URL.
 */
export function memoryLimiter(): Limiter {
  const counts = new Map<string, { hour: number; requests: number }>();
  return async (user) => {
    const hour = Math.floor(Date.now() / 3_600_000);
    const entry = counts.get(user);
    const requests = entry && entry.hour === hour ? entry.requests + 1 : 1;
    counts.set(user, { hour, requests });
    return requests <= hourlyLimit;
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
  if (!(await allowed(user))) return json({ error: "Too many AI requests this hour. Try again later." }, 429);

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
