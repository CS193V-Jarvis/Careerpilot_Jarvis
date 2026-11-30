// The websites interview prep may search (Claude's web search only returns results from these;
// Anthropic's servers enforce it, and tasks.ts checks every link again). Each has a label shown
// next to its links in the app, so students know what kind of source it is.
//
// Adding a site? Prefer ones that are written or checked by people who know the subject, and say
// honestly what it is: candidates' own reports are useful but aren't verified.

export type SourceLabel = "University career center" | "Career guide" | "Interview reports from candidates" | "Interview practice";

export const sources: { domain: string; label: SourceLabel }[] = [
  { domain: "careereducation.stanford.edu", label: "University career center" },
  { domain: "hbs.edu", label: "University career center" },
  { domain: "themuse.com", label: "Career guide" },
  { domain: "indeed.com", label: "Career guide" },
  { domain: "hbr.org", label: "Career guide" },
  { domain: "glassdoor.com", label: "Interview reports from candidates" },
  { domain: "levels.fyi", label: "Interview reports from candidates" },
  { domain: "tryexponent.com", label: "Interview practice" },
  { domain: "techinterviewhandbook.org", label: "Interview practice" },
];

export const allowedDomains = sources.map((s) => s.domain);

/** The label for a link, or null if it isn't https on one of the sites above (or a subdomain of one). */
export function labelFor(url: string): SourceLabel | null {
  let host: string;
  try {
    const u = new URL(url);
    if (u.protocol !== "https:" || u.username || u.password || u.port) return null;
    host = u.hostname.toLowerCase().replace(/\.$/, "");
  } catch {
    return null;
  }
  const match = sources.find((s) => host === s.domain || host.endsWith("." + s.domain));
  return match?.label ?? null;
}
