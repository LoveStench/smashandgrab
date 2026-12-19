# This is what you need to do next

Written 2026-12-19. **Stage 7c (doors) built on `stage/07c-doors`, for playtest.** Design: Draft 49 (owner picked option b: in-house front-facing doors for both wall directions, animated). Stage 7b is merged and tagged `stage-07b`.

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
