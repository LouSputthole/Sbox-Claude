# FAQ

Plain answers about the s&box Claude Bridge — current release v3.0.1 on `sbox-cli`, plus the
v2.0.0 "Native" relaunch it grew from. For the v3 change see [V3-MIGRATION.md](V3-MIGRATION.md);
for the v2 story the [relaunch overview](RELAUNCH.md); for the tool tour
[ECOSYSTEM.md](ECOSYSTEM.md).

---

### What changed in v3?

s&box now ships its own MCP bridge, **`sbox-cli`** (`<engine>/bin/managed/sbox-cli.exe`). It
talks to the running editor over a local named pipe — no port — and serves **every**
`[McpTool]` in the editor: Facepunch's ~130 built-ins and the bridge's ~240 tools, on one
connection. The editor's old built-in HTTP server is gone. The plugin's `sbox` server is now
`npx sbox-mcp-server@3.0.0 --cli`, a launcher that finds sbox-cli and runs it.

Its tool list shows 8 entry points (`search_tools`, `list_toolsets`, `describe_toolset`,
`call_tool`, `call_tools`, `editor_status`, `instance_status`, `read_console`); everything
else is found with `search_tools` and run with `call_tool`. Use the native tools for basic
scene / component / asset / play work (they record editor undo) and the bridge's tools for
scaffolds, lints, checkpoints, batch ops, world builders, framed screenshots, playtests and
multiplayer tests. 30 bridge tools that a built-in now matches were retired — the map is
`scripts/superseded.json`.

---

### What was the v2 relaunch?

v2.0.0 (July 2026) moved the s&box Claude Bridge onto **the editor's built-in MCP server** —
an HTTP server the editor ran on localhost until the November 2026 update replaced it with
sbox-cli. Instead of a Node
process shuttling JSON files through a temp directory (the v1.x way), the bridge's tools are
now `[McpTool]` methods the engine discovers itself. You get streamable HTTP instead of
50 ms file polling, **inline screenshots** instead of temp-file paths, **live tool discovery**
via `search_tools`, permission-free reads, and real error messages. Same craft, better plumbing.

---

### Do my old tools and workflows still work?

**Mostly by the same names.** Bridge tools like `create_health_system`, `playtest`,
`capture_view` and `checkpoint_scene` keep their names; they're invoked through sbox-cli's
`call_tool`. In v3, **30 basic tools were retired** because a native built-in matches or
beats them — e.g. `create_gameobject` → `create_game_object`, `get_scene_hierarchy` →
`scene_tree`, `set_property` → `set_component`, `take_screenshot` → `camera_screenshot`,
`start_play` → `play_start`. The full map is `scripts/superseded.json`; the retired names
still work over the legacy file-IPC compatibility path.

Since v2, **six tools have been absent from the bridge surface** because the editor ships
built-ins with the *same names and semantics* —
`spawn_model`, `list_scenes`, `save_scene`, `undo`, `redo`, `remove_component`. Your workflows
keep the same names; Facepunch's implementations serve them. (All six also still work over the
retained legacy file-IPC compatibility path.) Full details in [V2-MIGRATION.md](V2-MIGRATION.md).

---

### What is MCP / "sbox-cli"?

**MCP** (Model Context Protocol) is the open standard Claude Code uses to talk to tools. A
**server** exposes a set of tools; the client (Claude Code) discovers and calls them.

**sbox-cli** is the MCP bridge **Facepunch ships with s&box**. It connects to the editor that
has your project open over a per-user named pipe (no network listener, no port) and serves
the editor's live tool registry. The editor accepts it unless **Project Settings → AI →
Enable MCP Communication** is off. The bridge library plugs its tools into that registry;
the plugin connects Claude Code to it for you (or one `claude mcp add` command does).

---

### Do I need to be technical?

