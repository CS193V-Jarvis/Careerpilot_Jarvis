// Read-only check of PRODUCTION:
//   npm run backend:check:prod
// The signed-in checks need a throwaway account of your own (never a real one, and never a password
// that's written down anywhere public). Make the same account on production and development in the
// app, then pass it in for this command only:
//   CHECK_EMAIL='…' CHECK_PASSWORD='…' npm run backend:check:prod
// Without them, only the checks that don't need sign-in run.
// Creates nothing and changes nothing (a refused save writes nothing). Checks sign-in, that the
// two tiers don't accept each other's tokens, each function, and that the database holds only
// encrypted copies and no real names. Prints results only, never secrets.
//
// It needs no production secrets: production's addresses are public (they're in the app). The
// database part runs only with the READ-ONLY login, from the password manager, for this command:
//   PROD_READONLY_DATABASE_URL='…' npm run backend:check:prod
// (career_pilot_readonly can read the app's tables and a few sign-in columns, and change nothing.)
import { readFileSync } from "node:fs";
import pg from "pg";
import { parseEnv } from "node:util";
const env = (file) => parseEnv(readFileSync(file, "utf8"));
// Production's public addresses (the same ones as ios/CareerPilot/Shared/AppEnvironment.swift).
const P = {
  NEON_AUTH_BASE_URL: "https://ep-delicate-grass-be52zucw.neonauth.c-9.us-east-2.aws.neon.tech/neondb/auth",
  NEON_BRANCH_ID: "br-red-recipe-beau1w1u",
  NEON_FUNCTION_HOST_SUFFIX: ".compute.c-9.us-east-2.aws.neon.tech",
};
const D = env(new URL("../../.env.development", import.meta.url));
const FN = (e, s) => `https://${e.NEON_BRANCH_ID}-${s}${e.NEON_FUNCTION_HOST_SUFFIX}`;
const ORIGIN = "http://localhost";
let pass = 0, fail = 0, notes = [];
const ok = (c, what, got) => { if (c) { pass++; console.log("  ✓", what); } else { fail++; console.log("  ✗", what, "— got:", got); } };
const json = { "Content-Type": "application/json", Origin: ORIGIN };
const cookieOf = (r) => r.headers.getSetCookie().filter((c) => /session_token=/.test(c)).map((c) => c.split(";")[0]).join("; ");
const { CHECK_EMAIL, CHECK_PASSWORD } = process.env;
async function checkToken(e) {
  const r = await fetch(`${e.NEON_AUTH_BASE_URL}/sign-in/email`, { method: "POST", headers: json, body: JSON.stringify({ email: CHECK_EMAIL, password: CHECK_PASSWORD }) });
  const t = await (await fetch(`${e.NEON_AUTH_BASE_URL}/token`, { headers: { Cookie: cookieOf(r), Origin: ORIGIN } })).json();
  return { status: r.status, token: t.token };
}

const DATA = FN(P, "userdata") + "/data";
console.log("Production sign-in");
const wrong = await fetch(`${P.NEON_AUTH_BASE_URL}/sign-in/email`, { method: "POST", headers: json, body: JSON.stringify({ email: "nobody@example.invalid", password: "wrong-password" }) });
ok(wrong.status === 401, "wrong password refused", wrong.status);
const evil = await fetch(`${P.NEON_AUTH_BASE_URL}/sign-in/social`, { method: "POST", headers: json, body: JSON.stringify({ provider: "google", callbackURL: "https://evil.example/x", disableRedirect: true }) });
ok(evil.status >= 400, "untrusted return address refused", evil.status);

console.log("Production functions");
ok((await fetch(DATA)).status === 401, "saved data needs sign-in", "");
const health = await (await fetch(FN(P, "jobs") + "/")).json();
ok(health.roles > 5000 && health.ok > 400, `jobs: ${health.roles} roles from ${health.ok}/${health.boards} boards`, health);
const hours = (Date.now() - new Date(health.updated)) / 3600e3;
ok(hours < 3, `jobs refreshed ${hours.toFixed(1)} h ago (schedule: every 2 h)`, health.updated);
ok((await fetch(FN(P, "jobs") + "/roles?areas=software")).status === 401, "jobs list needs sign-in", "");
const agent = await (await fetch(FN(P, "agent") + "/")).json();
ok(typeof agent.ai === "boolean", `AI agent up (Claude ${agent.ai ? "set up" : "has no API key yet, so Apple Intelligence answers"})`, agent);
ok((await fetch(FN(P, "agent") + "/ai/assistant", { method: "POST" })).status === 401, "AI agent needs sign-in", "");
const back = await fetch(FN(P, "authreturn") + "/return?neon_auth_session_verifier=abc", { redirect: "manual" });
ok(back.status === 302, "sign-in return function up", back.status);

