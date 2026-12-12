# This is what you need to do next

Written 2026-12-12, after your Stage 5 and 6 playtest. Your feedback is built on `fix/stage-06-second-playtest` (Draft 36), **not merged or pushed**. Tags `stage-05` and `stage-06` wait for your sign-off.

## Test results (2026-12-12, dev PC)

- Unit and e2e **1725/1725**, screenshots **29/29**, data lint and import clean. The Windows export builds and quits cleanly.
- Perf: every probe passes. The first run failed while Steam was busy; alternated with `main` for three rounds, the two match. Details in `docs/performance.md`.

## Play this

Play `build/windows/Game.exe`, or play from the editor to get the run log (the exported game doesn't write it).

1. **Entry:** one hulk near 27% and one near 69%. Can you tell them apart now? Is 69% still forgiving?
2. **Quick cuts:** about 2.3 s of visuals round the shmup, was 7. Too fast to follow anywhere?
3. **20 s shmup:** right length? It is one commit ("the shmup is 20 s"), so it can be reverted alone.
4. **RPG:** one press fires four rockets. A whole volley at your feet costs 60 health.
5. **Ammo:** 500 cap, boxes +90, 200 free, freebie 250. Is running dry now your own fault?
6. **Threat** no longer drains when it is quiet. It still drains once the horde is angered.

## Decide this

Open `docs/plans/going-fast-ideas.html`, pick, and paste the answers back. Nothing in it is built.

## After

When you're happy I merge and tag `stage-05` and `stage-06`.

Still open, not built: the cannon view (DESIGN §2), the Spacers' ship upgrades, found-in-raid buffs, buffs matched to loadouts.
