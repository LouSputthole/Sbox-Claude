# s&box Codex Bridge

> **Build s&box games with Codex.** Describe the result; Codex can write the C#, drive the editor, wire components, playtest, and inspect screenshots.

First-party Codex distribution from [sboxskins.gg](https://sboxskins.gg), generated from the same source as the s&box Claude Bridge.

## Included

- The live s&box editor through s&box's official `sbox-cli` (Facepunch's built-in tools plus the bridge's), via the pinned `sbox-mcp-server@3.0.1 --cli` launcher.
- Optional `sbox-lifeline` diagnostics while the editor is unavailable, bundled but disabled by default.
- The `sbox-api` brain and code-grounded `sbox-cookbook`.
- Design, build/verify, playable-scaffold, setup, and focused game-development skills.
- Product license, notice, and third-party provenance inside the package.

## Prerequisites

- A current Codex release with plugin support. In Codex CLI, `codex plugin --help` must succeed and `/plugins` must open the plugin browser.
- s&box November 2026 update or newer (it ships `sbox-cli`), with the `sboxskinsgg.claudebridge` editor library installed in the project and **Project Settings → AI → Enable MCP Communication** on.
- Node.js 18 or newer, npm/npx, and npm registry access for the bundled launcher (and the optional `sbox-lifeline`). To skip Node, register `sbox-cli` directly (see MCP-only fallback).

## Install

### Rolling channel (default)

The default Git-backed install tracks the repository main branch. This is a rolling channel: marketplace upgrades fetch the latest compatible package from main.

~~~bash
codex plugin marketplace add LouSputthole/Sbox-Claude --ref main
codex plugin add sbox-codex-bridge@sboxskins
~~~

### Immutable release

After codex-v3.0.1 is published, pin that tag for a reproducible 2.3.0 install. A pinned marketplace does not advance when main changes.

~~~bash
codex plugin marketplace add LouSputthole/Sbox-Claude --ref codex-v3.0.1
codex plugin add sbox-codex-bridge@sboxskins
~~~

After adding either marketplace, you can also launch Codex, enter /plugins, select the **sboxskins.gg s&box plugins** marketplace, and install **s&box Codex Bridge** from the browser.

### Manual GitHub download

After codex-v3.0.1 is published, if the owner/repository install is unavailable, download and extract the [`codex-v3.0.1` source archive](https://github.com/LouSputthole/Sbox-Claude/archive/refs/tags/codex-v3.0.1.zip), or clone that tag. Then register the extracted repository folder and install the plugin:

```bash
codex plugin marketplace add <extracted-repo-folder>
codex plugin add sbox-codex-bridge@sboxskins
```

Then install or update the editor addon, confirm Project Settings → AI → Enable MCP Communication is on, and start a **new Codex session** from your project folder so the plugin's skills and the sbox server load. The optional lifeline remains disabled until you enable it.

## Update

### Rolling channel

If the marketplace was added with --ref main, refresh it in place and reinstall the current plugin package:

~~~bash
codex plugin marketplace upgrade sboxskins
codex plugin add sbox-codex-bridge@sboxskins
~~~

### Pinned release

A marketplace pinned to codex-v3.0.1 is immutable. To move to a later Codex release, remove the installed plugin and marketplace, then add the next published tag and reinstall:

~~~bash
codex plugin remove sbox-codex-bridge@sboxskins
codex plugin marketplace remove sboxskins
codex plugin marketplace add LouSputthole/Sbox-Claude --ref <next-codex-release-tag>
codex plugin add sbox-codex-bridge@sboxskins
~~~

### Manual archive

For a manual archive installation, remove the old local marketplace, download and extract the new immutable release archive, then register that new extracted repository folder and reinstall:

```bash
codex plugin remove sbox-codex-bridge@sboxskins
codex plugin marketplace remove sboxskins
codex plugin marketplace add <new-extracted-repo-folder>
codex plugin add sbox-codex-bridge@sboxskins
```

Update the bridge in your s&box project as well (pull the repository and run `install.ps1` / `install.sh` again), then start a new Codex session.

## Uninstall

```bash
codex plugin remove sbox-codex-bridge@sboxskins
```

If you no longer use anything from the sboxskins marketplace, remove that marketplace too:

```bash
codex plugin marketplace remove sboxskins
```

Removing the Codex plugin does not remove the bridge from an s&box project. Delete `<your-project>/Editor/ClaudeBridge/` separately when you no longer need it.

## Enable lifeline diagnostics (optional)

The bundled `sbox-lifeline` server is disabled by default. Enable it in Codex's MCP settings when you want log and compile diagnostics to remain available while the editor is down, then start a new Codex session. Enabling it requires Node.js 18 or newer, npm/npx, and network access to fetch the pinned package on first use.

If your Codex surface cannot toggle a plugin-provided MCP server, register the same pinned server as a user-level fallback:

```bash
codex mcp add sbox-lifeline -- npx -y sbox-mcp-server@3.0.1 --lifeline
```

Remove that user-level fallback separately when you no longer need it:

```bash
codex mcp remove sbox-lifeline
```

## MCP-only fallback

If you want the live editor tools without the bundled skills:

```bash
codex mcp add sbox -- npx -y sbox-mcp-server@3.0.1 --cli
# or without Node:
codex mcp add sbox -- "<s&box folder>/bin/managed/sbox-cli.exe" --connect
```

Start Codex from your project folder with the editor open: sbox-cli connects to the editor that has that project open.

Optionally add editor-down diagnostics; this separate lifeline command requires Node.js, npm/npx, and registry access:

```bash
codex mcp add sbox-lifeline -- npx -y sbox-mcp-server@3.0.1 --lifeline
```

## Editor addon (required)

1. s&box 26.12 removed the Library Manager and stopped compiling `Libraries/`. Clone https://github.com/LouSputthole/Sbox-Claude and run `install.ps1` (Windows) or `install.sh` with your project path; it copies the bridge into `<your-project>/Editor/ClaudeBridge/`.
2. In **Project Settings → AI**, confirm **Enable MCP Communication** is on (default). Never install the bridge in s&box's global `addons/` folder: an old copy there hangs the editor at startup.
3. Start a new Codex session and ask: **"Use $sbox-setup to check the bridge and orient me."**

## Verify

- `codex plugin list` shows `sbox-codex-bridge@sboxskins` installed.
- A new session exposes the bundled s&box skills.
- `mcp__sbox__search_tools` answers, and a wrapped `get_bridge_status` call reports the addon compiled and connected.
- A visual smoke test returns an inline image from `capture_view` or `screenshot_orbit`.

## Development

Do not hand-edit this generated directory. Update `plugins/sbox-claude/` or the generator's explicit Codex transforms, then run `node scripts/gen-codex-plugin.mjs` and `node scripts/gen-codex-plugin.mjs --check`.

## License

Source-available. See the bundled [LICENSE](LICENSE), [NOTICE](NOTICE), and [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md). "s&box Codex Bridge" / "sboxskins.gg" are reserved marks.

<!-- Generated by scripts/gen-codex-plugin.mjs from plugins/sbox-claude/. Do not hand-edit. -->