if (CHECK_EMAIL && CHECK_PASSWORD) {
  console.log("Production, signed in");
  const mine = await checkToken(P);
  ok(mine.status === 200 && mine.token, "your check account signs in", mine.status);
  const claims = JSON.parse(Buffer.from(mine.token.split(".")[1], "base64url").toString());
  ok(new URL(claims.iss).origin === new URL(P.NEON_AUTH_BASE_URL).origin && claims.exp - claims.iat <= 905, "token from production's Neon Auth, 15-minute life", claims.iss);
  const refused = await fetch(DATA, { method: "PUT", headers: { Authorization: `Bearer ${mine.token}`, "Content-Type": "application/json" }, body: JSON.stringify({ data: { name: "readable" }, savedAt: "2000-01-01T00:00:00Z" }) });
  ok(refused.status === 400, "readable save refused (nothing written)", refused.status);
  const roles = await fetch(FN(P, "jobs") + "/roles?areas=software,data", { headers: { Authorization: `Bearer ${mine.token}`, "Accept-Encoding": "gzip" } });
  ok(roles.status === 200 && (await roles.json()).roles.length > 0, "jobs list works signed in", roles.status);

  console.log("Production tiers are separate");
  const dev = await checkToken(D);
  ok((await fetch(DATA, { headers: { Authorization: `Bearer ${dev.token}` } })).status === 401, "a development token is refused by production", "");
  ok((await fetch(FN(D, "userdata") + "/data", { headers: { Authorization: `Bearer ${mine.token}` } })).status === 401, "a production token is refused by development", "");
} else {
  console.log("\n(Signed-in checks skipped: set CHECK_EMAIL and CHECK_PASSWORD to a throwaway account to run them.)");
}

if (!process.env.PROD_READONLY_DATABASE_URL) {
  console.log("\n(Database checks skipped: set PROD_READONLY_DATABASE_URL to the read-only login to run them.)");
  console.log(`\n${pass} passed, ${fail} failed`);
  process.exit(fail ? 1 : 0);
}
console.log("Production database (read only)");
const db = new pg.Pool({ connectionString: process.env.PROD_READONLY_DATABASE_URL, max: 1 });
const q = async (sql) => (await db.query(sql)).rows[0];
const u = await q(`select count(*)::int total, count(*) filter (where data ? 'ct')::int encrypted,
  count(*) filter (where data ? 'ct' and (select count(*) from jsonb_object_keys(data)) = 3 and data->>'alg' = 'AES-GCM')::int clean
  from user_data`);
ok(u.encrypted === u.clean, `every encrypted row has only {v, alg, ct} (${u.clean} rows)`, u);
const readable = u.total - u.encrypted;
console.log(`  • ${u.encrypted} of ${u.total} saved copies encrypted; ${readable} from before encryption still readable (#140)`);
const n = await q(`select count(*)::int total, count(*) filter (where name <> 'Career Pilot user')::int real_names, count(*) filter (where image is not null)::int photos from neon_auth."user"`);
ok(n.real_names === 0 && n.photos === 0, `no real names or photos in sign-in accounts (${n.total} accounts)`, n);
const s = await q(`select count(*)::int sessions, count(*) filter (where "expiresAt" < now())::int expired from neon_auth.session`);
console.log(`  • sign-in sessions: ${s.sessions} (${s.expired} expired). Neon Auth also keeps each one's IP address and device type (#139); this login can't read them.`);
const cols = (await db.query(`select table_name, string_agg(column_name, ', ' order by ordinal_position) cols from information_schema.columns where table_schema='public' group by table_name order by 1`)).rows;
console.log("  • app tables:", cols.map((c) => `${c.table_name}(${c.cols})`).join("; "));
await db.end();
console.log(`\n${pass} passed, ${fail} failed`);
process.exit(fail ? 1 : 0);