No. You install the addon (run the installer from this repo; s&box 26.12 removed the Library Manager), run one connect command
(or install the plugin, which does it for you), and then **talk to Claude Code in plain
language** — "make a horror level," "add a car I can drive," "give me an inventory system."
The agent handles the tools, the C#, the scenes, and screenshots its own work to check it. See
the [Quickstart in the README](../README.md#quickstart--your-first-5-minutes) and
[INSTALL.md](../INSTALL.md). Node.js isn't required on the main path — only for the optional
lifeline.

---

### Can an AI agent modify my project? What stops it breaking things?

**Yes, it can modify your project — that's the point** — and v2 has a real set of protections
so it does so safely:

- **Read-only hints.** 56 tools are marked `[McpTool.ReadOnly]` — inspection, search, lints,
  read screenshots. The client can run them without prompting *because they promise not to
  change anything.* Everything that *can* change your project is a mutating tool and prompts.
- **Play-mode guards.** Scene-mutating tools **refuse while the game is running**, with a clear
  error, so an edit can't get lost against a live runtime scene.
- **Dry-runs.** The batch tools take `dryRun: true` and report exactly what *would* change,
  across every target, without touching anything — you (or the agent) confirm the plan first.
  `batch_delete` is destructive and not undoable, so dry-run is the discipline there.
- **Scene checkpoints.** `checkpoint_scene` snapshots the whole scene; `restore_checkpoint`
  rolls it back. Checkpoint before risky work, undo it if it goes wrong. (And your scene *file*
  isn't changed until you `save_scene`.)
- **Real errors.** Failures throw readable messages instead of hiding inside a "successful"
  response — so a broken step is obvious, not silent.

The honest caveat: there is **no engine auto-undo** for bridge mutations (the engine's snapshot
APIs are inert to addons), which is exactly why checkpoints and saving early matter. See the
[Agent Guide](AGENT-GUIDE.md) for how a well-behaved agent uses all of this.

---

### How do I know what tools exist?

Three ways, from most to least live:

1. **Ask the agent** — it finds tools with `search_tools "<what you want>"` and browses groups
   with `list_toolsets` / `describe_toolset`. You never need the list yourself.
2. **[TOOLSETS.md](TOOLSETS.md)** — the generated, authoritative inventory: every tool, its
   toolset, and whether it's read-only. This file is regenerated from the addon, so it never
   drifts.
3. **[ECOSYSTEM.md](ECOSYSTEM.md)** — the plain-English companion: what each of the 28 toolsets
   is for, example use cases, and how they fit together.

---

### How do I add a tool?

A new tool in v2 is **one static `[McpTool]` method + XML docs** in the addon — no TS module,
no schema file, no npm publish, no parity audit. The engine discovers it on hotload and agents
find it via `search_tools`. The full recipe (template, checklist, naming rules, and the
documentation standards a good tool description must meet) is in
**[ADDING-A-TOOL.md](ADDING-A-TOOL.md)**.

---

### What's on the current roadmap?

Tracked in [TOOL_BACKLOG.md](TOOL_BACKLOG.md):

- **Compatibility fallback** — the v1.x file-IPC transport and the full stdio TS tool layer
  (everything except the lifeline) remain compiled-in as a retained fallback. Any future
  retirement requires a separate compatibility decision.
- **Remaining Tier-2 scaffolds** — ✅ done: the staged `[Unreleased]` waves (2026-07-12/13)
  complete the Tier-2 backlog — 30 new tools across economy & saves, stats & achievements,
  round-flow & UI, world & render, AI & systems, gameplay recording, and the cinematic wave
  (lipsync dialogue, camera effects, cutscene authoring, recorded playtests, killcams) —
  with the few leftovers deliberately skipped for verified reasons.
- **Local multiplayer test harness** — ✅ upstreamed in `[Unreleased]`: launch up to two
  real `sbox.exe -joinlocal` clients, poll host-side joins, and clean up tracked processes.
  The engine path was live-proven; this canonical registration/wrapper patch has passed
  source and offline gates, with release smoke still tracked in [TESTING.md](../TESTING.md).- **Typed DTO returns** for hot read tools, so agents plan around fields instead of parsing text.
- **`MovieRecorder`** — ✅ done: the engine shipped `MovieRecorder` (2026-07-12) and the
  staged wave covers it end to end (`record_gameplay_clip` / `stop_gameplay_recording` /
  `gameplay_recording_status`) — record live gameplay, replay it with `play_movie`.

---

### What happens to the old npx server?

It doesn't disappear — it becomes the **lifeline**. Run it as a slim second server
(`npx -y sbox-mcp-server@3.0.0 --lifeline`) and it exposes the **7 editor-down tools** (`read_log`,
`get_compile_errors`, `search_docs`, `get_doc_page`, `list_doc_categories`, `run_self_test`,
`get_bridge_status`).

Why keep it? Because sbox-cli only talks to a **running editor** — when s&box crashes, hangs,
or one library fails to compile (which stops ALL the project's code loading, bridge
included), nothing on that connection can tell you why. The lifeline
runs *outside* the editor, so it still answers "why did the editor crash." **Fallback now,
lifeline forever.** The plugin wires both servers for you; installing it manually is one extra
`claude mcp add` (see [INSTALL.md](../INSTALL.md) step 4).

---

### The `sbox` server won't connect / tools are missing — where do I look?

[TROUBLESHOOTING.md](TROUBLESHOOTING.md) covers the failure modes (sbox-cli missing or not
connecting, bridge tools missing from `search_tools`, one library's compile failure blocking
all code, a stale global addon hanging startup, external addon edits not recompiling,
play-mode refusals, modal-dialog stalls). For engine limitations you work *around*
rather than fix (input synthesis, asset shadowing, Razor quirks, GPU stalls), see
[BRIDGE_GOTCHAS.md](BRIDGE_GOTCHAS.md).
