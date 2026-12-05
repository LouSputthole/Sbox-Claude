/**
 * sbox-cli launcher (v3).
 *
 * Since the 2026-11 engine builds, s&box ships `sbox-cli`, an MCP server that talks to a
 * running editor over a named pipe and serves every [McpTool] in the editor — Facepunch's
 * built-ins AND the Claude Bridge library's tools. The old in-editor HTTP server on
 * 127.0.0.1:7269 is gone. A Claude Code plugin can't hard-code the engine path, so
 * `sbox-mcp-server --cli` finds sbox-cli and hands stdio straight to it.
 */
import { spawn, spawnSync } from "node:child_process";
import { existsSync } from "node:fs";
import { join } from "node:path";
import { sboxEngineCandidates } from "./tools/diagnostics.js";

const EXE = process.platform === "win32" ? "sbox-cli.exe" : "sbox-cli";

/** FACEPUNCH_ENGINE from the process env, or (Windows) the user-scope registry value the launcher sets. */
function facepunchEngineVar(env: NodeJS.ProcessEnv): string | null {
  if (env.FACEPUNCH_ENGINE) return env.FACEPUNCH_ENGINE;
  if (process.platform !== "win32") return null;
  try {
    const r = spawnSync("reg", ["query", "HKCU\\Environment", "/v", "FACEPUNCH_ENGINE"], { encoding: "utf-8", windowsHide: true });
    const m = /FACEPUNCH_ENGINE\s+REG_\w+\s+(.+)/.exec(r.stdout ?? "");
    return m ? m[1].trim() : null;
  } catch {
    return null;
  }
}

/** Locate sbox-cli: SBOX_CLI_PATH, then FACEPUNCH_ENGINE, then every Steam library. */
export function locateSboxCli(env: NodeJS.ProcessEnv = process.env): { path: string | null; tried: string[] } {
  const tried: string[] = [];
  const candidates: string[] = [];
  if (env.SBOX_CLI_PATH) candidates.push(env.SBOX_CLI_PATH);
  const engineVar = facepunchEngineVar(env);
  if (engineVar) candidates.push(join(engineVar, "bin", "managed", EXE));
  for (const engine of sboxEngineCandidates()) candidates.push(join(engine, "bin", "managed", EXE));
  for (const c of candidates) {
    tried.push(c);
    if (existsSync(c)) return { path: c, tried };
  }
  return { path: null, tried };
}

/** Running s&box instances as sbox-cli reports them ([] if none, null if sbox-cli is missing or fails). */
export function listSboxInstances(): Array<{ pid: number; kind: string; project: string | null }> | null {
  const { path } = locateSboxCli();
  if (!path) return null;
  try {
    const r = spawnSync(path, ["--list"], { encoding: "utf-8", timeout: 15000, windowsHide: true });
    return JSON.parse(r.stdout);
  } catch {
    return null;
  }
}

/**
 * `--cli` mode: exec `sbox-cli --connect` with our stdio. Extra args after --cli pass through
 * (e.g. `--cli <pid|project>`). Exits with sbox-cli's exit code.
 */
export function runCliMode(passThrough: string[]): void {
  const { path, tried } = locateSboxCli();
  if (!path) {
    process.stderr.write(
      "sbox-mcp-server --cli: couldn't find sbox-cli (it ships with s&box since the 2026-11 updates — update s&box).\n" +
        "Set SBOX_CLI_PATH to its full path. Tried:\n  " + tried.join("\n  ") + "\n",
    );
    process.exit(1);
  }
  const child = spawn(path, ["--connect", ...passThrough], { stdio: "inherit", windowsHide: true });
  child.on("error", (err) => {
    process.stderr.write(`sbox-mcp-server --cli: failed to start ${path}: ${err.message}\n`);
    process.exit(1);
  });
  child.on("exit", (code) => process.exit(code ?? 1));
}
