# This is what you need to do next

**Stage 8, progression, is built and waiting for your playtest (2026-12-22).** Branch `stage/08-progression`, rollback point `stage-07d`. Merged to `main` and tagged `stage-08` at the owner's request, ahead of the playtest, so it is **not signed off yet**. Stages 7c and 7d are signed off. After sign-off: the weapons and gear design pass for Stage 9.

## Stage 8: please test

**Start a new game**: the save format changed, so older saves won't load. To see the end state, press F9 on the mothership and load "All upgrades".

**What to look at**
1. **COMMS.** Lee, the Doctor, Mabel and Gideon, each with TALK, QUESTS and UPGRADES (Mabel also has BENCH). A gold square means something to do. Accept a side quest from each: finishing one opens the next tier.
2. **Upgrades.** Does the first tier cost about one run? Do they feel worth it?
3. **Full tree against a new game** on Easy: about 1.25x is the aim, by feel.
4. **The second dash charge**, the Doctor's big unlock.
5. **Run-start buffs.** Once Lee has sold you a slot, press 1-6 on the cannon.
6. **The mouse wheel** swaps guns; one flick is one swap.
7. **The bench.** Learn a blueprint, then craft.

**My calls, easy to change**
- Buffs are picked with keys, not clicks, because the mouse aims the cannon.
- The bay shotgun is a separate, weaker common gun (`godot/data/weapons/bay_shotgun.json`).
- You keep what a bring-back quest asks for.
- Learned blueprints stop dropping, unless a quest wants one.
- The nest and loot readouts are estimates.
- A side quest on offer badges its NPC, not the COMMS tab.
- Costs, tiers and quests: `godot/data/trees/`, `side_quests/`, `radiant/`, `progression.json`.

**Yours to rewrite:** every line the three new NPCs say (`godot/data/npcs/`, `godot/data/side_quests/`).

**Checked (2026-12-22):** lint, unit, e2e (headless) and screenshots pass. Two perf probes fail, and fail on `stage-07d` too: the ground loot stress probe is over budget, and the Good Luck! horde probe misses its crowd floor (`docs/performance.md`).
**Open test issue:** run e2e with `--ignoreHeadlessMode --headless`. In a window, six or seven checks in `kit_test`, `raid_level_test` and `raid_sandbox_test` fail, on `stage-07d` as well. Window size explains only the pod arrow one; the rest is not explained yet.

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
