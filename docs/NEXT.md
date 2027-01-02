# This is what you need to do next

**Play the Scorpion** (merged to `main` with its gear; rollback point: `main` at `4d0fdb6`): It is in ordinary raids now: 4% on Medium up to 15% on Good Luck!, once you have got out alive three times; F10 in a raid still calls it at once (DESIGN §4). The owner likes it. Third pass to play: it presses you, so it should matter more than the crowd. Since the first: no marks on the floor, its poses are the warning; longer second and third hunts; a thinner horde. The run log's `hunts` column has the seconds of each hunt. New to try: it staggers when it is open, it roars and says YOU ARE BEING HUNTED about three seconds before it arrives, it has its own music, all its sounds are new, and it drops parts to craft from (below). The follower it replaces is gone. Still to do: run the full tests and the performance probes, then your sign-off. Its unit tests pass. Her and the Shoal are shelved for a super hulk boss event (branches `park/her-alone` and `park/the-shoal`).

**Play the loop round it** (merged to `main` from `feature/scorpion-gear`; rollback point for the gear alone: `feature/stalker-scorpion`). F9 on the ship: the all upgrades profile, then OF EACH COMPONENT (the parts to craft the set) and OF EACH PART (the black hearts).

1. **The charge with a minigun.** All four pieces on, hold the dash and keep firing. It is two seconds now. Long enough? Too long?
2. **Charging into walls.** No stagger any more: a wall turns you the way you steer. Does it keep its speed in tight rooms?
3. **Two pieces.** Worth wearing before you have four?
4. **HUNTED on the altar.** Two hearts buy one launch. Worth it, when dying there loses them?
5. **Losing the set.** Copies take ordinary parts and 600 bits a piece. Cheap enough that you wear it, dear enough that you care?

**Everything up to Draft 106 is signed off (owner, 2026-12-31).** The old playtest lists are gone from here; they are in this file's git history.

**Play Draft 107: you go to what you called.** Merged to `main` from `feature/ritual-runs`. Rollback point: `main` at `1050830`. Your save still works.

1. **The first Minor.** The altar takes you to the cannon by itself. Clear, or too sudden?
2. **Only that hulk can be fired at** until you launch at it. Fair? Esc is the launch bay, to dress for it.
3. **The first Major.** Do you know what you are agreeing to before you hold?
4. **Die on that Hard hulk.** The bounty counts anyway. Does the talk with Umbra still make sense?

To see the first Major quickly: F9, FIRST RUN, START IT keeps the lessons on; the RITUALS row gives parts.

**Play biome loot** (Draft 109, step 1; branch `feature/biomes`, rollback point `main` at `a411c86`). Your save still works. Its unit tests are written but not run.

1. **Can you tell?** Does a Science room feel like the place for Chemical parts, and Industrial for Mechanical?
2. **Mechanical parts.** A hulk with all three biomes gives about 40% fewer than before, and Flesh parts fill the gap. Going to Industrial for them: good, or a chore?
3. **70%** is `biome_share` in `data/loot_rules.json` if it is too strong or too weak.

**Play Biodome** (Draft 110, step 2; branch `feature/biodome`, rollback point `9bbb4fc`, the end of biome loot). Your save still works. Unit, e2e and performance tests pass. About 60% of the small hulks hold some of it, and every offer has at least one; the cannon says which. To have Lee's quest already taken, F9 and the mid profile.

1. **The plants.** Do you look at a patch and wonder? Is the shake enough of a clue, or too much? Can you still read a fight inside them?
2. **The boom at 5 s.** 30 to you a pass. Do you lead the swarm into it?
3. **The Seeder.** Twelve swarmers if you ignore it. Do you run at it, or at the seeds?
4. **The First seed.** Cutting your way out, three slashes a doorway, with the swarm slipping through: tense, or a chore by the fifth?
5. **The pump room.** The chip is past the water. Clear that you dash over it?

Numbers: `data/plants.json`, `data/machines/boom.json`, `data/enemies/seeder.json`, and `first_seed` in `data/prizes.json`.

## Waiting for the owner

- **The second monster part.** The unsigned note asks for 2, but only the first is sure (`Arrivals.needs_part`); after that it is half the time. Proposed: keep it sure until both are home.
- **The biomes**, `docs/plans/biomes.html`: steps 1 (loot) and 2 (Biodome) are built, see above. Step 3 is what opens each biome and the swap of Flesh and Biodome. Read the plan before designing anything for Church, Cryolab or Mycelium.
- **The last three biomes**, `docs/plans/last-biomes.html`: Cryolab, Mycelium, Church and what opens each biome, as one build. The page has a playable room for each and waits for the owner's answers; build nothing of it before that. Its pictures come from `tools/blender/last_biomes_mockup.py` and are mock-ups, not game art.
- **The super hulks**, `docs/plans/super-hulks.html`: look at it again after the biomes. Umbra replaces Ma Gullet as the last boss.

## Still open, not built

- Gideon's own bounties against hulks, his talk after the third Major, and the endings of the three side stories.
- The other 15 guns still have the old sounds (flesh guns, saw launcher, tar gun and the rest).
- A free kit that can take on Hard. The game's name: OVER / HAUL is taken on Steam.
- Easy-only loot, the bandolier's new name and job, the Spacers' ship upgrades, buffs matched to loadouts, the launch music.

## On the back burner

- **The Hoarders**, a second horde that is dug in: you punch into dens sealed by healing scab, rob them and get out. Two playable sketches, `docs/plans/hoarder-den.html` and `docs/plans/hoarder-sitter.html` (the boss inside). The owner is not sure about it and may not pursue it (2027-01-02). Kept as a record only; do not build on it.

## Good to know

- The performance pass is done. The Good Luck! horde is still the closest to its budget (sim 5.99 of 6.0 ms; it can fail a run now and then); more room there means reworking the swarm step.
- For balance runs, use a save you have never pressed F9 on, and send `run_log.csv` (in the game's user folder).
- Run e2e with `--ignoreHeadlessMode --headless`. In a window, six or seven older checks fail.
- Numbers for the frame probes are in `docs/performance.md`.
