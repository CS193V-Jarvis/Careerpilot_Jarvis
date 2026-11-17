// The "agent" Neon Function: the iPhone app's AI features, answered by the team's Hermes Agent.
// The request handling is in handler.ts (shared with the Vercel version in api/). Here the rate
// limit is counted in the Neon database, in the agent_usage table.
//
// The app never sends instructions or prompts, only data; the prompts live in prompts.ts. When
// this function fails or isn't set up, the app uses Apple Intelligence on the phone instead.

import { attachDatabasePool } from "@neon/functions";
import { Pool } from "pg";
import { handle, hourlyLimit } from "./handler.ts";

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

/** Counts this request; false if the account is over its hourly limit. */
async function allowed(user: string): Promise<boolean> {
  await ensureTable();
  const { rows } = await pool.query<{ requests: number }>(
    `insert into agent_usage (user_id, hour, requests) values ($1, date_trunc('hour', now()), 1)
     on conflict (user_id, hour) do update set requests = agent_usage.requests + 1
     returning requests`, [user]);
  return (rows[0]?.requests ?? 0) <= hourlyLimit;
}

export default {
  fetch: (request: Request) => handle(request, allowed),
};
