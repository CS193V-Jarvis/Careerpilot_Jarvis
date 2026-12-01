// Backend tests on the DEVELOPMENT tier (no real users):
//   npm run backend:check
// Signs up two throwaway @example.com accounts, then checks sign-in, sign-out, tokens, email
// codes, Google sign-in's return path, per-user encryption, privacy between accounts, and the AI
// rate limit (it uses up one test account's hourly AI allowance). Prints results only, never secrets.
import crypto from "node:crypto";
const AUTH = process.env.NEON_AUTH_BASE_URL;
const FN = (s) => `https://${process.env.NEON_BRANCH_ID}-${s}${process.env.NEON_FUNCTION_HOST_SUFFIX}`;
const ORIGIN = "http://localhost";
let pass = 0, fail = 0;
const ok = (c, what, got) => { if (c) { pass++; console.log("  ✓", what); } else { fail++; console.log("  ✗", what, "— got:", got); } };
const json = { "Content-Type": "application/json", Origin: ORIGIN };
const cookieOf = (r) => r.headers.getSetCookie().filter((c) => /session_token=/.test(c)).map((c) => c.split(";")[0]).join("; ");
async function signUp(email, password) {
  const r = await fetch(`${AUTH}/sign-up/email`, { method: "POST", headers: json, body: JSON.stringify({ email, password, name: "Career Pilot user" }) });
  return { r, cookie: cookieOf(r), body: await r.json().catch(() => ({})) };
}
async function signIn(email, password, origin = ORIGIN) {
  const r = await fetch(`${AUTH}/sign-in/email`, { method: "POST", headers: { ...json, Origin: origin }, body: JSON.stringify({ email, password }) });
  return { r, cookie: cookieOf(r), body: await r.json().catch(() => ({})) };
}
const tokenFor = async (cookie) => (await (await fetch(`${AUTH}/token`, { headers: { Cookie: cookie, Origin: ORIGIN } })).json()).token;
const stamp = Date.now();
const A = `logintest-a-${stamp}@example.com`, B = `logintest-b-${stamp}@example.com`, PW = "Test-pass-" + stamp;

console.log("Sign-up and sign-in");
const a = await signUp(A, PW);
ok(a.r.status === 200 && a.cookie, "sign up works and returns a session", a.r.status);
const setCookie = a.r.headers.getSetCookie().find((c) => /session_token=/.test(c)) ?? "";
ok(/HttpOnly/i.test(setCookie) && /Secure/i.test(setCookie), "session cookie is HttpOnly and Secure", setCookie.replace(/=[^;]*/, "=…"));
ok((await signUp(A, PW)).r.status >= 400, "same email can't sign up twice", "");
ok((await signUp(`short-${stamp}@example.com`, "short")).r.status >= 400, "password under 8 characters is refused", "");
ok((await signIn(A, "wrong-password-123")).r.status === 401, "wrong password is refused (401)", "");
const evil = await signIn(A, PW, "https://evil.example");
ok(evil.r.status === 403 || evil.r.status === 401 || evil.r.status === 400, "sign-in from an untrusted website origin is refused", evil.r.status);
const a2 = await signIn(A, PW);
ok(a2.r.status === 200 && a2.body.user?.name === "Career Pilot user", "sign in works; server keeps only the stand-in name", a2.body.user?.name);

console.log("Tokens");
const tokA = await tokenFor(a2.cookie);
const [, payload] = tokA.split(".");
const claims = JSON.parse(Buffer.from(payload, "base64url").toString());
ok(claims.sub === a2.body.user.id, "token is for this account (sub)", "");
ok(claims.exp - claims.iat <= 15 * 60 + 5, "token expires within 15 minutes", claims.exp - claims.iat);
ok(new URL(claims.iss).origin === new URL(AUTH).origin, "token issuer is this tier's Neon Auth", claims.iss);

console.log("Sign-out");
const bSU = await signUp(B, PW);
const tokB = await tokenFor(bSU.cookie);
const out = await fetch(`${AUTH}/sign-out`, { method: "POST", headers: { ...json, Cookie: bSU.cookie }, body: "{}" });
ok(out.status === 200, "sign-out works", out.status);
const after = await (await fetch(`${AUTH}/get-session`, { headers: { Cookie: bSU.cookie, Origin: ORIGIN } })).text();
ok(after === "null" || after === "", "the old session no longer works after sign-out", after.slice(0, 40));
const bIn = await signIn(B, PW);
const tokB2 = await tokenFor(bIn.cookie);

