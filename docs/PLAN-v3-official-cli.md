# Plan: Claude Bridge v2.4 / v3 on Facepunch's sbox-cli

Status: draft, 2026-12-05. Nothing built yet.

## What changed

- **Up to Nov 2026:** our 273 tools are `[McpTool]` methods inside the editor, served by the
  editor's built-in HTTP MCP server at `127.0.0.1:7269/mcp`. The plugin's `.mcp.json` points
  there.
- **Now:** s&box ships `sbox-cli` (`<engine>/bin/managed/sbox-cli.exe`). It talks to the editor
  over a **named pipe** and reads the same `[McpTool]` registry through `search_tools` /
  `call_tool`, gated by Project Settings > AI > Enable MCP Communication. Nothing listens on
  port 7269 any more (connection refused on 2026-12-05). That is why the plugin's `sbox`
  server fails to connect.
- **Facepunch's new built-ins:** scene, scenefile, component, asset, play, **animgraph**,
  editor, **ui**, **network**, package, log, **hammer** (about 40 tools), **perf**, and
  `run_csharp`. Several cover ground we cover. Hammer, AnimGraph 2, perf and UI inspection are
  better than anything we have.

**The good news:** our tools are already in the right shape. Once the library loads, they
should appear inside sbox-cli with no porting. The update is mostly plumbing, de-duplication
and skills.

## The update

### 1. Transport (the urgent part — the plugin is broken until this lands)
- Plugin `.mcp.json`: replace the `http://127.0.0.1:7269/mcp` server with the npm launcher.
  `npx sbox-mcp-server --cli` finds the engine (`FACEPUNCH_ENGINE` user variable, then the
  Steam libraries, then `--engine`) and runs `sbox-cli --connect` over stdio. The plugin can't
  hard-code the engine path, which is why the launcher is needed.
- The launcher logs a clear message when no editor is open, rather than failing the way
  `--connect` does.
- Keep the lifeline as it is (`read_log`, `get_compile_errors`, docs search) for a crashed or
  hung editor. The 2026-12-05 hang was only diagnosable through it.
- `get_bridge_status` and `run_self_test` should use `sbox-cli --list` and `editor_status`
  instead of the 7269 probe and the IPC heartbeat.

### 2. De-duplicate against the new built-ins
- No exact name collisions among our 216 tools with explicit names (checked 2026-12-05). Still
  check the tools whose names come from their C# method names, and extend
  `scripts/audit-mcp-quality.mjs` to diff against a live `search_tools` dump instead of a
  hard-coded list of 6.
- Retire the tools where the native one is better or equal: object/component CRUD, asset
  search, play, compile status, console, and editor-camera screenshots. Keep our framed and
  orbit screenshots (`screenshot_from`, `screenshot_orbit`, `capture_view`) unless the native
  `camera_screenshot` matches them.
- Keep everything unique: the scaffold generators (`create_*`), inspection and lint
  (`networking_lint`, `scene_validate`, `inspect_networked_object`, `save_inspect`),
  `checkpoint_scene` / `restore_checkpoint`, the world and map builders, `invoke_method` /
  `invoke_button`, `drive_player` / `playtest`, and the recording and cinematic waves.
- **Undo:** the native scene tools record undo. Re-check whether our mutating handlers can now
  reach that path; CLAUDE.md lists undo as an engine wall.

### 3. Skills (the "brain")
Facepunch's `sbox-cli --skill` list lives in the engine folder, so we can't add to it.
Our skills stay in the Claude Code plugin and get rewritten for the two-layer world:
- Use the native tools for the basics and our `claude_*` and cookbook tools for game building.
- Adopt Facepunch's conventions: comma-string vectors, GUID ids, polling `editor_status`
  until `IsCompiling` is false.
- Skills: sbox-cookbook, sbox-build-feature, sbox-scaffold-game, sbox-api, sbox-setup.
- **sbox-setup:** confirm that sbox-cli is found and that MCP is enabled in Project Settings,
  then install or update the library.
- **Codex:** also install the skills to `~/.agents/skills`, the same place as Facepunch's
  bootstrap. That makes PR #9 (the separate Codex bridge) unnecessary, so close it.
- Retire the legacy file IPC and the TS full tool surface in v3. The pipe replaces both.

### 4. Release
- **v2.4.0** (soon): transport switch, lifeline status, de-dup audit, skills pass. Tool names
  stay the same.
- **v3.0.0** (later): remove the duplicates, the file IPC and the TS surface. This is a
  breaking change.
- Each release needs a real console for the npm OTP, a plugin push, and an Asset Library
  republish with IncludeSourceFiles=true.

## Headless

**The editor can't run headless.** `sbox-cli --project` launches `sbox-dev.exe -mcp -project
<path>` with a normal visible window, and only on Windows. It closes the editor (discarding
unsaved work) when the client disconnects.

**Ways to get close, best first:**
1. **Dedicated server: `sbox-server.exe` (it's in the install).** The MCP host lives in
   `Sandbox.Engine.dll`, the game side, so a game started with `-mcp` serves tools. If
   `sbox-server.exe -mcp +game <project>` also does, then anything in a library's `Code/`
   folder (runtime tools such as `drive_player`, game-state inspectors, soak tests and bots)
   runs truly headless: no window, no GPU, and possibly on the Linux box. Editor tools (scene
   editing, Hammer, generators) won't exist there. **Unverified — this is the first test.**
2. **Hidden editor window.** Launch `sbox-dev.exe -mcp -project <file>` with
   `-WindowStyle Hidden` or minimized, or on a second Windows virtual desktop. You get the
   full editor toolset without it being in your way. It still needs the GPU and a logged-in
   session. Untested whether rendering-based screenshots still work while hidden.
3. **A separate Windows user or VM with a GPU** for long unattended runs. That's heavier;
   only worth it if 1 and 2 fail.

**Plan:** spike 1 and 2 (about 30 minutes each, with no editor of yours open). Build a
`--headless` launcher mode on whichever works and document what each mode can't do.

## Phase 0 (before any code)
1. Restart the Gravehold editor and confirm the bridge library loads after the ragdoll fix.
   Then confirm, via `sbox-cli --call search_tools '{"query":"claude"}'` or similar, that our
   tools show up through the pipe.
2. Run the dedicated-server `-mcp` spike and the hidden-editor spike.
3. Dump the native `search_tools` list to `docs/native-tools-<date>.json` for the de-dup audit.
