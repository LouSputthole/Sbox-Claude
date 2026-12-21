# Claude Bridge for s&box 3.0, now built on s&box's own AI tools

**MAJOR UPDATE · Rebuilt for the new official s&box CLI**

**Build s&box games by talking to Claude, Codex, or any AI.**

In November, Facepunch shipped **sbox-cli**: an official way for AI agents to drive the s&box editor. Claude Bridge 3.0 is rebuilt to run on top of it. One connection now gives your AI **374 tools**: Facepunch's 131 built-ins (scene editing with real undo, Hammer, AnimGraph, performance profiling, UI inspection) plus **243 game-building tools across 28 toolsets** that only the bridge has. And it comes with the part no tool list has: **a brain trained on 51 shipped s&box games.**

You describe what you want; the AI builds it, screenshots it, checks it, and fixes it.

📖 Full docs, guides & changelog: sboxskins.gg/claudebridge, setup · changelog · troubleshooting · FAQ

📬 Feedback & bugs: sboxskins@gmail.com or GitHub Issues

---

## 🤔 s&box has its own AI CLI now. Why the bridge?

Facepunch's sbox-cli is great, and the bridge now uses it as its foundation. It gives an AI hands inside the editor: create objects, set components, open maps, take a screenshot. The bridge gives it **the know-how to make a game**. Here's what you get on top of the official CLI:

    🧠 The brain. sbox-cookbook is a recipe library mined from 51 real, shipped, open-source s&box games: genre playbooks, system how-tos (inventory, economy, saves, shops, progression, rounds, multiplayer), and engine references. The official CLI ships tools, not game design. With the cookbook, the AI builds a save system the way shipped games do instead of guessing.
    🏗️ 40+ compile-verified game systems in one call. Player controllers, health, inventory, currency wallets, shops, save slots, signed saves, round state machines, loot tables, leaderboards, achievements, NPC brains, dialogue, cutscenes, vehicles. Each generator's output is compiled against the live engine before it ships.
    🔍 Checks the engine doesn't do. networking_lint, inspect_networked_object, razor_lint, sandbox_lint, scene_validate, save_inspect, find_broken_references, validate_project. The AI catches desyncs, whitelist errors, and broken references before you hit Play.
    🎮 Real playtesting. A scripted playtest harness with in-frame assertions, drive_player to steer the actual character, and start_multiplayer_test, which boots real second clients into a private lobby and tracks who joined.
    📸 Eyes that frame the shot. Auto-framed, orbit, top-down, and play-mode screenshots, camera bookmarks, and before/after comparison sets, not just "the main camera".
    ⏪ Scene checkpoints. Snapshot the whole scene before a risky change and roll it all back. That covers the edits editor undo doesn't (code-driven changes, generators, bulk scripts).
    🌍 World building. Terrain sculpting, forests, caves, trails, water, prop scatter, and placement plans with dry-run previews.
    🎬 Cinematics. Record real gameplay to .movie clips, bake cutscenes from a shot list, killcams, and NPCs that speak with lip-sync.
    🛟 The lifeline. When the editor crashes or hangs, the official CLI goes down with it. The bridge's lifeline still reads the log and the compile errors, so the AI can tell you why. (This exact thing diagnosed the November update hang.)
    ✂️ No duplicates. Where Facepunch's built-in does a job as well or better, we retired ours (30 tools), so your AI always has one obvious tool per job, and basic edits get the editor's real undo.

---

## 🆕 Codex too, same bridge, second brain-carrier

The **s&box Codex Bridge** brings the whole experience to **OpenAI Codex**: the same tools, the same cookbook brain, the same API knowledge and screenshot-verify workflow, generated from the Claude plugin by the same scripts, so the two can never drift.

    codex plugin marketplace add LouSputthole/Sbox-Claude --ref codex-v3.0.0
    codex plugin add sbox-codex-bridge@sboxskins

And because the tools live in the editor and are served by s&box's own sbox-cli, **any MCP client** can use them.

---

## ⚡ Start here: the one-command plugin (recommended)

If you use Claude Code, install the plugin first. It's the whole experience in one shot:

    /plugin marketplace add LouSputthole/Sbox-Claude, registers the repo as a plugin source
    /plugin install sbox-claude, installs the plugin
    Restart Claude Code (or run /reload-plugins)

