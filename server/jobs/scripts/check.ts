// Checks for the crawler's text cleaning, with no network and no database:
//   npm run jobs:test

import { cleanDescription } from "../src/clean.ts";

let failures = 0;
function check(ok: boolean, what: string, got: unknown = "") {
  if (ok) console.log(`  ✓ ${what}`);
  else { failures++; console.log(`  ✗ ${what} — got: ${JSON.stringify(got)}`); }
}

console.log("Job descriptions (cleanDescription)");
const gh = "&lt;p&gt;We build &lt;strong&gt;payments&lt;/strong&gt;.&lt;/p&gt;&lt;ul&gt;&lt;li&gt;Write specs&lt;/li&gt;&lt;li&gt;Use SQL&lt;/li&gt;&lt;/ul&gt;";
const g = cleanDescription(gh);
check(g === "We build payments.\n\n• Write specs\n• Use SQL", "Greenhouse's escaped HTML becomes paragraphs and bullets", g);
const hostile = "<p>Hi</p><script>steal()</script><style>p{}</style><!-- note --><iframe src=x></iframe>Apply at https://evil.example/x or www.evil.com now\u202e\u200b.";
const h = cleanDescription(hostile);
check(!/steal|<|>|evil|note|\u202e|\u200b/.test(h), "scripts, styles, comments, iframes, links and hidden characters are removed", h);
check(cleanDescription("&#99999999; &#0; ok").endsWith("ok"), "bad numeric entities don't crash");
check(!cleanDescription("&#99999999;&#xD800;x").includes("\uD800"), "invalid code points become spaces");
check(cleanDescription("x".repeat(20000)).length === 8000, "cut to 8,000 characters");
check(cleanDescription(null) === "" && cleanDescription(undefined) === "" && cleanDescription("") === "", "nothing in, nothing out");
const start = performance.now();
cleanDescription("<" + "a ".repeat(200000) + "<div>".repeat(50000));
check(performance.now() - start < 2000, "a 1 MB page of broken tags cleans in under 2 s", `${(performance.now() - start).toFixed(0)} ms`);
check(cleanDescription("Line one\n\n\n\n\nLine two") === "Line one\n\nLine two", "no runs of blank lines");

console.log(failures === 0 ? "\nAll jobs checks passed." : `\n${failures} check(s) failed.`);
process.exit(failures === 0 ? 0 : 1);
