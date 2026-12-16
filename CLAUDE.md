# s&box Claude Bridge — repo guide

> Let non-coders build s&box games through conversation with Claude Code.

## Status: v3.0.1

**243 bridge tools / 28 toolsets / 7 lifeline / 278 handlers**, served by s&box's own
**sbox-cli** next to Facepunch's 131 built-ins (374 tools on one connection, engine
26.11.24a). v3.0.0 (2026-12-05) moved the plugin onto sbox-cli, retired 30 tools a built-in
now matches or beats (`scripts/superseded.json`), and rewrote the skills for the two layers —
see CHANGELOG `[3.0.0]` and [docs/V3-MIGRATION.md](docs/V3-MIGRATION.md). Run
`get_bridge_status` for the installed live count — it's the assembly fingerprint.
**v3.0.1 (2026-12-15): engine 26.12 removed the library system** (sbox-public `bba2d74`), so
`Libraries/` is no longer compiled; the bridge installs into the project's own
`Editor/ClaudeBridge/` (verified live on 26.12.15b: v3.0.0 files there compiled after one API fix,
278 handlers, 387 tools on the connection).

**Transport history:** v1 file IPC → v2 the editor's built-in HTTP MCP server
(`127.0.0.1:7269/mcp`, July–Nov 2026) → **v3 sbox-cli** (`<engine>/bin/managed/sbox-cli.exe`,
per-user named pipe; the 7269 server was REMOVED in the November 2026 update). Facepunch's
agent guide ships beside it: `<engine>/bin/managed/skills/sbox-cli/` (SKILL.md + references,
incl. `authoring-tools.md` = the `[McpTool]` contract). Full release record:
[CHANGELOG.md](CHANGELOG.md). Current docs:
[docs/AGENT-GUIDE.md](docs/AGENT-GUIDE.md) · [docs/TOOLSETS.md](docs/TOOLSETS.md) (generated,
authoritative inventory) · [docs/V3-MIGRATION.md](docs/V3-MIGRATION.md) ·
[docs/BRIDGE_GOTCHAS.md](docs/BRIDGE_GOTCHAS.md).

**Quick live access without the MCP server** (from a project folder, editor open):
`sbox-cli --list`, `sbox-cli --call editor_status`, `sbox-cli --call compile_status`,
`sbox-cli --call call_tool '{"name":"<bridge tool>","arguments":{}}'`,
`sbox-cli --call list_toolsets > docs/toolsets-live-<date>.json` (refresh after every engine
update — the audit reads the newest dump).

## Architecture (v3)

```
Claude Code → (stdio) → sbox-mcp-server --cli → sbox-cli --connect → (named pipe) → editor [McpTool] registry
                         launcher: finds the     ships with s&box                    ├ Facepunch built-ins (131)
                         engine, execs sbox-cli                                      └ Editor/Mcp/*.cs → BridgeDispatch handlers
```

- **Tool surface** = static `[McpTool]` methods in `Editor/Mcp/` — 27 **generated** toolset
  classes (`BridgeAssetTools.cs` … `BridgeWorldTools.cs`, emitted from the TS zod schemas)
  plus 2 **hand-written** files: `McpGate.cs` (single gate: play-mode guard, handler lookup,
  error-object → exception) and `BridgeScreenshotTools.cs` (8 camera/screenshot tools returning
  **inline PNG** `McpResult.Image` blocks).
- **Discovery is automatic**: EditorTypeLibrary picks up `[McpTool]` methods on hotload;
  agents reach them via sbox-cli's `search_tools` / `call_tool` / `call_tools` /
  `list_toolsets` (its `tools/list` shows only those entry points + `editor_status`,
  `instance_status`, `read_console`).
  XML docs ARE the schema. `[McpTool.ReadOnly]` = no permission prompt.
- **Handlers** (the 278 registered `IBridgeHandler` routes in `MyEditorMenu.cs`) are the
  execution layer the gate delegates to — unchanged from v1.
- **Deliberately absent from our surface:** the 6 name collisions (`spawn_model`,
  `list_scenes`, `save_scene`, `undo`, `redo`, `remove_component`) and the 30 v3
  superseded-by-native tools in `scripts/superseded.json` (handlers kept, wrappers skipped by
  the emitter). Name collisions are SILENT tool loss — `scripts/audit-mcp-quality.mjs` guards
  this against the live built-in dump.
