# Build order

Stages and exit criteria. Each stage is a branch `stage/NN-name` cut from `main`. Each stage ends with a playtest: a playable build plus test results, then owner sign-off and a merge. Taken from DESIGN.md §11; DESIGN.md wins if they differ.

| # | Stage | Branch | Status |
|---|---|---|---|
| 0 | Setup | `stage/00-setup` | Done (`stage-00`) |
| 1 | Raid sandbox | `stage/01-raid-sandbox` | Done (`stage-01`) |
| 2a | Raid systems | `stage/02a-raid-systems` | Done (`stage-02a`) |
| 2b | Roster | `stage/02b-roster` | Done (`stage-02b`); playtested, fixes folded into 3 |
| 3 | Loot | `stage/03-loot` | Done (`stage-03`) |
| 3b | Pod screen | `stage/03b-pod-screen` | Done (`stage-03b`) |
| 4 | Procgen | `stage/04-procgen` | Done (`stage-04`) |
| 5 | Mothership | `stage/05-mothership` | Merged, tests run 2026-12-12; waiting on the second playtest and sign-off (plan: `docs/plans/stage-05-plan.html`) |
| 6 | Entry | `stage/06-entry` | Merged, tests run 2026-12-12; waiting on the playtest and sign-off (plan: `docs/plans/stage-06-plan.html`) |
| 7 | Map and tile sets | `stage/07-map` | |
| 7d | Ram launch (the bullet hell is cut) | `stage/07d-ram-entry` | Built 2026-12-21 (Draft 50); waiting on the playtest and sign-off |
| 8 | Progression (Drafts 51-52) | `stage/08-progression` | Built and merged 2026-12-22; playtest and sign-off pending |
| 9 | Weapons and gear (mods, dual wielding) | `stage/09-gear` | After a weapons and gear design pass |

## 0. Setup
Godot project, gdUnit4, input map, 960x540 game screen with scaling for 1080p, 1440p and 4K, pre-commit formatter hook, docs in `docs/`, asset manifest.
**Exit:** import clean; unit tests pass; screenshots at 1080p, 1440p, 4K and ultrawide checked; project opens in the editor and runs the scale test pattern.

## 1. Raid sandbox
Player (WASD, mouse aim, dash), one weapon with an ammo pool, pistol fallback, melee knockback, 100+ melee swarm enemies on a ground flow field, a test room, first data files and the data lint command, perf probe.
**Exit:** 300 swarm enemies at 60fps on the throttled profile (or a measured fallback plan); feel playtest; readability of the swarm at 960x540 confirmed at 1080p and 1440p.

## 2a. Raid systems
Blood and gibs, magenta enemy fire, swarm type column, bounded ground and air fields (60x40, rebuilt on different frames), agro and sleepers, throwaway test level scene, bulkheads, gaps and drifter, spitter, brute, threat thermometer and horde angered, oxygen, escape pods and alarm, run end and dev run log. Plan: `docs/plans/stage-02-plan.html`.
**Exit:** one full raid (in, fight, extract or die) in the test level; thermometer angered-state test; swarm perf probe with 300 mixed enemies, both fields and gore within budget.

## 2b. Roster
Bloater (blast hurts enemies), lasso (no telegraph, breakable), howler (on-screen screams, wakes nests, shouting ripples), nests and roaming packs, three visual variants per creature. First, the 2a playtest fixes: red bordered blood kept off gaps, faster enemies, denser test level, aggressive spitter, manta drifter, infinite ammo in the test level.
**Exit:** each creature playtested for its tell and counter; perf probe with the full roster within budget.

## 3. Loot
First, the 2b playtest fixes: a lot more shooters (spitters 4x, in nest output and horde spawns) and sleepers that mill about. Then: item model, containers, drop bursts, magnet pick-up, bits in every loot table, unlimited carry, loot value HUD (BITS and HAUL), finite ammo, stims and grenades, one-product vending machines, solid containers that fragment, rifle, SMG and shotgun as take-home items with recipes and blueprints.
**Exit:** looting-while-fighting playtested; tests that bits drop from every source and death loses everything carried; ground loot perf probe within budget.

## 3b. Pod screen
Capacity and stash gate, inventory and recycler grids, multi-select, lock, finite stash.
**Exit:** tests that the limit is the smaller of pod capacity and free stash space and that story quest items take capacity and cannot be recycled; screenshots checked.

