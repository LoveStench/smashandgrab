# This is what you need to do next

Written 2026-12-10. Three branches are waiting on you, each built on the one before:

- `stage/03-loot`: Stage 3 is closed out (step 10, Draft 24). It needs a fair perf probe run, the stage playtest and your sign-off.
- `stage/03b-pod-screen`: Stage 3b (the pod screen) is built on top of it (Drafts 25 and 26). Its full test run, screenshots and probes haven't been run yet (you were gaming).
- `stage/04-procgen`: Stage 4 (levels generated from chunks, the hulk picker, vents, bit doors; Draft 27) is built on top of 3b. Everything was run on 2026-12-10 (evening): unit and e2e 1083/1083, perf probes 7/7, screenshots 21/21 (all looked at), and the Windows export starts clean. The run caught and fixed: a generator crash on some seeds (a patrol pack with no free spot), a free bit door that could not open with no bits, run log rows missing columns, a wrong vending-spot test, the hulk picker drawn half off screen (it never took the screen's size), and the bit door price shown twice.

## 1. Set up

```powershell
git fetch origin
git switch stage/04-procgen         # has everything from 3 and 3b too
git pull
git config core.hooksPath .githooks          # if not done on this clone
$env:GODOT_BIN = "$HOME\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
& $env:GODOT_BIN --headless --path godot --import   # look for ERROR / SCRIPT ERROR lines
```

## 2. Run everything (PC idle, games closed)

From `godot/`:

```powershell
.\addons\gdUnit4\runtest.cmd -a res://tests/unit -a res://tests/e2e --ignoreHeadlessMode --headless
..\tools\throttle.ps1 addons\gdUnit4\runtest.cmd -a res://tests/perf
.\addons\gdUnit4\runtest.cmd -a res://tests/screenshots
```

- Unit and e2e: 891 on `stage/03-loot`; 3b adds 58 (pod rules 18, pod sort 17, grid 6, run summary 1, run log 1, pod screen e2e 15), so about 949. The new 3b files and every suite they touch passed headless as they were written. Stage 4 adds 134 (picker layout 2, chunk format 21, level content 19, slot graph 15, generator and solvability 30 with a 300-seed sweep, hulk offer and session 13 with the 500-seed biome sweep and the quest-room sweep, vents and bit doors 18, lint 4, generated raid e2e 12): 1083 in all, all passing. The generator sweeps take a while (about 20-30 s).
- Perf (from earlier today on an idle PC): ground_loot sim p95 about 5.6 (budget 6), loot 0.57 (0.8), bit pixels 0.61 (0.8); raid_level 5.3 / 6.6; swarm 5.0 / 6.3; idle 0.27 (0.3). The flow field probe may read 1.5-1.8 against 1.5: known, left for Stage 4. The pod screen is a separate UI and doesn't touch the raid's per-frame path.
- Perf, Stage 4: `generated_level_perf_test.gd` adds level generation on 8x6 hulks (budget p95 100 ms; about 40-55 ms each headless on this PC) and the 300-enemy raid on an 8x6 generated level (same budgets as the raid probe). Throttled run on this PC: generation p95 62.6 ms (100), generated raid sim p95 5.43 (6.0) and game CPU 6.51 (8.0); the flow field probe read 1.41 (1.5) this time; every other probe passed. Watch the gore canvas on big levels (128x96 tiles = 4096x3072 px).
- Screenshots: new `pod_screen_1080p.png`, `pod_screen_1440p.png`, `pod_screen_confirm_1080p.png`, `pod_screen_stash_full_1080p.png` in `out/screenshots/`. Look at each for clipping and overlap (the pod screen layout hasn't been seen rendered yet). Stage 4 adds `hulk_picker_1080p.png`, `hulk_picker_1440p.png`, `generated_level_dock_1080p.png`, `generated_level_bit_door_1080p.png` and `generated_level_vents_1080p.png` (all looked at; the pod screen's controls hint wraps onto a second line, left for the UI look-and-feel pass).
- Level review without the game: `& $env:GODOT_BIN --headless --path godot -s ../tools/render_levels.gd -- --seed=7` writes `out/levels/chunks.png` (every chunk) and `hulk_0-2.png` (an offer's three levels).
- Then the build: `& $env:GODOT_BIN --headless --path godot --export-release Windows ../build/windows/Game.exe`.

## 3. Playtest

Stage 3 (looting while fighting):
- Fight through the test level and loot as you go: does pick-up feel automatic, and do bits, items and beams read in a full swarm?
- Does pushing threat pay (better loot at higher threat)?
- Ammo cap, stims, grenades and vending in one run: does the run power economy hold together?
- Die once: the run end panel shows a red LOST line.

Stage 3b (the pod screen):
- Extract, press E on the run end panel, sort the haul: click to pick several, drag to pick a group, Shift+click to send one, Ctrl+A, Esc. R recycles (with a confirm), Enter launches.
- Raid a few times: the stash fills (60 slots), and its free space starts to cap what you keep. F7 empties it. F6 in a raid adds the flight recorder quest item: it can't be recycled and always goes home.
- Pod 12, stash 60 and the recycle rate are in `godot/data/pod.json` (F3, Pod tab).
- The dev run log (`run_log.csv`) gains `kept_slots` and `recycled_bits`.

Stage 4 (generated levels; plays from the normal game start):
- **Playtest fixes (2026-12-11, Draft 28)** for your first Stage 4 session: no one-tile passages anywhere (four chunks redrawn: `fle_maze`, `fle_tendril`, `sci_cryo_row`, `sci_server_room`, plus `sci_broken_deck`; notches fixed in 13 others; a lint rule and a seed sweep keep it that way), vents two tiles wide with their grates drawn over the enemies, bulkhead doorways narrowed to 2 tiles, vending machines and lockers one tile (were two tall), about 2.6x the sleepers (avg 198 per level, capped at 300) and a mix like the test level (brutes about 1%, at most 4; howlers at most 2). Tunable in F3, Generator tab: `sleepers_at_zero`, `sleepers_at_hundred`, `sleepers_max`, `bulkhead_door_width`. Unit and e2e 1107/1107. The perf probes need re-running on an idle PC (more sleepers on big levels).
- **Swarm feel fixes (2026-12-11, Draft 28)** for the "drip feed" note: **wake chains** (a waking enemy wakes sleepers within 160 px after 0.3 s, so a fight spreads room to room), **gunfire noise** (shots wake sleepers 560-720 px away through walls, by gun), the **threat meter drains** when quiet (after 4 s, 0.2 per second, never below base threat) and an **angered horde drains** at 2 per second whatever you kill until it calms at base threat (about a 30 s onslaught; new `horde_calmed` cue, banner and vignette go, spawns stop), and **brutes smash containers** they touch. Also fixed: closed-bulkhead bashes were never cleared, so each hit repeated every tick and bulkheads broke far too fast; they now last as long as their HP says, which you will notice. All of these are tunable live in F3, Raid tab (`wake_chain_radius`, `wake_chain_delay`, `threat_quiet_seconds`, `threat_drain_per_second`, `threat_angered_drain_per_second`), plus `noise` per weapon and `container_bash` per enemy in data. Unit and e2e 1148/1148.
- **Damage feedback and the angered swarm (2026-12-11, Draft 29):** a red hit flash, a health bar whose lost chunk lingers white, a low-health warning at 30% (heartbeat and grey pulse) and a small hit-stop on each hit (all in F3, Feel tab). The angered horde is now a full swarm (12 spawns per second doubling every 6 s to 40, held at 300 awake, so every kill is refilled), drains at 4 per second and the thermometer stays red until it calms (F3, Raid tab: `horde_spawn_rate`, `horde_ramp_seconds`, `horde_max_rate`, `horde_max_awake`, `threat_angered_drain_per_second`). Going past 300 awake needs a perf probe first.
- **Hunters (2026-12-11, Draft 29)** for the quiet after a fight: after 6 s with no awake enemy within 640 px, the nearest off-screen sleepers within 900 px come for you (4 at 0% threat up to 12 at 100%), with a distant screech (`hunters_called`) from their side. They don't start wake chains. F3, Raid tab: `hunter_quiet_seconds`, `hunter_check_radius`, `hunter_max_distance`, `hunters_at_zero`, `hunters_at_hundred`. Unit and e2e 1188/1188.
- **More notes (2026-12-11, Draft 29):** **F** now does all interacting (vending machines, bit doors, bulkheads; the prompt shows on whichever F would use) and **E** throws grenades. Nests throb when hit and show a health bar once hurt. A stim pulses the screen blue (F3, Feel: `stim_flash_alpha`, `stim_flash_time`). Ammo drops about 2.6x as often from swarmers and is now the most common item from every source (crates and creatures about 1.6x; brutes, nests and lockers less, as they roll rarity first).
- **Last playtest fixes (2026-12-11, Draft 29):** nothing wakes through walls any more (agro, gunfire noise and hunters use walking distance; wake chains and nests need line of sight); enemies walled off from you wait instead of grinding into the wall; nests never spawn walkers into holes; blueprints are prismatic (about one every few raids) and never drop if you already have one (stash, or dropped earlier in the raid). Crafting as a whole is marked [OPEN] in DESIGN for a later rethink.
- **Full check after the playtest fixes (2026-12-11, idle PC, throttled):** unit and e2e 1148/1148; data lint clean; screenshots 21/21 (the changed ones looked at: containers, vending, vents, picker, tuning); perf 7/7: generated raid sim p95 5.23 (6.0), game CPU 6.31 (8.0), generation 63.6 ms (100); raid_level 5.25 / 6.55; swarm 4.93 / 6.20; ground loot 5.70 / 7.38, loot 0.59 (0.8), bit pixels 0.66 (0.8); idle 0.24 (0.3); flow field 1.53 on the first pass then 1.48 and 1.45 on reruns (budget 1.5, the known borderline probe; flow fields untouched). This branch holds 3 and 3b too, so this is also their fair perf run.
- Every raid is a new hulk: does it feel like a fresh slice of a wreck, and do the three biomes read apart with only a tint?
- Corridors, vents and dead ends: do you get cornered, and do vents (grey grates) read as "they come through here, you can't"?
- Pods: are they spread so you have to choose, and is the nearest one a fair walk?
- Bit doors: the violet door with a price guards a vault full of containers. Worth 60 bits?
- The flight recorder: Industrial hulks hold the black-box room (amber on the picker). Find it and take it home.
- After the pod screen (or a death) the hulk picker offers three hulks: name, biomes, size, base threat and a map. Does higher base threat feel harder (more nests, sleepers and packs, meter starts higher)?
- F8 switches to the old test level and back. F3 has a Generator tab (applies from the next raid).
- Known: chunk art is one tile set tinted; chunks are placeholder layouts (edit `godot/data/chunks/*.json`, the lint checks them); vents cannot be sealed yet; loot can slide into a vent if something dies in one.

## 4. Sign-off and merges

Stage 3 first: Claude merges `stage/03-loot` into `main` (merge commit) and tags `stage-03`. Then Stage 3b: `stage/03b-pod-screen` into `main`, tag `stage-03b`. Then Stage 4: `stage/04-procgen` into `main`, tag `stage-04`.