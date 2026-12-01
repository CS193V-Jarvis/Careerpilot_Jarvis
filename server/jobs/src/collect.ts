// Downloads one company's open jobs and keeps the student roles, with each one's description
// (for resume tailoring, cover letters and interview questions in the app).
//   Greenhouse: https://boards-api.greenhouse.io/v1/boards/{board}/jobs?content=true  (public, no key)
//   Lever:      https://api.lever.co/v0/postings/{board}?mode=json      (public, no key)
//   Simplify:   https://raw.githubusercontent.com/SimplifyJobs/{list}/dev/.github/scripts/listings.json
//               (a public list on GitHub; every role on it is a student role)
//   Workday:    the search the company's own careers site uses. It's not an official API and it
//               limits how fast you can ask, so requests go one at a time with a pause between.

import type { Board } from "./boards.ts";
import { applyByFrom, areasFor, degreesFor, isInUS, isStudentRole, kindFor, plainText, termsFor, type Degree, type Kind } from "./match.ts";
import { isRemote, pointsFor, type Point } from "./geo.ts";
import { cleanDescription, cleanText, cleanURL, limits } from "./clean.ts";

export type Posting = {
  id: string;
  company: string;
  title: string;
  location: string;
  url: string;
  postedAt: Date | null;
  areas: string[];
  inUS: boolean;
  /** Where it is on the map (US places only), for "near you" in the app. */
  places: Point[];
  remote: boolean;
  kind: Kind;
  terms: string[];
  degrees: Degree[];
  /** The last day to apply, when the company says. */
  applyBy: Date | null;
  /** The job description as plain text (cleanDescription), or "" when the source doesn't give one. */
  description: string;
};

/** At most this many Workday descriptions per board per run (each one is a separate request), and
 *  at most this long on them: a run has 15 minutes for every board, so descriptions never hold it up.
 *  Roles without one are fetched again next run, or read by the phone from the job page. */
const workdayDescriptions = 25;
const workdayDescriptionMs = 60_000;

type Raw = {
  id: string; title: string; location: string; url: string; postedAt: Date | null;
  /** For lists with many companies (Simplify). */
  company?: string;
  /** Areas the list itself gives (Simplify's categories), added to the ones from the title. */
  areas?: string[];
  /** Terms and degrees the list itself gives (Simplify). */
  terms?: string[];
  degrees?: Degree[];
  applyBy?: Date | null;
  /** HTML or plain text, cleaned in collect(). */
  description?: string;
};

const sleep = (ms: number) => new Promise((resolve) => setTimeout(resolve, ms));
const headers = { Accept: "application/json", "User-Agent": "CareerPilot student job finder" };

/** Fetches JSON, waiting and retrying when the site says "too many requests". */
async function getJSON(url: string, init: RequestInit = {}, retries = 4): Promise<unknown> {
  for (let attempt = 0; ; attempt++) {
    const response = await fetch(url, { ...init, headers: { ...headers, ...init.headers }, signal: AbortSignal.timeout(30_000) });
    if (response.status === 429 && attempt < retries) {
      const wait = Number(response.headers.get("retry-after")) || 20 * (attempt + 1);
      await sleep(Math.min(wait, 60) * 1000);
      continue;
    }
    if (!response.ok) throw new Error(`${response.status} from ${new URL(url).host}`);
    return response.json();
  }
}

/** The student roles on a board, labeled with the areas they match. Roles with no area are left out. */
export async function collect(board: Board): Promise<Posting[]> {
  const raws = await download(board);
  const seen = new Set<string>();
  const result: Posting[] = [];
  const isList = board.host === "simplify";
  for (const original of raws) {
    // Careers-page text is untrusted: it can reach the app's AI assistant (see clean.ts).
    const raw = {
      ...original,
      title: cleanText(original.title, limits.title),
      location: cleanText(original.location, limits.location),
      url: cleanURL(original.url),
      company: original.company === undefined ? undefined : cleanText(original.company, limits.company),
    };
    if (!raw.title || !raw.url) continue;
    // Everything on the Simplify lists is already a student role.
    if (seen.has(raw.id) || (!isList && !isStudentRole(raw.title))) continue;
    // Closed: the deadline has passed (a day of slack for time zones).
    if (raw.applyBy && raw.applyBy.getTime() < Date.now() - 24 * 3600 * 1000) continue;
    seen.add(raw.id);
    const areas = [...new Set([...(raw.areas ?? []), ...areasFor(raw.title, isList ? undefined : board.areas[0])])];
    if (areas.length === 0) continue;
    result.push({
      id: raw.id, title: raw.title, location: raw.location, url: raw.url, postedAt: raw.postedAt,
      company: raw.company ?? board.company, areas, inUS: isInUS(raw.location),
      description: cleanDescription(raw.description),
      places: pointsFor(raw.location), remote: isRemote(raw.location, raw.title),
      kind: kindFor(raw.title, listKind(board)),
      terms: raw.terms?.length ? raw.terms : termsFor(raw.title),
      degrees: raw.degrees?.length ? raw.degrees : degreesFor(raw.title),
      applyBy: raw.applyBy ?? null,
    });
  }
  return result;
}