That single install gives you:

    The brain, sbox-cookbook, a code-grounded recipe library of how real s&box games are built (the #1 reason to use this, see below).
    A specialist agent tuned to build games with the bridge, it knows the workflow, the gotchas, and when to reach for the cookbook.
    The screenshot workflow skill, codifies the build → screenshot → verify → fix loop so the AI isn't building blind.
    The connection, done for you: the plugin finds s&box's sbox-cli on your machine (any Steam library) and connects to your open editor, plus the lifeline for editor-down diagnostics. No paths to configure.
    Onboarding, on first connect it checks s&box, the AI setting, and the bridge library, then suggests a first move.

You still install the s&box addon from this page (see Install below).

---
## 🧠 The brain: build like a real s&box game, not a guess

This is the headline feature, so it gets its own section.

The hardest part of building an s&box game with an AI isn't typing C#, it's knowing the right pattern. How do shipped games actually structure an inventory? Where does the money live so a client can't forge it? How do they sign and version a save file? How does a tycoon tick offline earnings? Get those wrong and you get something that compiles but desyncs, dupes currency, or corrupts saves the first time you change a balance number.

**sbox-cookbook** is a massive, code-grounded knowledge base that answers exactly those questions, built by mining **51 real, shipped, open-source s&box games** plus the modern engine repos, then distilling them into recipes that cite real source you can open: **11 engine references, 18 system how-tos, and 20 genre playbooks**. It's a router: ask "how do I build a tycoon / an inventory / a save system?" and it loads the grounded how-to for that problem.

What it knows, with proven patterns from real games:

    Genre playbooks, tycoon / idle, shopkeeper / management, deathmatch / arena, platformer / obstacle course, survival / horror, card-battler, gacha / dungeon-crawler, social-hub, document / inspection sim, puzzle, sandbox / voxel, vehicles, roleplay, and more. Each gives you the system stack to compose, a build order, and how real games did it.
    Game systems, inventory, economy / currency, shop / vendor / trading, save / persistence, progression / upgrades / prestige, gacha / loot tables, leaderboards, idle / offline earnings, building & placement, crafting, dialogue, round / match flow, spawning & waves, anti-cheat.
    Engine fundamentals, networking & authority, architecture, player controller, Razor UI, weapons / combat, input, physics & traces, component lifecycle, world-gen & rendering, performance & threading, data assets.

And it carries the cross-cutting laws that bite every system, authority gating (mutating synced state on a proxy silently rolls back), why money/health/score must be host-authoritative, the request → apply → confirm shape for RPCs, save sanitize-and-clamp-on-load, hotload-safe singletons. The kind of thing you only learn by shipping.

This is why you use the plugin. The brain turns "the AI writes plausible C#" into "the AI builds it the way a shipped game would."

---

## How it works

You describe what you want. The AI does the work.

    You: "Make a player controller with WASD, mouse look, double-jump, and a flashlight."
    Claude: writes the script, adds the component, wires the input, sets up the spotlight, then aims a camera, screenshots it, sees the PNG right in the tool result, and checks its own work.

    You: "Build me an inventory system with a hotbar."
    Claude: opens the cookbook's inventory recipe, builds it the way real games do (host-authoritative items, networked, drag-and-drop UI), then runs networking_lint and inspect_networked_object to confirm it actually replicates.

    You: "Does my game actually work with two players?"
    Claude: runs start_multiplayer_test, a REAL second game client boots, joins a private hidden lobby, and plays in your session while the AI watches both sides. (New in v2.2.0.)

✅ **Great at**: coding game systems through conversation. Player controllers, NPC behavior, networking & multiplayer, UI panels, sound events, prefab wiring, runtime game logic, custom components, drivable vehicles, cutscenes and killcams. With the brain in the loop, it builds inventories, economies, save systems, shops, progression, and whole genre loops the way shipped games do, clean, working s&box C#, iterating from your feedback.

🟡 **Serviceable at**: map building. Terrain sculpting, forest/cave/trail generation, prop scatter. The AI can aim a camera and see its own screenshots inline, so it's no longer building blind, but final visual polish still wants your eyes. (Same honesty applies to vehicle feel: the generated car compiles and drives, but handling taste is a human's call, that's what the tuning presets are for.)

---

## What's new

### v3.0.0, built on s&box's official CLI

    Runs on sbox-cli. s&box's November update replaced the editor's old built-in MCP server (port 7269) with sbox-cli, Facepunch's official agent bridge. The bridge's tools now ride that connection. The plugin finds sbox-cli for you and connects to your open editor.
    One connection, 374 tools. Facepunch's 131 built-ins (scene editing with undo, Hammer, AnimGraph, perf, UI inspection, packages, run_csharp) plus the bridge's 243 game-building tools, all found through search_tools.
    30 duplicates retired. Where a built-in now matches or beats a bridge tool (create/delete/move objects, set components, asset search, play/stop, console, profiler, raycast, main-camera screenshot), we removed ours so the AI picks the one with undo. Every retired name maps to its replacement in the docs.
    Skills rewritten for two layers. The cookbook, build-feature, scaffold, API and setup skills now teach "native tools for the basics, bridge tools for building the game", with Facepunch's conventions baked in.
    Smarter status. get_bridge_status now asks sbox-cli which editors are running and explains the #1 new failure: one library that fails to compile stops s&box loading every library in the project, the bridge included.
    Update-day lessons, built in. Setup checks for a stale addon in s&box's global addons folder (it now hangs the editor at startup) and for the AI setting in Project Settings.

### v2.3.0, know when your code is live, an editor that can't play dead, and tougher IPC

    Hotload you can trust, trigger_hotload and get_bridge_status now fingerprint the live game assembly, including s&box fast hotloads (method-body edits that swap code without a full reload). No more running stale code, no more needless editor restarts.
    Frozen is not crashed, a modal dialog blocking the editor now reads as "process alive, main thread blocked" instead of looking like a dead editor.
    File IPC that doesn't lose things, requests are claimed and only removed after the response is written, replayed requests are ignored, a protocol handshake refuses mismatched versions in plain English, and no transport error is swallowed silently.
    Plan before you place, dry-run placement plans for scatter, path, and grid with exact commit receipts, plus model geometry inspection, camera bookmarks, compared multi-view captures, and top-down orthographic shots. All live-verified.
    Assets land where the runtime loads them, sounds, materials, and prefabs resolve under Assets/, and a just-rewritten prefab instantiates fresh instead of from a stale cache.
    Quality of life, compact namesOnly scene trees, find_objects tells you when a list is truncated, Terrain landmines are refused, and read_log auto-detects the log on Linux and macOS.

### v2.2.0, arguments that just work, multiplayer that tells the truth, and Codex

    Rotation & vector arguments just work, structured args the native MCP gate stringifies are now unwrapped everywhere: comma strings, arrays, and objects all parse on every creation, transform, camera, and placement path. The single most-hit paper cut of the native era is gone.
    The multiplayer test harness is LIVE, start_multiplayer_test boots real sbox.exe clients into a private, hidden lobby; multiplayer_test_status tracks connections and client processes truthfully (dead clients report dead); stop_multiplayer_test cleans up. Capacity checks, overlapping-run prevention, failed-start rollback. Your AI can now verify multiplayer with a real second player.
    NOW with Codex, the first public s&box Codex Bridge ships from the same repo (see the section up top).
    Prefab [Property] values documented as authoritative over code defaults, tune the prefab, not the constant.

### v2.1.0 "Action!", +30 tools: the cinematic wave

    Gameplay recording, record_gameplay_clip / stop_gameplay_recording capture real play-mode gameplay to .movie clips you can replay in-engine; record_playtest runs a scripted playtest AND records it, so a failing test arrives with replayable footage.
    Cutscenes without the dock, author_movie_clip bakes a declarative shot list (holds, blends, FOV) into a dock-loadable .movie in milliseconds; create_killcam is a real rolling-buffer killcam with chase-cam takeover.
    NPCs that speak, generate_lipsync_dialogue: dialogue lines + positional TTS + data-driven mouth animation from the live viseme stream; add_tts_voice gives any NPC a synthesized voice with zero recorded VO.
    Camera feel, create_camera_effects wraps the engine's new built-in shake / punch / tilt with distance-falloff presets.
    Economy & meta depth, audited currency ledgers, geometric idle economies, tamper-evident signed saves, roguelite meta-progression, data-asset loot tables, achievements, Elo ratings, speedrun leaderboards, map-vote flow, needs / utility-AI / schedule brains, water volumes, render-target cameras, day-night sun.

### v2.0.0 "Native", the bridge moves into the editor

s&box ships a native editor MCP server (on by default, Editor → Preferences → MCP Server, local port 7269), and the bridge's full tool surface runs on it, auto-discovered by the engine as [McpTool] methods. Streamable HTTP replaces file polling. No Node.js on the main path. Tool names unchanged from v1.x.

    Inline screenshots, take_screenshot / capture_view / screenshot_from / screenshot_orbit return the PNG inside the tool result. The AI sees the image directly; no temp-file path to read back.
    Live tool discovery, search_tools, list_toolsets / describe_toolset, call_tool / call_tools (batch). Hotload = live re-registration.
    Permission-free reads, 57 read-only tools carry the [McpTool.ReadOnly] hint.
    Real error semantics, failures are actual thrown tool errors, not { error } payloads buried inside a success.
    Scene checkpoints, the agent-side undo, checkpoint_scene / restore_checkpoint / list_checkpoints snapshot and roll back the whole scene.
    Real prefabs, dry-run batch ops, orientation tools (describe_project / describe_scene), broken-reference scans, the vehicles toolset, playtest_abort.
    The lifeline, the old stdio server survives in one slim role: editor-down diagnostics (read_log, get_compile_errors, docs search, self-test) that keep answering when the editor crashes and takes the native server with it. The only piece that needs Node.js.

Earlier releases (the short version): v1.20 "Director's Cut" (+19 tools, MovieMaker playback, cutscene / dialogue scaffolds, networking correctness primitives, interaction & carry, loot & economy, UI feedback) · v1.18 (LipSync + top-demand scaffolds) · v1.9–1.12 (the era the bridge grew its brain and its conscience: the cookbook, the inspection & validation suite, the lint family, the most-demanded system scaffolds, and CI gates).

Full release-by-release history: sboxskins.gg/claudebridge/changelog.

---

## What the bridge adds (243 tools · 28 toolsets, on top of s&box's 131 built-ins)

Scene & GameObjects, the basics (create, move, parent, delete, set components) now use s&box's built-in tools, which record real editor undo. The bridge adds one-call scene orientation (describe_scene) and project orientation (describe_project), objects-near-a-point, bounds and distance queries, duplicate / grid-duplicate / align / distribute / snap-to-ground, and model-geometry inspection before placement.

Scene checkpoints, the agent-side undo, checkpoint_scene snapshots every root object before a risky change; restore_checkpoint rolls the whole scene back; list_checkpoints browses them. Checkpoint, batch-edit 40 props, hate it, roll back.

Batch operations, batch_set_property / batch_delete / batch_add_component / batch_reparent work across many objects in one call, each with dryRun: true validation that reports what would happen before anything is applied.

Scripts & templates, write / edit / hotload C#; one-shot scaffolds for player controllers, NPC AI, game managers, trigger zones, networked players, and lobby managers.

Components, add or configure any of s&box's components; read/write typed properties (Model, Material, Color, Vector3, Angles…); assign models, materials, and prefab references; call methods and editor [Button]s.

Multiplayer testing, NEW, start_multiplayer_test boots real sbox.exe clients into a private hidden lobby and joins them to your session; multiplayer_test_status tracks connections and processes truthfully; stop_multiplayer_test cleans up. Plus the full networking codegen family: sync properties, RPCs (broadcast / host / targeted), lobby config, host-migration recovery, validated + rate-limited host actions.

Vehicles, create_vehicle_controller turns any rigidbody prop into a raycast car (4-corner suspension, drift-capable grip, built-in driver seat); tune_vehicle applies arcade / drift / offroad / race presets; plus standalone seats and a physgun-style grab tool.

Physics, rigidbodies; box / sphere / capsule / hull colliders; fixed / spring / hinge / slider joints; and sphere/box volume overlap queries (raycasts use the built-in scene_trace).

Lighting & atmosphere, lights, fog, post-processing, skyboxes, reflection probes (+ bake), day-night sun arcs, render-target cameras (CCTV / mirrors), and one-call mood presets: Horror Night · Foggy Dawn · Warm Interior · Overcast.

Characters, spawn, dress, and pose Citizens; hold types; sit / crouch; equip props to bones; aim gaze; add ragdolls; set facial expressions; drive AnimationGraph params, play named animations, wire LipSync, and now full TTS dialogue with moving mouths (generate_lipsync_dialogue, add_tts_voice).

Cinematics & recording, record real gameplay to .movie clips and replay it; bake cutscenes from a shot list without touching the Movie Maker dock; rolling-buffer killcams; scripted-playtest-plus-recording in one call; camera shake / punch / tilt presets; flickering lights, floating combat text, combo meters, nametags.

Scene layout & environment, snap-to-ground, align, distribute, grid-duplicate, measure; seeded prop scatter, transform randomization, grouping; placement plans with dry-run previews.

Terrain & world-gen, heightmap sculpt brushes (raise / lower / flatten / smooth), hills / clearings / trails, cave paths, forest POIs & density painting, path placement, water volumes.

Navigation, bake the scene navmesh and query walkable paths.

UI & audio, Razor UI components, screen + world panels, BuildHash auto-fixer (add_panel_buildhash); sound events, assignment, and in-editor preview.

Inspection & validation, see exactly what replicates (inspect_networked_object), lint for multiplayer footguns (networking_lint), catch scene-setup mistakes (scene_validate), scan for broken references scene-wide and file-wide (find_broken_references), catch C# whitelist and Razor transpiler footguns before the compiler does (sandbox_lint / razor_lint), read/diff save files (save_inspect), and read services/leaderboards (services_query). The AI verifies multiplayer, saves, and scenes instead of hoping.

Prefabs, real ones, create_prefab writes the full engine serialization (every component, every child); instantiate_prefab truly recreates the tree with GUID remap so repeat instantiations never collide; get_prefab_info returns a structured tree summary.

Self-verify & diagnostics, screenshots arrive inline as images (capture_view for the running game, screenshot_from to auto-frame any object, screenshot_orbit returns every angle in one call, capture_topdown for layouts); camera bookmarks and visual baselines for before/after comparisons; detect your installed libraries; run console commands; restart the editor itself (restart_editor). Via the optional lifeline, the AI reads its own logs and compile errors even when the editor has crashed.

Debug & playtest, draw debug shapes that render in editor and play; pause / slow-mo / fast-forward the running game; read live performance counters. Verify a playable loop with playtest, a scripted gameplay sequence (move / look / action / jump / set / wait / capture / assert) run in play mode that asserts results in-frame, playtest_status for the pass/fail transcript, and playtest_abort to stop a wrong run immediately with input state restored.

Docs & live API search, the AI inspects the real loaded SDK by live reflection (describe_type / search_types / get_method_signature, every type, method, and property the editor actually has), and via the lifeline searches the official s&box docs pulled straight from Facepunch's GitHub. So it works from the current API and real docs instead of stale guesses, a big reason the generated C# actually compiles.

Publishing, validate the project, configure settings, set thumbnails.

---

## Using the plugin

Once it's installed and connected, you just talk to Claude in your project folder, there are no commands to memorize. A few ways to drive it:

1. Describe what you want. Plain English; Claude writes the C#, wires it up, and checks its own work:

    "Add a double-jump and a sprint with a stamina bar."
    "Make the campfire flicker and cast warm light at night."
    "Spawn 5 patrolling guards that chase the player on sight."

2. Ask for whole systems by name, this is where the cookbook brain kicks in and builds it the way shipped games do:

    "Build me a host-authoritative shop with a currency wallet."
    "Give me a save system with autosave and versioned saves."
    "Add an inventory with a hotbar and drag-and-drop."

3. Let it verify itself. For anything visual, Claude aims a camera, screenshots it, the PNG arrives inline in the tool result, and fixes the angle/lighting before showing you. For multiplayer it runs networking_lint + inspect_networked_object, and now boots a real second client with start_multiplayer_test. You don't have to ask, the sbox-build-feature skill enforces the build → screenshot → verify → fix loop automatically.

4. Hand off big tasks to the specialist agent. For a self-contained feature, point Claude at the bundled agent:

    "Use the sbox-game-dev agent to build a wave-survival mode with a round timer, escalating spawns, and a HUD."

What the plugins bundle (Claude Code and Codex both):

sbox-cookbook | The brain, proven patterns from 51 shipped games: genre playbooks, system how-tos, engine references
sbox-api | Correct s&box C#, Unity→s&box translation, the rules; stops Unity-pattern hallucination
sbox-build-feature | The screenshot-driven build → verify → fix workflow
sbox-scaffold-game | Turns one ask into a playable first-person starter scene
sbox-setup | Onboarding, verifies the bridge, detects your libraries, suggests a first move
sbox-game-dev agent | A specialist sub-agent for self-contained game-dev tasks
MCP config | Connects to s&box's sbox-cli (found automatically) + the lifeline

You can also invoke any skill explicitly, e.g. /sbox-claude:sbox-build-feature.

---

## Full tool list

243 bridge tools across 28 bridge_* toolsets. Agents browse them live with list_toolsets / describe_toolset and find individual tools with search_tools, right next to s&box's built-ins.

bridge_asset (2), copy_asset_with_dependencies, inspect_model_geometry

bridge_audio (5), add_tts_voice, assign_sound, create_sound_event, list_sounds, play_sound_preview

bridge_batch (4), batch_add_component, batch_delete, batch_reparent, batch_set_property

bridge_character (12), add_lipsync, add_ragdoll, dress_citizen, equip_model, list_animations, play_animation, pose_citizen, set_animgraph_param, set_bodygroup, set_expression, set_look_at, spawn_citizen

bridge_component (5), invoke_button, invoke_method, list_available_components, list_component_buttons, set_component_reference

bridge_debug (9), debug_clear, debug_draw_box, debug_draw_line, debug_draw_ray, debug_draw_sphere, frame_camera, get_bridge_status, restart_editor, set_time_scale

bridge_discovery (5), describe_type, find_in_project, get_method_signature, list_libraries, search_types

bridge_gameobject (17), align_objects, commit_placement_plan, distribute_objects, duplicate_gameobject, find_objects_near, focus_object, get_bounds, get_tags, grid_duplicate, group_objects, measure_distance, randomize_transforms, replace_model, scatter_props, set_tags, set_tint, snap_to_ground

bridge_material (4), assign_material, assign_model, create_material, set_material_property

bridge_moviemaker (10), add_movie_player, author_movie_clip, create_killcam, gameplay_recording_status, list_movies, play_movie, record_gameplay_clip, record_playtest, stop_gameplay_recording, stop_movie

bridge_navigation (2), bake_navmesh, get_navmesh_path

bridge_networking (16), add_host_migration_recovery, add_network_helper, add_rpc_method, add_sync_property, add_targeted_rpc, configure_network, create_host_rpc_action, create_lobby_manager, create_local_player_resolver, create_network_events, create_networked_player, multiplayer_test_status, network_spawn, set_ownership, start_multiplayer_test, stop_multiplayer_test

bridge_npc (7), assign_patrol_route, create_npc_brain, create_npc_schedule_brain, create_npc_spawner, create_utility_ai, place_patrol_route, simulate_npc_perception

bridge_physics (4), add_collider, add_joint, add_physics, physics_overlap

bridge_playmode (2), get_runtime_property, set_runtime_property

bridge_playtest (6), drive_player, drive_player_status, playtest, playtest_abort, playtest_status, simulate_input

bridge_prefab (5), create_prefab, get_prefab_info, instantiate_prefab, list_prefabs, set_prefab_ref

bridge_project (13), create_script, delete_script, describe_project, edit_script, ensure_input_action, get_project_config, get_project_info, list_project_files, read_file, set_project_config, set_project_thumbnail, trigger_hotload, write_file

bridge_scaffold_gameplay (43), add_achievement_trigger, add_interaction_prompt, add_interaction_station, add_leaderboard_stat, add_steam_stat_currency, create_achievement_set, create_carry_system, create_currency_account, create_currency_pickup, create_day_night_clock, create_economy_wallet, create_elo_rating_system, create_event_bus, create_event_director, create_gacha_drop_table, create_game_manager, create_health_system, create_hold_to_confirm, create_idle_economy, create_idle_income, create_interactable, create_inventory, create_leaderboard_panel, create_loot_table_resource, create_meta_progression, create_needs_system, create_npc_controller, create_objective_system, create_offline_progress, create_pickup, create_placement_mode, create_player_controller, create_round_phase_machine, create_round_state_machine, create_save_slots, create_save_system, create_signed_save, create_speedrun_leaderboard, create_stat_modifier_system, create_team_assigner, create_trigger_zone, create_weighted_loot_table, scaffold_map_vote_flow

bridge_scaffold_polish (11), add_flicker_light, create_camera_effects, create_camera_shake, create_combo_meter, create_cutscene_director, create_dialogue_system, create_floating_combat_text, create_proxy_nametag, create_round_timer_hud, create_worldpanel_ui, generate_lipsync_dialogue

bridge_scene (2), create_scene, describe_scene

bridge_screenshot (8), capture_camera_set, capture_topdown, capture_view, delete_camera_bookmark, list_camera_bookmarks, save_camera_bookmark, screenshot_from, screenshot_orbit

bridge_ui (4), add_panel_buildhash, add_screen_panel, add_world_panel, create_razor_ui

bridge_validation (9), find_broken_references, inspect_networked_object, networking_lint, razor_lint, sandbox_lint, save_inspect, scene_validate, services_query, validate_project

bridge_vehicle (4), create_physics_grab_tool, create_seat_system, create_vehicle_controller, tune_vehicle

bridge_visuals (15), add_beam, add_daynight_sun, add_envmap_probe, add_light, add_post_process, add_render_target_camera, add_trail, apply_atmosphere, apply_post_fx_look, bake_reflections, create_particle_effect, set_fog, set_skybox, spawn_particle, spawn_vpcf

bridge_workflow (3), checkpoint_scene, list_checkpoints, restore_checkpoint

bridge_world (16), add_cave_waypoint, add_forest_poi, add_forest_trail, add_terrain_clearing, add_terrain_hill, add_terrain_trail, add_water_body, build_terrain_mesh, clear_cave_path, clear_forest_pois, clear_terrain_features, paint_forest_density, place_along_path, raycast_terrain, sculpt_terrain, set_forest_seed

Retired in 3.0 because a built-in does the job (use the built-in instead): add_component_to_new_object → create_game_object (components), add_component_with_properties → add_component (properties), console_run → console_command, create_gameobject → create_game_object, delete_gameobject → delete_game_object, find_objects → find_game_objects, get_all_properties → get_game_object (includeComponentProperties), get_asset_info → asset_info, get_network_status → network_status, get_package_details → get_package, get_profiler_stats → perf_overview, get_property → get_game_object (includeComponentProperties), get_scene_hierarchy → scene_tree, get_selected_objects → get_selection, install_asset → install_package, is_playing → editor_status (IsPlaying), list_asset_library → find_packages, load_scene → open_scene, raycast → scene_trace, recompile_asset → asset_compile, rename_gameobject → set_game_object (name), search_assets → asset_search, select_object → set_selection, set_enabled → set_game_object (enabled), set_parent → set_game_object (parent), set_property → set_component, set_transform → set_game_object (position/angles/scale), start_play → play_start, stop_play → play_stop, take_screenshot → camera_screenshot / editor_camera_screenshot.

---

## Under the hood

    Two layers, one connection. s&box's own sbox-cli talks to your open editor over a local named pipe (no network port at all) and serves every tool the editor knows: Facepunch's built-ins and the bridge's. Everything stays 100% on your machine.
    The bridge is a C# editor library whose 243 tools are [McpTool] static methods the engine discovers on its own, grouped into 28 described bridge_* toolsets. Every call runs on the main editor thread (required for scene APIs).
    Hotload = live re-registration, a new tool appears in search_tools seconds after a clean compile.
    Self-verifying, the AI sees its screenshots inline, reads its own logs and compile errors, and lints networking and inspects what replicates, so it closes the build-and-check loop instead of hoping.
    Play-mode-safe & path-safe, scene edits are refused during play mode with a clear error; file ops are confined to your project.
    Library-aware, detects the addons already in your project and builds on them.
    The lifeline, a slim Node.js stdio server for editor-down diagnostics; sbox-cli goes down with the editor, the lifeline doesn't.
    The launcher, npx sbox-mcp-server --cli finds sbox-cli (FACEPUNCH_ENGINE, then every Steam library, or SBOX_CLI_PATH) and hands the connection straight to it.

---

## Install

Two pieces: the library (runs inside s&box and adds the bridge tools) and a connection from your AI. You need s&box's November 2026 update or newer.

**1. Install the library, everyone**

Click Install on this Asset Library page. s&box drops it into your project's Libraries/ automatically. Leave Project Settings → AI → Enable MCP Communication on (it's on by default).

