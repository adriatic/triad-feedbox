// SQL is code (task F3c). Every SQL file Nik pastes into the Supabase SQL
// Editor starts with a header line and ends with a footer line:
//
//   -- <path> | <N> lines | last line: -- end of <file name>
//   ...
//   -- end of <file name>
//
// so he can see on screen that the whole file was copied. This module lists
// those files and checks the lines; tests/sql-files.test.ts runs it in CI.
//
//   node scripts/sql-files.ts          check, exit 1 on a problem
//   node scripts/sql-files.ts --fix    rewrite the line count in each header
import { readdirSync, readFileSync, writeFileSync } from "node:fs";
import { basename, join } from "node:path";

/**
 * Folders whose .sql files are pasted into the SQL Editor (paths from the repo root).
 * supabase/migrations is NOT in this list on purpose: a migration is never edited
 * after it has run on feedbox-preview (Claude.ai, 2026-11-13 9:31 PM), so the
 * Feedbox v1 migration keeps its reviewed text with no header or footer.
 */
export const PASTED_SQL_DIRS = [
  "supabase/setup", "supabase/marker",
  // Nik's own scripts (task OSF2): moved here unchanged, byte for byte, from the folders their
  // headers name (supabase/production, supabase/apply, ...). See supabase/history/nik/README.md.
  "supabase/history/nik/production", "supabase/history/nik/apply", "supabase/history/nik/preview",
  "supabase/history/nik/people", "supabase/history/nik/checks", "supabase/history/nik/marker",
];
/** Where Nik's scripts were moved (task OSF2), and the folder their unchanged headers still name. */
export const HISTORY_DIR = "supabase/history/nik/";

/**
 * Nik's scripts written in the history folder itself, after task OSF2 (task OSF4c onwards):
 * their headers name their own paths.
 */
export const HISTORY_OWN_PATH = new Set([
  "supabase/history/nik/apply/preview-post-key.sql",
  "supabase/history/nik/apply/prod-post-key.sql",
  "supabase/history/nik/checks/preview-post-key.sql",
  "supabase/history/nik/checks/prod-post-key.sql",
  "supabase/history/nik/apply/preview-edit-idea.sql",
  "supabase/history/nik/apply/prod-edit-idea.sql",
  "supabase/history/nik/checks/preview-edit-idea.sql",
  "supabase/history/nik/checks/prod-edit-idea.sql",
]);

/**
 * The path a file's header names. A file moved unchanged into the history folder keeps the
 * header it had, so its header names the path it was pasted from: supabase/history/nik/apply/x.sql
 * names supabase/apply/x.sql. Every other file, and every file in HISTORY_OWN_PATH, names its own path.
 */
export function headerPath(path: string): string {
  return path.startsWith(HISTORY_DIR) && !HISTORY_OWN_PATH.has(path) ? `supabase/${path.slice(HISTORY_DIR.length)}` : path;
}
/** Single pasted files. */
export const PASTED_SQL_FILES = ["supabase/seed.sql"];

export function pastedSqlFiles(root: string): string[] {
  const files = [...PASTED_SQL_FILES];
  for (const dir of PASTED_SQL_DIRS) {
    for (const name of readdirSync(join(root, dir)).sort()) {
      if (name.endsWith(".sql")) files.push(`${dir}/${name}`);
    }
  }
  return files;
}

export function headerFor(path: string, lineCount: number): string {
  return `-- ${headerPath(path)} | ${lineCount} lines | last line: ${footerFor(path)}`;
}

export function footerFor(path: string): string {
  return `-- end of ${basename(path)}`;
}

/** Problems with one file's header and footer; empty when it is right. */
export function headerProblems(path: string, text: string): string[] {
  const problems: string[] = [];
  if (!text.endsWith("\n")) problems.push(`${path}: the file must end with a newline`);
  const lines = text.endsWith("\n") ? text.slice(0, -1).split("\n") : text.split("\n");
  const expectedHeader = headerFor(path, lines.length);
  if (lines[0] !== expectedHeader) {
    problems.push(`${path}: first line is "${lines[0]}", expected "${expectedHeader}"`);
  }
  if (lines[lines.length - 1] !== footerFor(path)) {
    problems.push(`${path}: last line is "${lines[lines.length - 1]}", expected "${footerFor(path)}"`);
  }
  return problems;
}

/** The same file with the line count in its header set right. */
export function withFixedHeader(path: string, text: string): string {
  const lines = text.slice(0, -1).split("\n");
  if (!lines[0]?.startsWith(`-- ${headerPath(path)} | `)) return text;
  lines[0] = headerFor(path, lines.length);
  return lines.join("\n") + "\n";
}

const isMain = process.argv[1] !== undefined && basename(process.argv[1]) === "sql-files.ts";
if (isMain) {
  const root = process.cwd();
  const fix = process.argv.includes("--fix");
  let problems: string[] = [];
  for (const path of pastedSqlFiles(root)) {
    const full = join(root, path);
    let text = readFileSync(full, "utf8");
    if (fix) {
      const fixed = withFixedHeader(path, text);
      if (fixed !== text) writeFileSync(full, fixed);
      text = fixed;
    }
    problems = problems.concat(headerProblems(path, text));
  }
  for (const p of problems) console.error(p);
  if (problems.length > 0) process.exit(1);
  console.log("All pasted SQL files have the right header and footer.");
}
