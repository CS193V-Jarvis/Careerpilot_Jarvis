// Runs the agent's tasks on this computer, for testing against the real Claude API without
// deploying to Neon. It skips Neon Auth and the rate limits (it has no database), so it only
// listens on 127.0.0.1 and wants a token you pick.
//
//   node --env-file=.env.development server/agent/scripts/local.ts
//   AGENT_URL=http://127.0.0.1:8790 AGENT_TOKEN=local evals/.build/release/CareerPilotEvals --backend agent
//
// Reads ANTHROPIC_API_KEY (and optional CLAUDE_MODEL, CLAUDE_EFFORT) from the env file.

import { createServer } from "node:http";
import { configured, ModelError } from "../src/model.ts";
import { BadRequest, run } from "../src/tasks.ts";

const port = Number(process.env.AGENT_LOCAL_PORT || 8790);
const token = process.env.AGENT_TOKEN || "local";

if (!configured()) {
  console.error("Set ANTHROPIC_API_KEY (see server/agent/README.md).");
  process.exit(1);
}

createServer(async (req, res) => {
  const send = (status: number, body: unknown) => {
    res.writeHead(status, { "Content-Type": "application/json" });
    res.end(JSON.stringify(body));
  };
  const task = req.url?.match(/^\/ai\/([a-z_]+)$/)?.[1];
  if (req.method !== "POST" || !task) return send(404, { error: "Not found." });
  if (req.headers.authorization !== `Bearer ${token}`) return send(401, { error: "Sign in first." });
  const chunks: Buffer[] = [];
  for await (const chunk of req) chunks.push(chunk as Buffer);
  try {
    send(200, await run(task, JSON.parse(Buffer.concat(chunks).toString("utf8") || "{}")));
  } catch (error) {
    if (error instanceof BadRequest) return send(400, { error: error.message });
    if (error instanceof ModelError) return send(error.status, { error: error.message });
    send(500, { error: (error as Error).message });
  }
}).listen(port, "127.0.0.1", () => console.log(`agent (local, Claude) on http://127.0.0.1:${port}`));
