# This is what you need to do next

**Stage 9, weapons and gear, is built and waiting for your playtest (2026-12-22).** Branch `stage/09-weapons-gear`, not merged. **Rollback point: `main` (tag `stage-08`).** Stage 8 is signed off.

## Stage 9: please test

**Start a new game**: the save format changed. To try everything at once, press F9 on the mothership, load "All upgrades" and press ALL GEAR. In a raid, F4 cycles through every gun.

**What to look at**
1. **The guns.** Twenty-three new ones in nine niches. Does each niche play differently? Which would you never pick?
2. **Flesh guns.** They grow as they kill and go hungry when they stop. Can you feel the three stages? Their blueprints only drop once you buy Flesh guns from the Doctor.
3. **Gear on LOADOUT.** Click a slot under the guns. Two implant sockets are open; the Doctor opens two more.
4. **Random buffs.** Two per piece, different on each copy. Craft the same thing twice to see it.
5. **The bench.** There are now 67 things to make, so it has ALL, GUNS, GEAR and READY filters.

6. **Telling items apart (new, Draft 54).** Shape is the type, colour is the rarity: diamond part, capsule weapon, shield gear, circle implant, page blueprint, hexagon story item. Stims and grenades sit on a white plate and say FULL when you have no room. Is it clear at a glance?
7. **The edge of the map (new, Draft 55).** Walk into a corner: the camera should stay with you and show stars outside the hull.
8. **Drops (new, Draft 56).** Far fewer guns, more blueprints. Does a raid still leave you with something new to try? Does a blueprint feel like an event? Bits went up 11-16%: are prices still right?

**Not built:** weapon **mods**, because they have no design yet, and **dual wielding**, which was planned to come with them.

**My calls, easy to change**
- **Gear may be too strong.** A perfect epic set is worth about 1.8x with two implants and 2.1x with four; the aim was about 1.6x. I kept the numbers from the sheet.
- The prospector pays 1 extra bit a kill, not 5, which would have flooded the economy.
- The siren gun adds 0.3 threat a kill. The sawn-off does 9 damage a pellet.
- The freebie kit takes no gear: yours stays home, safe.
- Armour and the spare heart don't help when you run out of oxygen. Armour stops at 60%.
- Rarities, recipes, names and flavour text are mine.
- Numbers: `godot/data/weapons/`, `godot/data/gear.json`, `godot/data/items/`.

**Checked (2026-12-22):** lint, unit (1,813), e2e (headless, 317) and screenshots (36) pass, and `build/windows/Game.exe` is exported and starts. The new-guns perf probe is within budget. The same two perf probes fail as in Stage 8: ground loot stress, and the Good Luck! horde's crowd floor (`docs/performance.md`).
**Not checked since:** the Draft 54 to 56 changes compile and lint clean, but no tests, screenshots or perf probes have been run on them, and the exported build is from before them.
**Open test issue (from Stage 8):** run e2e with `--ignoreHeadlessMode --headless`. In a window, six or seven older checks fail and only the pod arrow one is explained.

**Still open from 7d (DESIGN §12):** the launch music, and whether buffs feel rare below Good Luck!.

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
