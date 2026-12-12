# This is what you need to do next

Written 2026-12-12. **Everything is on `main`**: Stage 5 (the mothership) and Stage 6 (the entry) are merged and the full test suite has been run on them. Neither stage is signed off: tags `stage-05` and `stage-06` wait for this playtest.

## Test results (2026-12-12, dev PC)

- Unit **1437/1437**, e2e **262/262**, screenshots **29/29** (every image looked at), data lint and import clean. The Windows export builds, opens and quits with no errors.
- Perf: the full run had **one failure, ground loot's whole frame** (sim p95 6.24 of 6, CPU 9.11 of 8). Run on its own it passed 3 of 3, level with `stage-04`, so nothing has regressed, but it has almost no headroom. The loot and bit-pixel numbers that failed on 12-11 are back in budget, which points at the PC that evening. Details in `docs/performance.md`.
- The entry is cheap: 0.74 ms of 2 for a full bullet pool, 0.41 ms of 8 at threat 100.

The first run found four failures, all fixed:
- Nests dropped more stims and grenades than ammo once the SMG left their loot table. Stim and grenade weights went from 10 to 8, which puts their odds back where they were. **A balance change: watch it.**
- The entry's ship and wreck sprites were off the 32px grid (same art, padded canvas).
- Two tests were out of date (an item with no flavour line; a date fixed to 12-11).

## Set up

Play `build/windows/Game.exe` (exported 2026-12-12 on the PC this was run on), or `git pull` and play from the editor. **The run log for balancing is only written from the editor**, not by the exported game. Use a **new game** in an empty slot: older saves have the quest already accepted.

Dev keys in a raid: F3 tuning, F4 next gun, F6 adds a flight recorder.

## Playtest 1: the entry (new, matters most)

1. LAUNCH at a low-threat hulk, then at one of 60% or more.
2. Left mouse is the spread; right mouse is the laser (half speed while held). Only the white dot at the ship's centre can be hit.
3. Get hit on purpose until the pulses are gone, then once more: you should lose your newest buff.
4. Collect the same buff twice (it stacks), then fill three slots and collect a fourth kind (the oldest goes).
5. Esc, then GO IN NOW. On a later launch hold Space for 1 s to skip.

Pay attention to:
- **Is it dense enough?** The perf probe never saw more than 192 bullets on screen at threat 100, against a cap of 1,500. That may be too sparse for a bullet hell.
- **Can you read it?** The fast star streaks are about as bright as your own shots in the screenshots. Do they hide bullets or power-ups?
- Is 30 s right, and is the column wide enough?
- Are three automatic pulses too forgiving?
- **The smash-in:** hull rush, impact, ship crashing into the dock wall, character jumping out. Too long by the fifth time?

## Playtest 2: buffs in the raid

- The HUD lists them under your stats. HEALTH starts you on 115, OXYGEN adds 20 s.
- Can you feel DMG +10%, SPEED +8% or RATE +10%, at one stack and at three? If not, the numbers are too small to be worth chasing.

## Playtest 3: the mothership and your Stage 5 feedback

- **Quest:** COMMS shows it AVAILABLE. Before you accept, no hulk card names it; after ACCEPT at least one does. Bring the recorder home and HAND IN: 250 bits and a rifle.
- **Claims:** with a full stash (60) the rifle waits, then moves in by itself after you recycle something.
- **Freebie SMG:** grey, never found in a hulk, yours if you extract with it.
- **RPG** (F4): too strong, too weak, fun? A rocket uses 25 ammo and the blast hurts you up close.
- **Shotgun:** the HUD counts shells, one per shot.
- **Flavour text:** hover items on STASH and the pod screen.
- **Gideon's lines:** do they land?
- **LAUNCH maps:** the biggest hulk's map is drawn smaller than the small ones. Does it bother you?
- **Keys:** are 1-4, Esc and Enter comfortable?

## Playtest 4: saves and the whole loop

- Close the game on the mothership and CONTINUE: stash, quest and hulk offer should be the same.
- Close it in the middle of a raid: you should get LAST RUN LOST, and the gun is gone.
- Play three or four runs in a row. Is there enough ammo? Do nests feel right? Does it still feel quick with the entry in front of every raid?

## After

Send me notes in any form. When you're happy I tag `main` `stage-05` and `stage-06`.

Still open, not built: the cannon view (DESIGN §2), the Spacers' ship upgrades, found-in-raid buffs, buffs matched to loadouts.
