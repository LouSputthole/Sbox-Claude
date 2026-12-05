---
name: sbox-build-feature
description: Use when building, modifying, or polishing any feature in an s&box game project through the s&box Codex Bridge — gameplay systems, UI panels, character abilities, animation, world generation, anything that produces a visible or runtime change. Codifies the screenshot-driven iteration workflow that prevents the "guess-and-check" loop the bridge is most susceptible to.
---

# Building s&box Features Through the Bridge

## Codex MCP tool mapping

The plugin registers the enabled-by-default `sbox` server and the optional, disabled-by-default `sbox-lifeline` server. It runs s&box's sbox-cli, so Codex exposes its entry points such as `mcp__sbox__search_tools`, `mcp__sbox__call_tool`, and `mcp__sbox__call_tools`. Bridge names such as `get_bridge_status`, `describe_type`, and `capture_view` are arguments passed through `call_tool`; they are not assumed to be standalone host tools. If Codex exposes a slightly different normalized tool name, trust the current tool inventory.

Use this workflow for every non-trivial player or scene change. Pair it with
`$sbox-api`: that skill teaches the s&box C# model; this one drives the editor,
compiles, runs, and verifies the result. Live reflection through `describe_type`,
`search_types`, and `get_method_signature` is authoritative for the installed SDK.

**Invocation (v3, sbox-cli):** the `sbox` server is s&box's own MCP bridge. Its
`tools/list` holds 8 entry points (`search_tools`, `list_toolsets`,
`describe_toolset`, `call_tool`, `call_tools`, `editor_status`,
`instance_status`, `read_console`); every other tool is found with `search_tools`
and run with `call_tool {name, arguments}` — batch fixed sequences with `call_tools`.
Use the returned input schema; don't guess arguments.

**Two layers — use the right one:**
- **Native (Facepunch) tools** for basic editing — they record editor undo:
  `scene_tree`, `find_game_objects`, `get_game_object`, `create_game_object`,
  `set_game_object`, `delete_game_object`, `add_component`, `set_component`,
  `get_component_type`, `spawn_model`, `scene_trace`, `asset_search`, `asset_info`,
  `asset_compile`, `play_start`/`play_stop`, `console_command`, `read_console`,
  `compile_status`, `perf_overview`, `network_status`, `find_packages`/`install_package`,
  `camera_screenshot`/`editor_camera_screenshot`, plus the `ui_*`, `hammer_*` and
  `animgraph_*` toolsets. Conventions: vectors/angles are `"x,y,z"` strings, objects
  by GUID, assets by relative path.
- **Bridge tools** for what only the bridge does: the compile-verified `create_*`
  scaffolds, lints/validators (`scene_validate`, `networking_lint`, `razor_lint`,
  `sandbox_lint`, `find_broken_references`, `validate_project`,
  `inspect_networked_object`, `save_inspect`), `checkpoint_scene` /
  `restore_checkpoint`, batch ops with `dryRun`, prefab round-trips, terrain/forest/cave
  builders, framed screenshots (`capture_view`, `screenshot_from`, `screenshot_orbit`,
  `capture_camera_set`, `capture_topdown`), `playtest` / `drive_player` /
  `simulate_input`, `start_multiplayer_test`, movie recording, `describe_type` /
  `search_types`, `invoke_button` / `invoke_method`, `trigger_hotload`,
  `restart_editor`.

## Hard rule: see every visual feature before calling it done

Native `camera_screenshot` renders the main camera. It may not face the changed object. Use
`capture_view id=<objectId>` (historical alias: `screenshot_from`) to auto-frame an
object, `capture_view position=... lookAt=...` for a free camera, or
`screenshot_orbit id=<objectId>` for several angles. They return PNG images inline. Inspect the image; do not infer visual correctness from code.

## The six-step workflow

### 1. Confirm the editor and the bridge are alive

```
editor_status
search_tools   query="bridge"
```

`editor_status` gives the project, active scene, play state and compile state.
If it does not answer, confirm s&box is running with the project open and
**Project Settings → AI → Enable MCP Communication** on, then restart the `sbox`
MCP server. Native tools answering but no `bridge_*` tools = the s&box Codex Bridge
library is missing from `Libraries/` or the project's code failed to compile — check
the lifeline's `get_bridge_status` / `get_compile_errors`. ONE library failing to
compile stops s&box loading ALL of the project's code until the editor restarts.
Do not continue until both layers respond.