async function download(board: Board): Promise<Raw[]> {
  switch (board.host) {
    case "greenhouse": {
      // content=true adds each posting's text (kept as its description) and deadline field (apply-by date).
      const body = (await getJSON(`https://boards-api.greenhouse.io/v1/boards/${board.board}/jobs?content=true`)) as {
        jobs: { id: number; title: string; absolute_url: string; location?: { name?: string };
          first_published?: string; updated_at?: string; application_deadline?: string | null; content?: string }[];
      };
      return body.jobs.map((job) => {
        const postedAt = date(job.first_published ?? job.updated_at);
        // Only student roles need their text read for a deadline.
        const applyBy = date(job.application_deadline ?? undefined)
          ?? (isStudentRole(job.title) && job.content ? applyByFrom(plainText(job.content), postedAt) : null);
        return {
          id: `gh-${board.board}-${job.id}`,
          title: job.title.trim(),
          location: job.location?.name?.trim() ?? "",
          url: job.absolute_url,
          postedAt,
          applyBy,
          description: job.content,
        };
      });
    }
    case "lever": {
      const jobs = (await getJSON(`https://api.lever.co/v0/postings/${board.board}?mode=json`)) as {
        id: string; text: string; hostedUrl: string; categories?: { location?: string }; createdAt?: number;
        descriptionPlain?: string; lists?: { text?: string; content?: string }[]; additionalPlain?: string }[];
      return jobs.map((job) => {
        const postedAt = job.createdAt ? new Date(job.createdAt) : null;
        const description = [job.descriptionPlain ?? "",
          ...(job.lists ?? []).map((l) => `<p>${l.text ?? ""}</p>${l.content ?? ""}`), job.additionalPlain ?? ""].join("\n");
        return {
          id: `lv-${board.board}-${job.id}`,
          title: job.text.trim(),
          location: job.categories?.location?.trim() ?? "",
          url: job.hostedUrl,
          postedAt,
          applyBy: isStudentRole(job.text) ? applyByFrom(plainText(description), postedAt) : null,
          description,
        };
      });
    }
    case "simplify":
      return simplify(board.board);
    case "workday":
      return workday(board);
  }
}

/** Every role on the Simplify internship list is an internship, and on the new grad list a new grad role. */
function listKind(board: Board): Kind | undefined {
  if (board.host !== "simplify") return undefined;
  return board.board.toLowerCase().includes("new-grad") ? "newgrad" : "internship";
}

const simplifyDegrees: Record<string, Degree> = {
  "Bachelor's": "bachelors", "Master's": "masters", "PhD": "phd", "MBA": "mba",
};

/** Simplify's categories, as the app's interest areas. */
const simplifyAreas: Record<string, string[]> = {
  "Software": ["software"],
  "Software Engineering": ["software"],
  "AI/ML/Data": ["data"],
  "Data Science, AI & Machine Learning": ["data"],
  "Hardware": ["electrical"],
  "Product": ["product"],
  "Product Management": ["product"],
  "Quant": ["finance"],
};

