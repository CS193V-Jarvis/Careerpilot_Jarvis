// Cleaning text from careers pages before it's saved or sent to the app.
//
// Job titles and company names come from other people's websites, so they're untrusted. The app
// can put a saved role's title and company into the on-device AI assistant's context (next to the
// student's own data), so this is the first of two layers that keep that text from carrying
// instructions or links to the model. The second layer is AISafety.swift in the app.
//
// What it does: removes control, zero-width and bidi-override characters (used to hide text),
// removes links, puts everything on one line and cuts it to a length a real title fits in.

/** Characters that hide or reorder text: C0/C1 controls, zero-width, bidi overrides, BOM. */
const hidden = /[\u0000-\u001F\u007F-\u009F​-‏‪-‮⁠-⁩﻿]/g;
const links = /\b(?:https?:\/\/|www\.)\S+/gi;

export const limits = { title: 120, company: 80, location: 160 } as const;

export function cleanText(text: string | null | undefined, max: number): string {
  const cleaned = (text ?? "")
    .normalize("NFKC")
    .replace(hidden, " ")
    .replace(links, "")
    .replace(/\s+/g, " ")
    .trim();
  return cleaned.length > max ? cleaned.slice(0, max - 1).trimEnd() + "…" : cleaned;
}

/** Only http(s) links to a posting; anything else (javascript:, data:) becomes "". */
export function cleanURL(url: string | null | undefined): string {
  try {
    const parsed = new URL(url ?? "");
    // Only secure web pages, with no password in the address (#81). The app checks again (SafeLinks.swift).
    return parsed.protocol === "https:" && parsed.hostname.includes(".") && !parsed.username && !parsed.password
      ? parsed.toString() : "";
  } catch {
    return "";
  }
}

const entities: Record<string, string> = { amp: "&", lt: "<", gt: ">", quot: '"', apos: "'", nbsp: " ", ndash: "–", mdash: "—",
  rsquo: "’", lsquo: "‘", rdquo: "”", ldquo: "“", hellip: "…", bull: "•", middot: "·", trade: "™", reg: "®", copy: "©" };
function decode(text: string): string {
  return text.replace(/&(#x[0-9a-f]{1,6}|#[0-9]{1,7}|[a-z]{2,8});/gi, (m, e: string) => {
    if (e[0] === "#") {
      const n = e[1] === "x" || e[1] === "X" ? parseInt(e.slice(2), 16) : parseInt(e.slice(1), 10);
      return n > 0 && n <= 0x10ffff && !(n >= 0xd800 && n <= 0xdfff) ? String.fromCodePoint(n) : " ";
    }
    return entities[e.toLowerCase()] ?? m;
  });
}

/**
 * A job description from a careers page (HTML or plain text) as plain paragraphs, for resume tailoring,
 * cover letters and interview questions. Untrusted like titles: hidden characters and links are
 * removed, and it's cut to `max` characters. Scripts, styles and comments are dropped; list items
 * become "• " lines.
 */
export function cleanDescription(html: string | null | undefined, max = 8000): string {
  let t = (html ?? "").slice(0, 400_000);
  // Greenhouse escapes its HTML once ("&lt;p&gt;"): decode that first.
  if (/&lt;\/?[a-z]/i.test(t)) t = decode(t);
  t = t.replace(/<!--[\s\S]*?-->/g, " ")
    .replace(/<(script|style|noscript|iframe|svg)\b[\s\S]*?<\/\1\s*>/gi, " ")
    .replace(/<li\b[^>]*>/gi, "\n• ")
    .replace(/<(br|\/p|\/div|\/h[1-6]|\/ul|\/ol|\/tr)\b[^>]*>/gi, "\n")
    // Inline tags (bold, links, spans) join their text: "<strong>payments</strong>." is "payments.".
    .replace(/<\/?(strong|b|em|i|u|span|a|code|small|sup|sub|li)\b[^>]{0,2000}>/gi, "")
    .replace(/<[^>]{0,2000}>/g, " ");
  t = decode(t).normalize("NFKC").replace(/[\u0000-\u0009\u000B-\u001F\u007F-\u009F\u200B-\u200F\u202A-\u202E\u2060-\u2069\uFEFF]/g, " ")
    .replace(links, "")
    .replace(/[ \t]+/g, " ")
    .split("\n").map((l) => l.trim()).filter((l, i, all) => l !== "" || (i > 0 && all[i - 1] !== ""))
    .join("\n").replace(/\n{3,}/g, "\n\n").trim();
  return t.length > max ? t.slice(0, max - 1).trimEnd() + "…" : t;
}
