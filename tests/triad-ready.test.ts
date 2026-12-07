// TRIAD readiness check (task T1): scripts/triad-ready.sh. It only reads, so
// these tests look at its text; the script itself is run on Nik's Mac.
import { execFileSync } from "node:child_process";
import { mkdtempSync, readFileSync, statSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { describe, expect, it } from "vitest";

const path = join(__dirname, "..", "scripts", "triad-ready.sh");
const text = readFileSync(path, "utf8");
// The header runs from the first "# ====" line to the second.
const header = text.slice(0, text.indexOf("\n# ====", text.indexOf("\n# ====") + 1));
const body = text.slice(header.length);
// The script's lines without comments.
const code = body.split("\n").filter((line) => !/^\s*#/.test(line)).join("\n");

describe("scripts/triad-ready.sh", () => {
  it("is valid bash and executable", () => {
    execFileSync("bash", ["-n", path]);
    expect(statSync(path).mode & 0o111).not.toBe(0);
  });

  it("documents every setting and test override in its header", () => {
    const used = new Set(code.match(/TRIAD_[A-Z_]+/g));
    expect(used.size).toBeGreaterThan(10);
    for (const name of used) expect(header).toContain(`#   ${name} `);
  });

  it("calls GitHub only with the stored sign-in and never shows a token", () => {
    expect(code).toContain('env -u GH_TOKEN "$GH"');
    // "$GH" is run only inside gh_read; elsewhere it is only tested to exist.
    for (const line of code.split("\n").filter((l) => l.includes('"$GH"'))) {
      expect(line).toMatch(/^gh_read\(\) \{ limited "\$TIMEOUT" env -u GH_TOKEN "\$GH" "\$@"; \}$|\[ ! -x "\$GH" \]/);
    }
    expect(code).not.toMatch(/auth token|--show-token|\$GH_TOKEN|\.env/);
  });

  it("starts, changes and signs in to nothing", () => {
    // Commands that would change something; "colima start" may appear only
    // inside a message telling Nik what to type.
    expect(code).not.toMatch(/^\s*(colima|open|osascript|supabase|npm|npx|rm -rf|mkdir|git (push|commit|checkout|switch|reset|fetch|pull))\b/m);
    expect(code).not.toMatch(/\b(gh_read|"\$GH") +(auth|pr|repo +(create|edit)|api +-X)/);
    for (const line of code.split("\n").filter((l) => /colima start/.test(l))) {
      expect(line).toMatch(/fail "Docker"/);
    }
  });

  it("has 19 checks, among them both Supabase projects", () => {
    const names = new Set<string>();
    for (const m of code.matchAll(/\b(?:pass|fail|supabase_check) "([^"$]+(?:\$MAIN_BRANCH)?)"/g)) names.add(m[1] ?? "");
    expect([...names]).toHaveLength(19);
    expect(names).toContain("Supabase Preview project");
    expect(names).toContain("Supabase Production project");
    // Task REP2: the reports live in a private repository, not on a branch.
    expect(names).toContain("Reports repository");
    expect(names).not.toContain("Reports branch");
    expect(code).toContain('PROD_REF="$TRIAD_PROD_REF"');
    expect(code).toContain('PREVIEW_REF="$TRIAD_PREVIEW_REF"');
  });

  it("checks that the reports repository is private and is the reports folder's origin (task REP2)", () => {
    expect(code).toContain('REPORTS_REPO="$TRIAD_REPORTS_REPO"');
    expect(code).toContain('gh_read api "repos/$REPORTS_REPO" --jq .private');
    expect(code).toContain('git -C "$REPORTS_DIR" remote get-url origin');
    expect(text).not.toContain("cc-reports");
  });

  it("gives every network check a time limit", () => {
    for (const line of code.split("\n").filter((l) => /\bcurl\b/.test(l))) {
      expect(line).toMatch(/limited "\$TIMEOUT" curl .*-m "\$TIMEOUT"/);
    }
    expect(code).toMatch(/ConnectTimeout=\$TIMEOUT/);
  });

  // Task OSF2: no one's paths, accounts, repositories, project IDs or addresses in the
  // repository; they come from a settings file outside it.
  const settingNames = ["TRIAD_PROJECT_DIR", "TRIAD_REPO", "TRIAD_REPORTS_DIR", "TRIAD_REPORTS_REPO", "TRIAD_VAULT_DIR",
    "TRIAD_GH", "TRIAD_PROD_URL", "TRIAD_PREVIEW_NAME", "TRIAD_PREVIEW_REF", "TRIAD_PROD_NAME", "TRIAD_PROD_REF"];
  const personal = /nikolaj|adriatic|pact-web|qrbeiveyomidfafivuta|imlitxtkpvrcmijgdsrw|triad-feedbox|triad-reports|feedbox-(preview|prod)|\/Users\//i;
  const example = readFileSync(join(__dirname, "..", "scripts", "triad-ready.example.conf"), "utf8");

  it("holds no personal value: its settings come from a file outside the repository (task OSF2)", () => {
    expect(text).not.toMatch(personal);
    expect(code).toContain('SETTINGS_FILE="${TRIAD_SETTINGS:-$HOME/.config/triad/triad-ready.conf}"');
    expect(code).toContain(`SETTING_NAMES="${settingNames.join(" ")}"`);
    // The file is read line by line, never run.
    expect(code).not.toMatch(/^\s*(source|\.)\s/m);
    expect(code).not.toMatch(/\beval\b/);
  });

  it("has an example settings file with every setting and no personal value", () => {
    const names = example.split("\n").filter((l) => /^[A-Z_]+=/.test(l)).map((l) => l.slice(0, l.indexOf("=")));
    expect(names).toEqual(settingNames);
    expect(example).not.toMatch(personal);
  });

  const run = (settings: string) => {
    try {
      return { out: execFileSync("bash", [path], { env: { ...process.env, HOME: "/nonexistent-home", TRIAD_SETTINGS: settings }, encoding: "utf8" }), code: 0 };
    } catch (e) {
      const err = e as { stdout: string; status: number };
      return { out: err.stdout, code: err.status };
    }
  };

  it("says plainly that the settings file is missing, runs no check and is NOT READY", () => {
    const { out, code: exit } = run("/nonexistent/triad-ready.conf");
    expect(exit).toBe(1);
    expect(out).toContain("FAIL Settings file: /nonexistent/triad-ready.conf does not exist");
    expect(out).toContain("cp scripts/triad-ready.example.conf ~/.config/triad/triad-ready.conf");
    for (const name of settingNames) expect(out).toContain(name);
    expect(out).not.toMatch(/^PASS /m);
    expect(out.trimEnd().split("\n").at(-1)).toBe("NOT READY: the settings file is missing, so no check was run.");
  });

  it("names each setting the file lacks, runs no check and is NOT READY", () => {
    const dir = mkdtempSync(join(tmpdir(), "triad-ready-"));
    const file = join(dir, "partial.conf");
    writeFileSync(file, "# a comment\nTRIAD_REPO=you/feedbox\nTRIAD_PROJECT_DIR=~/Work/feedbox\nNOT_A_SETTING=x\n");
    const { out, code: exit } = run(file);
    expect(exit).toBe(1);
    expect(out).toContain(`FAIL Settings file: ${file} has no value for: ${settingNames.filter((n) => n !== "TRIAD_REPO" && n !== "TRIAD_PROJECT_DIR").join(" ")}.`);
    expect(out).not.toMatch(/^PASS /m);
    expect(out.trimEnd().split("\n").at(-1)).toBe("NOT READY: settings are missing, so no check was run.");
  });
});
