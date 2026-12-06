import { defineConfig, devices } from "@playwright/test";

// P1a: the visitor-only check of a pull request's hosted Preview, run by
// .github/workflows/preview-visitor.yml with PREVIEW_URL (the deployment's own
// address) and VERCEL_AUTOMATION_BYPASS_SECRET. No web server, no local
// Supabase, no global setup: it only reads the Preview, as a visitor.
//
// No trace, HAR or video: a Playwright trace records request headers, and the
// bypass header must never reach an uploaded file. Screenshots only on failure.
const previewUrl = process.env.PREVIEW_URL;
if (!previewUrl) throw new Error("PREVIEW_URL is not set: the address of the Preview to check");

export default defineConfig({
  testDir: "e2e-preview",
  outputDir: "preview-results/artifacts",
  fullyParallel: false,
  workers: 1,
  forbidOnly: true,
  retries: 1,
  timeout: 60_000,
  expect: { timeout: 10_000 },
  reporter: [["list"], ["json", { outputFile: "preview-results/report.json" }]],
  use: {
    baseURL: previewUrl,
    navigationTimeout: 30_000,
    trace: "off",
    video: "off",
    screenshot: "only-on-failure",
    timezoneId: "America/Los_Angeles",
  },
  projects: [{ name: "preview-visitor", use: { ...devices["Desktop Chrome"] } }],
});
