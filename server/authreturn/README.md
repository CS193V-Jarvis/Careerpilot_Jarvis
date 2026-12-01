# The authreturn function

Brings people back into the iPhone app after **Continue with Google**.

Neon Auth only sends people back to a web address it trusts (`http` or `https`), never straight to an app. Most apps use a small page on their own website for this; this function is that page, so Google sign-in works on real iPhones, not just the simulator.

- **`GET /google?neon_auth_session_verifier=…`** redirects to `careerpilot://auth/callback?neon_auth_session_verifier=…`. Apple's sign-in window in the app catches that address.
- It forwards only the one-time verifier (or Google's `error`), checks the format, and stores nothing.
- The app then trades the verifier for a session with Neon Auth (`ios/CareerPilot/Auth/Auth.swift`, `signInWithGoogle`).

## Setup per tier
Each tier's address must be a trusted domain in that tier's Neon Auth:

| Tier | Command |
| --- | --- |
| Development | `neon neon-auth domain add https://br-gentle-cloud-bemj5ec0-authreturn.compute.c-9.us-east-2.aws.neon.tech --project-id hidden-cherry-39210811 --branch main` |
| Production | `neon neon-auth domain add https://br-red-recipe-beau1w1u-authreturn.compute.c-9.us-east-2.aws.neon.tech --project-id summer-lake-38311514 --branch production` |

The app's addresses for both tiers are in `ios/CareerPilot/Shared/AppEnvironment.swift` (`googleReturnURL`).

Google sign-in currently uses Neon's **shared** Google credentials, which are for development: the consent screen shows Neon's name. Before a public launch, create your own Google OAuth app and add it with `neon neon-auth oauth-provider update --provider-id google …`.
