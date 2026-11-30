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
