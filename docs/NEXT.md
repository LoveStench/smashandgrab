# This is what you need to do next

**Play Her, alone** (`stage/16-the-shoal`; `main` is the rollback point). Start a raid from the editor, get a swarm round you, and press **F10**. F10 while she is gone brings her back at once. F3, Shoal, has the numbers.

1. **The entrance.** Do you know at once that you are being hunted?
2. **Getting out.** With a weak gun, can you reach a pod and last 30 s? It should be hard and possible.
3. **Coming back.** Exciting the second and third time, or a drag?
4. Sounds are rough and she has no attack or death poses. The unit tests are written and not run.
5. The Shoal is parked on the branch `park/the-shoal`, perhaps for the big hulks.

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
