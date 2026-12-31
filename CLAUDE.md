# CLAUDE.md

## Project
Working title TBD: a single-player 2D extraction game. Fire out of a launch cannon and ram straight through the hull of a ruined capital ship (space hulk) in a few seconds of spectacle, then fight a swarm in a top-down twin-stick raid, hoover up loot automatically and set off an emergency life pod before the oxygen runs out, then sort what fits the pod and stash. Smash and grab: everything is quick. Killing fast builds threat; the higher the threat, the better the loot and the more enemies come. Setting off the pod locks threat and angers a horde that never stops.

Design doc: `docs/DESIGN.md` is the one source of truth. Before starting a feature, read the sections it touches, plus §1 (pillars) and §10 (technology and hard-to-change decisions). If a request conflicts with it, ask before building. When a design decision changes, update that file (and its changelog) in the same task. Tags: [DECIDED], [PROPOSED], [OPEN]. Do not build on an [OPEN] item without asking.

Companion docs: `docs/build-order.md` (stages and exit criteria), `docs/ui-style.md` (UI design system), `docs/art-bible.md`, `docs/audio-bible.md` (briefs for human artists and audio specialists), `docs/performance.md`, `docs/changelog.md` (milestone history).

## Tech
- **Engine:** Godot 4.7, 2D, static-typed GDScript. Godot 4 syntax only; no Godot 3 APIs. Static typing on all variables, parameters and return types. [PROPOSED: no Rust; revisit only if the swarm perf probe fails]
- **Platforms:** Windows x86-64 and Linux x86-64. Keyboard and mouse only.
- **Targets:** reference PC = RTX 3060 class, 6-8 core CPU, 16 GB RAM, 1440p60. The dev PC is faster than the reference, so judge performance on the throttled profile (see `docs/performance.md`).
- **Swarm budget:** target 300 active enemies at 60fps (confirm in the first perf spike).
- **Loot budget:** loot bursts, magnet pulls and containers are capped (ground loot capped, bits and stackables merge); budget set in the loot perf probe.
- **Gore budget:** kill gore (particles and decals) is capped and pooled, drawn beneath enemy fire and loot; budget set in the swarm perf probe.

## Project structure
- `godot/`: the Godot project (`scenes/`, `scripts/`, `assets/`, `resources/`, `autoloads/`), grouped by feature (`entry/`, `raid/`, `enemies/`, `loot/`, `ui/`, `levels/`).
- `godot/data/`: content the owner authors (enemies, loot tables, quests, perks, tile sets, level chunks) as JSON. It lives inside the Godot project so exports pack it. A lint command validates all of it with clear errors.
- `tools/`: dev tools (placeholder art and sound generators, lint, export smoke test, analysis scripts).
- `godot/tests/`: `unit/`, `e2e/`, `perf/`, `helpers/`, inside the Godot project so gdUnit4 loads them as `res://tests/...`.
- `docs/`: see above. `assets/` and `conceptArt/` are not renamed or moved without asking.

