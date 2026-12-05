# Installation Guide (v3.0.0)

v3 connects Claude Code to the s&box editor through **sbox-cli**, the agent connection Facepunch ships with s&box since the November 2026 update. It serves Facepunch's built-in tools and the bridge's together over a local named pipe. The editor's old HTTP server on port 7269 is gone; if you're upgrading from v2, see **[docs/V3-MIGRATION.md](docs/V3-MIGRATION.md)**.

There is **one** correct place to install the bridge library: inside your s&box **project's** `Libraries/` folder. Never put it in s&box's global `addons/` folder: current engine builds compile that folder at startup, and an old copy there hangs the editor with "Base projects failed to compile. Can't continue."

Total setup time: ~3 minutes.

## Prerequisites

- **s&box** installed via Steam, **November 2026 update or newer** (check that `<s&box folder>/bin/managed/sbox-cli.exe` exists)
- **Claude Code** ([setup guide](https://docs.anthropic.com/en/docs/claude-code))
- An s&box **project** you intend to use the bridge with (create one in s&box first if you don't have one yet)
- **Node.js 18+** for the launcher and the lifeline (not needed if you register sbox-cli directly, Option C)

---

## Step 1 — Install the editor addon (`claudebridge`)

1. Open s&box and load your project.
2. Open **Editor → Library Manager** (this is *not* the Asset Browser — the bridge is a **Library**, not a content asset, so it won't show up there).
3. Search for **`sboxskinsgg.claudebridge`** and install it *into your project*.

It lands in `<your-project>/Libraries/` — the correct location. You can also find it in the s&box **Asset Library** on [sbox.game](https://sbox.game).

## Step 2 — Confirm AI access is on

Open **Project Settings → AI** and make sure **Enable MCP Communication** is on (it is by default). With it off, sbox-cli can't attach to the editor.

## Step 3 — Connect Claude Code

### Option A — the Claude Code plugin (recommended)

In Claude Code:

```
/plugin marketplace add LouSputthole/Sbox-Claude
/plugin install sbox-claude
```

The plugin's `.mcp.json` wires **both servers** for you — `sbox` (`npx -y sbox-mcp-server@3.0.0 --cli`, which finds s&box's sbox-cli and connects to your open editor) and `sbox-lifeline` (the editor-down diagnostics server) — plus the workflow skills (`sbox-build-feature`, `sbox-api`, `sbox-cookbook`, `sbox-scaffold-game`), the `sbox-setup` onboarding wizard, and the `sbox-game-dev` specialist agent. Skip to **Verify** below.

### Option B — manual registration with the launcher

```bash
claude mcp add sbox -- npx -y sbox-mcp-server@3 --cli
```

The launcher looks for sbox-cli via `SBOX_CLI_PATH`, then the `FACEPUNCH_ENGINE` variable the s&box launcher sets, then every Steam library.

### Option C — register sbox-cli directly (no Node)

```bash
claude mcp add sbox -- "<s&box folder>/bin/managed/sbox-cli.exe" --connect
```

Start Claude Code **from your project folder** with the editor open: sbox-cli connects to the editor that has that project open (or the only running editor). After an editor restart, restart the server (`/mcp`).

## Step 4 (optional, recommended) — Add the lifeline server

sbox-cli talks to the editor process, so when the editor crashes or hangs **every tool goes with it**. The lifeline is a slim stdio server that answers "why did the editor crash" when nothing else can — `read_log`, `get_compile_errors`, `search_docs`, `get_doc_page`, `list_doc_categories`, `run_self_test`, `get_bridge_status`:

```bash
claude mcp add sbox-lifeline -- npx -y sbox-mcp-server@3 --lifeline
```

Plugin users already have it (Option A wires it).

---

## Verify it's working

1. Start (or restart) s&box and load your project.
2. In a new Claude Code session, ask:

```
"Check the bridge status."
```

You should see the `bridge_*` toolsets discoverable next to the built-ins (Claude finds them via `search_tools`) and version 3.0.0 from `get_bridge_status`. Then try:

```
"What project is open in s&box?"
```

(`describe_project` gives one-call orientation.) If both work, you're set. If anything fails, jump to **[docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md)** — it starts with the connection and startup-hang failure modes.

### Next steps

Now that you're connected:

- **[docs/RELAUNCH.md](docs/RELAUNCH.md)** — what v2.0.0 is, why the rebuild, and what you can now build.
- **[docs/ECOSYSTEM.md](docs/ECOSYSTEM.md)** — a plain-English tour of all 28 toolsets, with example prompts.
- **[docs/AGENT-GUIDE.md](docs/AGENT-GUIDE.md)** — how an agent works the platform (the inspect → checkpoint → modify → validate → test loop).
- **[docs/FAQ.md](docs/FAQ.md)** — do my old workflows still work, can an agent modify my project, what's next.

---

## Updating

- **Editor library:** update the `claudebridge` library through the **Library Manager** (or re-install from the Asset Library). New `[McpTool]` methods hot-register within seconds of a clean compile — no re-registration needed on the Claude side.
- **Launcher + lifeline:** `npx -y sbox-mcp-server@3` fetches the latest 3.x on first use (the plugin pins the exact release).
- **sbox-cli:** ships with s&box, so it updates with the engine.
- **Plugin:** update through Claude Code's plugin manager.

---

## From source (hacking on the bridge)

For working on the bridge itself:

```powershell
# Windows
git clone https://github.com/LouSputthole/Sbox-Claude.git
cd Sbox-Claude

# Copy the addon into your project's Libraries/ (auto-detects your s&box project)
.\install.ps1
.\install.ps1 -ProjectPath "C:\path\to\your\sbox\project"   # explicit
.\install.ps1 -ListProjects                                  # show projects, then exit
.\install.ps1 -RemoveStaleAddons                             # also delete old <sbox>/addons/ installs
```

```bash
# Linux / WSL / macOS
git clone https://github.com/LouSputthole/Sbox-Claude.git
cd Sbox-Claude

./install.sh                                # auto-detect
./install.sh /path/to/your/sbox/project     # explicit
./install.sh --list                         # show projects
./install.sh --remove-stale                 # also clean old addons-folder installs
```

Running s&box under **Proton**? sbox-cli's launch modes are Windows-only in this engine build, and attaching across the Wine boundary is untested; see root [TROUBLESHOOTING.md](TROUBLESHOOTING.md) §16 for the file-IPC fallback and the `SBOX_BRIDGE_IPC_DIR` prefix path.

The addon's `[McpTool]` wrappers are discovered by the engine automatically once the library compiles — connect Claude Code exactly as in step 3. **Gotcha:** the Libraries file-watcher is unreliable for externally-edited `.cs` files — after syncing addon code, use `restart_editor` rather than expecting a hotload (see [docs/BRIDGE_GOTCHAS.md](docs/BRIDGE_GOTCHAS.md) #9).

---

## Legacy fallback — file IPC (compatibility)

The v1.x file-IPC transport and the full stdio TS server remain **compiled-in and functional** as a compatibility fallback for older engine builds. They are not registered by default. Any future retirement requires a separate compatibility decision.

If you must use the fallback:

```bash
cd sbox-mcp-server
npm install
npm run build
claude mcp add sbox -- node /full/path/to/Sbox-Claude/sbox-mcp-server/dist/index.js
```

The fallback communicates via `req_*.json` / `res_*.json` files in a shared temp directory (`<os tmpdir>/sbox-bridge-ipc`). If calls time out, the usual cause is the MCP server (Node reads `TEMP`) and the addon (C# reads `TMP`) resolving **different** temp dirs — set `SBOX_BRIDGE_IPC_DIR` on the MCP-server side to the directory the addon logs (`[SboxBridge] … IPC at <dir>`). Full legacy diagnostics live in the root [TROUBLESHOOTING.md](TROUBLESHOOTING.md).

---

## Uninstall

### Remove the MCP servers from Claude Code

```bash
claude mcp remove sbox
claude mcp remove sbox-lifeline
```

(Plugin users: uninstall the `sbox-claude` plugin instead.)

### Remove the bridge addon from your project

Delete `<your-project>/Libraries/claudebridge/` (or remove it via the Library Manager).

---

## Troubleshooting

See **[docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md)** for the current failure modes: can't connect to sbox-cli, the stale-global-addon startup hang, one broken library blocking all of them, bridge tools missing from `search_tools`, external addon edits never recompiling, editor-down diagnosis via the lifeline, play-mode refusals, and modal-dialog stalls. Engine limitations you work *around* (not fix) are in **[docs/BRIDGE_GOTCHAS.md](docs/BRIDGE_GOTCHAS.md)**.

---

## Publishing to the s&box Asset Library (maintainers only)

The bridge can be published to the s&box Asset Library so users can install it with one click from inside the editor.

### Prerequisites

1. A Steam account with s&box access
2. An organization registered on [sbox.game](https://sbox.game)

### Steps

1. Update `Org` and `Ident` in `sbox-bridge-addon/claudebridge.sbproj` to match your sbox.game organization.
2. Open the bridge as its own project in s&box editor (open the `claudebridge.sbproj` directly).
3. **Edit → Publish Project**, add a thumbnail and description, set visibility to Public, **Publish**.

The addon is then available in the in-editor Asset Library under the chosen name.
