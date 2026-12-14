# This is what you need to do next

Written 2026-12-13. Stage 7a (the cannon and the hulk offer) is built on `stage/07-map-and-tiles`, not merged. Plan: `docs/plans/stage-07a-plan.html`.

## Stage 7a: please test

Run the tests and playtest the build in `build/windows/`. Lint and all unit and e2e tests pass; every perf probe is within budget (see Watch below).

**What to try**
1. LAUNCH tab: ENTER SHIP (or Enter). The mothership pushes in and the cannon opens.
2. Move the mouse to swing the view. Arrows at the edge point to hulks out of view (the event hulk's in teal). Put the reticle on a hulk to read it.
3. Hold the left mouse button on a hulk: the ring fills over 2 s, the view zooms and shakes, then it fires. Let go early and it resets. Esc goes back.
4. REROLL HULKS (100 bits) changes the three small hulks; the event hulk stays.
5. Fire at the same hulk twice: it is the same hulk, but a new part of it each time.
6. The event hulk is 12 by 8 rooms with 6:00 of air. Is it too big, or too long?

**What to look for**
- Does the hold to fire feel weighty, or slow? (`hold_seconds` in `godot/data/cannon.json`.)
- Is the mouse speed right? (`sensitivity`.) Is the field too big to find hulks quickly? (`field_radius`.)
- Do the hulk pictures read as their biomes?
- Is the event hulk a good raid, or a slog?

**My calls, easy to change**
- The event hulk's build budget is 400 ms, not the 250 I planned (it measured 297). It is built while the entry plays, so you only wait for it if you skip the entry.
- The reroll button greys out when you are short of bits; pressing Enter on the bay always opens the cannon.
- `hulk_select` and its sound are gone with the cards.
- The quest marker shows on every hulk holding an accepted quest's biome.

**Watch**
- The Good Luck! horde sits near the sim budget (5.75 ms of 6).
- The ground loot probe failed once on bit pixels (0.818 of 0.8 ms), then passed twice. Stage 7a does not touch loot.

## Next

**Sound pass (branch `audio/music-pass`, 2026-12-13).** Music is in (CC0, crossfaded by flow state). Owner's answers: ambient stays on the mothership, but the entry and the raid need hard-hitting music (options: `docs/plans/music-options.html`, all CC0, waiting for picks); free CC0 packs only; one hulk song, not one per biome; Claude picks the order of sound replacement: **creatures and gore first, then guns**, from the CC0 OpenGameArt packs (`docs/plans/sound-options.html`). Gameplay-critical cues stay in-house. **Tried and rolled back on 2026-12-13:** the owner did not like the first CC0 picks (four guns from The Free Firearm Sound Library, rubberduck creatures, EZduzziteh squishes). The owner is choosing sounds themselves next week; all sound effects stay synthesized placeholders until then.

Owner, 2026-12-13: Stage 7a signed off; a real UI pass is wanted later (not scheduled).

**Stage 7b, where it stands (2026-12-13, branch `stage/07b-tiles`).** Owner took the recommendations (Draft 46). The four packs are downloaded to `assets/incoming/oga/` (each page shows CC0; not registered, not imported). Style gate: Tech Lab 2 is front-facing at 32 px as hoped, but its colours are bright blue floors and olive walls, far from the art bible's dark, grimy hulk. The object set (7 props, muted teal, 3/4 view) fits. **Owner chose the recolour** (Draft 46). Next session: a `tools/` script that recolours the lab tiles per biome (with tests), then register them (manifest, licences, README credits, art bible), then the front-facing wall renderer, blends and props. **2026-12-14:** in-situ preview page `docs/plans/stage-07b-in-situ.html` (recolour variants per biome, wall and floor sets, props, blend styles, with tick boxes); Owner's picks recorded as Draft 47 (2026-12-14). Lab 1 walls and floors in every biome (owner, 2026-12-14). **Recolour done (2026-12-14):** `tools/gen_tile_recolours.gd` writes `assets/art/tiles/<biome>/` from `data/tile_recolour.json` (TileRecolour, linted, 24 tests including a stale-sheet check); Tech Lab 1 and the Sci-Fi Object Set are registered (manifest, licences, README, art bible). The Tech Lab 1 sheet has its 16 px margin cropped so it sits on the 32 px grid. Next: the front-facing wall renderer (TileSet from the recoloured sheets; wall tops are built from 16 px quarters, so the atlas likely needs repacking to a regular grid), then colour-fade blends, the Flesh growth overlay, the extension's doors, and props as crates.

Stage 7b: tile sets, blends and props. I will put together a page of permissively licensed tile set options, grouped by wall style (flat or front-facing, never mixed), with animation options including none, for you to pick from.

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
