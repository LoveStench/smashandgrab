# Performance

## Targets
- Reference PC: RTX 3060 class, 6-8 core CPU, 16 GB RAM, 1440p60.
- Raid: 300 active enemies at 60fps (16.6 ms frame) with both flow fields.
- Entry: pool capped at 1,500 enemy bullets (data/entry.json `bullet_cap`), drawn in one MultiMesh; budgets below.
- Loot: ground loot cap set in the loot perf probe (Stage 3).

## Budgets
A probe budget keeps half of the 16.6 ms frame for the engine (rendering, audio, input) and for CPUs slower than the dev PC. On the throttled profile, at p95:
- **Game CPU** (our simulation plus syncing views): at most 8 ms per frame.
- **Simulation alone:** at most 6 ms per frame.

## Throttled profile
Run probes through `tools/throttle.ps1` (from `godot/`):
`..\tools\throttle.ps1 addons\gdUnit4\runtest.cmd -a res://tests/perf`
It limits the process tree to 4 logical CPUs (affinity 0x55, one per physical core) at Below Normal priority. That models fewer cores and background load. It cannot lower per-core speed (the dev PC is a Ryzen 7 5800X3D), which is why budgets keep half the frame spare.

## Probes
Perf probes live in `godot/tests/perf/` and print `PERF <probe> <metric>=<value> budget=<value>` lines. They fail if over budget.

