// The "authreturn" Neon Function: brings you back into the iPhone app after "Continue with Google" (or Apple, GitHub, Microsoft).
//
//   GET /return?neon_auth_session_verifier=...   Sends you on to careerpilot://auth/callback?...
//                                                (/google is the same, kept for older builds.)
//
// Why it exists: Neon Auth only sends people back to a web address it trusts (http or https), never
// straight to an app. Most apps solve this with a small page on their own website; this function is
// that page, so it works on real iPhones, not just the simulator. Its address is a trusted domain in
// each tier's Neon Auth (`neon neon-auth domain list`).
//
// It forwards only the one-time verifier (or Google's error), checks they look right, and stores
// nothing. The app then trades the verifier for a session with Neon Auth (ios/CareerPilot/Auth).

const appCallback = "careerpilot://auth/callback";
const safe = /^[A-Za-z0-9._~-]{1,512}$/;

export default {
  async fetch(request: Request): Promise<Response> {
    const url = new URL(request.url);
    if (request.method !== "GET" || (url.pathname !== "/return" && url.pathname !== "/google")) {
      return new Response("Not found", { status: 404 });
    }
    const forward = new URLSearchParams();
    const verifier = url.searchParams.get("neon_auth_session_verifier");
    const error = url.searchParams.get("error");
    if (verifier && safe.test(verifier)) forward.set("neon_auth_session_verifier", verifier);
    else if (error && safe.test(error)) forward.set("error", error);
    else forward.set("error", "missing_verifier");

    const target = `${appCallback}?${forward}`;
    // A redirect is enough: the sign-in window (ASWebAuthenticationSession) catches careerpilot://.
    // The page body is a fallback in case a browser shows it instead.
    return new Response(
      `<!doctype html><meta name="viewport" content="width=device-width, initial-scale=1">` +
        `<p>Signed in. <a href="${target.replaceAll('"', "&quot;")}">Return to Career Pilot</a>.</p>`,
      {
        status: 302,
        headers: {
          Location: target,
          "Content-Type": "text/html; charset=utf-8",
          "Cache-Control": "no-store",
          "Referrer-Policy": "no-referrer",
        },
      });
  },
};
