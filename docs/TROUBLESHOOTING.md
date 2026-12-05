# Troubleshooting (v3 — sbox-cli)

The known failure modes of the v3 transport (s&box's own MCP bridge, `sbox-cli`), each as **Symptom → Diagnosis → Fix**.

Companion docs:

- **[BRIDGE_GOTCHAS.md](BRIDGE_GOTCHAS.md)** — engine limitations you work *around*, not fix (input synthesis, asset shadowing, Razor transpiler quirks, whitelist errors, GPU stalls).
- The root **[TROUBLESHOOTING.md](../TROUBLESHOOTING.md)** — the legacy file-IPC transport (retained as a compatibility fallback in current source).
- **[V3-MIGRATION.md](V3-MIGRATION.md)** (what changed in v3) · **[FAQ.md](FAQ.md)** (common questions) · **[INSTALL.md](../INSTALL.md)** (setup) if you landed here before finishing setup.

---

## 1. The `sbox` server won't connect

**Symptom:** The `sbox` MCP server fails to start or shows as failed; `editor_status` never answers.

**Diagnosis:** The plugin's `sbox` server is `npx sbox-mcp-server@3.0.0 --cli`, a launcher that finds `<engine>/bin/managed/sbox-cli.exe` and runs `sbox-cli --connect` from the project folder. sbox-cli attaches to a **running editor** that has the project open — there is no port. It fails when: s&box predates sbox-cli (no `sbox-cli.exe`), the editor isn't running or has a different project open, the editor refuses MCP (**Project Settings → AI → Enable MCP Communication** off), or the server started before the editor.

**Fix:**
1. Update s&box through Steam until `<engine>/bin/managed/sbox-cli.exe` exists. If the launcher can't find the engine, set `SBOX_CLI_PATH` (or `FACEPUNCH_ENGINE`).
2. Start s&box and open your project; turn on **Project Settings → AI → Enable MCP Communication**.
3. Restart the `sbox` MCP server (`/mcp` in Claude Code) after the editor is up. `sbox-cli --list` from a shell shows which editors it can see.

---

## 2. Editor hangs at startup: "Base projects failed to compile. Can't continue."

**Symptom:** The editor never finishes loading and shows (or logs) "Base projects failed to compile. Can't continue."

**Diagnosis:** Since the November 2026 update the global `<engine>/addons/` folder is compiled as a **base project** at startup. A stale addon there — e.g. an old v1 `sbox-bridge-addon` copy — that no longer compiles stops the editor before any project loads.

**Fix:** Remove the custom folder from `<engine>/addons/` (keep only what Steam ships), then relaunch. Never put code in the global addons folder — the bridge belongs in the project's `Libraries/`.

---

## 3. Bridge tools missing from `search_tools`

**Symptom:** `search_tools` finds the native built-ins (`scene_tree`, `asset_search`, …) but no bridge tools; `list_toolsets` shows no `bridge_*` toolsets.

**Diagnosis:** The bridge's tools are `[McpTool]` methods discovered from the **claudebridge library's compiled editor assembly**. If the library isn't installed in the *open* project, or the project's code isn't compiling, the engine has nothing to discover. **One library failing to compile stops s&box loading ALL of the project's code** — game code, every library, the bridge — and libraries blocked at startup stay unloaded until an editor restart, even after the fix hotloads. (Also check location: the library must live in `<project>/Libraries/`, never the global `addons/` folder — see §2.)

**Fix:**
1. Confirm the library is installed in this project: **Editor → Library Manager** → `sboxskinsgg.claudebridge`.
2. Check for compile failures with `editor_status` (`LastCompileSucceeded` / `LastCompileErrors`) and the built-in **`compile_status`** — or the lifeline's **`get_compile_errors`**. The failing library may not be the bridge. Real example: `fish.shrimple_ragdolls` broke when `ModelPhysics.Bodies` became `NetList<Body>`; declaring its property as `IReadOnlyList<ModelPhysics.Body>` fixed it.
3. Fix the errors (or update/remove the broken library), then **restart the editor** so every library loads.

---

## 4. Editing addon `.cs` files externally doesn't recompile

**Symptom:** You copy/sync/git-checkout files under `Libraries/claudebridge/Editor/` from outside the editor, and nothing changes — old tool behavior keeps serving, and no compile output appears in the log.

**Diagnosis:** The **Libraries file-watcher is unreliable** for external edits — sometimes it recompiles, often it silently ignores the change until a restart (see [BRIDGE_GOTCHAS.md](BRIDGE_GOTCHAS.md) #9). Worse, successful compiles log *nothing* (only failures log `Compile of '<addon>' Failed:`), so a quiet log proves nothing either way.

**Fix:** The dependable loop is: sync files → **`restart_editor`** → wait for the editor to come back (~90–150 s) → verify which assembly is live via `get_bridge_status`'s `handlerCount` (or a version marker) rather than trusting silence. Note this applies specifically to the `Libraries/` editor-assembly path — project `Code/` edits via `write_file` / `create_script` still hotload normally.

---

## 5. Editor crashed or hung — every tool is dead

**Symptom:** All tools error out or the `sbox` server disconnects; the editor window is gone or frozen solid.

**Diagnosis:** sbox-cli talks to the editor process; when the editor dies, every tool behind it — native and bridge — dies too. Nothing on that connection can tell you why the editor went down.

**Fix:** Use the **lifeline** server — it runs outside the editor and keeps working when nothing else does. `read_log` tails `sbox-dev.log`; `get_compile_errors` surfaces the C# compile failure that most often explains a bad session. Diagnose, fix, relaunch the editor, then restart the `sbox` MCP server. If you never registered the lifeline:

```bash
claude mcp add sbox-lifeline -- npx -y sbox-mcp-server@3.0.0 --lifeline
```

**Relaunching from a shell:** `sbox-dev.exe -project` wants the full path to the **`.sbproj`
file**, not the project directory — the directory form fails with a blocking native dialog:

```powershell
& "C:\Program Files (x86)\Steam\steamapps\common\sbox\sbox-dev.exe" -project "C:\Users\<username>\Documents\s&box projects\mygame\mygame.sbproj"
```

---

## 6. Scene-mutating tool refused during play mode

**Symptom:** A bridge tool like `scatter_props` or `batch_set_property` throws an error saying it mutates the scene and is **refused during play mode**.

**Diagnosis:** Play mode is active. Scene-mutating bridge tools deliberately refuse while the game is running — edit-mode mutations against a live runtime scene get lost or conflict.

**Fix:** Stop play first — **`play_stop`** — then retry the call. To tweak values on live runtime objects *without* leaving play mode, use `set_runtime_property` (changes don't persist to the saved scene).

---

## 7. Tools time out, but the editor is open

**Symptom:** Calls hang and eventually time out even though the editor window is clearly up and `editor_status` answered before.

**Diagnosis:** Tools execute on the editor's **main thread**. A **modal dialog** (save prompt, popup, error/crash dialog) blocks that thread, so queued work is never picked up — sbox-cli cancels a call that waits more than 30 s for the main thread and reports the editor as blocked. Before retrying a timed-out mutation, inspect the current state: the work may have completed.

**Fix:** Bring the editor window to the foreground and **dismiss the dialog**; pending work resumes immediately. If no dialog is visible and calls still stall (screenshots especially), suspect a GPU/render stall instead — see [BRIDGE_GOTCHAS.md](BRIDGE_GOTCHAS.md) #8 (`restart_editor`; your saved scene survives).

**How to tell a modal from a crash without looking at the screen:** the lifeline's `get_bridge_status` reads the addon's `status.json`, whose heartbeat is now written from the addon's own poll thread. A modal reads as *"editor PROCESS is alive … MAIN THREAD has not ticked for N ms (`blockedBy`: main thread stalled …)"*; a crash reads as *not connected*. sbox-cli's "editor is blocked" error is the same signal from the other side. Synthetic input (`SetForegroundWindow` + `SendKeys`) generally cannot dismiss these dialogs; if you can't reach the window, kill and relaunch with the full `.sbproj` path (§5).

---

## Quick reference

| Symptom | Likely cause | Fix |
|---|---|---|
| `sbox` server won't connect | old s&box (no sbox-cli) / editor not running / MCP communication off | update s&box; open the project; **Project Settings → AI → Enable MCP Communication**; restart the server |
| "Base projects failed to compile. Can't continue." | stale code in the global `<engine>/addons/` folder | remove it; code goes in the project's `Libraries/` |
| No `bridge_*` tools in `search_tools` | library not installed, or ANY library failing to compile | Library Manager check; `compile_status` or lifeline `get_compile_errors`; fix, then restart the editor |
| External addon `.cs` edits never take effect | Libraries file-watcher unreliable ([BRIDGE_GOTCHAS.md](BRIDGE_GOTCHAS.md) #9) | sync → `restart_editor` → verify via `handlerCount` |
| Everything dead, editor crashed/hung | sbox-cli has no editor to talk to | lifeline `read_log` / `get_compile_errors` |
| "refused during play mode" | play mode active | `play_stop`, then retry |
| Timeouts with the editor open | modal dialog blocking the main thread ("editor is blocked") | dismiss the dialog; if none, see GPU stall (gotcha #8) |
