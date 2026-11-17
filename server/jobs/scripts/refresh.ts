// Fills the job tables right away, instead of waiting for the schedule.
// From the project folder:  npm run jobs:refresh
// It reads DATABASE_URL from .env (written by `neon env pull`).

import { Pool } from "pg";
import { refreshBoards } from "../src/db.ts";

const pool = new Pool({ connectionString: process.env.DATABASE_URL, max: 2 });
const minutes = Number(process.argv[2] ?? 30);
const result = await refreshBoards(pool, minutes * 60 * 1000);
console.log(`Refreshed ${result.refreshed} of ${result.of} boards.`);
await pool.end();
