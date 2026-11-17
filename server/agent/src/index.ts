// The "agent" Neon Function: the iPhone app's AI features, answered by the team's Hermes Agent.
// The request handling is in handler.ts (shared with the Vercel version in api/). Here the
// limits are counted in the Neon database.
//
// The app never sends instructions or prompts, only data; the prompts live in prompts.ts. When
// this function fails or isn't set up, the app uses Apple Intelligence on the phone instead.
//
// Cost controls: every request here is a paid call to the model provider, so it has three limits.
// Over any of them the answer is 429, and the app falls back to Apple Intelligence (free):
// - each account: AGENT_HOURLY_LIMIT an hour (default 60; counted in agent_usage)
// - each account: 300 a day (server/shared/rateLimit.ts)
// - everyone together: 2,000 a day, a ceiling on the whole bill (server/shared/rateLimit.ts)

import { attachDatabasePool } from "@neon/functions";
import { Pool } from "pg";
import { dailyLimit, dailyLimitAll, handle, hourlyLimit } from "./handler.ts";
import { checkLimits, tooManyRequests } from "../../shared/rateLimit.ts";

const pool = new Pool({ connectionString: process.env.DATABASE_URL, max: 5 });
attachDatabasePool(pool);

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

/** Counts this request against all three limits; the 429 answer if it's over any of them. */
async function allowed(user: string): Promise<Response | null> {
  await ensureTable();
  const { rows } = await pool.query<{ requests: number }>(
    `insert into agent_usage (user_id, hour, requests) values ($1, date_trunc('hour', now()), 1)
     on conflict (user_id, hour) do update set requests = agent_usage.requests + 1
     returning requests`, [user]);
  if ((rows[0]?.requests ?? 0) > hourlyLimit) {
    return Response.json({ error: "Too many AI requests this hour. Try again later." }, { status: 429 });
  }
  const daily = await checkLimits(pool, [
    { name: "agent", key: user, max: dailyLimit, window: "day" },
    { name: "agent-all", key: "*", max: dailyLimitAll, window: "day" },
  ]);
  return daily.ok ? null : tooManyRequests(daily);
}

export default {
  fetch: (request: Request) => handle(request, allowed),
};
