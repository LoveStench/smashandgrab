# This is what you need to do next

Written 2026-12-12, after the horde rework. Everything is on `fix/stage-06-second-playtest` (Drafts 36 to 39), **not merged or pushed**. Tags `stage-05` and `stage-06` wait for your sign-off.

## Play this

Play `build/windows/Game.exe`, or play from the editor to get the run log (the exported game doesn't write it).

1. **Shmup:** does it grab you from the first second? Is a low-threat hulk still fun, and is a high one fair now?
2. **Stash:** pick and recycle single items. Your existing save repairs itself when it loads.
3. **Style rank** (under the thermometer): C from 3 kills, B 10, A 25, S 50, with 3 s to keep the chain. Too easy or too hard to hold?
4. **The horde:** it is now 250 enemies you beat, then 20 s of locked threat. Can you beat it with a weak kit? Does it still anger too easily, or now too rarely? Does the cool-off give you time to loot?
5. **Oxygen:** 4:00, +20 s per nest. Is it pressing without being unfair?
6. **Extraction:** the pod alarm now pours the horde in for the whole 10 s, at a fifth of the angered rate (about 45 enemies). Can you hold it?

## New: debug profiles

**F9 on the mothership.** Start from a ready-made profile (NEW GAME, MID GAME, QUEST READY, RICH), quick save and load the whole profile, step a quest through its states, or add bits and items. It changes the slot you are in. The ready-made profiles are files in `godot/data/dev_profiles/`; copy one to add your own.

## My calls, easy to change

All are one number in `godot/data/raid.json`:
- The extraction horde's rate (`alarm_horde_scale` 0.2; 1 is the full angered rate, 0 is off).
- The horde: `horde_size` 250, `horde_cool_seconds` 20, and how fast threat builds, `threat_kill_scale` 0.8 (was 0.6: a bit too slow).
- C needs 3 kills (`style_c_kills`).

Also my call: the style rank multiplies kills only, not containers, and nest air stops at a full tank.

## After

When you're happy I merge and tag `stage-05` and `stage-06`. Test and perf results are in `docs/performance.md`.

Still open, not built: the cannon view (DESIGN §2), the Spacers' ship upgrades, found-in-raid buffs, buffs matched to loadouts.
