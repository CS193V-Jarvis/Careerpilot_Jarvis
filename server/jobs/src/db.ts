// The tables the jobs function uses, and refreshing them.
//   job_postings      the student roles
//   job_boards        when each board was last refreshed, and whether it worked
//   job_found_boards  Greenhouse and Lever boards found in the Simplify lists' links, so smaller
//                     companies get their whole careers page read, not just their tech roles

import type { Pool } from "pg";
import { boards, boardKey, type Board } from "./boards.ts";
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
    alter table job_postings add column if not exists places jsonb not null default '[]';
    alter table job_postings add column if not exists remote boolean not null default false;
    alter table job_postings add column if not exists kind text not null default 'other';
    alter table job_postings add column if not exists terms text[] not null default '{}';
    alter table job_postings add column if not exists degrees text[] not null default '{}';
    alter table job_postings add column if not exists apply_by timestamptz;
    alter table job_postings add column if not exists description text not null default '';
    create index if not exists job_postings_areas on job_postings using gin (areas);
    create index if not exists job_postings_board on job_postings (board);
    create table if not exists job_boards (
      board text primary key,
      refreshed_at timestamptz,
      ok boolean,
      roles integer,
      error text
    );
    create table if not exists job_found_boards (
      host text not null,
      board text not null,
      company text not null,
      found_at timestamptz not null default now(),
      primary key (host, board)
    );
  `);
}

/** Links to a company's Greenhouse or Lever board, like boards.greenhouse.io/acme/jobs/123. */
const boardLinks: { host: "greenhouse" | "lever"; pattern: RegExp }[] = [
  { host: "greenhouse", pattern: /\/\/(?:boards|job-boards)\.greenhouse\.io\/(?!embed\b)([A-Za-z0-9_-]+)/ },
  { host: "greenhouse", pattern: /greenhouse\.io\/embed\/job_app\?for=([A-Za-z0-9_-]+)/ },
  { host: "lever", pattern: /\/\/jobs\.lever\.co\/([A-Za-z0-9_.-]+)/ },
];

/** Saves the Greenhouse and Lever boards that roles on a Simplify list link to. */
async function rememberBoards(pool: Pool, postings: { company: string; url: string }[]) {
  const found = new Map<string, { host: string; board: string; company: string }>();
  for (const { company, url } of postings) {
    for (const { host, pattern } of boardLinks) {
      const board = url.match(pattern)?.[1];
      if (board) { found.set(`${host}:${board.toLowerCase()}`, { host, board, company }); break; }
    }
  }
  if (found.size === 0) return 0;
  const { rowCount } = await pool.query(
    `insert into job_found_boards (host, board, company)
     select host, board, company from jsonb_to_recordset($1::jsonb) as x(host text, board text, company text)
     on conflict (host, board) do nothing`,
    [JSON.stringify([...found.values()])]);
  return rowCount ?? 0;
}

/** The hand-picked boards in boards.ts, plus the ones found in the Simplify lists. */
async function allBoards(pool: Pool): Promise<{ board: Board; found: boolean }[]> {
  const listed = new Set(boards.map((b) => boardKey(b).toLowerCase()));
  const { rows } = await pool.query<{ host: "greenhouse" | "lever"; board: string; company: string }>(
    "select host, board, company from job_found_boards");
  const found = rows
    .filter((r) => !listed.has(`${r.host}:${r.board}`.toLowerCase()))
    // No hand-picked areas: their roles are labeled from the title alone.
    .map((r) => ({ board: { company: r.company, host: r.host, board: r.board, areas: [] } as Board, found: true }));
  return [...boards.map((board) => ({ board, found: false })), ...found];
}

/**
 * Refreshes the boards that were refreshed longest ago (never-refreshed first), one at a time,
 * until the time budget runs out. A board that fails keeps its old postings.
 */
export async function refreshBoards(pool: Pool, budgetMs: number, log = console.log,
                                    only: (board: Board) => boolean = () => true) {
  await ensureTables(pool);
  const { rows } = await pool.query<{ board: string; refreshed_at: Date | null; ok: boolean | null }>(
    "select board, refreshed_at, ok from job_boards");
  const status = new Map(rows.map((r) => [r.board, r]));
  // Oldest first. A found board that failed (often a company that moved its careers page) waits a
  // day before it's tried again, so it doesn't use up every run.
  const day = 24 * 60 * 60 * 1000;
  const due = ({ board, found }: { board: Board; found: boolean }) => {
    const row = status.get(boardKey(board));
    const last = row?.refreshed_at?.getTime() ?? 0;
    return found && row?.ok === false ? last + day : last;
  };
  const queue = (await allBoards(pool)).filter((b) => only(b.board)).sort((a, b) => due(a) - due(b))
    .map((b) => b.board);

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
        // In batches of 500: the Simplify lists have thousands of roles.
        for (let i = 0; i < postings.length; i += 500) {
          const batch = postings.slice(i, i + 500).map((p) => ({
            id: p.id, board: key, company: p.company, title: p.title, location: p.location, url: p.url,
            posted_at: p.postedAt, areas: p.areas, in_us: p.inUS, places: p.places, remote: p.remote,
            kind: p.kind, terms: p.terms, degrees: p.degrees, apply_by: p.applyBy, description: p.description }));
          await client.query(
            `insert into job_postings (id, board, company, title, location, url, posted_at, areas, in_us, places,
               remote, kind, terms, degrees, apply_by, description)
             select id, board, company, title, location, url, posted_at, areas, in_us, places, remote, kind, terms, degrees,
               apply_by, coalesce(description, '')
             from jsonb_to_recordset($1::jsonb) as x(id text, board text, company text, title text,
               location text, url text, posted_at timestamptz, areas text[], in_us boolean, places jsonb,
               remote boolean, kind text, terms text[], degrees text[], apply_by timestamptz, description text)
             on conflict (id) do nothing`,
            [JSON.stringify(batch)]);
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
      if (board.host === "simplify") {
        const added = await rememberBoards(pool, postings);
        if (added) log(`  found ${added} new company boards in its links`);
      }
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
  return { refreshed: done.length, of: queue.length };
}

export type RoleRow = {
  id: string; company: string; title: string; location: string; url: string;
  posted_at: Date | null; areas: string[]; in_us: boolean; places: [number, number][]; remote: boolean;
  kind: string; terms: string[]; degrees: string[]; apply_by: Date | null;
};

/** Student roles in any of these areas, newest first, one per company and title. */
export async function rolesFor(pool: Pool, areas: string[], limit = 8000): Promise<RoleRow[]> {
  const { rows } = await pool.query<RoleRow>(
    `select * from (
       select distinct on (company, lower(title)) id, company, title, location, url, posted_at, areas, in_us,
              places, remote, kind, terms, degrees, apply_by
       from job_postings where areas && $1::text[]
         and (apply_by is null or apply_by > now() - interval '1 day')
       order by company, lower(title), in_us desc, posted_at desc nulls last
     ) roles order by posted_at desc nulls last limit $2`,
    [areas, limit]);
  return rows;
}

/** One role's description (served one at a time, so the role list stays small). "" if none. */
export async function descriptionFor(pool: Pool, id: string): Promise<{ company: string; title: string; description: string } | null> {
  const { rows } = await pool.query<{ company: string; title: string; description: string }>(
    "select company, title, description from job_postings where id = $1 limit 1", [id]);
  return rows[0] ?? null;
}
