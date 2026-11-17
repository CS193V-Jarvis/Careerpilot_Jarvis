// GET /api: whether Hermes is set up, for checking the deploy works.
import { configured } from "../src/hermes.ts";

export function GET() {
  return Response.json({ hermes: configured() });
}
