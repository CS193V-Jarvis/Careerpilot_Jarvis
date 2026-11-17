// Calling the team's Hermes Agent through its OpenAI-compatible API server
// (POST {HERMES_URL}/v1/chat/completions). The key stays in this function's environment.

export type Message = { role: "system" | "user" | "assistant"; content: string };

const base = (process.env.HERMES_URL ?? "").replace(/\/+$/, "").replace(/\/v1$/, "");
const key = process.env.HERMES_API_KEY ?? "";
/** Agent37 puts a gateway in front of each instance's ports; it wants the account's sk_live_ key
 *  in X-Agent37-Key, then Hermes checks its own API_SERVER_KEY as the Bearer token. */
const agent37Key = process.env.AGENT37_KEY ?? "";
const model = process.env.HERMES_MODEL || "hermes-agent";
/** An answer that takes longer than this is dropped; the app then falls back to Apple Intelligence. */
const timeoutMs = 45_000;

export const configured = () => Boolean(base && key);

export class HermesError extends Error {
  readonly status: number;
  constructor(message: string, status = 502) {
    super(message);
    this.status = status;
  }
}

export async function complete(messages: Message[]): Promise<string> {
  if (!configured()) throw new HermesError("Hermes isn't set up: HERMES_URL and HERMES_API_KEY are missing.", 503);
  let response: Response;
  try {
    response = await fetch(`${base}/v1/chat/completions`, {
      method: "POST",
      headers: {
        Authorization: `Bearer ${key}`,
        "Content-Type": "application/json",
        ...(agent37Key ? { "X-Agent37-Key": agent37Key } : {}),
      },
      body: JSON.stringify({ model, messages, stream: false }),
      signal: AbortSignal.timeout(timeoutMs),
    });
  } catch (error) {
    throw new HermesError(`Couldn't reach Hermes: ${(error as Error).message}`);
  }
  if (!response.ok) {
    // Hermes's error text isn't passed to the app; it can include server details.
    console.error("hermes", response.status, (await response.text()).slice(0, 500));
    throw new HermesError(`Hermes answered ${response.status}.`);
  }
  const body = await response.json() as { choices?: { message?: { content?: unknown } }[] };
  const content = body.choices?.[0]?.message?.content;
  if (typeof content !== "string" || !content.trim()) throw new HermesError("Hermes sent an empty answer.");
  return content.trim();
}

/** The first {...} in a reply, parsed. Models sometimes wrap JSON in ``` fences or a sentence. */
export function parseObject(text: string): Record<string, unknown> {
  const start = text.indexOf("{"), end = text.lastIndexOf("}");
  if (start < 0 || end <= start) throw new HermesError("Hermes didn't answer in JSON.");
  try {
    const value = JSON.parse(text.slice(start, end + 1));
    if (value && typeof value === "object" && !Array.isArray(value)) return value;
  } catch { /* falls through */ }
  throw new HermesError("Hermes's JSON couldn't be read.");
}
