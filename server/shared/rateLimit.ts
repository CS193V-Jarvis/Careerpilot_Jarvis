// Rate limits and cost caps for the Neon Functions, counted in Postgres so every copy of a
// function shares the same counts.
//
// Each limit is a fixed window: "at most N requests per hour (or day)". A row per account, per
// limit, per window counts requests. A request that would go over any limit is refused with
// 429 Too Many Requests and a Retry-After header saying when the window resets.
//
// Two kinds of limit:
// - Per account: one account (or a script using its token) can't make thousands of requests.
// - For everyone together ("*"): a daily ceiling on the whole function, so a flood of new
//   accounts can't run up the database bill either. This is the cost cap.
//
// The per-account limits are counted first, and the shared ones only for requests that pass them
// (#220). Otherwise one account that keeps going after its own limit would still be adding to the
// shared count, and one or two accounts could use it up and turn the function off for everyone.

import type { Pool } from "pg";

export interface Limit {
  /** Shown in logs and the error, e.g. "roles". */
  name: string;
  /** Who it counts: an account id, or "*" for everyone together. */
  key: string;
  max: number;
  window: "hour" | "day";
}

export interface LimitResult {
  ok: boolean;
  /** Seconds until the limit that was hit resets (when ok is false). */
  retryAfter: number;
  /** Which limit was hit. */
  hit?: string;
}

const seconds = { hour: 3600, day: 86400 } as const;

let tableReady: Promise<unknown> | null = null;
function ensureTable(pool: Pool) {
  tableReady ??= pool.query(`
    create table if not exists rate_limits (
      key text not null,
      name text not null,
      window_start timestamptz not null,
      count integer not null default 0,
      primary key (key, name, window_start)
    )
  `).catch((error) => { tableReady = null; throw error; });
  return tableReady;
}

let lastCleanup = 0;

/**
 * Counts one request and says whether it's allowed. The account's own limits are counted first;
 * the shared ("*") limits are counted only if those all pass.
 */
export async function checkLimits(pool: Pool, limits: Limit[]): Promise<LimitResult> {
  await ensureTable(pool);
  const now = Date.now();
  const own = limits.filter((l) => l.key !== "*"), shared = limits.filter((l) => l.key === "*");
  const refused = await count(pool, own, now) ?? await count(pool, shared, now);

  // Old windows aren't needed. Clear them out about once an hour.
  if (now - lastCleanup > 3600_000) {
    lastCleanup = now;
    pool.query("delete from rate_limits where window_start < now() - interval '2 days'").catch(() => {});
  }
  return refused ?? { ok: true, retryAfter: 0 };
}

/** Adds 1 to each limit's count in one statement; the first limit that's now over, or null. */
async function count(pool: Pool, limits: Limit[], now: number): Promise<LimitResult | null> {
  if (limits.length === 0) return null;
  const values: unknown[] = [];
  const rows = limits.map((limit, i) => {
    const size = seconds[limit.window] * 1000;
    values.push(limit.key, `${limit.name}:${limit.window}`, new Date(Math.floor(now / size) * size));
    return `($${i * 3 + 1}, $${i * 3 + 2}, $${i * 3 + 3}::timestamptz, 1)`;
  });
  const { rows: counts } = await pool.query<{ key: string; name: string; count: number }>(
    `insert into rate_limits (key, name, window_start, count) values ${rows.join(", ")}
     on conflict (key, name, window_start) do update set count = rate_limits.count + 1
     returning key, name, count`,
    values);

  for (const limit of limits) {
    const name = `${limit.name}:${limit.window}`;
    const row = counts.find((c) => c.key === limit.key && c.name === name);
    if (row && row.count > limit.max) {
      const size = seconds[limit.window];
      const retryAfter = size - Math.floor(now / 1000) % size;
      console.warn(`rate limit hit: ${name} for ${limit.key === "*" ? "everyone" : "one account"}`);
      return { ok: false, retryAfter, hit: name };
    }
  }
  return null;
}

/** The 429 answer for a refused request. */
export function tooManyRequests(result: LimitResult): Response {
  return Response.json(
    { error: "Too many requests. Try again later.", retryAfter: result.retryAfter },
    { status: 429, headers: { "Retry-After": String(result.retryAfter) } });
}