console.log("Email codes and Google");
const send = await fetch(`${AUTH}/email-otp/send-verification-otp`, { method: "POST", headers: json, body: JSON.stringify({ email: A, type: "sign-in" }) });
ok(send.status === 200, "sending a sign-in code works", send.status);
const bad = await fetch(`${AUTH}/sign-in/email-otp`, { method: "POST", headers: json, body: JSON.stringify({ email: A, otp: "000000" }) });
ok(bad.status === 400 && (await bad.json()).code === "INVALID_OTP", "a wrong code is refused", bad.status);
const ret = FN("authreturn") + "/return";
const g = await fetch(`${AUTH}/sign-in/social`, { method: "POST", headers: json, body: JSON.stringify({ provider: "google", callbackURL: ret, disableRedirect: true }) });
ok(g.status === 200 && (await g.json()).url, "Google sign-in starts with our return address", g.status);
const g2 = await fetch(`${AUTH}/sign-in/social`, { method: "POST", headers: json, body: JSON.stringify({ provider: "google", callbackURL: "https://evil.example/steal", disableRedirect: true }) });
ok(g2.status >= 400, "Google sign-in refuses a return address that isn't trusted", g2.status);
const r1 = await fetch(`${ret}?neon_auth_session_verifier=abc123`, { redirect: "manual" });
ok(r1.status === 302 && r1.headers.get("location") === "careerpilot://auth/callback?neon_auth_session_verifier=abc123", "authreturn sends the verifier back to the app", r1.headers.get("location"));
const r2 = await fetch(`${ret}?neon_auth_session_verifier=${encodeURIComponent('"><script>')}`, { redirect: "manual" });
ok(r2.headers.get("location") === "careerpilot://auth/callback?error=missing_verifier", "authreturn drops anything malformed", r2.headers.get("location"));

console.log("Ways to sign in (Profile, #150)");
const authed = { ...json, Cookie: a2.cookie };
const listed = await fetch(`${AUTH}/list-accounts`, { headers: authed });
const methods = listed.status === 200 ? (await listed.json()).map((x) => x.providerId ?? x.provider) : [];
ok(methods.length === 1 && methods[0] === "credential", "a password account lists only its password", JSON.stringify(methods));
const linked = "http://localhost/linked"; // Neon Auth only allows localhost after connecting (Auth.swift linkedReturnURL)
const link = await fetch(`${AUTH}/link-social`, { method: "POST", headers: authed, body: JSON.stringify({ provider: "google", callbackURL: linked, disableRedirect: true }) });
ok(link.status === 200 && (await link.json()).url, "connecting Google starts while signed in", link.status);
const linkOut = await fetch(`${AUTH}/link-social`, { method: "POST", headers: json, body: JSON.stringify({ provider: "google", callbackURL: linked, disableRedirect: true }) });
ok(linkOut.status === 401, "connecting Google needs you signed in", linkOut.status);
const linkEvil = await fetch(`${AUTH}/link-social`, { method: "POST", headers: authed, body: JSON.stringify({ provider: "google", callbackURL: "https://evil.example/steal", disableRedirect: true }) });
ok(linkEvil.status >= 400, "connecting Google refuses a return address that isn't trusted", linkEvil.status);
const unlinkLast = await fetch(`${AUTH}/unlink-account`, { method: "POST", headers: authed, body: JSON.stringify({ providerId: "credential" }) });
ok(unlinkLast.status >= 400, "your only way to sign in can't be removed", unlinkLast.status);