### 2. Design non-trivial behavior before coding

Brainstorm first when the work adds a state machine, component/system, animation,
IK, camera behavior, or any result whose appearance is uncertain. Agree on the
smallest observable outcome and how it will be verified.

### 3. Verify unfamiliar APIs live

```
describe_type           name="CitizenAnimationHelper"
search_types            pattern="*Renderer"
get_method_signature    type="GameObject" method="AddComponent"
```

Do this before writing a type or member you have not confirmed in the installed
SDK. Use official Facepunch documentation for broader concepts, but let reflection
win on exact signatures.

### 4. Implement in bite-sized edits

- Make one coherent change at a time and keep file ownership clear.
- Read the project's instructions before editing.
- Never copy the repository's `claudebridge.sbproj` into a project's `Libraries/`.
  The published copy uses `Org: sboxskinsgg`; the project working copy must remain
  `Org: local`, or the compiler can see a duplicate assembly name.

### 5. Hotload and prove the compile

```
trigger_hotload
editor_status      (poll until IsCompiling is false, then read LastCompileSucceeded)
compile_status     (errors and warnings with file and line)
```

If an externally edited project `.cs` file did not compile, `play_start` forces a
project compile; inspect the status, then `play_stop` before more scene mutation.
Changes to the addon editor assembly under `Libraries/` require `restart_editor`.
When the optional lifeline server is enabled, use its `get_compile_errors` and
`read_log` tools when the `sbox` server is unavailable. Ignore old failure lines unless their timestamps and paths
match the current change.

### 6. Capture, inspect, and iterate

```
capture_view       id=<objectId>
capture_view       position="x,y,z" lookAt="x,y,z"
screenshot_orbit   id=<objectId>
```

Compare the returned image with the intended result. Adjust a measured property or
transform, compile if needed, and capture again. A visual feature is complete only
after the returned image supports that claim.

## Verify the running game

Play-mode tools prove behavior as well as layout:

- Native `camera_screenshot` shows the live main-camera view, including screen-space UI.
- `capture_view` can render the active scene from the main camera or a temporary
  viewpoint. Temporary-camera captures include world-space UI but not fullscreen
  screen-space panels, so use both capture paths when UI matters.
- `invoke_button` calls a public parameterless component method and can advance
  game state when a UI click cannot be synthesized.
- `playtest` runs movement/action/set/wait/capture/assert steps across editor frames.
  Start play first, then poll `playtest_status` until `finished:true`.
- `get_runtime_property` is the unambiguous check for a live component state.
- Host-authoritative components may be proxies in a solo no-session test. Use a
  non-networked iteration path or start a host session; do not report proxy behavior
  as a gameplay failure.

Runtime object IDs can differ from edit-scene IDs. Rediscover the target with
`scene_tree` or `find_game_objects` after entering play mode, then use that
runtime ID for runtime tools.

## Coordinate multi-agent work around one editor

Only one orchestrator may mutate the scene, run play mode, or capture screenshots
against a given s&box editor instance. Parallel agents may author disjoint source
files, but they must not share scene or play-state control. The orchestrator compiles,
runs, and verifies their combined result serially. Truly independent concurrent
editor work requires separate s&box instances and bridge connections.

A self-bootstrapping `GameObjectSystem<T>` can avoid shared scene-file edits. Read
the system and runtime-ID guidance in the gotchas reference before using it.

## Read the gotchas reference

Read [references/gotchas.md](references/gotchas.md) before implementing a
non-trivial feature and whenever a tool result disagrees with runtime behavior. It
covers sandboxed math, assets, hotload, generated code, runtime IDs, UI rerendering,
animation, lighting, audio, and scene-free systems. Do not grow another large gotcha
table in this router; update that reference instead.

## Project instructions

If the project contains `AGENTS.md`, read it first. It carries project-specific
input bindings, assets, roles, and scene decisions that this generic workflow cannot
know.

## When stuck

1. Capture the current state.
2. Inspect the returned image or runtime property yourself.
3. State exactly what differs from the intended result.
4. Make one specific, measured adjustment and verify again.

The screenshot and runtime-state loops close faster than repeated guesses.