- **Lifeline** (`sbox-mcp-server --lifeline`, stdio): 7 editor-down tools — `read_log`,
  `get_compile_errors`, docs search ×3, `run_self_test`, `get_bridge_status` (which also lists
  sbox-cli's running editors). sbox-cli dies with the editor; the lifeline is how Claude
  diagnoses a dead or hung one.
- **Legacy file IPC** (`%TEMP%/sbox-bridge-ipc/`, 50 ms polling) remains available as a compatibility fallback
  in the current source; retirement is deferred until a separate compatibility decision. Root `TROUBLESHOOTING.md` covers it;
  `docs/TROUBLESHOOTING.md` covers the native transport.

## Repo structure

```
sbox-claude/
├── CLAUDE.md                       ← you are here
├── README.md / INSTALL.md          ← public front door (v2)
├── CHANGELOG.md                    ← full release history
├── TROUBLESHOOTING.md              ← LEGACY file-IPC transport only
├── LICENSE / NOTICE                ← Source-Available 1.0, no redistribution; name is trademarked
├── scripts/
│   ├── extract-manifest.mjs        # TS zod schemas → tools-manifest.json
│   ├── emit-mcp-wrappers.mjs       # manifest → Editor/Mcp/*.cs + docs/TOOLSETS.md
│   ├── audit-mcp-quality.mjs       # collision + description quality gate
│   ├── audit-parity.mjs            # TS↔C# parity + version lock (CI)
│   ├── compile-check/              # offline addon compile against the installed engine (no editor)
│   ├── verify-native-mcp.mjs       # v2-era live HTTP verify-gate (port 7269 — dead since Nov 2026)
│   └── regen-graph.ps1             # knowledge-graph refresh (pass -RepoRoot explicitly)
├── sbox-mcp-server/                # TS server: legacy full surface + --lifeline mode
│   └── src/tools/*.ts              # zod schemas = codegen SOURCE for the wrappers
├── sbox-bridge-addon/Editor/       # the addon (installed into a project's Editor/ClaudeBridge/)
│   ├── MyEditorMenu.cs             # dispatch, registration, _sceneMutatingCommands
│   ├── *Handlers.cs                # handler families (one file per domain)
│   └── Mcp/                        # [McpTool] surface (generated + McpGate + screenshots)
├── plugins/sbox-claude/            # Claude Code plugin (.mcp.json: sbox-cli launcher + lifeline)
└── docs/                           # see docs/DOC-AUDIT.md for the full doc map
```

The LIVE addon copy s&box actually compiles lives in a project's `Editor/ClaudeBridge/`
(engine 26.12+; `install.ps1 -ProjectPath <project>` writes it) — sync repo ↔ live copy when
developing. Pre-26.12 projects kept it in `Libraries/sboxskinsgg.claudebridge/`, which 26.12
ignores.

## Dev workflow (the loop that works)

1. Edit C# in the repo `sbox-bridge-addon/Editor/` (or generate: see below), then
   `scripts/compile-check/compile-check.ps1 -EnginePath <s&box>` — compiles it against the
   installed engine without an editor. 0 errors before going live.
2. Sync changed files to the live project's `Editor/ClaudeBridge/` — **absolute paths**
   (background shells lose cwd; a relative `cp` fails silently and you test the old assembly).
3. `restart_editor` (via native `call_tool`; works via lifeline/raw IPC too) if the change
   doesn't hotload. External edits were unreliable on the old Libraries path (gotcha #9) — restart is THE recompile loop
   (~5-7 min on Gravehold). If the addon itself is compile-broken (bridge tools dead), kill +
   relaunch `sbox-dev.exe -project "<full path to the .sbproj FILE>"` via PowerShell — the
   directory form fails with a blocking native dialog (issue #14).
4. Fingerprint: `get_bridge_status` → `handlerCount` must match the new registration count.
   Successful compiles log NOTHING; only failures log `Compile of 'X' Failed`.
5. Verify live: `run_self_test` (8-step create→render→screenshot→recompile→cleanup).
   (`scripts/verify-native-mcp.mjs` still targets the removed 7269 HTTP server.)

**Adding a tool → read [docs/ADDING-A-TOOL.md](docs/ADDING-A-TOOL.md).** Summary: one static
`[McpTool]` method + 5-point XML summary + `<param>` docs on everything; ReadOnly only if it
truly never mutates; scene-mutating names go into `_sceneMutatingCommands`; verify live via
hotload → compile check → `search_tools` finds it → `call_tool` runs it.

**Regenerating the wrapper layer** (the TS schemas remain the current source for generated wrappers):

```bash
cd sbox-mcp-server && npm run build
node scripts/extract-manifest.mjs
node scripts/emit-mcp-wrappers.mjs
node scripts/audit-mcp-quality.mjs
```

Generated files carry an `AUTO-GENERATED` header and are rewritten every run — never
hand-edit them. CI gates: codegen-freshness diff + quality gate + parity + `npm test`.

**Scaffold generators** (create_* gameplay tools): model new ones on
`ScaffoldHandlers.cs`. **ALWAYS live-compile-verify generated game code** — generate →
hotload → compile check → TypeLibrary-load confirm. The verify-gate has caught real SDK
bugs every release (see API differences below). Generated SANDBOXED game code ≠
unsandboxed addon editor code.

**Release**: bump `sbox-mcp-server/package.json` (+ lock) + `BridgeVersion` + plugin
`plugin.json`/`.mcp.json` + marketplace.json + CHANGELOG → `node scripts/gen-codex-plugin.mjs`
→ gates (`audit-parity`, `npm test`, compile-check) → `npm publish` → commit, push, tag → regen
graph (`scripts/regen-graph.ps1 -RepoRoot <repo>`). Since 26.12 there is no Asset Library
library channel: the addon ships through the repo + `install.ps1`/`install.sh`.

## Critical lessons learned

### Addon location & compilation
- **Engine 26.12+: the bridge goes in the project's own `Editor/ClaudeBridge/`.** 26.12 removed
  the library system (sbox-public `bba2d74` "Iteration 17": "Removed the Library Manager and
  library system"); `Libraries/` is not compiled. NOT global `sbox/addons/` either (compiled as
  a base project at startup; a broken one hangs the editor).
- In `Editor/` the bridge shares the project's editor assembly and `.sbproj` compiler settings:
  same-named global types collide (CS0101), `TreatWarningsAsErrors` would fail on its
  obsolete-API warnings.
- s&box compiles **ALL `.cs` under `Editor/` including subfolders** — a duplicate `.cs`
  copy anywhere in the tree = `Ambiguity between 'X' and 'X'` = silent compile fail = the
  editor keeps running the OLD assembly. (`.bak` files are fine; real `.cs` dupes are not.)
- Pre-26.12 only: renaming a library FOLDER doesn't disable it — s&box compiled any
  `Libraries/*/` with a `.sbproj`. To disable: rename the `.sbproj` (e.g. `.sbproj.disabled`).
- Never run TWO bridge copies at once: duplicate compiler-name crash at bootstrap, and both
  poll the same IPC dir (double-processed mutations).
- All scene APIs **must run on the main editor thread** — timer callbacks queue work for a
  static `[EditorEvent.Frame]` handler (works with the dock closed).

### s&box API differences (verified live — reflect before assuming)
- `SceneEditorSession.Active.Scene` = editor scene; `Game.ActiveScene` = play mode.
- `go.AddComponent<T>()` / `GetComponent<T>()` / `GetOrAddComponent<T>()`.
- `MeshCollider` does NOT exist — use `HullCollider`.
- `Rotation.Pitch()`, `.Yaw()`, `.Roll()` are **methods**, not properties.
- **`Sandbox.Connection` has NO `IsValid`** — null-check (`caller is null`). The v1.20.0
  gate caught generated code doing `.IsValid` at 3 sites. (`GameObject`/`Component`
  `.IsValid()` is a different, valid API.)
- `System.Math` / `System.MathF` COMPILE in game code on the current SDK (old "MathX only"
  rule is stale; `MathX` still fine). `Array.Clone()` is still whitelist-blocked — use
  `.ToArray()`. `GameObject.Clone()` is unrelated and fine.
- `Networking.MaxPlayers` is read-only; `Networking.IsHost` can throw when networking is
  inactive — check `Networking.IsActive` first.
- `Board2.Refresh(CancellationToken cancellation = default)` — bare `Refresh()` is legal;
  `camera.ScreenPixelToRay` is real, `GetMouseRay` is not; lights have no `Brightness` —
  intensity = `LightColor` magnitude.
- `IGameEvent`/`Dispatch()` come from `facepunch.libevents`, not base s&box.
- When in doubt: `describe_type` / `search_types` — reflection is the source of truth, the
  SDK moves between versions. Full schema also at `sbox.game/api`.

### Engine walls (work around, don't retry)
- **Undo is addon-inaccessible**: `FullUndoSnapshot` / `UndoSystem.Snapshot` are INERT on
  current builds (verified live). The practical answer is `checkpoint_scene` /
  `restore_checkpoint` (bridge_workflow) — snapshot before risky edits, roll back after.
- **Runtime `ParticleEffect` components don't render** through the bridge, cloud `.vpcf`
  won't load by logical path, and the addon can't reach a particle compiler. Author
  particles in the editor's particle editor; `spawn_vpcf` plays compiled ones.
- **`EditorScene.TakeHighResScreenshot` is gone (26.12)** — `Game.TakeHighResScreenshot(w,h)`
  captures the edited scene outside play mode.
- **`take_screenshot` is retired (v3)**: the built-in `camera_screenshot` renders a scene
  camera (Main Camera by default) and `editor_camera_screenshot` the viewport. Use
  `screenshot_from` / `screenshot_orbit` to frame a target; `capture_view` for play mode
  (it sees the RUNNING game + gizmos). All return inline PNGs.
- **Input synthesis is partial**: `drive_player`/`playtest` drive controllers and hold
  actions, but they're no substitute for a human playtest (BRIDGE_GOTCHAS #1). Custom
  controllers may ignore WishVelocity — teleport + aim + action instead.
- **One library failing to compile stops s&box loading ALL of the project's code** (game,
  every library, the bridge) — and libraries blocked at startup stay unloaded until an editor
  restart, even after the fix hotloads. Check `compile_status` / `get_compile_errors` first.
- **Never put code in the global `<engine>/addons/` folder**: since the Nov 2026 update it is
  compiled as a base project at startup; a stale v1 `sbox-bridge-addon` there hung the
  editor ("Base projects failed to compile. Can't continue.").
- **Engine-watch** (build when they ship): loopback multi-instance socket (multiplayer test
  harness — merged upstream 2026-07-02, not shipped), `MovieRecorder` record-to-clip,
  offline lipsync/viseme API. Tracked in `docs/TOOL_BACKLOG.md`.

### Legacy IPC (compatibility fallback retained)
- File IPC = `req_<id>.json`/`res_<id>.json` in `%TEMP%/sbox-bridge-ipc/`, UTF-8 **without
  BOM** (`new UTF8Encoding(false)` C# side; Node strips BOM as a safety net).
- `status.json` is a heartbeat (1 s refresh; >5 s stale = disconnected).
- Raw IPC is still the back door for driving a NEW handler when the in-session MCP server
  is a stale build: write the request file, poll for the response.

## Verified API quick-reference

```csharp
// Scene + objects
var scene = SceneEditorSession.Active?.Scene;          // editor (Game.ActiveScene in play)
var go = scene.CreateObject(true);
go.WorldPosition = new Vector3(x, y, z);
go.SetParent(parent, keepWorldPosition: true);
scene.Directory.FindByGuid(guid);  scene.Directory.FindByName("name");

// Components / models
var r = go.GetOrAddComponent<ModelRenderer>();
r.Model = Model.Load("models/dev/box.vmdl");
r.Tint = Color.Red;
go.Components.Create(typeDescription);                 // dynamic type

// Play mode / selection / save
Game.IsPlaying;
SceneEditorSession.Active.SetPlaying(scene);  SceneEditorSession.Active.StopPlaying();
SceneEditorSession.Active.Selection.Set(go);
SceneEditorSession.Active.FrameTo(go.GetBounds());
SceneEditorSession.Active.Save();

// Reflection / project
Game.TypeLibrary.GetType("ModelRenderer");  Game.TypeLibrary.GetTypes<Component>();
Project.Current.GetRootPath();  Project.Current.Config.Title;
```

## Known issues / TODO

- [ ] `add_sync_property` only annotates an existing property; `add_rpc_method` generates an
      empty stub (schemas say so honestly).
- [ ] `set_material_property` requires `MaterialOverride` set first.
- [ ] Map-edit convenience tools (`add_terrain_hill` etc.) assume `MapBuilder`/`CaveBuilder`/
      `ForestGenerator`-shaped components; `invoke_button` works anywhere.
- [ ] `is_playing.sessionPlaying` can read stale — trust `gameFlag`.
- [ ] Future compatibility decision: retire file IPC + the TS full surface only after older-engine fallback users have a migration path (lifeline stays).

## Bridge map (knowledge graph)

`docs/graph/` maps every tool → handler → docs. Consult `graph.json`/`graph.html` before
adding or changing a tool; regenerate each release (`scripts/regen-graph.ps1 -RepoRoot <repo>`
— `$PSScriptRoot` is empty under nested `powershell -File` calls, so pass it explicitly).
`graphify-out/` is the build dir and stays gitignored; the curated copy is `docs/graph/`.
