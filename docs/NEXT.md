# This is what you need to do next

**Stage 8 (2026-12-21):** branch `stage/08-progression` (rollback point: tag `stage-07d`). Your Stage 8 answers are written into DESIGN.md as **Draft 51**. The build plan, with every tree node, cost, quest draft and an interactive mockup of the COMMS upgrade card and the cannon buff picker, is `docs/plans/stage-08-build.html`. It waits for your approval and three calls: what Mabel sells before mods, how 1.25x is measured, and at most 3 story items per quest. Tests are not run until you say.

Written 2026-12-21. **Stages 7c (doors, Draft 49) and 7d (the ram launch, Draft 50) and the raid sim perf pass are merged to `main` and tagged `stage-07c` and `stage-07d`** at the owner's request ("get everything into main"), ahead of their playtests: playtest both on `main`. The branches are kept. Next stage: 8 (plan `docs/plans/stage-08-plan.html`, decisions in the Stage 8 decisions doc).

## Stage 7d: please test

Play from the mothership as usual (F5). 

**What to look at**
1. **The launch.** Fire the cannon: flash, the flight with your target hulk growing ahead, PREPARE FOR INSERTION as the ship goes white-hot, the hull plating rushing up, then the impact (a frozen frame, a white flash, the breach, sparks and shards, a heavy shake). Does it sell the ram? Is 3.7 s right?
2. **Buffs in the raid.** Kill a nest: a diamond pops out, hangs, then flies to you; the HUD shows "DMG +10%" and the BUFFS line. Elites (Good Luck! hulks only) drop one a quarter of the time.

**My calls, easy to change**
- Beat timings, shake and debris: `godot/data/entry.json` (flash 0.12, flight 1.4, overdrive 0.7, rush 0.35, impact 0.55 with a 0.07 freeze; shake 3 / 6 / 16 px; 90 sparks, 18 shards).
- Drops: `godot/data/raid.json` (`buff_nest_chance` 1.0, `buff_elite_chance` 0.25, power-up hang 0.35 s, flight 360 px/s).
- A health buff heals what it adds; an oxygen buff enlarges the tank once (a replaced one keeps the air it gave).

**Your calls (DESIGN §12)**
- Launch music: the entry track now plays about 3 s before the raid track cuts in on the impact. Keep it as a sting, start the raid track at the launch, or find a short sting.
- Elites only come on Good Luck! hulks, so elsewhere nests are almost the only buff source.
- Parked: some control during the launch, as an interactive loading screen.

**Perf.** The raid probes run with buff drops off so they measure a fixed player; a new probe runs the event hulk fully buffed. The sim perf pass (`perf/raid-sim-headroom`, merged) won back 10-15% of sim p95: every raid probe has about 10% headroom. Still open: `ground_loot_perf_test` whole-frame CPU sits on its 8 ms budget, because of the gore canvas (`docs/performance.md`).