## 4. Procgen
Generation from authored chunks with one tile set; biome and room tags (Industrial, Science, Flesh); seed sweep tests for reproducibility, solvability and the biome guarantee (the three procgen hulks cover every implemented biome; every active quest's room exists in one).

## 5. Mothership
Freebie kit, stash, bit pool, loadout, one quest, saves (3 slots, atomic, run-in-progress loss).

## 6. Entry
Bullet-hell entry and the smash-in cutscene; bullet pool perf probe. Seamless from the cannon shot: flash, fast space flight into the shmup, "PREPARE FOR INSERTION" at its end, the ship smashing through the hull into the level and the character jumping out (DESIGN §2, Draft 28). Exit criteria: the entry plays from LAUNCH to the raid with its ten calls (DESIGN §3, Draft 34); buffs reach the raid; the bullet and peak probes pass; tests and screenshots pass.

## 7d. Ram launch (Draft 50)
The bullet hell is cut (owner). The cannon fires and the drop ship rams straight into the hulk: flash, flight with the target hulk growing, overdrive with PREPARE FOR INSERTION, the hull rush, the impact (freeze, flash, breach, sparks and shards, shake), then the dock landing; about 3.7 s in all. Raid buffs move to the raid: nests always drop one, elites by chance. **Exit:** the launch plays from the cannon to the raid with no input in 3-4 s; buff drops reach the HUD and the stats; tests and screenshots pass; owner playtest.

## 7a. The cannon and the offer
The launch cannon (a keyhole onto a field of space; hover readout; hold 2 s to launch; Escape back), the LAUNCH panel (ENTER SHIP, REROLL, countdown), the offer on real-time clocks (small hulks every 30 minutes or by a flat paid reroll; a generated big hulk with every biome as a 2-hour event), and the Easy-or-Medium plus Extreme-or-Good-Luck! guarantee (DESIGN §2, §5, §8, Drafts 43-44). Plan: `docs/plans/stage-07a-plan.html`. Exit: mothership to cannon to entry works by mouse; clocks and rerolls survive save and reload; the big hulk generates within budget; cues, tests and screenshots pass.

## 7b. Tile sets, blends and props
Real tile sets for Industrial, Science and Flesh picked by the owner from permissively licensed options (one wall style, never mixed; animation optional), blended borders reaching about a room, and biome props that act as crates with their own loot pools (DESIGN §8, Drafts 43-44).

## 7c. Doors
In-house front-facing bulkheads for both wall directions, animated open and shut, battered and broken (DESIGN §8, Draft 49). Exit: doors read in every biome and both directions in a playtest; tests for the frame logic and the sheet.

## 8. Progression (Drafts 51-52)
Built in one go on one branch (owner), to `docs/plans/stage-08-build.html` (approved 2026-12-22): the unlock system and its save section, the three NPC trees (Spacers, the Good Doctor, Mabel Brasswell) on COMMS cards, the bench (learn blueprints, one-click crafting), run-start buffs at the cannon, NPC side lines and radiant quests, mouse-wheel weapon switching with an all-slots HUD. Exit: a playtest where power visibly grows over a few hours, upgrades survive death, and every tree effect, quest objective and cue has a test.

## 9. Weapons and gear
Built in one go (Draft 53, owner's answers on `docs/plans/stage-09-weapons.html`): twenty-three new guns in nine niches, flesh guns that feed, four pieces of gear and six implants with random buffs, gear on LOADOUT and the bench, and the Doctor's flesh and implant unlocks. Exit: a playtest where each niche plays differently and gear changes a run; every gun fires, hurts and sounds in a test; the new-guns perf probe is within budget. Not in it: mods and dual wielding, which need their own design pass. Later stages: the market, the hand-built level, story, the credits screen, polish.

## 10. Loadout and mods
Built in one go (Draft 58, owner's answers on `docs/plans/stage-10-plan.html`): the character screen on LOADOUT, 27 weapon mods in four slots, and dual wielding matching pairs. Exit: a playtest where fitting a mod is quick and changes how a gun feels, and pairs feel worth Mabel's last upgrade; the full test run and perf probes pass (they do, 2026-12-22). Not in it: found guns with mods already on, and signature mods for the other guns.

## 11. Rituals
Built in one go (Draft 59, owner's answers on `docs/plans/stage-11-rituals.html`): monster parts, the altar with Minor and Major rituals, ritual levels that set the hulks on offer, the Deepening and its six mods, the follower, and Mother Umbra's five quests. Exit: a playtest where a Major feels like an event, a Minor is worth its parts, and the Deepening is nastier without being a chore; every ritual rule, effect and cue has a test, and the deepened-horde perf probe is within budget.

## 12. Shops and a first balance pass
Built in one go (Draft 60, owner's answers on `docs/plans/stage-12-market.html`): a shop for Lee, Mabel, the Doctor and Umbra, selling anything to anyone, ten recipes known from the start, a quarter-rate recycler on the pod screen only, and a balance pass from a model (`docs/balance.md`). Exit: a playtest where the shops are worth a look between raids, a death on a rare kit can be recovered from in a run or two, and bits still matter after several hours; the full test run passes. Next: set the numbers again from a real run log.
