#!/usr/bin/env node
/**
 * audit-mcp-quality.mjs — quality gate for the native-MCP tool surface.
 *
 * Lints scripts/tools-manifest.json (and the emitter's exclusion/read-only config)
 * for the things that make tools unusable to agents:
 *   - name collisions with the native server's built-in tools (SILENT tool loss)
 *   - toolset name collisions with built-in toolsets
 *   - vague/short tool descriptions (the description IS the API)
 *   - descriptions with no return-value or next-step guidance
 *   - params with missing/short descriptions
 *   - list-shaped tools that don't mention truncation/limits
 *
 * Exit code 1 on ERROR-severity findings (collisions), 0 otherwise (warnings listed).
 * Usage: node scripts/audit-mcp-quality.mjs [--verbose]
 */

import { readFileSync, readdirSync } from "fs";
import { fileURLToPath } from "url";
import { dirname, join } from "path";

const __dirname = dirname(fileURLToPath(import.meta.url));
const verbose = process.argv.includes("--verbose");

const manifest = JSON.parse(
  readFileSync(join(__dirname, "tools-manifest.json"), "utf-8")
);

// Built-in inventory = the newest live dump in docs/toolsets-live-*.json (refresh after each
// engine update: `sbox-cli --call list_toolsets > docs/toolsets-live-<date>.json` from a
// project folder with the editor open). Non-bridge_ toolsets are the built-ins.
const docsDir = join(__dirname, "..", "docs");
const liveDump = readdirSync(docsDir).filter((f) => /^toolsets-live-.*\.json$/.test(f)).sort().pop();
if (!liveDump) { console.error("audit: no docs/toolsets-live-*.json built-in inventory found"); process.exit(1); }
const liveToolsets = JSON.parse(readFileSync(join(docsDir, liveDump), "utf-8")).toolsets;
const BUILTIN_TOOLS = new Set(liveToolsets.filter((t) => !t.name.startsWith("bridge_")).flatMap((t) => t.tools));
const BUILTIN_TOOLSETS = new Set(liveToolsets.filter((t) => !t.name.startsWith("bridge_")).map((t) => t.name));

// Tools we deliberately DON'T ship natively: name collisions + v3 superseded-by-native.
const SUPERSEDED = JSON.parse(readFileSync(join(__dirname, "superseded.json"), "utf-8"));
const EXPECTED_DROPPED = new Set([
  "spawn_model", "list_scenes", "save_scene", "undo", "redo", "remove_component",
  ...Object.keys(SUPERSEDED),
]);
const SERVER_SIDE = new Set([
  "read_log", "get_compile_errors", "execute_csharp", "search_docs",
  "get_doc_page", "list_doc_categories", "run_self_test",
]);

const errors = [];
const warnings = [];

// Words that signal "what do I do next" guidance in a description.
const NEXT_STEP_RX = /returns|pass |use |follow|guid|path|id[s)\s,.]|read |then /i;
const LIST_SHAPED_RX = /^(list_|search_|find_)/;

const seen = new Set();
for (const t of manifest.tools) {
  if (seen.has(t.name)) continue;
  seen.add(t.name);
  if (SERVER_SIDE.has(t.name) || t.name in SUPERSEDED) continue;

  // 1. built-in collisions
  if (BUILTIN_TOOLS.has(t.name) && !EXPECTED_DROPPED.has(t.name)) {
    errors.push(`COLLISION: '${t.name}' collides with a native built-in and is not in the drop list — it will be SILENTLY SKIPPED`);
  }

  // 2. vague descriptions
  const desc = (t.description ?? "").trim();
  if (desc.length < 40)
    warnings.push(`vague-desc: ${t.name} — description is ${desc.length} chars: "${desc}"`);

  // 3. next-step guidance
  if (!NEXT_STEP_RX.test(desc))
    warnings.push(`no-next-step: ${t.name} — description names no return value / follow-up tool`);

  // 4. param docs
  for (const p of t.params) {
    const pd = (p.description ?? "").trim();
    if (pd.length === 0)
      warnings.push(`no-param-doc: ${t.name}.${p.name}`);
    else if (pd.length < 8)
      warnings.push(`short-param-doc: ${t.name}.${p.name} — "${pd}"`);
  }

  // 5. list tools should mention limits/truncation
  if (LIST_SHAPED_RX.test(t.name) && !/limit|max|first \d|top \d|truncat|all /i.test(desc + t.params.map((p) => p.description).join(" ")))
    warnings.push(`no-limit-note: ${t.name} — list-shaped tool with no limit/truncation note`);
}

// 6. toolset collisions (read from the emitter's mapping)
const emitterSrc = readFileSync(join(__dirname, "emit-mcp-wrappers.mjs"), "utf-8");
for (const m of emitterSrc.matchAll(/"(bridge_\w+)"/g)) {
  if (BUILTIN_TOOLSETS.has(m[1]))
    errors.push(`TOOLSET COLLISION: '${m[1]}' collides with a built-in toolset`);
}

// ── report ─────────────────────────────────────────────────────────

const byCat = {};
for (const w of warnings) {
  const cat = w.split(":")[0];
  byCat[cat] = (byCat[cat] ?? 0) + 1;
}

console.log(`audited ${seen.size} tools`);
console.log(`errors: ${errors.length}`);
for (const e of errors) console.log(`  ERROR ${e}`);
console.log(`warnings: ${warnings.length}`);
for (const [cat, n] of Object.entries(byCat)) console.log(`  ${cat}: ${n}`);
if (verbose) for (const w of warnings) console.log(`  WARN ${w}`);

process.exit(errors.length ? 1 : 0);
