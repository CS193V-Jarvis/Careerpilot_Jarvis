import { defineConfig } from "@neon/config/v1";

// Two tiers, each its own Neon project, so each has its own database, sign-in (Neon Auth),
// function URLs and credentials, and nothing is shared between them:
//   production   project spring-thunder-94368150, branch "production". The real app and users.
//                Deploy: npm run prod:deploy. It needs no secrets file: `neon deploy` signs in with
//                your Neon account, Neon gives the functions their database connection itself,
//                and production's own secrets (the Anthropic API key) are set on Neon, not on a laptop.
//   development  project hidden-cherry-39210811 ("jarvis-development"), branch "main". For trying
//                changes. It starts empty: no real users or their data. The functions create
//                their own tables. Deploy: npm run dev:deploy (reads .env.development)
// Only development's credentials are on laptops, in the gitignored .env.development (no real users'
// data there). Production's database password is never on a laptop. .env.example lists the names.
//
// neon.ts is read with the tier's env file loaded. .env.development sets JARVIS_TIER=development.
const isDevelopment = process.env.JARVIS_TIER === "development";

export default defineConfig({
  // Declare your Neon services here
  auth: true,
  functions: {
    // Collects student roles from company careers pages for the app's Jobs tab.
    // Code: server/jobs. URL: run `neon functions get jobs`.
    jobs: { name: "student jobs", source: "server/jobs/src/index.ts" },
    // Saves each account's app data, so it follows the account to another phone.
    // Code: server/userdata. URL: run `neon functions get userdata`.
    userdata: { name: "user data", source: "server/userdata/src/index.ts" },
    // Brings you back into the app after "Continue with Google" (Neon Auth only returns to a web
    // address). Its address is a trusted domain in each tier's Neon Auth. Code: server/authreturn.
    authreturn: { name: "google sign-in return", source: "server/authreturn/src/index.ts" },
    // The app's AI features, answered by Claude through the Anthropic API. Code: server/agent.
    // Each tier has its own API key. Development's comes from .env.development. Production's is
    // set once on Neon (server/agent/README.md) and kept by later deploys ("skip" below), so it's
    // never on a laptop. Until a key is set, the function answers "not set up" and the app uses
    // Apple Intelligence instead.
    agent: {
      name: "AI agent",
      source: "server/agent/src/index.ts",
      env: {
        ANTHROPIC_API_KEY: { value: process.env.ANTHROPIC_API_KEY, required: false, onUndefined: "skip" },
        CLAUDE_MODEL: { value: process.env.CLAUDE_MODEL, required: false, onUndefined: "skip" },
        CLAUDE_EFFORT: { value: process.env.CLAUDE_EFFORT, required: false, onUndefined: "skip" },
        AGENT_HOURLY_LIMIT: process.env.AGENT_HOURLY_LIMIT ?? "60",
      },
    },
  },
  triggers: {
    // Production: every 2 hours. Each run refreshes the boards that were refreshed longest ago.
    // Development: once a day, so it has real roles to test with without doubling the scraping.
    "refresh-jobs": {
      type: "schedule", function: "jobs", functionPath: "/refresh",
      cron: isDevelopment ? "45 9 * * *" : "15 */2 * * *",
    },
  },
  // Branch policy: per-branch tuning
  branch: (branch) => {
    if (isDevelopment) {
      // Capped at 1 CU: testing never needs more, so it can't cost more.
      return { postgres: { computeSettings: { autoscalingLimitMinCu: 0.25, autoscalingLimitMaxCu: 1 } } };
    }
    if (branch.isDefault) {
      // Default branch: no overrides, uses project defaults
      return {};
    }
    if (!branch.exists) {
      // New non-default branches: auto-expire
      // Run `neon checkout <name>` to create a new branch with these settings
      return { ttl: "7d" };
    }
    // Existing branch: no changes
    return {};
  },
});