| Probe | Stage | Budget (p95) | Last result (throttled, dev PC) |
|---|---|---|---|
| `swarm_perf_test`: 300 swarmers, 60x34 room, player strafing and firing, real 960x540 screen | 1 | sim 6 ms, game CPU 8 ms | sim avg 0.98 / p95 4.80 ms; game CPU avg 1.50 / p95 5.28 ms (2026-12-08, swarmers at 125 speed) |
| `flow_field_perf_test`: one bounded field rebuild (60x40 box) on a 200x200 level | 2a | 1.5 ms | p95 0.63-1.06 ms across runs (2026-12-08) |
| `raid_level_perf_test`: 300 awake mixed enemies, full roster (50% swarmer, 14% spitter, 14% drifter, 9% bloater, 5% lasso, 5% howler, 5% brute), in the test level with its nests and packs, both fields, enemy shots, lasso and howler views, bulkheads, gore and the raid HUD, player strafing and firing | 2a, 2b | sim 6 ms, game CPU 8 ms | 2b full roster: sim avg 0.33 / p95 2.36 ms; game CPU avg 1.10 / p95 3.24 ms (2026-12-08). 2a mix: sim p95 3.93 ms, game CPU p95 4.79 ms. Stage 3 start (2026-12-08, later run): `main` itself measured sim avg 4.46 / p95 6.37 ms, game CPU p95 7.42 ms on this machine, over the sim budget with no code change; the 3 branch with the 2b fixes measured p95 6.51-6.69 ms. Under investigation: the machine was running the probe far slower than the earlier 2b run. Stage 3 playtest fixes (2026-12-09, second dev PC, back-to-back A/B): committed code sim p95 6.62 / 7.21 ms, game CPU p95 8.43 / 8.74 ms; with the fixes (piercing guns, howler summons, bite recoil) sim p95 6.96 / 7.13 ms, game CPU p95 9.46 / 10.14 ms. **Over budget; a perf pass is the next task before containers** |
| `raid_level_perf_test` (Good Luck! horde): a life pod set off at full threat on the hardest hulk, the horde at its 300 cap with its tough kinds and elites, player strafing and firing | 6 | sim 6 ms, game CPU 8 ms | sim avg 4.44 / p95 5.74 ms; game CPU avg 5.39 / p95 6.99 ms (2026-12-12, dev PC, throttled) |
| `save_perf_test`: one save write (temp file, backup copy, rename) of a full stash (60 stacks) plus a loadout, 40 writes. Runs on actions, never per frame; the result write must not hitch the pod screen | 5 | 10 ms | p95 7.14 ms unthrottled, 7.16 ms throttled (2026-12-11, dev PC; mostly the file copy and rename, one decode per write) |
| `save_perf_test` (title read): the title screen reads all three slots (each a full 60-stack stash) once when it opens, through `SlotSummary`, 30 reads | 5 | 30 ms |
| `idle_perf_test`: 400 idling sleepers, all within the idle reach, 600 ticks | 3 | 0.3 ms per tick | p95 0.235 ms (2026-12-08, same slow session as above) |
| `ground_loot_perf_test`: the raid level probe plus ground loot held at its cap (500 pieces, scattered within 160 px of the moving player so dozens are always being pulled), topped up by 2 bouncing pieces a frame (120 a second, several times a heavy fight), so every frame also evicts at the cap; plus bit pixels held at their 1500 cap round the player and topped up by 4 bouncing pixels a frame (240 a second, about four times a heavy fight), measured on their own | 3 | sim 6 ms, game CPU 8 ms; loot alone (step plus view sync, pixels excluded) 0.8 ms; bit pixels (step plus view sync) 0.8 ms (owner call 2026-12-10) | 2026-12-10 (dev PC, throttled, with bit pixels): loot alone avg 0.42 / p95 0.57 ms; pixels avg 0.49 / p95 0.61 ms at 1462 pixels; whole frame sim p95 5.60 / CPU p95 7.36 ms (all within budget). 2026-12-09 (second dev PC, with the Stage 3 playtest fixes): loot alone avg 0.51 / p95 0.74 ms (within budget); whole frame sim p95 8.04 ms, game CPU p95 10.17 ms (over, see raid_level). Earlier: loot alone avg 0.46-0.53 / p95 0.69-0.70 ms; whole frame sim p95 6.58-6.96 ms against the same session's raid_level baseline of 6.24 ms (2026-12-08, slow session: both over the 6 ms sim budget, the baseline with no loot). First version cost 1.3 ms; moving pieces are now packed at the front of the arrays so resting loot costs a quarter-scan for the magnet and nothing to draw |
| `generated_level_perf_test` (event hulk build): ten 12x8 event hulks (every biome) built in a row | 7a | 400 ms (built on a worker while the ~20 s entry plays; the main thread only waits when the entry is skipped) | avg 283 / p95 297 ms (2026-12-13, dev PC, throttled). The planned 250 ms was a guess; generation grows faster than area (8x6: p95 90 ms) |
| `generated_level_perf_test` (event_level_300_mixed): the generated level probe's load on a 12x8 event level (192x128 tiles, gore canvas 6144x4096) | 7a | sim 6 ms, game CPU 8 ms | sim avg 4.07 / p95 5.72 ms; game CPU avg 4.91 / p95 6.68 ms, 7/600 catch-up frames (2026-12-13, dev PC, throttled) |
| `entry_perf_test` (entry_bullets): the bullet pool held full (1,500, topped up each frame by 24-bullet rings), the ship weaving and firing the spread through foes; the run step plus the bullet MultiMesh sync | 6 | 2 ms (first guess) | step plus sync avg 0.72 / p95 0.74 ms at 1,485 bullets (2026-12-12, dev PC, throttled) |
| `entry_perf_test` (entry_peak): the real entry at threat 100 from 19 s (the brood-mother; earlier waves arrive together, so harsher than play), the ship weaving and firing; the entry's own CPU per frame (physics steps plus every sync) | 6 | 8 ms (first guess) | avg 0.22 / p95 0.41 ms, 192 bullets at most (2026-12-12, dev PC, throttled) |

## Draft 37 (2026-12-12, dev PC, throttled)
- Entry at threat 100 now peaks at 1,019 bullets (cap 1,500): 0.76 ms p95 of 8. Bullets alone 0.81 of 2.
- Raid: generated level 5.31 / 6.40 ms (sim / game CPU, p95), raid level 5.37 / 7.18, swarm 4.96 / 6.12; budgets 6 / 8.
- Style ranks triple the bits, which put bit pixels over budget at the ground cap (0.80-1.32 ms of 0.8 in three runs; 0.63-0.73 with the ranks off). `BitGrains.burst` now throws a third as many, richer pixels above 80% of the cap: 0.64-0.71 ms in three runs. The ground loot probe is the tightest: game CPU 7.6-7.8 of 8.

