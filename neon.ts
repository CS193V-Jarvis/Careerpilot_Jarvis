import { defineConfig } from "@neon/config/v1";

// Two tiers, each its own Neon project, so each has its own database, sign-in (Neon Auth),
// function URLs and credentials, and nothing is shared between them:
//   production   project spring-thunder-94368150, branch "production". The real app and users.
//                Deploy: npm run prod:deploy (reads .env.local)
//   development  project hidden-cherry-39210811 ("jarvis-development"), branch "main". For trying
//                changes. It starts empty: no real users or their data. The functions create
//                their own tables. Deploy: npm run dev:deploy (reads .env.development)
// Each tier's credentials live in its own gitignored file. .env.example lists the names.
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
    // The app's AI features, answered by the team's Hermes Agent. Needs HERMES_URL and
    // HERMES_API_KEY in .env.local. Code: server/agent. URL: run `neon functions get agent`.
    agent: { name: "AI agent", source: "server/agent/src/index.ts" },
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
