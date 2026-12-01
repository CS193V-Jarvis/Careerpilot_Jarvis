// The "userdata" Neon Function: keeps each account's app data in the Jarvis-Dev database, so it
// follows the account to another phone and comes back after reinstalling the app.
//
//   GET /data   Your saved data: { data, savedAt }, or { data: null } if nothing is saved yet.
//   PUT /data   Saves your data. Body: { data, savedAt }. An older save never replaces a newer one.
//   DELETE /data  Deletes your saved data and all your request counts, for "Delete account" (#83).
//                 The app then deletes the sign-in account itself in Neon Auth.
//
// Who you are comes only from your Neon Auth token (the app sends it as "Authorization: Bearer").
// Nobody can read or change another account's data, whatever they put in the request.
//
// Encrypted: the app encrypts each account's data on the phone with that person's own key
// (ios/CareerPilot/Shared/DataEncryption.swift) and sends { v: 1, alg: "AES-GCM", ct }. This
// function never has a key, so it can't read what it stores, and it refuses unencrypted saves.
//
// Rate limits (server/shared/rateLimit.ts): each account can make 300 requests an hour and
// 3,000 a day, and the function answers at most 100,000 a day for everyone together.
// The app saves at most once every couple of seconds while you're editing, so a person never
// gets near these. Over a limit, the answer is 429 with Retry-After.

import { attachDatabasePool } from "@neon/functions";
import { createRemoteJWKSet, jwtVerify } from "jose";
import { Pool } from "pg";
import { readBody } from "../../shared/body.ts";
import { checkLimits, tooManyRequests, type Limit } from "../../shared/rateLimit.ts";

const pool = new Pool({ connectionString: process.env.DATABASE_URL, max: 5 });
attachDatabasePool(pool);

const jwks = createRemoteJWKSet(new URL(process.env.NEON_AUTH_JWKS_URL!));
const issuer = new URL(process.env.NEON_AUTH_BASE_URL!).origin;

/** The app's data is a few KB; this leaves lots of room and stops abuse. */
const maxBytes = 512 * 1024;

const limitsFor = (user: string): Limit[] => [
  { name: "data", key: user, max: 300, window: "hour" },
  { name: "data", key: user, max: 3000, window: "day" },
  { name: "data-all", key: "*", max: 100_000, window: "day" },
];

let tableReady: Promise<unknown> | null = null;
function ensureTable() {
  tableReady ??= pool.query(`
    create table if not exists user_data (
      user_id text primary key,
      data jsonb not null,
      saved_at timestamptz not null,
      updated_at timestamptz not null default now()
    )
  `).catch((error) => { tableReady = null; throw error; });
  return tableReady;
}

/** The signed-in account's id, or null. */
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

const json = (body: unknown, status = 200) => Response.json(body, { status });

/** The only shape accepted: exactly { v: 1, alg: "AES-GCM", ct: base64 }. */
function isEncrypted(data: object): boolean {
  const d = data as Record<string, unknown>;
  return Object.keys(d).length === 3 && d.v === 1 && d.alg === "AES-GCM"
    && typeof d.ct === "string" && /^[A-Za-z0-9+/]+={0,2}$/.test(d.ct) && d.ct.length >= 40;
}

export default {
  async fetch(request: Request): Promise<Response> {
    const url = new URL(request.url);
    if (url.pathname !== "/data") return json({ error: "Not found." }, 404);

    const user = await userID(request);
    if (!user) return json({ error: "Sign in first." }, 401);
    const limit = await checkLimits(pool, limitsFor(user));
    if (!limit.ok) return tooManyRequests(limit);
    await ensureTable();

    if (request.method === "GET") {
      const { rows } = await pool.query<{ data: unknown; saved_at: Date }>(
        "select data, saved_at from user_data where user_id = $1", [user]);
      const row = rows[0];
      return json(row ? { data: row.data, savedAt: row.saved_at.toISOString() } : { data: null });
    }

    if (request.method === "PUT") {
      const text = await readBody(request, maxBytes);
      if (text === null) return json({ error: "Too much data." }, 413);
      let body: { data?: unknown; savedAt?: unknown };
      try {
        const parsed: unknown = JSON.parse(text);
        // "null", a number or a list is valid JSON but not a save.
        if (!parsed || typeof parsed !== "object" || Array.isArray(parsed)) throw new Error();
        body = parsed;
      } catch {
        return json({ error: "Not valid JSON." }, 400);
      }
      const sent = new Date(typeof body.savedAt === "string" ? body.savedAt : "");
      if (!body.data || typeof body.data !== "object" || Number.isNaN(sent.getTime())) {
        return json({ error: "Send { data, savedAt }." }, 400);
      }
      // A save time far in the future (a wrong clock, or on purpose) would beat every later save,
      // so it's kept to at most 5 minutes from now.
      const savedAt = new Date(Math.min(sent.getTime(), Date.now() + 5 * 60_000));
      if (!isEncrypted(body.data)) {
        return json({ error: "Data must be encrypted on the phone first: { v: 1, alg: \"AES-GCM\", ct }." }, 400);
      }
      // Keep whichever save is newer, so a phone that was offline can't wipe out newer changes.
      const { rows } = await pool.query<{ saved_at: Date }>(
        `insert into user_data (user_id, data, saved_at) values ($1, $2, $3)
         on conflict (user_id) do update set data = excluded.data, saved_at = excluded.saved_at, updated_at = now()
           where user_data.saved_at < excluded.saved_at
         returning saved_at`,
        [user, JSON.stringify(body.data), savedAt]);
      return json({ saved: rows.length > 0 });
    }

    if (request.method === "DELETE") {
      // Everything kept for this account: the encrypted copy and the request counts, including the
      // AI agent's hourly counts (#226). That table is the agent's; it may not exist yet.
      const { rowCount } = await pool.query("delete from user_data where user_id = $1", [user]);
      await pool.query("delete from rate_limits where key = $1", [user]);
      await pool.query("delete from agent_usage where user_id = $1", [user]).catch((error: { code?: string }) => {
        if (error.code !== "42P01") throw error; // 42P01: no such table
      });
      return json({ deleted: (rowCount ?? 0) > 0 });
    }

    return json({ error: "Use GET, PUT or DELETE." }, 405);
  },
};
