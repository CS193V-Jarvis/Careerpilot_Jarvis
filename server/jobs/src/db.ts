// The two tables the jobs function uses, and refreshing them.

import type { Pool } from "pg";
import { boards, boardKey } from "./boards.ts";
import { collect } from "./collect.ts";

export async function ensureTables(pool: Pool) {
  await pool.query(`
    create table if not exists job_postings (
      id text primary key,
      board text not null,
      company text not null,
      title text not null,
      location text not null default '',
      url text not null,
      posted_at timestamptz,
      areas text[] not null,
      in_us boolean not null
    );
    create index if not exists job_postings_areas on job_postings using gin (areas);
    create index if not exists job_postings_board on job_postings (board);
    create table if not exists job_boards (
      board text primary key,
      refreshed_at timestamptz,
      ok boolean,
      roles integer,
      error text
    );
  `);
}

/**
 * Refreshes the boards that were refreshed longest ago (never-refreshed first), one at a time,
 * until the time budget runs out. A board that fails keeps its old postings.
 */
export async function refreshBoards(pool: Pool, budgetMs: number, log = console.log) {
  await ensureTables(pool);
  const { rows } = await pool.query<{ board: string; refreshed_at: Date | null }>(
    "select board, refreshed_at from job_boards");
  const last = new Map(rows.map((r) => [r.board, r.refreshed_at?.getTime() ?? 0]));
  const queue = [...boards].sort((a, b) => (last.get(boardKey(a)) ?? 0) - (last.get(boardKey(b)) ?? 0));

  const started = Date.now();
  const done: string[] = [];
  for (const board of queue) {
    // Workday boards take about a minute; leave room to finish one.
    if (Date.now() - started > budgetMs) break;
    const key = boardKey(board);
    try {
      const postings = await collect(board);
      const client = await pool.connect();
      try {
        await client.query("begin");
        await client.query("delete from job_postings where board = $1", [key]);
        for (const p of postings) {
          await client.query(
            `insert into job_postings (id, board, company, title, location, url, posted_at, areas, in_us)
             values ($1, $2, $3, $4, $5, $6, $7, $8, $9) on conflict (id) do nothing`,
            [p.id, key, p.company, p.title, p.location, p.url, p.postedAt, p.areas, p.inUS]);
        }
        await client.query(
          `insert into job_boards (board, refreshed_at, ok, roles, error) values ($1, now(), true, $2, null)
           on conflict (board) do update set refreshed_at = now(), ok = true, roles = $2, error = null`,
          [key, postings.length]);
        await client.query("commit");
      } catch (error) {
        await client.query("rollback");
        throw error;
      } finally {
        client.release();
      }
      log(`${board.company}: ${postings.length} student roles`);
      done.push(key);
    } catch (error) {
      const message = error instanceof Error ? error.message : String(error);
      // Mark it as tried, so the next run moves on to other boards first.
      await pool.query(
        `insert into job_boards (board, refreshed_at, ok, error) values ($1, now(), false, $2)
         on conflict (board) do update set refreshed_at = now(), ok = false, error = $2`,
        [key, message.slice(0, 300)]);
      log(`${board.company}: failed (${message})`);
    }
  }
  return { refreshed: done.length, of: boards.length };
}

export type RoleRow = {
  id: string; company: string; title: string; location: string; url: string;
  posted_at: Date | null; areas: string[]; in_us: boolean;
};

/** Student roles in any of these areas, newest first, one per company and title. */
export async function rolesFor(pool: Pool, areas: string[], limit = 800): Promise<RoleRow[]> {
  const { rows } = await pool.query<RoleRow>(
    `select * from (
       select distinct on (company, lower(title)) id, company, title, location, url, posted_at, areas, in_us
       from job_postings where areas && $1::text[]
       order by company, lower(title), in_us desc, posted_at desc nulls last
     ) roles order by posted_at desc nulls last limit $2`,
    [areas, limit]);
  return rows;
}
