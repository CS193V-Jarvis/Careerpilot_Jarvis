import { defineConfig } from "@neon/config/v1";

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
    // Every 2 hours. Each run refreshes the boards that were refreshed longest ago.
    "refresh-jobs": { type: "schedule", function: "jobs", cron: "15 */2 * * *", functionPath: "/refresh" },
  },
  // Branch policy: per-branch tuning
  branch: (branch) => {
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
