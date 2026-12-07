# Build order

Stages and exit criteria. Each stage is a branch `stage/NN-name` cut from `main`. Each stage ends with a playtest: a playable build plus test results, then owner sign-off and a merge. Taken from DESIGN.md §11; DESIGN.md wins if they differ.

| # | Stage | Branch | Status |
|---|---|---|---|
| 0 | Setup | `stage/00-setup` | Done (`stage-00`) |
| 1 | Raid sandbox | `stage/01-raid-sandbox` | Playtest |
| 2 | Raid systems | `stage/02-raid-systems` | Next |
| 3 | Combat lock and loot | `stage/03-loot` | |
| 4 | Procgen | `stage/04-procgen` | |
| 5 | Mothership | `stage/05-mothership` | |
| 6 | Entry | `stage/06-entry` | |
| 7 | Map and tile sets | `stage/07-map` | |
| 8 | NPCs, unlocks, polish | `stage/08-npcs` | |

## 0. Setup
Godot project, gdUnit4, input map, 960x540 game screen with scaling for 1080p, 1440p and 4K, pre-commit formatter hook, docs in `docs/`, asset manifest.
**Exit:** import clean; unit tests pass; screenshots at 1080p, 1440p, 4K and ultrawide checked; project opens in the editor and runs the scale test pattern.

## 1. Raid sandbox
Player (WASD, mouse aim, dash), one weapon with an ammo pool, pistol fallback, melee knockback, 100+ melee swarm enemies on a ground flow field, a test room, first data files and the data lint command, perf probe.
**Exit:** 300 swarm enemies at 60fps on the throttled profile (or a measured fallback plan); feel playtest; readability of the swarm at 960x540 confirmed at 1080p and 1440p.

## 2. Raid systems
Agro range, bulkheads, ranged and flying enemies (air field, gaps), nests and roaming packs, threat meter, oxygen timer, escape pods and alarm.
**Exit:** one full raid (in, fight, extract or die) in a hand-made test level.

## 3. Combat lock and loot
Combat state and vignette, loot drops, item model, pick-up, backpack, bits, vending machine.
**Exit:** fight-then-loot rhythm playtested; ground loot perf probe within budget.

## 4. Procgen
Generation from authored chunks with one tile set; seed sweep tests for reproducibility and solvability.

## 5. Mothership
Freebie kit, stash, bit pool, loadout, one quest, saves (3 slots, atomic, run-in-progress loss).

## 6. Entry
Bullet-hell entry and the smash-in cutscene; bullet pool perf probe.

## 7. Map and tile sets
Map screen, a second tile set and blends.

## 8. NPCs, unlocks, polish
NPC comms, unlock trees, market, hand-built level, story, credits and Licences screens.