console.log("Saved data: encryption and privacy");
const DATA = FN("userdata") + "/data";
const put = (tok, data, savedAt = new Date().toISOString()) => fetch(DATA, { method: "PUT", headers: { Authorization: `Bearer ${tok}`, "Content-Type": "application/json" }, body: JSON.stringify({ data, savedAt }) });
const get = async (tok) => (await (await fetch(DATA, { headers: { Authorization: `Bearer ${tok}` } })).json()).data;
ok((await fetch(DATA)).status === 401, "no token: refused", "");
ok((await fetch(DATA, { headers: { Authorization: "Bearer not.a.token" } })).status === 401, "fake token: refused", "");
ok((await put(tokA, { name: "Readable", goals: ["intern"] })).status === 400, "readable data: refused", "");
ok((await put(tokA, { v: 1, alg: "AES-GCM", ct: "short" })).status === 400, "too-short ciphertext: refused", "");
ok((await put(tokA, { v: 1, alg: "AES-GCM", ct: "A".repeat(60), name: "sneaky" })).status === 400, "encrypted shape with an extra readable field: refused", "");
const key = crypto.pbkdf2Sync(PW, `CareerPilot data key v1:${claims.sub}`, 600000, 32, "sha256");
const seal = (obj, k = key, id = claims.sub) => { const n = crypto.randomBytes(12); const c = crypto.createCipheriv("aes-256-gcm", k, n); c.setAAD(Buffer.from(id)); return { v: 1, alg: "AES-GCM", ct: Buffer.concat([n, c.update(JSON.stringify(obj)), c.final(), c.getAuthTag()]).toString("base64") }; };
const open = (s, k = key, id = claims.sub) => { const raw = Buffer.from(s.ct, "base64"); const d = crypto.createDecipheriv("aes-256-gcm", k, raw.subarray(0, 12)); d.setAAD(Buffer.from(id)); d.setAuthTag(raw.subarray(raw.length - 16)); return JSON.parse(Buffer.concat([d.update(raw.subarray(12, raw.length - 16)), d.final()]).toString()); };
const secret = { name: "Jordan", headline: "CS student", skills: ["Python"] };
ok((await put(tokA, seal(secret))).status === 200, "encrypted data: accepted", "");
const back = await get(tokA);
ok(Object.keys(back).sort().join() === "alg,ct,v" && !JSON.stringify(back).includes("Jordan"), "server returns only ciphertext (no readable fields)", Object.keys(back));
ok(open(back).name === "Jordan", "the account's own key opens it", "");
let refused = false; try { open(back, crypto.pbkdf2Sync("wrong", `CareerPilot data key v1:${claims.sub}`, 600000, 32, "sha256")); } catch { refused = true; }
ok(refused, "a key from a wrong password can't open it", "");
refused = false; try { open(back, key, "someone-else"); } catch { refused = true; }
ok(refused, "it can't be passed off as another account's data (account id is bound in)", "");
const tampered = { ...back, ct: Buffer.from(Buffer.from(back.ct, "base64").map((b, i) => i === 20 ? b ^ 1 : b)).toString("base64") };
refused = false; try { open(tampered); } catch { refused = true; }
ok(refused, "changing even one byte is detected", "");
ok((await get(tokB2)) === null, "another account can't see this account's data", "");
const older = await put(tokA, seal({ name: "Old" }), "2000-01-01T00:00:00Z");
ok((await older.json()).saved === false && open(await get(tokA)).name === "Jordan", "an older save never replaces a newer one", "");

console.log("Rate limits");
const AG = FN("agent") + "/ai/assistant";
let first429 = 0;
for (let i = 1; i <= 62 && !first429; i++) {
  const r = await fetch(AG, { method: "POST", headers: { Authorization: `Bearer ${tokB2}`, "Content-Type": "application/json" }, body: JSON.stringify({ context: "x", messages: [{ role: "user", content: "hi" }] }) });
  if (r.status === 429) first429 = i;
}
ok(first429 === 61, "AI requests: the 61st in an hour is refused (429)", first429);
const roles = await fetch(FN("jobs") + "/roles?areas=software", { headers: { Authorization: `Bearer ${tokA}`, "Accept-Encoding": "gzip" } });
const rj = await roles.json();
ok(roles.status === 200 && rj.roles.length > 0, `jobs list works signed in (${rj.roles?.length} roles)`, roles.status);
ok((await fetch(FN("jobs") + "/roles?areas=software")).status === 401, "jobs list needs sign-in", "");

console.log("Deleting an account (#83)");
const C = `logintest-c-${stamp}@example.com`;
const cUp = await signUp(C, PW);
const tokC = await tokenFor(cUp.cookie);
const subC = JSON.parse(Buffer.from(tokC.split(".")[1], "base64url").toString()).sub;
const keyC = crypto.pbkdf2Sync(PW, `CareerPilot data key v1:${subC}`, 600000, 32, "sha256");
await put(tokC, seal({ name: "Casey" }, keyC, subC));
const del = (tok) => fetch(DATA, { method: "DELETE", headers: tok ? { Authorization: `Bearer ${tok}` } : {} });
ok((await del(null)).status === 401, "deleting data needs sign-in", "");
await del(tokB2); // B deletes only B's own data
ok((await get(tokC)) !== null, "another account can't delete this account's data", "");
const delC = await del(tokC);
ok(delC.status === 200 && (await delC.json()).deleted === true, "deleting your own data works", delC.status);
ok((await get(tokC)) === null, "after deleting, nothing is saved for the account", "");
const delUser = await fetch(`${AUTH}/delete-user`, { method: "POST", headers: { ...json, Cookie: cUp.cookie }, body: JSON.stringify({ password: PW }) });
const delUserBody = await delUser.text();
ok(delUser.status === 200, "Neon Auth deletes the sign-in account", `${delUser.status} ${delUserBody.slice(0, 120)}`);
ok((await signIn(C, PW)).r.status >= 400, "a deleted account can't sign in again", "");

console.log(`\n${pass} passed, ${fail} failed`);
process.exit(fail ? 1 : 0);
