// P1a: the safety points of the Preview visitor check, kept in `unit`.
// The bypass secret is read once, by one step; nothing that records request
// headers is turned on; values from the event never go into a script by ${{ }};
// ci.yml still reads no secret.
import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const workflow = readFileSync(".github/workflows/preview-visitor.yml", "utf8");
const config = readFileSync("playwright.preview.config.ts", "utf8");
const spec = readFileSync("e2e-preview/visitor.spec.ts", "utf8");
const ci = readFileSync(".github/workflows/ci.yml", "utf8");

/** The text of every `run:` script in a workflow (single line or block). */
function runScripts(yaml: string): string[] {
  const lines = yaml.split("\n");
  const scripts: string[] = [];
  lines.forEach((line, i) => {
    const m = line.match(/^(\s*)(?:- )?run:\s*(.*)$/);
    if (!m) return;
    if (m[2] !== "|") return void scripts.push(m[2] ?? "");
    const indent = (m[1] ?? "").length;
    const body: string[] = [];
    for (const next of lines.slice(i + 1)) {
      if (next.trim() !== "" && next.search(/\S/) <= indent) break;
      body.push(next);
    }
    scripts.push(body.join("\n"));
  });
  return scripts;
}

describe("preview-visitor.yml", () => {
  it("starts on Vercel's vercel.deployment.success and by hand only", () => {
    expect(workflow).toMatch(/repository_dispatch:\s*\n\s*types: \[vercel\.deployment\.success\]/);
    expect(workflow).toMatch(/\n {2}workflow_dispatch:/);
    expect(workflow).not.toMatch(/\n {2}(push|pull_request|pull_request_target):/);
  });

  it("has only the permissions of the design", () => {
    expect(workflow).toMatch(/permissions:\n {2}contents: read\n {2}statuses: write\n {2}pull-requests: read\n\n/);
  });

  it("reads the bypass secret once, in the step that reads the Preview", () => {
    expect(workflow.match(/secrets\./g)).toHaveLength(1);
    expect(workflow).toMatch(/- name: Read the Preview as a visitor\n(?: {8}.*\n)*? {10}VERCEL_AUTOMATION_BYPASS_SECRET: \$\{\{ secrets\.VERCEL_AUTOMATION_BYPASS_SECRET \}\}/);
  });

  it("never puts a ${{ }} value inside a script", () => {
    const scripts = runScripts(workflow);
    expect(scripts.length).toBeGreaterThan(3);
    for (const s of scripts) expect(s).not.toContain("${{");
  });

  it("has a 12-minute limit and runs only for Previews", () => {
    expect(workflow).toContain("timeout-minutes: 12");
    expect(workflow).toContain("github.event.client_payload.environment == 'preview'");
  });
});

describe("the Preview's Playwright config and spec", () => {
  it("records no trace and no video", () => {
    expect(config).toContain('trace: "off"');
    expect(config).toContain('video: "off"');
    expect(config).not.toMatch(/recordHar|routeFromHAR/);
  });

  it("sends the bypass header, never the secret in an address", () => {
    expect(spec).toContain('"x-vercel-protection-bypass": secret');
    expect(spec).not.toMatch(/[?&]x-vercel-protection-bypass=/);
    expect(spec).not.toContain("x-vercel-set-bypass-cookie");
  });
});

describe("ci.yml", () => {
  it("still reads no secret", () => {
    expect(ci).not.toContain("secrets.");
  });
});
