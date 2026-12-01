// The "agent" Neon Function: the iPhone app's AI features, answered by Claude (Anthropic API).
//
//   POST /ai/<task>   Signed-in users only (a Neon Auth token). <task> is one of
//                     assistant, top_picks, brief, daily_focus, suggest_tasks, tailor, prep,
//                     interview (a mock interviewer's next turn), interview_draft (an answer drafted
//                     from the student's own stories and resume lines), interview_questions, read_job,
//                     write_cover_letter, rewrite_lines, coach_turn (the coach's reaction and follow-up),
//                     coach_review (what to fix and a stronger answer, from the student's own facts).
//                     The body is that task's data (see tasks.ts); the answer is JSON.
//   GET  /            Whether the cloud AI is set up, for checking it's working.
//
// The app never sends instructions or prompts, only data; the prompts live in prompts.ts. When
// this function fails or isn't set up, the app uses Apple Intelligence on the phone instead.
//
// Cost controls: every request here is a paid call to the model provider, so it has three limits.
// Over any of them the answer is 429, and the app falls back to Apple Intelligence (free):
// - each account: AGENT_HOURLY_LIMIT an hour (default 60; counted in agent_usage)
// - each account: 300 a day (server/shared/rateLimit.ts)
// - everyone together: 2,000 a day, a ceiling on the whole bill (server/shared/rateLimit.ts)
// - interview prep (web search): 20 a day for each account
// - interview question sets: 30 a day for each account

import { attachDatabasePool } from "@neon/functions";
import { createRemoteJWKSet, jwtVerify } from "jose";
import { Pool } from "pg";
import { configured, ModelError } from "./model.ts";
import { BadRequest, run, taskNames } from "./tasks.ts";
import { readBody } from "../../shared/body.ts";
import { checkLimits, tooManyRequests } from "../../shared/rateLimit.ts";

const pool = new Pool({ connectionString: process.env.DATABASE_URL, max: 5 });
attachDatabasePool(pool);

const jwks = createRemoteJWKSet(new URL(process.env.NEON_AUTH_JWKS_URL!));
const issuer = new URL(process.env.NEON_AUTH_BASE_URL!).origin;

/** Each account's requests per hour. Plenty for one student; stops a stolen token running up costs. */
const hourlyLimit = Number(process.env.AGENT_HOURLY_LIMIT || 60);
const maxBodyBytes = 64 * 1024;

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

let tableReady: Promise<unknown> | null = null;
function ensureTable() {
  // Counts only: which account, which hour, how many requests. No prompts or answers are stored.
  tableReady ??= pool.query(`
    create table if not exists agent_usage (
      user_id text not null,
      hour timestamptz not null,
      requests int not null default 0,
      primary key (user_id, hour)
    )
  `).catch((error) => { tableReady = null; throw error; });
  return tableReady;
}

/** Counts this request; false if the account is over its hourly limit. */
async function allowed(user: string): Promise<boolean> {
  await ensureTable();
  const { rows } = await pool.query<{ requests: number }>(
    `insert into agent_usage (user_id, hour, requests) values ($1, date_trunc('hour', now()), 1)
     on conflict (user_id, hour) do update set requests = agent_usage.requests + 1
     returning requests`, [user]);
  // Old hours aren't needed for the limit, so about one request in 100 clears those over 2 days old (#226).
  if (Math.random() < 0.01) await pool.query("delete from agent_usage where hour < now() - interval '2 days'").catch(() => {});
  return (rows[0]?.requests ?? 0) <= hourlyLimit;
}

const json = (body: unknown, status = 200) => Response.json(body, { status });

export default {
  async fetch(request: Request): Promise<Response> {
    const url = new URL(request.url);

    if (request.method === "GET" && url.pathname === "/") return json({ ai: configured() });

    const task = url.pathname.match(/^\/ai\/([a-z_]+)$/)?.[1];
    // Unknown tasks are turned away here, before they're counted against any limit.
    if (!task || !taskNames.has(task)) return json({ error: "Not found." }, 404);
    if (request.method !== "POST") return json({ error: "Use POST." }, 405);

    const user = await userID(request);
    if (!user) return json({ error: "Sign in first." }, 401);
    if (!(await allowed(user))) return json({ error: "Too many AI requests this hour. Try again later." }, 429);
    const daily = await checkLimits(pool, [
      { name: "agent", key: user, max: 300, window: "day" },
      { name: "agent-all", key: "*", max: 2000, window: "day" },
      // Prep runs web searches ($10 per 1,000, up to 3 each), so it has its own, lower cap.
      ...(task === "prep" ? [{ name: "agent-prep", key: user, max: 20, window: "day" as const }] : []),
      ...(task === "interview_questions" ? [{ name: "agent-questions", key: user, max: 30, window: "day" as const }] : []),
    ]);
    if (!daily.ok) return tooManyRequests(daily);

    const raw = await readBody(request, maxBodyBytes);
    if (raw === null) return json({ error: "Too much data." }, 413);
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
      if (error instanceof ModelError) return json({ error: error.message }, error.status);
      console.error("agent", task, error);
      return json({ error: "Something went wrong." }, 500);
    }
  },
};
