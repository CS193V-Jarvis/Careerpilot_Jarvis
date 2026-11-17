// Turns a posting's location text into map points, so the app can show roles near you.
// Locations come in many shapes: "Hawthorne, CA", "Hybrid - New York, NY", "CA-Los Angeles",
// "Mountain View, California, United States", "United States-Maryland-Baltimore",
// "San Francisco, CA; Seattle, WA", or just "San Francisco". US places only.

import placeLines from "./places.ts";

export type Point = [latitude: number, longitude: number];

const places = new Map<string, Point>();
for (const line of placeLines.split("\n")) {
  const [state, name, lat, lon] = line.split("|");
  places.set(`${state}|${name}`, [Number(lat), Number(lon)]);
}

const stateNames: Record<string, string> = {
  alabama: "AL", alaska: "AK", arizona: "AZ", arkansas: "AR", california: "CA", colorado: "CO",
  connecticut: "CT", delaware: "DE", florida: "FL", georgia: "GA", hawaii: "HI", idaho: "ID",
  illinois: "IL", indiana: "IN", iowa: "IA", kansas: "KS", kentucky: "KY", louisiana: "LA", maine: "ME",
  maryland: "MD", massachusetts: "MA", michigan: "MI", minnesota: "MN", mississippi: "MS", missouri: "MO",
  montana: "MT", nebraska: "NE", nevada: "NV", "new hampshire": "NH", "new jersey": "NJ",
  "new mexico": "NM", "new york": "NY", "north carolina": "NC", "north dakota": "ND", ohio: "OH",
  oklahoma: "OK", oregon: "OR", pennsylvania: "PA", "rhode island": "RI", "south carolina": "SC",
  "south dakota": "SD", tennessee: "TN", texas: "TX", utah: "UT", vermont: "VT", virginia: "VA",
  washington: "WA", "west virginia": "WV", wisconsin: "WI", wyoming: "WY", "district of columbia": "DC",
};
const stateCodes = new Set(Object.values(stateNames));

/** Big cities often written without a state ("San Francisco", "New York"). */
const knownCities: Record<string, string> = {
  "san francisco": "CA", "new york": "NY", "new york city": "NY", nyc: "NY", seattle: "WA", boston: "MA",
  chicago: "IL", austin: "TX", "los angeles": "CA", "palo alto": "CA", "mountain view": "CA",
  "menlo park": "CA", "san jose": "CA", "san mateo": "CA", "san diego": "CA", "foster city": "CA",
  "redwood city": "CA", "sunnyvale": "CA", "santa clara": "CA", cupertino: "CA", denver: "CO",
  atlanta: "GA", miami: "FL", washington: "DC", "washington dc": "DC", "washington d.c.": "DC",
  philadelphia: "PA", pittsburgh: "PA", houston: "TX", dallas: "TX", "salt lake city": "UT",
  portland: "OR", minneapolis: "MN", detroit: "MI", phoenix: "AZ", raleigh: "NC", nashville: "TN",
  "washington, d.c.": "DC",
};

/** Short names. */
const aliases: Record<string, string> = { la: "los angeles", sf: "san francisco", nyc: "new york", dc: "washington" };

/** Words that aren't places. */
const filler = new Set(["hybrid", "remote", "onsite", "on-site", "in office", "usa", "us", "u.s.", "united states",
  "united states of america", "america", "north america", "office", "hq", "headquarters"]);

function clean(part: string): string {
  return part.toLowerCase().replace(/\(.*?\)/g, " ").replace(/[^a-z .']/g, " ").replace(/\s+/g, " ").trim()
    .replace(/^(hybrid|remote|onsite|on site|in office)\s+(in\s+)?/, "")
    .replace(/^(st|ft|mt)\.? /, (m) => ({ st: "saint ", ft: "fort ", mt: "mount " })[m.slice(0, 2)] ?? m);
}

/** One place, like "Hawthorne, CA", "CA-Los Angeles" or "Midland (MI, USA)". */
function point(segment: string): Point | null {
  const text = segment.replace(/\(([^)]*)\)/g, ", $1");
  const parts = text.split(/\s*[,\-–—/|]\s*|\s+-\s+/).map(clean).filter((p) => p && !filler.has(p));
  // States written as codes ("CA"), then as names ("California").
  const codes = text.split(/[^A-Za-z]+/).filter((w) => w.length === 2 && stateCodes.has(w));
  for (const p of parts) {
    if (p.length === 2 && stateCodes.has(p.toUpperCase()) && !aliases[p]) continue;
    // "New York" or "Washington" can be the city; another part then says the state.
    const otherStates = parts.filter((q) => q !== p && stateNames[q]).map((q) => stateNames[q]);
    const base = aliases[p] ?? p;
    const names = [base, base.replace(/^saint /, "st. "), base.replace(/ city$/, ""), `${base} city`];
    const states = [...codes, ...otherStates, ...(knownCities[base] ? [knownCities[base]] : [])];
    for (const state of states) {
      for (const name of names) {
        const found = places.get(`${state}|${name}`);
        if (found) return found;
      }
    }
  }
  return null;
}

/** Every US place a posting names (some list several cities). */
export function pointsFor(location: string): Point[] {
  const found: Point[] = [];
  for (const segment of location.split(/\s*(?:;|•|\||\band\b|\n)\s*/)) {
    const p = segment ? point(segment) : null;
    if (p && !found.some((q) => q[0] === p[0] && q[1] === p[1])) found.push(p);
  }
  return found.slice(0, 20);
}

export function isRemote(location: string, title: string): boolean {
  return /\bremote\b/i.test(location) || /\bremote\b/i.test(title);
}