**2. Connect your AI, pick one**

Method A, Claude Code plugin (recommended). Use the one-command plugin at the top of this page (/plugin install sbox-claude, after /plugin marketplace add LouSputthole/Sbox-Claude). It connects to sbox-cli and the lifeline for you, and bundles the cookbook brain, the specialist agent, the screenshot workflow skill, and onboarding.

Method B, Codex plugin. Same experience for OpenAI Codex:

    codex plugin marketplace add LouSputthole/Sbox-Claude --ref codex-v3.0.0
    codex plugin add sbox-codex-bridge@sboxskins

Method C, manual / any MCP client. Point your client at s&box's own CLI, either directly:

    claude mcp add sbox -- "<s&box folder>/bin/managed/sbox-cli.exe" --connect

or through our launcher, which finds the s&box folder for you (needs Node.js 18+):

    claude mcp add sbox -- npx -y sbox-mcp-server@3.0.1 --cli

Recommended, add the lifeline, the editor-down diagnostics server:

    claude mcp add sbox-lifeline -- npx -y sbox-mcp-server@3.0.1 --lifeline

Start your AI from your project folder with the editor open: sbox-cli connects to the editor that has that project open.

**3. Verify**

Ask your AI to run search_tools for "bridge" or to "describe the project" (describe_project). You want the bridge_* toolsets listed and a sensible project summary back. Then try:

    "Create a cube at 0, 0, 100 with a box model."
    "Make me a drivable car." (watch it build, seat, and tune one)
    "Build me a host-authoritative currency system." (watch it reach for the cookbook)
    "Test my game with a second player." (watch a real client boot and join)

