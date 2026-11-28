// Calling Claude directly through the Anthropic API (the official SDK). The key stays in this
// function's environment and never reaches the phone.
//
// Settings (neon.ts):
//   ANTHROPIC_API_KEY   required; without it the function answers "not set up" and the app uses
//                       Apple Intelligence on the phone instead
//   CLAUDE_MODEL        optional, default claude-sonnet-5-5
//   CLAUDE_EFFORT       optional: low | medium | high (default medium). Lower is faster and cheaper.

import Anthropic from "@anthropic-ai/sdk";

export type Message = { role: "system" | "user" | "assistant"; content: string };

const apiKey = process.env.ANTHROPIC_API_KEY ?? "";
const model = process.env.CLAUDE_MODEL || "claude-sonnet-5-5";
const effort = (["low", "medium", "high"] as const).find((e) => e === process.env.CLAUDE_EFFORT) ?? "medium";
/** An answer that takes longer than this is dropped; the app then falls back to Apple Intelligence. */
const timeoutMs = 45_000;

const client = apiKey ? new Anthropic({ apiKey, timeout: timeoutMs, maxRetries: 1 }) : null;

export const configured = () => client !== null;

export class ModelError extends Error {
  readonly status: number;
  constructor(message: string, status = 502) {
    super(message);
    this.status = status;
  }
}

/** One answer. System messages become the system prompt; the rest is the conversation. */
export async function complete(messages: Message[]): Promise<string> {
  if (!client) throw new ModelError("Cloud AI isn't set up: ANTHROPIC_API_KEY is missing.", 503);
  const system = messages.filter((m) => m.role === "system").map((m) => m.content).join("\n\n");
  const conversation = messages
    .filter((m): m is Message & { role: "user" | "assistant" } => m.role !== "system")
    .map((m) => ({ role: m.role, content: m.content }));

  let response: Anthropic.Beta.BetaMessage;
  try {
    response = await client.beta.messages.create({
      model,
      max_tokens: 4096,
      system,
      messages: conversation,
      output_config: { effort },
      // If a safety classifier declines, the API retries on a fallback model in the same call.
      betas: ["server-side-fallback-2026-07-01"],
      fallbacks: "default",
    });
  } catch (error) {
    if (error instanceof Anthropic.RateLimitError) throw new ModelError("The AI is busy. Try again in a moment.", 429);
    if (error instanceof Anthropic.AuthenticationError) {
      console.error("anthropic auth", error.message);
      throw new ModelError("Cloud AI isn't set up correctly.", 503);
    }
    if (error instanceof Anthropic.APIError) {
      // The API's error text isn't passed to the app; it can include account details.
      console.error("anthropic", error.status, error.message);
      throw new ModelError(`The AI service answered ${error.status ?? "an error"}.`);
    }
    throw new ModelError(`Couldn't reach the AI service: ${(error as Error).message}`);
  }

  if (response.stop_reason === "refusal") throw new ModelError("The AI declined to answer this one.", 422);
  const text = response.content
    .flatMap((block) => (block.type === "text" ? [block.text] : []))
    .join("")
    .trim();
  if (!text) throw new ModelError("The AI sent an empty answer.");
  return text;
}

/** The first {...} in a reply, parsed. Models sometimes wrap JSON in ``` fences or a sentence. */
export function parseObject(text: string): Record<string, unknown> {
  const start = text.indexOf("{"), end = text.lastIndexOf("}");
  if (start < 0 || end <= start) throw new ModelError("The AI didn't answer in JSON.");
  try {
    const value = JSON.parse(text.slice(start, end + 1));
    if (value && typeof value === "object" && !Array.isArray(value)) return value;
  } catch { /* falls through */ }
  throw new ModelError("The AI's JSON couldn't be read.");
}
