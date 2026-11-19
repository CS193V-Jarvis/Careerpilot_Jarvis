// Fills the job tables right away, instead of waiting for the schedule.
// From the project folder:  npm run jobs:refresh
//   npm run jobs:refresh -- 30 fast   skips the slow Workday companies
// It fills the DEVELOPMENT tier (DATABASE_URL from .env.development). Production refreshes itself
// every 2 hours (the refresh-jobs trigger in neon.ts), so nobody needs its database password.

import { Pool } from "pg";
import { refreshBoards } from "../src/db.ts";

const pool = new Pool({ connectionString: process.env.DATABASE_URL, max: 2 });
const minutes = Number(process.argv[2] ?? 30);
const fastOnly = process.argv[3] === "fast";
const result = await refreshBoards(pool, minutes * 60 * 1000, console.log,
  (board) => !fastOnly || board.host !== "workday");
console.log(`Refreshed ${result.refreshed} of ${result.of} boards.`);
await pool.end();
