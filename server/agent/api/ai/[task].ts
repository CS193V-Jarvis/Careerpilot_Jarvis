// The agent on Vercel: POST /api/ai/<task>. Same code as the Neon Function (src/handler.ts),
// with the in-memory rate limit, since there's no database here.
import { handle, memoryLimiter } from "../../src/handler.ts";

const allowed = memoryLimiter();

export function POST(request: Request) {
  return handle(request, allowed);
}

export function GET(request: Request) {
  return handle(request, allowed);
}
