# This is what you need to do next

Written 2026-12-12, after the Draft 40 rework. Everything is on `fix/stage-06-second-playtest` (Drafts 36 to 40), **not merged or pushed**. Tags `stage-05` and `stage-06` wait for your sign-off.

## Checked

Ready to playtest with F5. Data lint, the full unit and end-to-end suite, the screenshots and all 11 performance probes pass (2026-12-12). The flow field probe is at 1.49 of its 1.5 ms budget, as before this work. `build/windows/Game.exe` is still the old game.

## What changed

1. **Threat is your pace.** It starts empty, climbs with every kill and container, holds for 2 s, then falls slowly. C, B, A and S are bands on the meter and set how good and how much the loot is. Enemies keep arriving, faster the higher it is.
2. **The meter is a slot machine.** Chasing lights, sparks and a bigger letter at each rank; S shakes.
3. **Difficulty.** Hulks are Easy, Medium, Hard, Extreme or Good Luck! One of the three is always Easy.
4. **No ammo.** Two weapons on 1 and 2. The revolver is Last Resort: found, weak, worth 4 bits.
5. **Emergency life pods.** At the end of dead-end corridors. F sets one off: threat locks, the horde comes and never stops, and the pod is ready after 30 s and waits for you.

## What to look for

- Can you reach S in about a minute of good play, and does it feel hard to lose?
- Is S worth the danger, and does C feel poor?
- Do you venture out from the pod while the horde is on, or camp it?
- Is 30 s right? Is the horde beatable on Easy and silly on Good Luck!?
- Do you ever want to swap weapons mid-fight?

## My calls, easy to change

Numbers are in `godot/data/raid.json` and `godot/data/difficulties/` unless said otherwise.
- A ready pod needs 1 s of standing in the zone to board (`pod_board_seconds`).
- The horde gets tougher by 20% a minute (`horde_tough_per_minute`), up to 60% tough kinds.
- Stims and grenades you have no room for now wait on the ground, as ammo used to.
- Last Resort does 40 damage at 1.4 shots a second (`godot/data/weapons/revolver.json`).

## Still open, not built

**What difficulty means** (owner, 2026-12-12): every hulk feels the same once you reach S. A proposal is with the owner; nothing decided.

The bandolier's new name and job, the cannon view (DESIGN §2), the Spacers' ship upgrades, found-in-raid buffs, buffs matched to loadouts.
