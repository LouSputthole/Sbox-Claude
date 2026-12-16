# Migrating to Claude Bridge 3.0

## Why

s&box's November 2026 update removed the editor's built-in HTTP MCP server
(`http://127.0.0.1:7269/mcp`) and replaced it with **sbox-cli**, Facepunch's official agent
connection. Anything still pointing at port 7269 gets "connection refused".

## What to do

1. **Update s&box** (November 2026 update or newer, so `bin/managed/sbox-cli.exe` exists).
2. **Update the bridge** in your project. On 26.12 or newer run the installer (see 3.0.1
   below); on older engines update `sboxskinsgg.claudebridge` from the Asset Library.
   Leave Project Settings → AI → Enable MCP Communication on.
3. **Update the connection:**
   - Claude Code plugin: `/plugin marketplace update sbox-claude`, then restart Claude Code.
   - Manual: remove the old `sbox` entry and add one of
     ```
     claude mcp add sbox -- npx -y sbox-mcp-server@3 --cli
     claude mcp add sbox -- "<s&box folder>/bin/managed/sbox-cli.exe" --connect
     ```
   - Lifeline: `claude mcp add sbox-lifeline -- npx -y sbox-mcp-server@3 --lifeline`
4. Start your AI in your project folder with the editor open. sbox-cli connects to the editor
   that has that project open (or the only running one).

## How tools are reached now

`tools/list` on the sbox-cli connection shows only the entry points (`search_tools`,
`list_toolsets`, `describe_toolset`, `call_tool`, `call_tools`, `editor_status`,
`instance_status`, `read_console`). Every other tool, Facepunch's and ours, is found with
`search_tools` and run with `call_tool {name, arguments}` (or `call_tools` for a batch).

## Retired tools

If a prompt, script or skill of yours calls one of these, switch to the built-in:

| Retired bridge tool | Use instead |
|---|---|
| `add_component_to_new_object` | `create_game_object (components)` |
| `add_component_with_properties` | `add_component (properties)` |
| `console_run` | `console_command` |
| `create_gameobject` | `create_game_object` |
| `delete_gameobject` | `delete_game_object` |
| `find_objects` | `find_game_objects` |
| `get_all_properties` | `get_game_object (includeComponentProperties)` |
| `get_asset_info` | `asset_info` |
| `get_network_status` | `network_status` |
| `get_package_details` | `get_package` |
| `get_profiler_stats` | `perf_overview` |
| `get_property` | `get_game_object (includeComponentProperties)` |
| `get_scene_hierarchy` | `scene_tree` |
| `get_selected_objects` | `get_selection` |
| `install_asset` | `install_package` |
| `is_playing` | `editor_status (IsPlaying)` |
| `list_asset_library` | `find_packages` |
| `load_scene` | `open_scene` |
| `raycast` | `scene_trace` |
| `recompile_asset` | `asset_compile` |
| `rename_gameobject` | `set_game_object (name)` |
| `search_assets` | `asset_search` |
| `select_object` | `set_selection` |
| `set_enabled` | `set_game_object (enabled)` |
| `set_parent` | `set_game_object (parent)` |
| `set_property` | `set_component` |
| `set_transform` | `set_game_object (position/angles/scale)` |
| `start_play` | `play_start` |
| `stop_play` | `play_stop` |
| `take_screenshot` | `camera_screenshot / editor_camera_screenshot` |

## 3.0.1: s&box 26.12, Libraries removed

s&box 26.12 (Facepunch/sbox-public commit `bba2d74`, "Iteration 17", 2026-12-10: "Removed the
Library Manager and library system") stopped compiling anything in a project's `Libraries/`
folder. On 26.12 an old bridge install there is silently ignored: `compile_status` lists no
compiler for it, and game code that used another library fails with CS0246.

1. Install the bridge into the project's own editor code:
   `.\install.ps1` / `./install.sh` from this repo puts it in `<project>/Editor/ClaudeBridge/`
   and renames an old `Libraries/*claudebridge*/*.sbproj` to `.sbproj.disabled`.
2. Other libraries the game used must move too: runtime code into `Code/`, editor-only code
   into `Editor/`. `list_libraries` lists what is left in `Libraries/`.
3. Update the plugin so its launcher pin matches the 3.0.1 bridge
   (`/plugin marketplace update sbox-claude`, then restart Claude Code).

The bridge now compiles in the same assembly as the project's own `Editor/` code, with the
project's compiler settings. Type-name clashes with your editor code (the bridge's types live
in the global namespace) or `TreatWarningsAsErrors` in the project's `.sbproj` will fail that
compile; see BRIDGE_GOTCHAS #23.

## If the editor hangs or the bridge tools are missing

- **"Base projects failed to compile. Can't continue."** at startup: move any old
  `sbox-bridge-addon` out of `<s&box folder>/addons/`. The bridge belongs in your project's
  `Editor/ClaudeBridge/` only.
- **No `bridge_*` toolsets in `search_tools`:** on 26.12, check the bridge is in
  `Editor/ClaudeBridge/` and not only in `Libraries/`. Otherwise the project's code failed to
  compile, and one failure stops s&box loading all of it until the editor restarts. Ask for the
  lifeline's `get_compile_errors`, fix the error, restart the editor.
