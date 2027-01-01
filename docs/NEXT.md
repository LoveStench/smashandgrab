# This is what you need to do next

**Play Her: the feast and the hunt** (`stage/16-the-shoal`; `main` is the rollback point). Start a raid from the editor and press **F10**: a feast is laid in a big room. F10 again brings her at once. F3, Shoal, has the numbers.

1. **Finding a feast.** There is no arrow yet, only the sound. Do you come across it, or do you need one?
2. **Watching, sneaking past, ambushing.** Is each worth doing?
3. **The turns.** Swarm, scream, hunt, swarm. Is the swarm's share long enough? Does her scream feel like a threat or a rescue?
4. **Alone in tight rooms.** Is being hunted by her alone exciting?
5. Sounds are rough and she has no attack or death poses. The unit tests are written and not run.

**Everything up to Draft 106 is signed off (owner, 2026-12-31).** The old playtest lists are gone from here; they are in this file's git history.

**Play Draft 107: you go to what you called.** Merged to `main` from `feature/ritual-runs`. Rollback point: `main` at `1050830`. Your save still works.

1. **The first Minor.** The altar takes you to the cannon by itself. Clear, or too sudden?
2. **Only that hulk can be fired at** until you launch at it. Fair? Esc is the launch bay, to dress for it.
3. **The first Major.** Do you know what you are agreeing to before you hold?
4. **Die on that Hard hulk.** The bounty counts anyway. Does the talk with Umbra still make sense?

To see the first Major quickly: F9, FIRST RUN, START IT keeps the lessons on; the RITUALS row gives parts.

## Waiting for the owner

- **The second monster part.** The unsigned note asks for 2, but only the first is sure (`Arrivals.needs_part`); after that it is half the time. Proposed: keep it sure until both are home.
- **The biomes**, `docs/plans/biomes.html`: comes first. Read it before designing anything for Church, Biodome, Cryolab or Mycelium.
- **The super hulks**, `docs/plans/super-hulks.html`: look at it again after the biomes. Umbra replaces Ma Gullet as the last boss.

## Still open, not built

- Gideon's own bounties against hulks, his talk after the third Major, and the endings of the three side stories.
- The other 15 guns still have the old sounds (flesh guns, saw launcher, tar gun and the rest).
- A free kit that can take on Hard. The game's name: OVER / HAUL is taken on Steam.
- Easy-only loot, the bandolier's new name and job, the Spacers' ship upgrades, buffs matched to loadouts, the launch music.

## Good to know

- The performance pass is done. The Good Luck! horde is still the closest to its budget (sim 5.65 of 6.0 ms); more room there means reworking the swarm step.
- For balance runs, use a save you have never pressed F9 on, and send `run_log.csv` (in the game's user folder).
- Run e2e with `--ignoreHeadlessMode --headless`. In a window, six or seven older checks fail.
- Numbers for the frame probes are in `docs/performance.md`.
