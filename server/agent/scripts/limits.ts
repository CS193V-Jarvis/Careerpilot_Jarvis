// Checks for the rate limits (rateLimit.ts), with a pretend database and no network:
//   npm run limits:test (kept out of server/shared, which the functions type-check as their own code)

import { readFileSync } from "node:fs";
import type { Pool } from "pg";
import { checkLimits, type Limit } from "../../shared/rateLimit.ts";
import { taskNames } from "../src/tasks.ts";

console.warn = () => {}; // rateLimit.ts logs every refusal; not needed here

let failures = 0;
function check(ok: boolean, what: string, got: unknown = "") {
  if (ok) console.log(`  ✓ ${what}`);
  else { failures++; console.log(`  ✗ ${what} — got: ${JSON.stringify(got)}`); }
}

/** A pretend Postgres that understands just rateLimit.ts's insert, keeping counts in memory. */
function fakePool() {
  const counts = new Map<string, number>();
  const pool = {
    async query(sql: string, values: unknown[] = []) {
      if (!sql.trimStart().startsWith("insert into rate_limits")) return { rows: [] };
      const rows = [];
      for (let i = 0; i < values.length; i += 3) {
        const [key, name, start] = values.slice(i, i + 3) as [string, string, Date];
        const id = `${key}|${name}|${start.toISOString()}`;
        counts.set(id, (counts.get(id) ?? 0) + 1);
        rows.push({ key, name, count: counts.get(id)! });
      }
      return { rows };
    },
  };
  const shared = (name: string) => [...counts].filter(([id]) => id.startsWith(`*|${name}`)).reduce((n, [, c]) => n + c, 0);
  return { pool: pool as unknown as Pool, shared };
}

// The agent's daily limits, made small.
const limitsFor = (user: string): Limit[] => [
  { name: "agent", key: user, max: 3, window: "day" },
  { name: "agent-all", key: "*", max: 10, window: "day" },
];

console.log("1. Requests over an account's own limit don't count toward everyone's");
{
  const { pool, shared } = fakePool();
  let ok = 0;
  for (let i = 0; i < 50; i++) if ((await checkLimits(pool, limitsFor("a"))).ok) ok++;
  check(ok === 3, "one account gets its own 3", ok);
  check(shared("agent-all") === 3, "and adds only those 3 to the shared count, not 50", shared("agent-all"));
  check((await checkLimits(pool, limitsFor("b"))).ok, "so another account still gets in");
  const refused = await checkLimits(pool, limitsFor("a"));
  check(!refused.ok && refused.hit === "agent:day" && refused.retryAfter > 0, "the refusal names the account's own limit", refused);
}

console.log("2. The shared limit still caps everyone together");
{
  const { pool } = fakePool();
  let ok = 0;
  for (let n = 0; n < 6; n++) for (let i = 0; i < 3; i++) if ((await checkLimits(pool, limitsFor(`u${n}`))).ok) ok++;
  check(ok === 10, "6 accounts × 3 asks: only 10 get through", ok);
  const refused = await checkLimits(pool, limitsFor("new"));
  check(!refused.ok && refused.hit === "agent-all:day", "after that it's the shared limit that refuses", refused);
}

console.log("3. Limits with only one kind");
{
  const { pool } = fakePool();
  check((await checkLimits(pool, [{ name: "x", key: "u", max: 1, window: "hour" }])).ok, "only per-account limits work");
  check((await checkLimits(pool, [{ name: "y", key: "*", max: 1, window: "hour" }])).ok, "only shared limits work");
  check((await checkLimits(pool, [])).ok, "no limits: allowed");
}

console.log("4. The agent's list of tasks matches what it runs");
{
  const source = readFileSync(new URL("../src/tasks.ts", import.meta.url), "utf8");
  const cases = [...source.matchAll(/^ {4}case "([a-z_]+)":/gm)].map((m) => m[1]).sort();
  check(JSON.stringify(cases) === JSON.stringify([...taskNames].sort()), "taskNames has every task in run(), and nothing else",
    { inRunOnly: cases.filter((c) => !taskNames.has(c)), inListOnly: [...taskNames].filter((t) => !cases.includes(t)) });
}

console.log(failures === 0 ? "\nAll rate limit checks passed." : `\n${failures} check(s) failed.`);
process.exit(failures === 0 ? 0 : 1);
