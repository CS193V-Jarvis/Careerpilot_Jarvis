// The "jobs" Neon Function: collects student roles from company careers pages a few times a day
// and gives the iPhone app the ones that fit your interests.
//
//   POST /refresh  Called by the schedule in neon.ts. Refreshes the stalest boards.
//   GET  /roles?areas=software,data   Signed-in users only (a Neon Auth token).
//   GET  /description?id=gh-…   Signed-in users only. One role's job description (plain text).
//   GET  /         How many roles and boards there are, for checking it's working.
//
// Rate limits (server/shared/rateLimit.ts): /roles allows each account 60 requests an hour and
// 300 a day, and 20,000 a day for everyone together. The app keeps the list for 15 minutes, so a
// person only asks again when they pull to refresh or change their interests. The health check
// at / allows 600 an hour in total. Over a limit, the answer is 429 with Retry-After.

import { attachDatabasePool } from "@neon/functions";
import { parseTriggerDelivery } from "@neon/functions/triggers";
import { createRemoteJWKSet, jwtVerify } from "jose";
import { Pool } from "pg";
import { gzipSync } from "node:zlib";
import { titleWords } from "./match.ts";
import { cleanDescription, cleanText, cleanURL, limits } from "./clean.ts";
import { descriptionFor, ensureTables, refreshBoards, rolesFor } from "./db.ts";
import { checkLimits, tooManyRequests } from "../../shared/rateLimit.ts";

const pool = new Pool({ connectionString: process.env.DATABASE_URL, max: 5 });
attachDatabasePool(pool);

const jwks = createRemoteJWKSet(new URL(process.env.NEON_AUTH_JWKS_URL!));
const issuer = new URL(process.env.NEON_AUTH_BASE_URL!).origin;
const knownAreas = new Set(Object.keys(titleWords));

/** The last health check answer and when it was worked out (GET /). */
let health: { at: number; body: unknown } | null = null;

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

export default {
  async fetch(request: Request): Promise<Response> {
    const url = new URL(request.url);

    if (request.method === "POST" && url.pathname === "/refresh") {
      const parsed = await parseTriggerDelivery(request);
      if (!parsed.ok) return new Response(parsed.error, { status: parsed.error === "invalid_body" ? 400 : 401 });
      // A run must answer within 15 minutes; stop starting new boards after 9.
      const result = await refreshBoards(pool, 9 * 60 * 1000);
      return Response.json(result);
    }

    if (request.method === "GET" && url.pathname === "/roles") {
      const user = await userID(request);
      if (!user) return Response.json({ error: "Sign in first." }, { status: 401 });
      const limit = await checkLimits(pool, [
        { name: "roles", key: user, max: 60, window: "hour" },
        { name: "roles", key: user, max: 300, window: "day" },
        { name: "roles-all", key: "*", max: 20_000, window: "day" },
      ]);
      if (!limit.ok) return tooManyRequests(limit);
      const areas = (url.searchParams.get("areas") ?? "").split(",").filter((a) => knownAreas.has(a));
      if (areas.length === 0) return Response.json({ roles: [], updated: null });
      await ensureTables(pool);
      const [rows, updated] = await Promise.all([
        rolesFor(pool, areas),
        pool.query<{ at: Date | null }>("select max(refreshed_at) as at from job_boards where ok"),
      ]);
      // Every role in your areas, so the phone can work out which are near you without
      // sending us your location. Compressed: thousands of roles shrink to a few hundred KB.
      const body = JSON.stringify({
        updated: updated.rows[0]?.at ?? null,
        roles: rows.map((r) => ({
          // Cleaned again on the way out, for rows saved before clean.ts existed.
          id: r.id, company: cleanText(r.company, limits.company), title: cleanText(r.title, limits.title),
          location: cleanText(r.location, limits.location), url: cleanURL(r.url),
          posted: r.posted_at, areas: r.areas, inUS: r.in_us, places: r.places, remote: r.remote,
          kind: r.kind, terms: r.terms, degrees: r.degrees, applyBy: r.apply_by,
        })),
      });
      const headers: Record<string, string> = { "Content-Type": "application/json" };
      if (!/\bgzip\b/.test(request.headers.get("accept-encoding") ?? "")) return new Response(body, { headers });
      headers["Content-Encoding"] = "gzip";
      return new Response(gzipSync(body), { headers });
    }

    if (request.method === "GET" && url.pathname === "/description") {
      const user = await userID(request);
      if (!user) return Response.json({ error: "Sign in first." }, { status: 401 });
      const limit = await checkLimits(pool, [
        { name: "description", key: user, max: 120, window: "hour" },
        { name: "description", key: user, max: 600, window: "day" },
      ]);
      if (!limit.ok) return tooManyRequests(limit);
      const id = url.searchParams.get("id") ?? "";
      if (!/^[a-z]{2}-[A-Za-z0-9_.:-]{1,200}$/.test(id)) return Response.json({ error: "Unknown role." }, { status: 400 });
      await ensureTables(pool);
      const row = await descriptionFor(pool, id);
      if (!row) return Response.json({ error: "Unknown role." }, { status: 404 });
      // Cleaned again on the way out, for rows saved before cleanDescription existed.
      return Response.json({ id, description: cleanDescription(row.description) });
    }

    if (request.method === "GET" && url.pathname === "/") {
      // No sign-in here, so no shared limit either: one would let anyone use it up for everyone
      // (#220). Instead the answer is kept for a minute, so a flood costs one query a minute.
      if (!health || Date.now() - health.at > 60_000) {
        await ensureTables(pool);
        const { rows } = await pool.query<{ roles: number; boards: number; ok: number; updated: Date | null }>(
          `select (select count(*)::int from job_postings) as roles, count(*)::int as boards,
                  count(*) filter (where ok)::int as ok, max(refreshed_at) as updated from job_boards`);
        health = { at: Date.now(), body: rows[0] };
      }
      return Response.json(health.body);
    }

    return new Response("Not found", { status: 404 });
  },
};
