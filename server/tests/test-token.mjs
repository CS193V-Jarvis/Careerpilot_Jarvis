// Prints a 15-minute sign-in token for a new throwaway @example.com test account, for the AI evals:
//   AGENT_TOKEN=$(node --env-file=<a tier's env file> server/tests/test-token.mjs)
// Only for the development tier and your own test project: the account has no real data.
const AUTH = process.env.NEON_AUTH_BASE_URL;
const stamp = Date.now();
const headers = { "Content-Type": "application/json", Origin: "http://localhost" };
const up = await fetch(`${AUTH}/sign-up/email`, { method: "POST", headers,
  body: JSON.stringify({ email: `evaltest-${stamp}@example.com`, password: `Test-pass-${stamp}`, name: "Career Pilot user" }) });
const cookie = up.headers.getSetCookie().filter((c) => /session_token=/.test(c)).map((c) => c.split(";")[0]).join("; ");
const token = cookie && (await (await fetch(`${AUTH}/token`, { headers: { Cookie: cookie, Origin: "http://localhost" } })).json()).token;
if (!token) { console.error(`Couldn't make a test account (${up.status}).`); process.exit(1); }
process.stdout.write(token);