## Perf pass (Stage 3, 2026-12-09)
Plan: `docs/plans/stage-03-perf-plan.html`. Probes must pass on the slower dev PC (Intel Core Ultra 9 275HX laptop, 24 threads, throttled to 4). The raid probes enable `SectionProfiler` and print `PROF` lines (ms per tick: `sim_*` per physics tick, `view_*` per rendered frame) and the machine. Note: the probe's sim figure sums every physics tick in a rendered frame, so a frame that runs two ticks counts double; that inflates p95 on a noisy machine.

The laptop's speed drifts between runs (power and turbo state; the swarm step alone ranged 2.0-4.3 ms per tick across sessions), and it switches between a fast state (rendering far above 60 fps, about one physics tick per 5 frames) and a slow state (locked to 60 fps, one tick per frame; the realistic case, which the final judgement uses). So each step is judged by an A/B: the previous commit (A) and the step (B), alternated two rounds in one session (`PROF` averages, ms).

| Step | Section | A (before) | B (after) |
|---|---|---|---|
| 1. Profiler (baseline run) | sim_swarm / sim_behaviours / view_gore p95 | 4.30 / 1.02 / 2.28 | (raid sim p95 9.43, game CPU p95 13.82) |
| 2. Behaviour member lists | sim_behaviours | 0.98, 0.85 | 0.46, 0.62 |
| | sim_idle_nests | 0.16, 0.14 | 0.03, 0.03 |
| | view_howler | 0.17, 0.15 | 0.02, 0.02 |
| 3. Field lookups every second tick | sim_swarm | 2.83, 3.20 | 1.98, 2.60 |
| 4. Separation every third tick | sim_swarm | 2.73 (fast state), 3.71 (slow state) | 1.85, 3.58 |
| | raid sim p95, slow state | 8.39 | 7.46 |
| 5. Local grid cache updates, mask-read slow path | sim_swarm (slow state) | 3.13, 3.08 | 2.92, 3.43 (no clear change: 74% of moves already take the fast path, 21% the slow path, 4% are too big for it) |
| | bulkhead bash hitch | a full clear-cache rebuild, 27 ms on the 90x56 test level, each time a bashed bulkhead's cost changed (about 12 times per bulkhead) | only the 3x3 round a changed cell |
| 6. Gore budget (180 droplets per tick, shared; 6 spatter cues per frame) | view_gore p95 (slow state) | 2.69, 1.79 | 1.26, 1.66 |
| | view_gore max | 5.95, 5.76 | 2.27, 2.64 |

**Result after the six steps** (2026-12-09, slower dev PC). Before the pass (69363cf) against now, alternated in one session: raid sim p95 8.12, 7.14 -> 5.89, 5.07; game CPU p95 11.15, 8.95 -> 7.55, 6.37 (both rounds within budget). Full probe set run back to back (the laptop runs slower then): swarm_300 sim p95 5.70 / CPU 7.12, flow field 0.90, idle 0.266 (all pass); raid_level sim p95 6.48 / CPU 8.43 and ground_loot sim p95 6.78 / CPU 8.43 / loot 0.808 (just over). About 30% off the raid frame, but not yet reliably under budget on this PC: options in the Stage 3 perf plan ("If it is still over").