---

## Architecture

Claude Code / Codex ◄──stdio──► sbox-cli ◄──named pipe──► s&box editor ──► [McpTool] registry
                                (ships with s&box)          (your open project)   │
                                                                                  ├─ Facepunch built-ins (131)
                                                                                  └─ Claude Bridge library (243)
                                                                                        │
                                                                                        ▼
                                                                            bridge handlers (C#, main thread)

Claude Code ◄──stdio──► sbox-mcp-server --lifeline ──► reads the editor log + docs directly (works with the editor down)

Entirely local: the pipe is per-user and the CLI checks that it's really talking to your editor's process.

---

## Troubleshooting

Full guide: sboxskins.gg/claudebridge/troubleshooting.

**The AI can't connect.** Make sure the editor is open on the project you started your AI in, and that Project Settings → AI → Enable MCP Communication is on. Restart the sbox MCP server (/mcp in Claude Code) after the editor restarts. Old configs that point at http://127.0.0.1:7269/mcp no longer work: that server was removed in s&box's November update. Switch to the plugin or Method C above.

**The bridge_* tools are missing from search_tools.** The library didn't load. Ask the AI for get_compile_errors (lifeline). On current s&box, ONE library in your project failing to compile stops s&box loading all of them, the bridge included, until you restart the editor. Fix the failing library, then restart.

**The editor hangs at startup ("Base projects failed to compile").** Look in your s&box install's addons folder for an old copy of the bridge (sbox-bridge-addon) and move it out. The bridge belongs in your project's Libraries/ only.

## Updating

    Library: reinstall from the Asset Library when a new version drops.
    Plugin: /plugin marketplace update sbox-claude, then restart Claude Code. The plugin pins the matching sbox-mcp-server version, so the launcher and library always agree.
    Codex: marketplaces pinned to a codex-v* tag are immutable, remove and re-add the next tag to upgrade.

## Compatibility

s&box November 2026 update or newer (sbox-cli ships with the engine) · Windows (Linux and macOS can connect to a running editor; launching is Windows-only in this engine build) · Claude Code, OpenAI Codex, or any MCP client · Node.js 18+ for the launcher and lifeline (not needed if you point your client at sbox-cli directly)

## Tips

    Use the plugin. The cookbook brain + specialist agent + screenshot skill is most of the value, and it's one command.
    Ask the AI to checkpoint_scene before a big batch, if the result is wrong, restore_checkpoint rolls the whole scene back. The dry-run convention (dryRun: true) previews batch edits before they apply.
    Save before a big batch too. Hit Ctrl+S, then turn the AI loose. Keep .scene files in Git for anything non-trivial.
    Ask for systems by name. "Build me an inventory / a save system / a host-authoritative economy" lets the brain route you to a proven recipe.
    Test multiplayer early. "Boot a test client and check my sync" is one sentence now.
    Don't mutate the scene during play mode, the bridge will refuse with a clear message.

## License

Source-available (no redistribution), the s&box Claude Bridge Source-Available License 1.0 (since July 2026). You can freely use the bridge to build your s&box games, free or commercial, and modify it locally for your own use. You may not redistribute, fork, mirror, repackage, or re-host the bridge or its source, publish a derivative of it, or offer it to others as a service. The code you create with the bridge (your games and their source) is yours and is not restricted. The "s&box Claude Bridge" / "sboxskins.gg" name and branding are trademarks and not licensed for reuse (see NOTICE). Versions published before the relicense remain available under AGPL-3.0-or-later; this and all later versions are governed by the source-available license.

## Links

    Docs: https://sboxskins.gg/claudebridge, overview · plugin · changelog · troubleshooting · FAQ
    GitHub: https://github.com/LouSputthole/Sbox-Claude
    Issues / bugs: https://github.com/LouSputthole/Sbox-Claude/issues
    npm (launcher + lifeline): https://www.npmjs.com/package/sbox-mcp-server
    Feedback: sboxskins@gmail.com

**One library, one command, zero ceremony. s&box's official tools + 243 game-building tools + a brain trained on real shipped games, for Claude, Codex, or any AI. Describe your game, the AI builds it.**

Built by sboxskins.gg, the s&box community marketplace.

---

## A note on the (early) reviews

I've seen the thumbs-down reviews from early in the Claude Bridge release, and I want to address them directly.

I'm quite certain it shipped in a rough, broken state for the first week or two, my apologies for that. Every review since has been positive, so I'm glad it's resolved. Either way, I want the feedback.

I built this tool for people who have game ideas but don't necessarily know how to code. The goal isn't to replace creativity. It's to give more people a way to build their dream game by letting an AI act like a coding assistant inside the editor. You describe what you want, and it helps write scripts, create objects, wire components, and build systems that would otherwise be out of reach for non-programmers.

That said, if the tool didn't work for you, that matters. A bad install, a broken tool call, a timeout, a confusing setup step, or missing docs is on me to fix.

The bridge has matured a lot since those early days, and 3.0 is the biggest step yet: it runs on s&box's own official CLI, so the connection is Facepunch's, maintained with every engine update, and the bridge can focus on what it's for: helping you build the game. The last three releases added the cinematic wave, real multiplayer testing with a second live client, and a Codex distribution, and the argument-parsing paper cuts of the early native builds are fixed. A lot of those fixes came straight from user reports, and the reception since has been genuinely positive. Thank you to everyone who took the time to tell me what broke instead of silently launching the tomato cannon. 🍅

If you had a bad experience, please reach out: sboxskins@gmail.com. Tell me what happened, what broke, what confused you, or what the bridge should do better. I'll move quickly on real issues and keep improving it.

Thanks to everyone giving it a shot, testing it, breaking it, and helping make it better.

Built by sboxskins.gg, the s&box community marketplace.
