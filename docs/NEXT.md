# This is what you need to do next

Written 2026-12-21. **Stage 7d: the ram launch (Draft 50), on `stage/07d-ram-entry`, cut from `main` (`stage-07b`).** The bullet hell is cut: the cannon fires and the drop ship rams the hulk in about 3 s, then the dock landing. Raid buffs now drop from nests and elites. Rollback point: `main` / tag `stage-07b` (nothing else on this branch). Doors (Draft 49) are separate, on `stage/07c-doors`.

## Stage 7d: please test

Play from the mothership as usual (F5). Test results: see the summary at the end of this task (and the run below).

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

**Perf.** The raid probes now run with buff drops off so they keep measuring a fixed player, and a new probe runs the event hulk with fire rate, damage and speed buffs each at 3 stacks: 6.12 ms sim p95, no worse than unbuffed (5.64-6.21 across runs). Open: the event hulk, the Good Luck! horde and ground loot all sit on the 6.0 ms sim budget (failing about half their runs, on `main` too). I suggest a short sim optimisation pass to win back about 10% before Stage 8 adds more per-frame work.

**Stage 8:** the decisions doc ("Stage 8 progression decisions") has your answers to Questions 1-3 and my push-back; Questions 4-8 are still open there (Question 4 now has option E; Question 7 is rewritten for the Spacers' run-start buffs).

## Earlier: Stage 7b

Written 2026-12-14. **Stage 7b (tiles, blends, props) signed off by the owner ("looks great") and merged to `main`, tagged `stage-07b`.** Built on `stage/07b-render` (cut from `stage/07b-tiles`, the state before the renderer). Design: Draft 48. Still open: doors (DESIGN §12).

## Stage 7b: please test

Play from the mothership as usual (`build/windows/Game.exe`, or F5). Lint, all unit and e2e tests pass; perf probes pass except the event hulk's sim, which sits on its budget (see Watch).

**What to look at**
1. **Walls face you.** A wall with floor below shows its front (plain, screens, consoles, machines); other walls are dark tops with a trim. Industrial is rust and steel, Science dimmed white and mint, Flesh dark steel being eaten.
2. **Biome borders fade.** Colours slide from one biome to the next over about a room either side. Can you tell where one ends?
3. **Flesh growth.** Muted meat patches on Flesh floors and drips on its walls, thinning across a border. Do gore and enemies still read on top of it?
4. **Props.** Cabinets, chests, glass lockers, terminals and big machines, each with its own loot. Shoot or punch one: it bursts into loot but stays standing, open or gutted.

**My calls, easy to change** (`godot/data/hulk_tiles.json`, `godot/data/generator.json`)
- Blend radius 16 tiles each side (`blend_radius`), raggedness 0.06 (`blend_jitter`; 0.12 left single dark tiles that looked like holes).
- Growth on 40% of Flesh floors, 50% of its wall faces (`growth_floor`, `growth_face`); I muted it after the first look, when it read as gore.
- Props on 45% of filled container spots (`prop_share`), weights in `prop_weights`; only where two tiles stay clear round them or with their back to a straight wall, so no passage is pinched.
- Broken props stay solid (they block like walls). Prop HP: cabinet 40, chest 90, glass locker and terminal 60, machine 160 (`data/containers/`).

**Not done: doors.** The extension pack's doors are drawn in the other pack's colours and for one wall direction; bulkheads keep their drawn look. Your call (DESIGN §12): recolour them for horizontal walls only, draw new front-facing doors in-house for both directions, or keep the drawn ones.

**Watch**
- The event hulk's sim p95: 6.32, 6.05, 5.97 ms against 6 (props cost about 0.15 ms; `docs/performance.md`).

## Next

**Sound pass (branch `audio/music-pass`, 2026-12-13).** Music is in (CC0, crossfaded by flow state). Owner's answers: ambient stays on the mothership, but the entry and the raid need hard-hitting music (options: `docs/plans/music-options.html`, all CC0, waiting for picks); free CC0 packs only; one hulk song, not one per biome; Claude picks the order of sound replacement: **creatures and gore first, then guns**, from the CC0 OpenGameArt packs (`docs/plans/sound-options.html`). Gameplay-critical cues stay in-house. **Tried and rolled back on 2026-12-13:** the owner did not like the first CC0 picks (four guns from The Free Firearm Sound Library, rubberduck creatures, EZduzziteh squishes). The owner is choosing sounds themselves next week; all sound effects stay synthesized placeholders until then.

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