**Stage 8:** the decisions doc ("Stage 8 progression decisions") has your answers to Questions 1-3 and my push-back; Questions 4-8 are still open there (Question 4 now has option E; Question 7 is rewritten for the Spacers' run-start buffs).


## Stage 7c: please test

Run the checks first (see the bottom of this section), then play from the mothership with F5.

**What to look at**
1. **Doors in horizontal walls** are roller shutters: a dark housing with a teal light and frame posts. F drops the shutter (slats, with a teal hazard bar at the bottom); F again rolls it back up.
2. **Doors in vertical walls** are seen side-on: a blade rises out of a floor slot with teal stripes, with a cap at the top and a small front face at the bottom.
3. **Damage.** A shut door at half HP or less shows dents; a broken one hangs torn (shutters) or leaves jagged stubs (blades).
4. Can you tell open from shut at a glance in all three biomes, and while the swarm is on top of it?

**My calls, easy to change**
- Doors keep their own steel and teal in every biome (not recoloured), so a bulkhead always reads as one (`BulkheadArt` palette).
- The animation takes 0.2 s (`anim_seconds` on the Bulkheads node); the door blocks or frees the moment F is pressed, so the picture lags the truth by at most that.
- Battered from half HP (`BulkheadFrames.BATTERED_BELOW`).

**Checks to run** (PowerShell, project root; set `$env:GODOT_BIN` first)
- `& $env:GODOT_BIN --headless --path godot --import` (look for `ERROR` lines)
- `.\tools\lint.ps1` (licences.json was rebuilt)
- From `godot/`: `.\addons\gdUnit4\runtest.cmd -a res://tests/unit --ignoreHeadlessMode --headless` (new: `raid/bulkhead_frames_test`, `raid/bulkhead_art_test`, `raid/bulkhead_view_test`)
- e2e and perf: `.\addons\gdUnit4\runtest.cmd -a res://tests/e2e`, then `..\tools\throttle.ps1 addons\gdUnit4\runtest.cmd -a res://tests/perf` (doors are now textured quads instead of rects; watch the event hulk's sim, already at its 6 ms budget)

**Watch**
- The event hulk's sim p95 was 6.32, 6.05, 5.97 ms against 6 before this stage (`docs/performance.md`).

## Next

**Sound pass (branch `audio/music-pass`, 2026-12-13, merged to `main`).** Music is done: ambient on the mothership, boss-battle tracks in the entry and the raid (CC0; `docs/changelog.md`). Owner's answers: free CC0 packs only; one hulk song, not one per biome; Claude picks the order of sound replacement: **creatures and gore first, then guns**, from the CC0 OpenGameArt packs (`docs/plans/sound-options.html`). Gameplay-critical cues stay in-house. **Tried and rolled back on 2026-12-13:** the owner did not like the first CC0 picks (four guns from The Free Firearm Sound Library, rubberduck creatures, EZduzziteh squishes). The owner is choosing sounds themselves next week; all sound effects stay synthesized placeholders until then.

Owner, 2026-12-13: Stage 7a signed off; a real UI pass is wanted later (not scheduled).



## Earlier (Draft 41) notes

### Checked

Ready to playtest with F5. Data lint and the full unit and end-to-end suite pass (2026-12-12). Of the 12 performance probes, the ground loot stress probe is just over budget (about 8.3 of 8 ms), the same before and after Draft 41 (`docs/performance.md`). `build/windows/Game.exe` is still the old game.

### What changed

1. **Threat is your pace.** It starts empty, climbs with every kill and container, holds for 2 s, then falls slowly. C, B, A and S are bands on the meter and set how good and how much the loot is. Enemies keep arriving, faster the higher it is.
2. **The meter is a slot machine.** Chasing lights, sparks and a bigger letter at each rank; S shakes.
3. **Difficulty.** Hulks are Easy, Medium, Hard, Extreme or Good Luck! One of the three is always Easy. Threat sets how much loot you get; difficulty sets the best it can be (Easy rare, Medium and Hard epic, above that everything), who you fight and how many at once. Very rarely an easier hulk gives a LUCKY DROP.
4. **No ammo.** Two weapons on 1 and 2. The revolver is Last Resort: found, weak, worth 4 bits.
5. **Emergency life pods.** At the end of dead-end corridors. F sets one off: threat locks, the horde comes and never stops, and the pod is ready after 30 s and waits for you.

### What to look for

- Does S on Easy now feel different from S on Hard? Is Easy too tame?
- Can you pick out elites in a Good Luck! crowd?
- Can you reach S in about a minute of good play, and does it feel hard to lose?
- Is S worth the danger, and does C feel poor?
- Do you venture out from the pod while the horde is on, or camp it?
- Is 30 s right? Is the horde beatable on Easy and silly on Good Luck!?
- Do you ever want to swap weapons mid-fight?

### My calls, easy to change

Numbers are in `godot/data/raid.json` and `godot/data/difficulties/` unless said otherwise.
- A ready pod needs 1 s of standing in the zone to board (`pod_board_seconds`).
- The horde gets tougher by 20% a minute (`horde_tough_per_minute`), up to 60% tough kinds.
- Stims and grenades you have no room for now wait on the ground, as ammo used to.
- Last Resort does 40 damage at 1.4 shots a second (`godot/data/weapons/revolver.json`).

## Still open, not built

**Easy-only loot** (owner, backburner): parts that only spawn on easier hulks, for staple crafts.

The bandolier's new name and job, the Spacers' ship upgrades, found-in-raid buffs, buffs matched to loadouts.
