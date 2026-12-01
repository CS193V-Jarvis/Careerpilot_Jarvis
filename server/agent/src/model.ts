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

/** Sends one request, turning API errors into messages that are safe to show the app. */
async function send(params: Anthropic.MessageCreateParamsNonStreaming): Promise<Anthropic.Message> {
  if (!client) throw new ModelError("Cloud AI isn't set up: ANTHROPIC_API_KEY is missing.", 503);
  let response: Anthropic.Message;
  try {
    response = await client.messages.create(params);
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
    // The network error's text stays in the log, not in the answer to the app (#226).
    console.error("anthropic unreachable", (error as Error).message);
    throw new ModelError("Couldn't reach the AI service.");
  }
  if (response.stop_reason === "refusal") throw new ModelError("The AI declined to answer this one.", 422);
  return response;
}

function textOf(blocks: Anthropic.ContentBlock[]): string {
  return blocks.flatMap((block) => (block.type === "text" ? [block.text] : [])).join("").trim();
}

/** One answer. System messages become the system prompt; the rest is the conversation. */
export async function complete(messages: Message[]): Promise<string> {
  const system = messages.filter((m) => m.role === "system").map((m) => m.content).join("\n\n");
  const conversation = messages
    .filter((m): m is Message & { role: "user" | "assistant" } => m.role !== "system")
    .map((m) => ({ role: m.role, content: m.content }));
  const response = await send({ model, max_tokens: 4096, system, messages: conversation, output_config: { effort } });
  const text = textOf(response.content);
  if (!text) throw new ModelError("The AI sent an empty answer.");
  return text;
}

export type SearchResult = { url: string; title: string };

/**
 * An answer that may use Claude's web search, limited to `allowedDomains` (enforced by Anthropic's
 * servers) and `maxUses` searches. Returns the final text and every search result's URL and title,
 * so the caller can check sources itself.
 */
export async function completeWithSearch(system: string, prompt: string, allowedDomains: string[], maxUses: number):
  Promise<{ text: string; results: SearchResult[] }> {
  const tools: Anthropic.ToolUnion[] = [{ type: "web_search_20260209", name: "web_search", max_uses: maxUses, allowed_domains: allowedDomains }];
  const messages: Anthropic.MessageParam[] = [{ role: "user", content: prompt }];
  let response = await send({ model, max_tokens: 4096, system, messages, tools, output_config: { effort } });
  const content = [...response.content];
  // A long search can pause; continue it once by sending the turn back as it is.
  if (response.stop_reason === "pause_turn") {
    messages.push({ role: "assistant", content: response.content as unknown as Anthropic.ContentBlockParam[] });
    response = await send({ model, max_tokens: 4096, system, messages, tools, output_config: { effort } });
    content.push(...response.content);
  }
  const results: SearchResult[] = [];
  let lastResult = -1;
  content.forEach((block, i) => {
    if (block.type === "web_search_tool_result") {
      lastResult = i;
      if (Array.isArray(block.content)) {
        for (const r of block.content) if (r.type === "web_search_result") results.push({ url: r.url, title: r.title });
      }
    }
  });
  // The answer is the text after the last search (earlier text is Claude thinking aloud).
  const text = textOf(content.slice(lastResult + 1));
  if (!text) throw new ModelError("The AI sent an empty answer.");
  return { text, results };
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