| 7. Off-screen enemies at half rate (owner's pick) | sim_swarm, 3 rounds | 3.19, 2.80, 3.08 | 2.56, 2.35, 3.18 |
| | raid sim p95 | 6.52, 5.23, 6.84 | 4.96, 4.88, 6.49 |

In the raid probe 43% of enemy steps are off screen (outside the screen plus 64 px).

**Final full run after step 7** (back to back): swarm_300 5.51 / 6.86 and flow field 0.79 pass; raid_level sim p95 6.19 / CPU 8.17, ground_loot 6.68 / 9.12 / loot 0.956 and idle 0.349 just over. Idle and the loot step are code this pass did not touch, and in fresher runs they measured 0.225-0.266 and 0.69-0.77: under sustained probe runs this laptop slows by up to about 40%, more than the remaining gap. A/B evidence for the pass as a whole: raid sim p95 about 35% lower than before it.

**Enemy and nest drops** (2026-12-10, slower dev PC, throttled): ground loot gained a pending queue for fountain waves, checked once a step and skipped while empty. A/B of raid_level, alternated: last commit sim p95 6.41, 6.23 / CPU 8.14, 7.95; with drops 6.25, 6.02 / 8.03, 8.05. No change beyond noise. The full set that session: ground_loot passed (sim p95 5.08 / CPU 6.74 / loot 0.709); swarm_300 6.02 / 7.30, raid_level 6.55 / 8.04 and idle 0.335 just over, as on this laptop before the change.

**Ammo, stims and grenades** (2026-12-10, throttled): grenades are a few packed arrays stepped once a tick and one bucket query per burst; nothing runs while none are in the air. A/B of raid_level, alternated: last commit sim p95 1.99, 4.64 / CPU 2.55, 6.47; with the kit 1.99, 2.09 / 2.51, 3.01. No change beyond noise (this session ran far faster than the morning's, so compare within a session only).

**Bits as pixels** (2026-12-10, dev PC, throttled): bits left GroundLoot for BitGrains (one pixel per bit), so item loot got cheaper (loot p95 0.785 -> 0.57 ms, same probe). Pixels cost by how many are in the air, not how many lie on the ground: a headless benchmark measured about 0.05 ms for 1500 resting pixels and about 3 us per moving pixel per frame (step plus view). The probe keeps about 100 in the air (240 new a second); a real heavy fight about 20-40, so about 0.2-0.3 ms. First version cost 1.16 ms p95 at 480 a second; three changes brought it down: pulled pixels fly over walls (no collision test for a pixel inside the magnet for a fraction of a second), bouncing pixels on clear cells skip the GridMover call, and the view finds changed pixels with the native `PackedByteArray.find` and rewrites colour data only when a slot changes. Folding at the cap is constant cost (round-robin, nearest of the next 32). Full set that session: swarm_300 5.04 / 6.34, raid_level 5.27 / 6.64, idle 0.268, ground_loot as above, all pass. The flow field probe sits right on its 1.5 ms budget on this PC whatever the change (1.47 before the session's changes; 1.49-1.84 after, untouched code): a pre-existing borderline, not caused by the pixels.

**Flow field probe, Stage 5** (2026-12-11, dev PC, throttled): it read 1.46-1.51 ms through late Stage 4 and early Stage 5 in untouched code, failing on some runs. Two small changes to the search loop, with the same result: no queue capacity checks per push (the queue holds twice the grid and a cell is queued at most once), and the distance and queue arrays detached from their members while being written (a shared packed array is copied on its first write). After: 1.43, 1.44, 1.46 ms over three runs. It is still the closest probe to its budget; a native or incremental field is the next step if it creeps back.

**Ground loot probe, Stage 5 close** (2026-12-11 evening, dev PC, about an hour after a reboot that followed a USB/hardware fault; the boot logged a storage controller error and a failed hypervisor launch). Every other probe passes (swarm_300 3.41 / 3.69, raid_level 4.40 / 6.10, generated level 3.66 / 4.68, flow field 1.46, idle 0.272, save write 7.41, title read 2.59). The ground loot probe fails on every run, by the same amount: loot p95 0.96-1.05 ms (budget 0.8), bit pixels 1.42-1.62 (budget 0.8), whole frame sim 5.99-6.23 / CPU 8.18-8.46 (budgets 6 / 8). **This is not a Stage 5 regression.** The same probe at tag `stage-04` (0.97-0.98 / 1.47-1.57) and at the bits commit 7930b25 (0.98-1.02 / 1.45-1.62) gives the same numbers on this PC today, and that commit measured 0.57 / 0.61 on 2026-12-10. The numbers are the same throttled and unthrottled, so CPU contention isn't the cause. The split: item step 0.41 + view 0.19 ms; pixel step 0.68 + view 0.16 ms (pixel step about 2x the 12-10 benchmark). Nothing was changed and no budget was moved. Rerun on a healthy PC (or the second dev PC) before judging the loot path. If it still fails there, the pixel step is the place to look.

**Ground loot probe, rerun** (2026-12-12, dev PC, Ryzen 7 5800X3D, idle, throttled): loot and pixels are back in budget (p95 0.57 / 0.62 ms), so the 12-11 numbers were the PC that evening. In the full probe run the whole frame was over (sim p95 6.24, CPU 9.11; every other probe passed). On its own, alternated with tag `stage-04` for three rounds: now sim 5.75, 6.00, 5.84 / CPU 7.54, 7.83, 7.76; `stage-04` 5.88, 5.82, 5.79 / 7.57, 7.62, 7.77. No regression, but almost no headroom: `sim_swarm` is about 2.9 of the 4.3 ms average.

**Stage 5 and 6 playtest fixes** (2026-12-12, dev PC, throttled): the first full run failed six suites, untouched code included (flow field 2.16, save write 11.05), with Steam using about 1.7 cores. Alternated with `main` for three rounds the two match (round 3: raid sim 5.29 main, 5.31 branch; ground loot CPU 7.36, 7.87; swarm CPU 6.14, 6.19). The full rerun passes: raid level 5.28 / 6.97, ground loot 5.83 / 7.44, swarm 5.00 / 6.17, flow field 1.41. The entry at threat 100 now peaks at 311 bullets (was 192) for 0.47 ms of 8.

**Flow field probe, left for Stage 4** (close plan D3, 2026-12-10): on this dev PC the bounded rebuild measures 1.47-1.84 ms against its 1.5 ms budget, in code Stage 3 never touched (2026-12-08 runs were 0.63-1.06). Stage 4 (procgen) rebuilds the field code for real levels, so it is looked at there rather than patched now.

**Stage 3 close run** (2026-12-10): the first full run was taken with another game running (about 45% CPU load) and every probe, the untouched swarm included, came in at about double; those numbers are not recorded. The fair run is in `docs/NEXT.md` once taken on an idle PC.

## What the swarm costs (Stage 1, GDScript)
Measured headless on the dev PC:
- Swarm step, 300 converged enemies: about 3.5 ms (about 11 us per enemy). Separation runs for half the swarm each tick, on 16px buckets.
- Spatial hash rebuild: about 0.08 ms. Keys are sorted natively; no per-map-cell cost.
- Flow field rebuild: about 1.4 ms for 2,040 tiles (about 0.7 us per tile). It runs when the player changes tile, and directions are computed lazily per sampled cell.
- Wall collision: enemies in a tile with no walls round it skip collision entirely.

## Risks
- **Flow field on large levels:** a 200x200-tile level would cost about 28 ms per rebuild. Decided for Stage 2a: both fields are bounded to a 60x40-tile box round the player (about 1.7 ms per rebuild; size is data), and the ground and air fields rebuild on different frames so no frame pays for both. Awake enemies outside the box head straight for the player.
- **Headroom:** after 2a, 300 mixed enemies with both fields, enemy shots and gibs use about 4.4 ms p95 of the 8 ms game budget, under the plan estimate of 5.55 ms. Sleepers are skipped on the hot path; the ground and air fields rebuild on different ticks; spitters check line of sight every 6th tick, staggered. 2b (bloater, lasso, howler, nests) adds to it. If a probe fails then, the options are: further GDScript work, fewer active enemies with sleeping ones off the hot path, or a native swarm core (GDExtension, an owner decision; see CLAUDE.md, Tech).

## Rendering notes
- The game renders at 960x540 into one SubViewport, then one full-screen shader pass upscales it.
- The swarm is one MultiMesh draw call; projectiles and effects are one `_draw` pass each.
- Gore (feel pass): flying droplets (up to 1024) are one MultiMesh, stepped and uploaded every frame. Floor and wall stains are painted once (one `_draw` pass of only that frame's new blobs and streaks, about 80 a frame under steady rifle fire) into a room-sized render target that is never cleared, so built-up blood costs nothing per frame. A big melee wipe spreads its stains over the droplets' flight (about 0.4 s), not one frame. The canvas costs 4 bytes per room pixel (about 8 MB for the 1920x1088 sandbox); large Stage 4 levels must split it into chunk-sized canvases near the player. Gore time counts in the probe's game CPU (view) time, so `swarm_perf_test` covers it; rerun it after the feel pass.
- Renderer is Compatibility (OpenGL) [PROPOSED].

**Draft 41 and the ground loot probe** (2026-12-12, dev PC, throttled): the probe read 8.56 ms game CPU p95 against its 8 ms budget (7.40 earlier that day). An A/B of the commit before and after, six level seeds each, gave the same average p95 (8.34 and 8.35 ms, sim 6.32 and 6.34 ms), so the change costs nothing measurable; the probe sits on its budget on this PC and passes or fails with the session. It is the stress case (500 pieces and 1500 pixels held at their caps in a 300-enemy fight).

**Why the frame probes flicker over budget** (2026-12-13, dev PC, Ryzen 7 5800X3D, throttled). The ground loot probe failed on 3 of 4 runs (game CPU p95 8.20-9.63 ms) with steady averages (sim 4.3, CPU 5.8-6.0). Sorting one run's per-frame sim times shows a clean gap: every frame up to 6.57 ms, then 8.0-16.5 ms, with a matching set of 0.0 ms frames. The over-budget frames are frames that ran **two or three physics ticks** (the probe sums every tick in a rendered frame), paired with frames that ran none. About 4% of frames do this, right at the p95 line, so pass or fail is timing jitter, not our code. Per tick the sim is within budget. Splitting `view_gore` (step 0.40 / droplet sync 0.21 ms average) and rewriting both hot loops (inlined droplet step, one MultiMesh buffer upload) changed nothing measurable, so it was reverted. The raid_level probe shows the same pattern (A/B with `main`, two rounds: sim avg 4.04, 3.93 main / 4.05, 4.08 branch; p95 5.56-7.20 on both). 

**How the frame probes judge budgets** (decided 2026-12-13; the owner delegated the call). The four frame probes (swarm, raid level, generated level, ground loot) use `FrameBudget` (`tests/helpers/frame_budget.gd`): the **sim budget (6 ms) is judged per physics tick**; the **game CPU budget (8 ms) per rendered frame that ran exactly one tick**; and a new check fails the probe if more than **10% of frames ran two or more ticks** (catching up), which is how a game that cannot hold 60 fps shows. A slow tick inside a catch-up frame still counts against the sim budget. Budgets are unchanged. Each probe prints `sim_tick_ms_*` and `game_cpu_ms_*` with `multi_tick_frames=n/600`. First full run (dev PC, throttled): swarm 5.19 / 6.29 (0 catch-up frames), raid level 5.54 / 7.36 (32), generated level 5.51 / 6.71 (10), ground loot 5.87 / 7.48 (18); every other probe passed. **Watch: the Good Luck! horde is at the sim budget** (sim per tick p95 6.07, 5.97, 5.76 over three runs; CPU 7.49, 7.74, 7.15). `sim_swarm` is about 3.0 of its 4.4 ms average, so the swarm step is the place to look if it creeps over.

**Stage 7a run** (2026-12-13, dev PC, throttled): every probe within budget once the event hulk's build budget was set (above). The 12x8 event level costs about 0.4 ms more sim p95 than 8x6 (5.72 against 5.34). The ground loot probe failed once on bit pixels (grains p95 0.818 against 0.8), then passed twice (0.650, 0.658); Stage 7a does not touch loot, so this is noise at the margin. **Watch** it with the Good Luck! horde (5.75 this run).

**Stage 7b tiles and props** (2026-12-14, dev PC, throttled). The raid now draws a TileMapLayer of front-facing tiles with a fade material per biome neighbour and step (TileData alternatives, `tile_blend.gdshader`), plus a growth layer; frame CPU is unchanged within noise (swarm 6.23, raid level 7.45, generated level 6.39 game CPU p95). Every probe passed except **event_level_300_mixed, whose sim p95 sits on its budget**: 6.32, 6.05, 5.97 ms over three runs (one fail), against 5.84 and 5.87 with props switched off (`prop_share` 0, same levels) and 5.72 at Stage 7a. The props (solid even when broken, so more blocked cells round the swarm) cost about 0.15 ms p95 on the 12x8 level. **Watch:** if it creeps further, lower `prop_share` in `data/generator.json` or look at `sim_swarm` (as for the Good Luck! horde).
