// Live check that the crawler gets job descriptions (no database): node server/jobs/scripts/descriptions-live.ts
import { collect } from "../src/collect.ts";
import { boards } from "../src/boards.ts";
const wanted = (process.argv[2] ?? "waymo,zoox").split(",");
for (const b of boards.filter((b) => wanted.includes(b.board))) {
  const start = Date.now();
  const roles = await collect(b);
  const withText = roles.filter((r) => r.description.length >= 200);
  const sample = withText[0];
  console.log(`${b.company} (${b.host}): ${roles.length} student roles, ${withText.length} with a description, ${((Date.now() - start) / 1000).toFixed(0)} s`);
  if (sample) console.log(`  e.g. ${sample.title}: ${sample.description.length} chars: ${sample.description.slice(0, 160).replace(/\n/g, " ⏎ ")}`);
  const bad = roles.filter((r) => /<\/?[a-z][^>]*>|https?:\/\/|&lt;|&amp;/i.test(r.description));
  console.log(`  ${bad.length === 0 ? "✓" : "✗"} no HTML, entities or links left${bad.length ? ": " + bad[0].description.slice(0, 200) : ""}`);
}