## Architecture rules (these protect hard-to-change decisions; see DESIGN.md §10)
- **Rules in data, logic in small pure scripts.** Keep game rules (threat, loot rolls, damage, quest progress) in plain `RefCounted` classes with no scene dependency so they can be unit tested. Scenes display and drive them.
- **Seeds:** procgen uses a seeded RNG stream (never global randomness). One seed reproduces one level on Windows and Linux.
- **Data-driven:** enemies, loot tables, quests, perks and balance numbers live in `godot/data/`, not in code.
- **Saves:** 3 slots, autosave after important actions, no loading older saves, and a run in progress at close counts as a loss. Writes are atomic. Tests cover each of these.
- **Unlocks vs items:** permanent unlocks and carried items are separate systems. Never mix them in code or save data.
- **Swarm:** shared flow fields (ground and air), no per-enemy navigation agents or per-enemy physics queries per frame. Bulkhead changes update the fields, not individual enemies. Anything on the per-frame enemy path gets a perf probe.
- **Loot flow:** loot is picked up automatically; the raid has no inventory UI. Sorting only happens on the pod screen and at the mothership. Every item definition names at least one use (craft input, quest requirement, unlock cost, or recycle); the data lint enforces it. [PROPOSED]
- **Craftables:** whenever you add a craftable (gun, gear, consumable), also add its authored recipe of 2-4 components of varying rarities (scaled by the craftable's rarity, power, strength and game impact) and add those components to the loot tables. Reuse components from the shared pool where possible. The data lint checks the component count (2-4 now; the maximum is a data constant so bigger crafts can be added later), that every component appears in a loot table, and that a blueprint exists. [DECIDED rule; lint PROPOSED]
- **Biome content:** level chunks carry biome and room-type tags. The seven biomes are Industrial, Science, Flesh, Church, Biodome (bio terraforming), Broken cryolab and Mycelium outbreak; the first version implements Industrial, Science and Flesh and the biome list is data. Quest rooms are tied to biomes; the generator must place them. One big hulk and three small hulks are available at a time, and every biome must exist among them. [PROPOSED tags; DECIDED biomes and hulk counts]
- **Enemies:** all biological (cyborgs allowed), all burst into gore. Each base creature has a few visual variants, drawn from one atlas per creature so the swarm stays one draw.
- **Dev run log:** a dev-only CSV records outcome, death cause, threat and rank at the end, oxygen left, loot value and run length for balancing. [PROPOSED]
- Anything on the "hardest to change" list in DESIGN.md §10: stop and bring the user the options before building.

## Conventions
- GDScript: one root script per scene, named after the scene (`raid_level.tscn` -> `raid_level.gd`). Composition over monoliths. Signals between scenes, not hardcoded paths. `@export` for tunables. `snake_case` for files, variables and functions; `PascalCase` for classes and nodes.
- Keep every function short (over ~40 lines gets split) and every script single-purpose.
- Input through input-map actions, never raw keys.

## Scenes and the editor
- UI follows an approved whiteboard or mockup; I author the scenes, themes and scripts, and the user reviews and adjusts them in the editor.
- Make `.tscn` edits as small as possible and say which node or connection they affect.
- Do not hand-edit `.import` files or anything under `.godot/`.

## Art and audio
- Free assets found online are allowed. Procedural placeholders and synthesised audio (scripts in `tools/`) fill the gaps. Each asset has a status in the manifest: `placeholder`, `free` or `custom`. Never claim a placeholder is final.
- **Licences:** only CC0, public domain, CC-BY, and similarly permissive licences (MIT, Apache-2.0, OFL for fonts). Never CC-BY-NC, CC-BY-ND, GPL or share-alike, and never an asset with no stated licence. Stop and ask if unsure. [PROPOSED: confirm]
- **Every asset used is recorded** in `assets/manifest.csv` (id, file, kind, source URL, author, licence, date added, status, where used), in the same task it is added. Keep a copy of the licence or attribution text in `assets/licenses/`. No asset goes in without a row.
- **Credits:** in the same task, add the credit (author, title, link, licence) to the Credits section of `README.md`. It must match the manifest. The game has a **Licences** button (on the main menu and the credits screen) that shows every credit and licence text, generated from the manifest so it cannot drift. After changing the manifest or `assets/licenses/`, run `& $env:GODOT_BIN --headless --path godot -s ..\tools\gen_licences.gd` to rebuild `godot/data/licences.json` (what the screen shows); the lint and a test fail while it is stale.
- **Bibles are the replacement brief.** If the game is taken towards release, a human artist or audio specialist must be able to replace every asset from `docs/art-bible.md` and `docs/audio-bible.md` alone. Each asset entry (by manifest id) records what it is, where it is used, size, frames and animation states (or length, loop and format for audio), behaviour and timing, and its current status. Keep them current as features add things the player sees or hears.
- **Pixel scale: everything is 32px.** Tiles are 32x32; characters and props sit on a 32px grid (larger things in multiples of 32). Nearest-neighbour filtering. Internal render resolution is 960x540; `GameScreen` (`godot/scenes/main/game_screen.tscn`) scales it to the window (exact at 1080p and 4K, sharp-bilinear at 1440p). All game content, HUD included, goes inside its viewport.
- **Made in-house:** anything that must be consistent and readable is generated by scripts in `tools/` rather than sourced: projectiles and enemy fire, the horde vignette, HUD and UI icons and frames, loot rarity frames, loot beams, the magnet effect and the threat thermometer, gap, water and bulkhead state markers, effects, and the gameplay-critical audio cues. Free assets are used for characters, enemies, tiles, props, ambience and music.
- Every new component or craftable adds a row to the art bible (icon) and the manifest; reuse shared component icons where possible.
- **Style gate:** before adding a free asset, check it against the art bible (32px, palette, perspective, mix level). If it does not fit, say so and ask instead of adding it.
- If the session cannot download from a site, ask the user to drop the files in `assets/incoming/`; then register, move and credit them.
- When a feature adds something the player sees or does, add a cue in the same task (a placeholder recipe in `tools/` or a registered free asset), a test that the cue fires, and list the cues in the summary.

## Validation
After any change, run the checks that apply:
- Godot import: `& $env:GODOT_BIN --headless --path godot --import`. Check output for `ERROR` or `SCRIPT ERROR` lines, not just the exit code.
- Unit tests (gdUnit4, headless): see Running things.
- Data (if `godot/data/` changed): `.\tools\lint.ps1` (exit 0 = clean).
- Performance: run the perf probes if a change touches enemies, drawing, scenes or per-frame cost.
- UI screenshots (when `godot/` UI changed): run the screenshot suite and look at every image for clipping, overflow, overlap and unreadable text before reporting done.
A task is not done until all of these pass.

## Testing
- **Unit tests** for every new or changed function with logic, in the same task. Bug fixes start with a failing test that reproduces the bug. One behaviour per test; cover normal, edge (zero, negative, max) and error cases. Name tests `<thing>_<behaviour>_<expected>`.
- **Procgen tests:** a fixed seed must produce the same level; every generated level must be solvable (dock to extraction reachable, required quest items placeable). Sweep many seeds in a test.
- **Godot tests:** gdUnit4 (`godot/addons/gdUnit4/`, do not edit it). e2e tests cover each player-facing flow using `TestInput`, input-map actions, signal/condition waits and `simulate_frames`; perf probes carry frame budgets.
- **Loot tests** cover: the pod screen limit is the smaller of pod capacity and free stash space, story quest items take pod capacity and cannot be recycled, bits drop from every source, setting off a life pod locks threat and angers a horde that never stops, and death loses everything carried. **Procgen sweep tests** cover: every biome is present among the available hulks, and every active quest's room exists in at least one.
- Never delete, skip or weaken an existing test to make it pass. If a test looks wrong, say why and ask.
- When reporting a task as done, say which tests you added and confirm they pass.

## Running things (PowerShell, project root)
The user works on two PCs with different user folders; Godot is in the home folder on both.
- Set Godot once per session: `$env:GODOT_BIN = "$HOME\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"` (update when upgrading).
- Unit tests (headless, from `godot/`): `.\addons\gdUnit4\runtest.cmd -a res://tests/unit --ignoreHeadlessMode --headless`. The runner prints `Remote Debugger: Unable to connect...` at startup; this is expected, so judge by the summary.
- Perf probes (window opens; leave the PC alone): `..\tools\throttle.ps1 addons\gdUnit4\runtest.cmd -a res://tests/perf`, then read the `PERF` lines.
- Screenshots: `.\addons\gdUnit4\runtest.cmd -a res://tests/screenshots`, then open the PNGs in `out/screenshots/`.
- Export and smoke-test: `& $env:GODOT_BIN --headless --path godot --export-release Windows ../build/windows/Game.exe` (needs matching export templates). Builds go to `build/` (gitignored).
- Debug profiles: F9 on the mothership (ready-made profiles in `godot/data/dev_profiles/`, quick save and load, quest states, bits and items).
- When a gdUnit4 test fails, it skips the rest of that file; rerun after fixing and check per-file counts.

## Formatting and linting
A pre-commit hook (`.githooks/pre-commit`) runs GDScript Formatter on staged `.gd` files (`addons/` excluded), then re-stages. Set up once per clone: `git config core.hooksPath .githooks` and put the formatter at `.tools/gdscript-formatter.exe` (gitignored). Use GDQuest GDScript Formatter **0.28.0** on both PCs (versions format differently; the repo was formatted with 0.28.0 on 2026-12-09). Never bypass the hook.

## Branches and commits
- I break the work into **stages** (for example `stage/01-raid-sandbox`), each a branch cut from `main`, with small reviewable commits.
- I do not push or merge to `main` unless asked. **The user signs off on everything that goes into `main`; the end of each stage is a playtest point**, so I hand over a playable build and the stage's test results first. On sign-off: merge commit (no squash, no rebase), keep the branch, tag `main`.
- Push the stage branch at checkpoints, not after every commit.
- One stage touches one concern.

## Workflow
- For changes that affect the design, touch more than one system, or touch a "hardest to change" item, propose a plan first and wait for approval. Small, contained changes: just do them.
- One feature per task. Do not add plugins or addons without asking.
- When something is unclear, ask one focused question instead of guessing.
- Build for good performance by default. If a change would significantly affect performance, or the fastest version would be much harder, stop and bring the options.
- Push back when a design or technical choice looks weak; explain why and offer alternatives.
- After finishing, summarise what changed, which files were touched, and the tests added.

## Status
Design draft 106 (arrows at the exit, more nests, the unsigned note and the crew's reminders, on `feature/exit-arrows-nests-umbra-note`, tests not run, waiting for playtest and the owner's pick of a nest look; before that, the first run's gaps, calm arrows and the mess hall's door, on `fix/first-run-gaps-calm-arrows`, tests not run, waiting for playtest; before that, a launch with no white flash and no freeze, merged to `main`, waiting for playtest; next is a performance audit; before that, the first run after two playtests, a minimap and arrows that lead you, merged to `main`, waiting for playtest; before that, two PCs' work merged into one `main`; waiting for playtest: the mess hall, the first run and the crew who come one by one, a quicker launch in one shot, and beefy gun and impact sounds; plans waiting for answers: `docs/plans/biomes.html`, which comes first, and `docs/plans/super-hulks.html`; before that, the raid HUD about the horde's anger, merged to `main`, waiting for playtest; before that, the altar title saying OVER / HAUL, a name that is not final, steel headers and the relit deck, merged to `main`; before that, the bench: reroll, inherit and the fabricator, merged to `main`, waiting for playtest; before that, rank S of the horde, the extra hulk and the last four rooms from Blender, merged to `main`, tests pass, waiting for playtest; before that, the hulk's machines, merged to `main`, tests pass, waiting for playtest; before that, a free stim and grenade in your own kit; before that, the front end, the cannon and the launch are drawn from Blender, merged to `main`, waiting for playtest; before that, gear lines and builds, and the whole raid drawn from Blender (`tools/blender/`) with the new howler, bloater, blood and prizes, are merged to `main`, tests pass, and wait for playtest). The mothership by function (Draft 70) is built and merged, tests pass (it is waiting for playtest with the menu rebuild, horde steps 1 and 2, pick one of three, one prize on each hulk, infested hulks). Every screen has the new UI look (`docs/ui-style.md`), built and merged, waiting for playtest and sign-off. Stages 0 to 9 merged, tagged (`stage-00` to `stage-09`) and signed off. Stage 10 (loadout screen, mods, dual wielding) is built and merged, tests pass, waiting for playtest and sign-off (then tag `stage-10`). Stage 11 (rituals) is built and merged, waiting for playtest and sign-off (then tag `stage-11`); Stage 12 (NPC shops and a first balance pass from a model, `docs/balance.md`) is built and merged, waiting for playtest and sign-off (then tag `stage-12`). Handover `docs/NEXT.md`; plans in `docs/plans/`. Keep this section to a few lines; milestone history goes in `docs/changelog.md`.
