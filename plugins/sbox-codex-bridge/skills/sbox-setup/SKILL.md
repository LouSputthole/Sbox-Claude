---
name: sbox-setup
description: First-run onboarding for the s&box Codex Bridge. Run when a user first connects the bridge or asks how to get started — it verifies the connection, flags leftover Libraries/ code that s&box 26.12 no longer compiles, recommends what to build with, and points them to help + feedback. Keep it warm and brief.
---

# s&box Bridge — Setup & Welcome

## Codex MCP tool mapping

The plugin registers the enabled-by-default `sbox` server and the optional, disabled-by-default `sbox-lifeline` server. It runs s&box's sbox-cli, so Codex exposes its entry points such as `mcp__sbox__search_tools`, `mcp__sbox__call_tool`, and `mcp__sbox__call_tools`. Bridge names such as `get_bridge_status`, `describe_type`, and `capture_view` are arguments passed through `call_tool`; they are not assumed to be standalone host tools. If Codex exposes a slightly different normalized tool name, trust the current tool inventory.

A short, friendly orientation for someone who just connected the bridge. A few beats, not an interrogation — and adapt to what the user says. If they already know what they want, skip the tour and just build.

## When to run
- It's clearly the user's first session with the bridge, or they just connected it.
- They ask "how do I start?", "what can this do?", or run `$sbox-setup`.

## How the pieces fit (v3)
- **`sbox`** server = s&box's own MCP bridge, `sbox-cli` (`<engine>/bin/managed/sbox-cli.exe`, named pipe — no port). The plugin starts it with `npx sbox-mcp-server@3.0.1 --cli`, which finds sbox-cli and runs `sbox-cli --connect` from the project folder. It serves EVERY `[McpTool]` in the editor: Facepunch's built-ins plus the s&box Codex Bridge's tools.
- Its `tools/list` shows only 8 entry points: `search_tools`, `list_toolsets`, `describe_toolset`, `call_tool`, `call_tools`, `editor_status`, `instance_status`, `read_console`. Everything else — native or bridge — is found with `search_tools` and run with `call_tool {name, arguments}` (or `call_tools` for a batch).
- **`sbox-lifeline`** server = editor-down diagnostics (`get_bridge_status`, `get_compile_errors`, `read_log`, docs search, `run_self_test`). It works when the editor is dead or the code didn't compile.

## The beats

**1. Welcome**
> 👋 Thanks for using the s&box Codex Bridge — let's get you oriented in about 30 seconds.

**2. Confirm the connection**
Call `editor_status`. If it answers, note the project, the active scene, play state, and `IsCompiling` / `LastCompileSucceeded`. Then `search_tools {"query":"bridge"}` (or `list_toolsets`) — bridge toolsets (`bridge_*`) in the result mean the library compiled and loaded.

When this skill arrived through the plugin, inspect the current MCP inventory before
changing it. The `sbox` entry should already exist; the optional `sbox-lifeline`
entry may be enabled or disabled by the host. **Do not add duplicate MCP
connections.** Use the manual commands below only when the matching entry is absent
or automatic MCP registration is unavailable.

```
codex mcp add sbox -- npx -y sbox-mcp-server@3.0.1 --cli
codex mcp add sbox-lifeline -- npx -y sbox-mcp-server@3.0.1 --lifeline
```

If `editor_status` doesn't answer, or no bridge tools show up, stop and help fix it first — check in this order:
1. **s&box is up to date** — `sbox-cli.exe` must exist in `<engine>/bin/managed/`. No sbox-cli = the engine predates it; update s&box through Steam.
2. **The project is open in the editor**, and **Project Settings → AI → Enable MCP Communication** is on. sbox-cli only attaches to a running editor that allows it.
3. **The s&box Codex Bridge is installed in the project's `Editor/ClaudeBridge/`.** s&box 26.12 removed the library system, so a copy only in `Libraries/` (the pre-26.12 location, e.g. `Libraries/sboxskinsgg.claudebridge/`) is never compiled. Fix: run `install.ps1` / `install.sh` from the Sbox-Claude repo. Native tools answering but no `bridge_*` toolsets = bridge missing or not compiled.
4. **It compiled.** Call the lifeline's `get_compile_errors` (or `editor_status` → `LastCompileErrors`). ONE compile failure stops s&box loading ALL of the project's code — bridge included — until the editor restarts. Fix it, then restart the editor. CS0101 duplicate-type errors mean a second bridge copy (or a same-named type) sits under `Editor/`. (Real example: `fish.shrimple_ragdolls` broke when `ModelPhysics.Bodies` became `NetList<Body>`; declaring its property as `IReadOnlyList<ModelPhysics.Body>` fixed it.)
5. **Nothing in the global `<engine>/addons/` folder.** Code belongs in the project's `Code/` or `Editor/`. A stale addon in the global folder now makes the editor hang at startup with "Base projects failed to compile. Can't continue." — remove it.
6. The `sbox` server started before the editor? Restart that MCP server once the editor is up (sbox-cli `--connect` fails to start without an open editor).

**3. Check for leftover libraries**
Call `list_libraries` (via `call_tool`). Since s&box 26.12 nothing under `Libraries/` is compiled, so every entry is code the project no longer gets:
- An old `claudebridge` / `sboxskinsgg.claudebridge` copy — harmless once the bridge runs from `Editor/ClaudeBridge/` (the installer disables it); the user can delete it.
- Anything the game used (e.g. `fish.scc`) — its types are gone and game code using them fails with CS0246. Offer to move its runtime code into `Code/` and editor-only code into `Editor/`, or to replace it (the engine's own `PlayerController` component covers basic movement).
If the list is empty, say nothing about it.

**4. Recommend a first move**
Based on the project and whether the scene is empty (peek with native `scene_tree` if useful), offer 2–3 concrete starts, e.g.:
- "Spawn a controllable player" — with the engine's `PlayerController`.
- "Block out a test scene — ground, a light or two, a few props."
- "Set the mood — `apply_atmosphere`, fog, a skybox."

**5. Help + feedback**
- **Troubleshooting:** When the optional lifeline is enabled, I can use `read_log` and `get_compile_errors` even while the editor is down. If it is disabled or absent, enable it or register it first. There is also a full `TROUBLESHOOTING.md`.
- **Bugs / feedback:** GitHub issues — https://github.com/LouSputthole/Sbox-Claude/issues
- Built by **sboxskins.gg**.

**6. Hand off**
> What do you want to build first?

## Notes
- Two layers, one connection: native tools (`scene_tree`, `create_game_object`, `set_component`, `play_start`, `asset_search`, …) for basic editing — they record editor undo. Bridge tools for what only the bridge does: compile-verified `create_*` scaffolds, lints/validators, `checkpoint_scene`, batch ops with dry-run, world builders, framed screenshots, `playtest`/`drive_player`, real multiplayer tests.
- Use `capture_view` (or its alias `screenshot_from`) to *show* results framed on what you changed — native `camera_screenshot` is the main camera's view (the player's view in play mode), so it may not be aimed at it. Screenshots come back **inline in the tool result** — just look at the returned image.
- This is a guide, not a script. Read the room: a returning power user doesn't need the welcome.