async function simplify(list: string): Promise<Raw[]> {
  const entries = (await getJSON(
    `https://raw.githubusercontent.com/SimplifyJobs/${list}/dev/.github/scripts/listings.json`)) as {
    id: string; company_name: string; title: string; url: string; locations?: string[];
    date_posted?: number; active?: boolean; is_visible?: boolean; category?: string;
    terms?: string[]; degrees?: string[] }[];
  return entries
    .filter((e) => e.active && e.is_visible !== false && e.url && e.company_name && e.title)
    .map((e) => ({
      id: `sp-${e.id}`,
      company: e.company_name.trim(),
      title: e.title.trim(),
      location: (e.locations ?? []).join("; "),
      url: e.url,
      postedAt: e.date_posted ? new Date(e.date_posted * 1000) : null,
      areas: simplifyAreas[e.category ?? ""] ?? [],
      terms: (e.terms ?? []).filter((t) => /^(Summer|Fall|Spring|Winter) 20\d\d$/.test(t)),
      degrees: (e.degrees ?? []).map((d) => simplifyDegrees[d]).filter((d): d is Degree => Boolean(d)),
    }));
}

/** Workday has no "list everything", so search a few student words, a few pages each. */
async function workday(board: Extract<Board, { host: "workday" }>): Promise<Raw[]> {
  const base = `https://${board.board}.${board.wd}.myworkdayjobs.com`;
  const found = new Map<string, Raw>();
  // "MBA", "PhD" and "rotational" find graduate-level roles and early-career programs too.
  searches: for (const search of ["intern", "new grad", "university graduate", "co-op", "MBA", "PhD", "rotational"]) {
    for (let offset = 0; offset < 100; offset += 20) {
      await sleep(2000);
      let body: { total?: number; jobPostings?: { title: string; externalPath: string; locationsText?: string;
        postedOn?: string }[] };
      try {
        body = (await getJSON(`${base}/wday/cxs/${board.board}/${board.site}/jobs`, {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({ appliedFacets: {}, limit: 20, offset, searchText: search }),
        })) as typeof body;
      } catch (error) {
        // The site started refusing ("too many requests"): keep what was found, try again next run.
        if (found.size > 0) break searches;
        throw error;
      }
      const page = body.jobPostings ?? [];
      for (const job of page) {
        found.set(job.externalPath, {
          id: `wd-${board.board}-${job.externalPath.split("_").pop()}`,
          title: job.title.trim(),
          location: workdayLocation(job.locationsText, job.externalPath),
          url: `${base}/en-US/${board.site}${job.externalPath}`,
          postedAt: workdayPosted(job.postedOn),
        });
      }
      // Results are sorted by how well they match, so stop once a page has no student roles.
      if (page.length < 20 || !page.some((job) => isStudentRole(job.title))) break;
    }
  }
  // Descriptions: one request each, so only for student roles, a few per run, slowly.
  let fetched = 0;
  const stopAt = Date.now() + workdayDescriptionMs;
  for (const [path, raw] of found) {
    if (fetched >= workdayDescriptions || Date.now() > stopAt) break;
    if (!isStudentRole(raw.title)) continue;
    fetched++;
    await sleep(1500);
    try {
      // No retries: "too many requests" means stop asking for descriptions this run.
      const body = (await getJSON(`${base}/wday/cxs/${board.board}/${board.site}${path}`, {}, 0)) as {
        jobPostingInfo?: { jobDescription?: string } };
      raw.description = body.jobPostingInfo?.jobDescription;
    } catch (error) {
      if (error instanceof Error && error.message.startsWith("429")) break;
      // Otherwise the role is still listed without one; the app can read its page instead.
    }
  }
  return [...found.values()];
}

/** "3 Locations" says nothing, so use the first city from the link instead. */
function workdayLocation(text: string | undefined, path: string): string {
  if (text && !/^\d+ Locations$/i.test(text)) return text.trim();
  const city = path.split("/")[2]?.replace(/-+/g, " ").trim();
  return city ? (text ? `${city} and more` : city) : "";
}

/** "Posted Today", "Posted Yesterday", "Posted 3 Days Ago", "Posted 30+ Days Ago". */
function workdayPosted(text: string | undefined): Date | null {
  if (!text) return null;
  const day = 24 * 60 * 60 * 1000;
  if (/today/i.test(text)) return new Date();
  if (/yesterday/i.test(text)) return new Date(Date.now() - day);
  const days = Number(text.match(/(\d+)/)?.[1]);
  return Number.isFinite(days) ? new Date(Date.now() - days * day) : null;
}

function date(text: string | undefined): Date | null {
  if (!text) return null;
  const value = new Date(text);
  return Number.isNaN(value.getTime()) ? null : value;
}
