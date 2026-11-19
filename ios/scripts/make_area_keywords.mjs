// Writes ios/CareerPilot/Profile/Resume/AreaKeywords.swift from the jobs server's list
// (server/jobs/src/match.ts), so the app and the server agree on what each interest area means.
//   node ios/scripts/make_area_keywords.mjs
import { writeFileSync } from "node:fs";
import { titleWords } from "../../server/jobs/src/match.ts";

const lines = Object.entries(titleWords).map(([id, words]) =>
  `        "${id}": [${words.map((w) => JSON.stringify(w)).join(", ")}],`);
writeFileSync(new URL("../CareerPilot/Profile/Resume/AreaKeywords.swift", import.meta.url), `import Foundation

// Made by ios/scripts/make_area_keywords.mjs from server/jobs/src/match.ts. Don't edit by hand:
// change match.ts, then run \`node ios/scripts/make_area_keywords.mjs\`.
//
// Words that point to each interest area (InterestCatalog ids), used to spot areas in a resume.

enum AreaKeywords {
    static let byArea: [String: [String]] = [
${lines.join("\n")}
    ]
}
`);
console.log(Object.keys(titleWords).length + " areas");
