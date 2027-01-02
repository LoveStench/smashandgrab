# Changelog

Milestone history. Design changes are in the DESIGN.md changelog.

## Biodome (2027-01-02; Draft 110, step 2 of the biomes; `feature/biodome`)
- The fourth biome: seven rooms, tiles, props, hull, 18 hulk pictures and both big hulks, all from `tools/blender/` (`biodome.py`, `world.py`, `space.py`).
- `Greenery` holds what grows in a raid: `RaidPlants`, `SeedBehaviour`'s seeds and `RaidVines`. Shots, slashes, blasts and the boom ask it. Plants part by shader: `FoliageMask` draws a spot of light for each awake creature, and the plants under it bend away or go.
- `MachineDef.BOOM` is the first machine that turns; `seeder` is a new creature behaviour (`seed`); `PrizeDef.SEED` closes doorways as vents, so the flow fields needed no change.
- `HulkTilesDef.more_growth`: more than one biome can have growth on its floors.
- `QuestDef.after`: a story quest can wait for its giver's own bounty.
- Ten new cues. 300 creatures in the plants cost about 0.35 ms more to draw on the dev PC. A Biodome level takes about 51 ms to build (87 before the boom's and the plants' searches were tidied; 37 for the other three).
- Fixed: the Heart's shut ways out could turn vents into open floor for you when it died.
- Data lint clean, and every script compiles. The new tests (unit, e2e and one probe) are written but not run.

## Biome loot (2027-01-02; Draft 109, step 1 of the biomes; `feature/biomes`)
- `BiomeParts` swaps a container's part for one of its biome's family and the same rarity. `BiomeDef.family` and `prop_weights`, `LootRulesDef.biome_share`.
- `small_creature` lost its better Organic parts, and its gold filament, which would have taken every rare roll. `elite_creature` is new, for elite swarmers and drifters (`EnemyDef.elite_loot`). Nests and special creatures lean more to Organic.
- Fixed: once a hulk had no blueprints left to teach, containers could give the three parts only the Scorpion should.
- Data lint clean. The new unit tests are written but not run.

## The Scorpion's gear and how to call it (2027-01-01; part of Draft 108; `feature/scorpion-gear`, merged to `main`)
- Tests, 2027-01-01: 2713 unit, 498 e2e, 47 screenshot tests, 20 performance probes and the data lint pass.
- Found by that run: the run log had no blank for `hunts`; `gore_pieces.png` had come off the 32px grid (`gore.py` pads it now); the swarm step had grown by 0.1 ms, won back by not calling the attack for creatures with nothing in reach.
- The deepened horde probe keeps its room full now: the horde thins out while the Scorpion hunts, so the probe had only 42 creatures in it.
- `GearRules.sets` and `ItemDef.gear_set`: gear can come in sets with bonuses by pieces worn. The first is Barrel through (`Barrel`, `BarrelView`, `PlayerState.hold_charge`).
- `trophy` now marks the three parts only the Scorpion gives, the gear made of them and its blueprints; the lint checks it. `first_only` (all three parts) is a part that fabricator copies do without. `BenchRules.learn_from` teaches the recipes when a part comes home.
- `RitualRules.hunt` and `HulkSummon.HUNTED`. Hearts drop on Extreme too and never stop.
- After the first play (owner): the charge lasts 2 s, not 1, and a wall turns you instead of staggering you.
- A HUNTED hulk is used up by one launch (`RitualRules.spend_hunt`), and fabricator copies of a set take no hunter parts but twice the bits (`set_copy_scale`).
- `tools/economy_sweep.gd` plays careers at a fixed success rate.
- Removed: the Tail blade, and the Sixth Deepening's guarantee.

## Performance pass (2026-12-31; `feature/performance-pass`, merged to `main`)
- Mistakes and obvious wins only; nothing plays or looks different. Numbers in `docs/performance.md`.
- The search for a wave's ways in runs once and not up to three times a tick. The swarm's view, the HUD's bars and plates, the doors and the pods only redo what changed.
- New probe `raid_level_drawing`: drawing was in no number before.
- Tests: 2645 unit, 498 e2e, 47 screenshot tests and 20 performance probes pass.

## You go to what you called (2026-12-31; Draft 107; `feature/ritual-runs`, merged to `main`)
- Tests, 2026-12-31: 2632 unit, 498 e2e, 47 screenshot tests, 19 performance probes and the data lint pass.
- Drafts up to 106 and Stages 10 to 12 are signed off (owner).
- `ObjectiveDef` has a kind `launch`, met by launching at the right hulk and saved in the launch write, so a death or a closed game cannot take it back. Umbra's "Ask nicely" and "Now mean it" use it.
- `RitualMission`: the ritual takes the bounty (also in the first round, where the Minor you were led to did not count before) and holds its hulk (`HulkSummon.held`, in the save) until you launch at it. The altar goes to the cannon (`AltarScreen.called`), which fires at nothing else.
- "Better pieces" counts uncommon parts only (`max_rarity`): rarer ones used to open Majors and then could not be laid down. A Minor about to burn what the next Major takes asks twice.
- `RitualSteps` and nine lessons walk you through the first Major, and say the last word on the first Minor.
- Found by the screenshots: a lesson in a place just opened could frame a button before it was laid out, and two people could speak at once in the cannon. The guide waits a moment now, and one speaks at a time.

## Arrows at the exit, more nests and the unsigned note (2026-12-31; Draft 106; `feature/exit-arrows-nests-umbra-note`, merged to `main`, with Draft 105)
- Tests, 2026-12-31: 2620 unit, 494 e2e, 46 screenshot tests, 19 performance probes and the data lint pass.
- The nest is a clutch of eggs, 96 px (`creatures.py`, `nest_looks` for the three looks), and 30 px round to hit (was 20). `EnemyDef.grown` keeps elites and captains to 24.
- Found by the tests: the Doctor's and Lee's "off you go" stood in the way while another paper was still on the board. They wait for it now.
- `RouteGuide.Way.exit` is the doorway to take, held until another is clearly shorter; `PodArrow` stands at that edge of the screen and `Hud.stack_arrows` keeps them apart. The Draft 105 tests that held them in a list are replaced.
- `rooms_per_nest` 6, `nest_min_distance` 2 (was 3), `oxygen_per_nest` 10 (was 20). The run log has a `nests` column. Rebuilding the owner's hulks from their seeds showed 2 nests on each Easy one; replayed, they had broken at least four without knowing what they were, and the parts' rolls were bad luck, not a bug.
- `RunKit.sure_parts` (`Arrivals.needs_part`): every nest leaves a part until one is home.
- `DeckNews.signers` puts Umbra's first bounty on the board unsigned; `Reminders` and `Profile.tended` say what the crew bring up; `BountyList` is on the deck.

## The first run's gaps, calm arrows and the mess hall's door (2026-12-30; Draft 105; on `fix/first-run-gaps-calm-arrows`)
- Tests: run with the gear above, all pass.
- `ConfirmBox` made in code had no size, so the bench's inherit question was centred on the top left corner. It fills the screen itself now; the bench test checks its button is in view.
- First run: only Gideon's bounty had a step after TAKE. New lessons for the Doctor, Lee and Umbra (`taken:`, `have:`, `done:` on the deck), the ways on from the hall and the console, and **hints** (`"hint": true`, `FirstRun.hint`), which stop nothing and come back while they are true. Umbra's and Mabel's hall lessons no longer need their lesson on the deck to have been seen.
- `Arrivals.waits_for` says what the next person waits for; `BountyBoard` shows it on a NEXT BOUNTY paper.
- `PodArrow` is a line of a list beside the status plate; its frame, nudge, swing and stepping aside are gone, and so are the tests of those.
- `frontend.py` draws the mess hall's door on the deck; the header's icon is a bowl of soup (`mess` in `UiIcons`).

## A launch with no flash and no freeze (2026-12-30; Draft 104; `fix/launch-smooth`, merged to `main`)
- Tests, 2026-12-30: 2593 unit, 486 e2e, all screenshot tests and the data lint pass. The frame probes are no slower than `main`, but both are over some budgets (`docs/performance.md`).
- From the owner's video: a cream flash as the cannon fires, a white one with a black star at the hit, and the star held for about 0.6 s, not 0.07, while the whole raid was built in one frame.
- `CannonScreen` fires with no flash and ends still on the hulk; `HulkDef.seen_zoom` and `seen_time` start the flight on that picture. The zoom punches are gone. The impact is a glow and goes dark, and `InsertionIntro` fades in from black.
- `RaidLevel` builds in steps (`build_step`). `Main` stages it as the launch starts and gives it 4 ms a frame; it is hidden and silent (`AudioPool.muted`) until it is shown. What is not built by the hit is built there, as before.
- After the owner's second video (0.4 s still on leaving the cannon, 0.17 s in the flight): the raid's scene is made while the view is black as the cannon opens (`cannon_opening`) and kept if you back out; its pictures load while you aim; the tile set is built a biome at a time and the minimap's shape on the worker. `EntryLevel` starts its clock after its first frames and never jumps ahead after a slow one.
- `SlowLog` (dev builds) writes `SLOW ...` lines to the game's log for whatever held up a frame of the launch. The first log named the blood's mask (52 ms) and the arrows' searches (62 ms); both now go a piece at a time, as does setting up the loot (20 ms).
- Data: `fire_flash_seconds` is `fire_seconds` in `cannon.json`, `flash_seconds` is `clear_seconds` in `entry.json`.

## The first run after its second playtest (2026-12-30; Draft 103)
- RETURN HOME on the pod screen. The talk box is taller when it shows a reward, so three lines of thanks stay clear of it.
- UPGRADES: only a click picks (yellow line); pointing gives a white line. The yellow line on everything you can buy is gone; those stand bright and the rest are dim.
- New lessons `cartridge`, `better_cart`, `better_buy` and `better_track` (`FirstRun.new_upgrade` chooses what to show).

## A minimap, and arrows that lead you (2026-12-30; Draft 102)
- `LevelMap` traces the outline of each room as you enter it (marching squares); `Minimap` draws it once per change and slides it. Tab is the new action `map`; the view is kept in the settings file.
- `RouteGuide` leads the pod's, the prize's and the bounty's arrows along the walk: one search per thing (about 4 ms on the biggest hulk, during loading), then a lookup. A bit door opening redoes one search each tenth of a second. `RaidPointers` took the arrows out of `raid_level.gd`.

## The first run after its first playtest (2026-12-30; Draft 101; on `fix/first-run-playtest`)
- `LessonMask`: the whole head shows, the box moves off the lit part, the yellow line stays on the screen, and with nothing lit it is a talk. `Deck.lit_box` and `Hud.meter_box` light what is really drawn; the old box round the threat meter was still at its place from before Draft 98.
- Gideon's welcome, BEST GEAR (`BestGear`), and lessons for each step from a bounty's paper to the launch and back (`board:`, `paper:` and `done:` in `first_run.json`).
- `RaidLessons` checks line of sight and the walk there; the crate step comes before the first crate breaks.
- `HulkOffer.has_easy`: the recorder's hulk is easy until it is handed in, unless a ritual called one to that place.
- `BuffRows` replaces three lines of text and the message in the middle; `QuestGlow` and an arrow mark a bounty's item.
- All unit, e2e and screenshot tests pass (with Drafts 102 and 103). The perf probe `raid_level_waves_landing` is over its CPU budget, and was before this work (`docs/performance.md`).

## Two PCs' work put together (2026-12-30; Draft 100)
- Merged `origin/main` (the launch, the mess hall, the first run) with this PC's (the look, the raid HUD, gun sounds). Drafts 89 to 92 of this PC are now 96 to 99.
- Both had a bench. `GearTune`, `Fabricator` and prices in `data/gear.json` are kept; `GearTuning`, `BenchDef`, `GearLine`, `BenchPage`, `LineFace` and `data/bench.json` are gone, and FULL RACK on F9 with them (BENCH and BENCH START do its job). Its tests that covered something new were moved over.
- Kept from the other bench: cues `gear_line_set` and `rack_lock`, and the parts SELL SPARES holds back.
- The bounty board's TAKE is dark until pointed at, as on the quest board it replaces.

## Beefy guns (Draft 99, merged from `feature/gun-sounds`)
- 14 guns, bullet hits, creature bursts, crates, hull and blasts remixed from CC0 and CC-BY recordings (`tools/gun_sounds/`), the owner's picks from an audition page. The synthesised versions and their recipes are gone.
- Audio pool: cues can `steal` the oldest voice, loop while held and ring out after (`CueSustain`), and run on game time, not the wall clock. Guns and impacts each have a bus with a bass shelf and a limiter (`GunBus`); Master has a hard limiter.
- After the first playtest: slow guns louder, the minigun shakes the screen less (`punch` 0.7 to 0.25), and the arc coil crackles instead of beeping and is only heard close by (cues can set `reach`).
- `enemy_death` is 10 dB quieter, so the new burst carries the kill.

## The raid HUD: the horde is angry (2026-12-30; Draft 98; merged to `main`)
- To `docs/plans/raid-hud.html`. `HudParts` draws the plate, bar, arrow and words that everything uses; the plate is the theme type `HudPlate`.
- `ThreatGauge` is a plain bar with the burning skull (`HordeSkull`, a sheet from `tools/gen_horde_art.gd`) and the rank letters. `RankBadge` is LOOT and its number. `PodPlate` replaces the life pod's banner and its line of text, so GET TO THE POD TO LEAVE is gone; the arrow says it.
- `RaidCallouts` says THE HORDE IS AWAKE, ANGRY or FURIOUS, and shows loot on a plate. It no longer shouts about the pod, which has its own plate.
- The rank up sounds are growls. The bulbs, sparks, rings and padlock are gone, and the three spark tests with them.
- Fixed on the way: at rank S, a wave's second shape could be forgotten while its bodies were still coming, and they were lost (`HordeWaves.beside_due_shape`). All tests, screenshots and performance probes pass.

## The title says OVER / HAUL (2026-12-30; Draft 97; merged to `main`)
- To the top picture in `docs/plans/title-overhaul.html`. `frontend.py` draws `logo` straight from the font's outlines (`NAME`, `letter`, `row`), and `title` and `title_hulk` lose the rift's light and the AISLE 5 sign.
- `TitleBackdrop` shows a piece of the running rift behind the O (`o_box`, `o_region`) and none in the ring. The small far hulk is gone from the window; its sheet stays but nothing shows it.
- `project.godot` keeps its old name: Godot names the save folder after it, so a new name would hide every save.
- Three new unit tests, not run yet.

## The altar title, steel headers and the deck by candlelight (2026-12-30; Draft 96; merged to `main`)
- To `docs/plans/title-and-deck-look.html`, steps 1 to 3. The raid HUD is next and has its own plan.
- `frontend.py` renders `title` and `title_hulk` and new `logo`, `deck`, `mothership`, `launch_bay`, `shop` and `shop_shut`. `glow` and `dim` lay stepped light over a finished picture; the `worn` ramp in `kit.py` is old yellow paint.
- `TitleBackdrop` is the altar room. The slots stand in a column, so Up and Down go through a card's buttons and then to the next card.
- `Steel` draws the plate for `RoomHeader` and `CompanySign`, so every room and screen changed at once, the bench's TUNE and FABRICATOR too. Open tabs are `UiStyle.BONE`.
- TAKE on the quest board is dark until pointed at. The launch bay's sign has no bulbs.
- New and changed unit and e2e tests, not run yet.

## The crew come one by one (2026-12-30; Draft 95; on `stage/15-mess-hall-first-run`)
- `Arrivals` has the first round: the order, who can come, when it is over. `Profile` keeps `crew_round`, `crew` and `crew_home`, in the `first_run` part of save version 8. `DeckNews` counts only people who are aboard.
- Side quests can have `gives_upgrade` and `gives_items` (when taken) and `reward_items` (when handed in). A new objective kind, `craft`. `mabel_first_piece` is new, `mabel_paper_treasure` is gone.
- Ten new lessons in `data/first_run.json`. `mess_empty.png` replaces `mess_late.png`; `CrewFaces.PLACES` says which part of `mess.png` belongs to whom.
- F9 has NEXT PERSON. New unit, e2e and screenshot tests; unit, e2e and screenshot suites pass (perf probes not run).
- The run also put right old tests of the fabricator (a bench shared between tests) and of the launch time (now 2 to 3 seconds). The F9 panel fits the screen again.

## The mess hall and the first run (2026-12-30; Draft 94; on `stage/15-mess-hall-first-run`)
- `MessHall` replaces `QuestRoom` in the same pane (the room id stays `quests`); `BountyBoard` has the papers, `TalkBox` the close-ups and lines, `CrewFaces` the seats and pictures. Talk lines: `talk` on a quest, `line_idle` and `line_next` on an NPC.
- `data/first_run.json` has the lessons and the grey kit. `FirstRun` has the rules; `ShipGuide`, `RaidLessons` and `PodLesson` show a lesson with `LessonMask`. `HulkOffer` holds the easy hulk, `CannonScreen.only` locks the cannon to it.
- `Arrivals` brings Mother Umbra aboard. Save version 8: `first_run`. An older save loads with the first run over and her aboard.
- F9 has START IT, LESSONS and UMBRA. Three placeholder cues: `lesson`, `talk_line`, `mess_murmur`.
- New unit, e2e and screenshot tests, run with Draft 95. A scratch script clicked through the whole first run in the real game, with a death in it.

## A snappier launch (2026-12-30; Drafts 90 and 91; merged to `main`)
- `EntrySequence.approach()` runs from the cannon to the hit, and the hulk, rift and hull all follow it. Before, the zoom stopped at each beat and the hulk was cut away for a flat hull.
- `EntryHull` draws the hull as part of the hulk, spreading from where the ship will hit, until it fills the view. After the hit you fly on into the hole. `EntryBlur` (`speed_blur.gdshader`) is thickest while it comes out.
- `EntryBurner`: the afterburners, with the new placeholder cue `afterburner`. `burn_shake` in `data/entry.json` is their kick.
- The launch takes 2.2 s (it was 2.92). `test_entry_def_defaults_take_about_two_seconds` replaces the three-second one. New unit, e2e and screenshot tests, not run yet; every other frame was looked at for all three hulls.

## The bench: reroll, inherit and the fabricator (2026-12-30; Draft 88; merged to `main`)
- `GearTune` (reroll and inherit) and `Fabricator` (the rack) hold the rules; prices and the opening level are in `data/gear.json`. `PodSlot.is_copy` marks a copy.
- Only a rolled line can be carried over (`GearTune.can_carry`); an inherited one is greyed out.
- `BenchRoom` has three pages: CRAFT (as before; its filters moved right, beside the tabs), `TunePage` and `RackPage`. `GearInk` draws a line with its grade pips.
- The deck counts a lost set you can pay for. An item's ticket says when it is a copy.
- The save is version 7 (`items.rack`); version 6 saves load with an empty rack.
- F9 has a BENCH profile: a full set in the fabricator, copies of it worn, parts and pieces to use up.
- F9 also has BENCH START: the moment the fabricator opens. Ritual level 3, upgrades to tier 3, mixed gear with random lines, an empty rack. A debug profile can list single `upgrades`.
- Three placeholder cues: `gear_reroll`, `gear_inherit`, `gear_copy`.
- Different from the mockup: copies go straight on, a new line's buttons ignore clicks for 0.35 s (REROLL and TAKE NEW LINE share a place), and long lines use their short names on the fabricator.
- New unit, e2e and screenshot tests, not run yet.

## Rank S, the extra hulk and the last rooms (2026-12-29; Draft 87; merged to `main`)
- Horde step 3: `HordeWaves` lays a second shape beside the first and holds overlap bodies until the shooters glow; `Captain` and `CaptainView`; captains per difficulty in `data/difficulty/`. The run log has `captains`.
- `OfferDef.gear_from_level` and `gear_odds`; `HulkDef.for_gear` holds no quest rooms and its raid tracks no quests. It is always the last hulk of the offer, and the altar does not list it.
- `frontend.py` renders `quests`, `papers`, `bench`, `bench_tiles`, `upgrades`, `carts` and `altar`. `HullBackdrop` can show a picture. Layouts, buttons and rules are as before.
- `HulkBoard` is a plain list now: name, quest icon, difficulty in words. The pictures, pips and infested mark are gone from it (owner: hard to read); the cannon still shows them.
- `DevTools.on`: developer keys (F1 to F3, F9 and the rest), panels and the debug line work in the editor and debug builds only.
- Faster hulks: an 8x6 builds in 37 ms (p95 40; it was 107, p95 112) and the 12x8 event hulk in 76. The room graph remembers its doorways and the searches read bytes. The same 130 hulks come out tile for tile. The probe's budget went from 100 to 60 ms.
- Faster crowds: `SwarmSim` keeps big bodies in an index of their own, so small ones no longer search as far as a brute reaches, and the bulkhead check is skipped while none is shut. Waves landing: sim p95 5.2 to 5.4 of 6 ms (it was 5.87).
- Full test run (2026-12-29, dev PC): unit, e2e, 45 screenshot tests and all 19 perf probes pass. What it found:
  - Fixed: the altar crashed when it drew a hulk (it still asked `HulkBoard` for pips), and a howler's scream called no wave below rank B.
  - The ground loot probe dropped too few bit pixels to hold its own minimum on every run (1,381 to 1,436 of 1,400); it drops 5 a frame now, not 4.

## The hulk's machines (2026-12-29; Draft 86; merged to `main`)
- Hauler, fire pipe, arc coil and maw, to `docs/plans/stage-hazards-build.html`. Numbers in `data/machines/`, one file each, so F3 can tune them (the plan had one file); how many in `data/generator.json`.
- `MachineSpot` places them after the prize from its own random stream. `RaidMachines` steps them (`MachineRun`, `MachineClock`), `MachineFloorView` and `MachineView` draw them. The coil is a wall in the flow fields from the start.
- `ProjectileSim.number_for` gives a machine its own kill source, `machine_<id>` (a gun is called the Maw too). `stop_in` ends shots that meet the hauler.
- Not built from the plan: keeping blood out of the coil's ring. Their floor is drawn over the blood instead, so the ring always shows.
- The run log has `machines`, `machine_kills` and `machine_damage`; a log with the old columns is renamed aside. Eight placeholder cues.
- On 40 hulks: 3 to 9 machines each, 26 with a hauler (rails of 14 to 46 tiles), none sealed off.
- Full test run (2026-12-29, dev PC), the first for Drafts 85 and 86: unit, e2e and 45 screenshot tests pass. 18 of 19 perf probes pass; four machines among 300 enemies read sim 5.28 of 6 ms, game CPU 7.04 of 8 (p95, throttled).
  - Fixed: placing machines took 140 ms on the event hulk; now about 30, with the same placement. `RaidRun.log_row` lacked the new columns.
  - Open: building an 8x6 hulk reads p95 109 ms of 100 (avg 106; 92 without machines). It read 103 to 107 on some runs before this. It is built on a worker while the launch plays.

## Free supplies with your own kit (2026-12-29; Draft 85)
- `Quartermaster.issued` and `total`: one free stim and one free grenade with your own kit, apart from what is bought, so they are never sold, refunded or remembered for the next cart. Numbers in `data/mothership.json`. New unit and e2e tests, not run yet.
- The LAST KIT button is gone, and with it the rebuild code. `LastKit` now only holds the supplies bought, which still fill the cart.

## The front end from Blender (2026-12-29; Draft 84)
- `tools/blender/frontend.py` renders the deck, shop (whole and shut), launch bay, mothership, sign and small hulks; `items.py` renders all 122 icons at four sizes, 29 guns at four sizes and the body with its gear.
- `LootIcons.SHEETS` and `GunLooks.SHEETS`: `Ink` picks the sheet drawn at the size shown, so nothing is stretched. Ground loot still uses the 16 px sheet.
- `TitleBackdrop` and `TitleFlight` (the flight into the ship lies over a deck that is already live). New cue `ship_board` (placeholder).
- `ShopRoom` draws goods on shelves, `HulkBoard` pictures of the hulks. `Deck` and `LoadUp` show the sky and rift through their openings.
- Gone: `gen_body_art.gd`, `gen_deck_art.gd` (its small icons are in `gen_ui_icons.gd`) and `token_art.gd`.
- Full test run (2026-12-29, dev PC), the first for Drafts 82, 83 and 84: unit, e2e and 44 screenshot tests pass, every image looked at. What it found:
  - Fixed: the 16 px icon sheet was padded to 32 px, which would have squashed loot on the ground; the art bible needs one row for each asset.
  - 17 of 18 perf probes pass. Waves landing read 8.16 ms of 8.0 once, then 7.36 and 7.05.
  - Open: the Good Luck! horde probe needs 260 enemies on average and gets 254 or 289, depending on how frames fall. It fails on `main` from before this too (3 of 3; 1 of 4 now). Its frame times are fine.

## The cannon and the launch from Blender (2026-12-29; Draft 83; merged to `main`)
- `tools/blender/space.py` renders 14 hulks, the barrel, sky, rift, wreckage, the drop ship (behind and above) and each biome's hull, whole and torn. Each hulk also writes `data/hulk_looks/<id>.json` (where the ship hits it, where its prize shines); the lint checks them.
- `HulkLook` picks a hulk's picture from its biomes and `picture_roll`; `HulkPicture` draws it with its prize light and swarm; `SpacePicture` has the sky, rift and wreckage; `CannonBarrel` the barrel and its lamps.
- The launch steers to the section you land in (`EntryLevel.landing`) from where the hulk sat in the cannon (`HulkDef.seen_at`).
- Hulks are long, so the reticle counts as on one inside an ellipse (`hover_height` in `data/cannon.json`).
- New cue `rift_crackle` (placeholder).
- Tests changed because the design did: the hulk now starts at the cannon's size, so it grows 2.1x in the flight and not 17x; no "IMPACT" banner. The tests of the old code-drawn plates went with that code.
- Tests added, not run yet.

## Playtest fixes (2026-12-29; Draft 82; on `fix/playtest-deck-and-crash`)
- The deck has no bars under the ship. `RunReport`, `QuestTracker.moved`, `TrackList.followed` and `closest` were only for them and are gone, with their tests.
- `DeckNews.has_offer`: a yellow "!" on QUESTS (deck) and a yellow dot (room header) while a quest waits to be taken.
- `InsertionIntro.nose`: the wreck points the way it flew, into the room.
- Tests added, not run yet.

## The raid's world from Blender (2026-12-29; Draft 81; merged to `main` 2026-12-29)
- Walls, floors, growth, props, doors, bit doors, pods, vents, vending machines, the wreck, turret, mine and grenade are rendered by `tools/blender/world.py`; the player has a row per kind of gun (`held` in `data/weapons/`).
- `PropTops` draws the part of a thing above its tile over the swarm and the player; `BlockHint` lights what you push against; `GapView` draws gaps as holes; `GridMover.round_corner` slips the player past a corner.
- Containers: pictures may be taller than their tile (`ContainerDef.draw_rect`), `looks` gives a kind more than one, `pieces` is what it breaks into. Glass locker and terminal are 1x1 and the machine 2x1, to match their pictures.
- Props almost never appeared (19 in 30 hulks): container spots are a step out from the wall, where a prop may not stand. `PropPlacer.spot_near` moves it back against the wall (82 in 30).
- `BulkheadArt`, `gen_bulkhead_art.gd` and `gen_flesh_growth.gd` are gone. The tests of how that code drew (same twice, file up to date, its palette, its jagged edge, its cream marker) went with it; `bulkhead_art_test.gd` now checks the rendered sheet.
- First full test run with every branch on `main` (2026-12-29, dev PC): 2,760 unit and e2e, 44 screenshot and 18 perf tests pass, every image looked at. What the run found:
  - Six sheets were not a multiple of 32 px. `tools/blender/pixels.py` now pads what it saves.
  - Two tests still had weights for the old three floor and four wall variants, and two new corner tests stood the player 1 px off the wall. Fixtures put right; what they check is the same.
  - The gap look is code-drawn, so its art bible id is `fx_raid_gap`.
  - Slowest frames: ground loot 7.55 ms of 8.0, waves landing 7.48.

## Gear lines and builds (2026-12-29; Draft 77; merged to `main` 2026-12-29)
- `gear.json` holds eight stat lines and eighteen build lines (melee, fire, dash) with three grades each. `GearRolls` gives one of each, or two stat lines on a hulk with `plain_gear` (Easy). `GearStats` counts the best four of a line and gives a build's small start once.
- `GearEffects` does what the lines do in a raid, beside `RaidGear`. Fire lives in `SwarmStatus` (`struck`, `ignite`), capped at 12 explosions and 12 jumps a tick. `DashRam` is shared with the Shoulder charge power-up.
- Saves keep each line's grade; gear saved before this gets new lines when it loads.
- F9 has MELEE BUILD, FIRE BUILD and DASH BUILD. Eight new cues (placeholders): `fire_catch`, `fire_jump`, `fire_pop`, `dash_land`, `dash_ready`, `slash_quick`, `slash_drink`, `guard_up`.
- Fixed: `RaidRun.log_row` did not list the Draft 72 columns, which failed a test on `main`.

## Run log for balancing (2026-12-29; Draft 72; merged to `main` 2026-12-29)
- New columns: `damage_taken` (by cause), `gun_seconds`, `s_at`, `stims_used`, `grenades_used`, `debug`. A save changed with F9 is marked for good. The old log is set aside by itself, as before.
- Tests written (`run_tally_test.gd`, two in `save_codec_test.gd`, one in `kit_test.gd`) and run after the merge: all pass but one older test, fixed with the gear lines above.

## Speculative balance pass (2026-12-29; Draft 71; merged to `main` 2026-12-29)
- The balance model plays waves, infestations and prizes, and `-- fit <date>` checks it against the real run logs. It also runs in 12 s rather than 107 (it read a file for every kill).
- Creatures drop much less, difficulty matters more to loot quality, upgrades from tier 3 cost more. Numbers and reasons: `docs/balance.md`.
- Data lint clean; unit, e2e and screenshot tests (2,711) pass. No new tests: only data and dev tools changed.

## The mothership by function (2026-12-28; Draft 70; merged to `main` 2026-12-29, not yet signed off)
- `Deck`, `ShopRoom`, `QuestRoom`, `BenchRoom`, `UpgradeRoom` and `HowTo` in `scripts/ui/rooms/`, under one `RoomHeader`; `RoomList` holds the places. They replace `ShipHub`, `Crew` and their parts. Actions `mothership_room_1` to `_6`.
- `ItemCard` replaces `ItemTicket` and `TicketStrip`; `ItemStats` works out its lines. `Ink`, `UiIcons` and `FaceButton` draw text, icons and buttons.
- `Profile.tracked` is a list (`TrackList`, `Tracking`). `UpgradeRules` lets any upgrade in an open tier be bought; `UpgradeLook` gives each its icon and amount.
- Mabel's mod slots: tiers 2, 3 and 4 for 400, 800 and 1,400 bits (were tier 5 for 2,500, 3,000 and 3,500).
- Quest goals and lines shortened to fit their papers.
- After the owner's first look: no launch button and no SAME AGAIN; the deck picture is the ship cut open in one row, with hull and stars; quests are followed by themselves (`TrackList.followed`); the shop has BUY and SELL tabs (`SellSide`) and the launch bay no longer sells; lines and names from the gear slots to the body (`BodyPanel`).
- "Bring me" quests count what is in the stash (`SideQuestRules.count_home`).
- Tests: `HomeTodo`, `CrewNews`, `TicketStrip` and `ItemText` tests went with their classes; new ones cover `DeckNews`, `QuestNotice`, `ItemStats`, `TrackList`, `UpgradeLook` and `ItemCard`, and the flow and screenshot tests are rewritten.
- First full test run (2026-12-29, dev PC): unit, e2e and screenshots (2,711) pass, every image looked at. 16 of 17 perf probes pass; ground loot read 8.19 ms of 8.0 once, then passed three times alone (7.54 to 7.94). What the run found:
  - Fixed: LAST KIT was hidden while the FREEBIE was on, which is where a death leaves you.
  - Fixed: the shop's bar stayed at 0 for up to a second after new stock came in.
  - Fixed: CLEAR and SEND on the pod screen touched the line that says where your guns go (2 px).
  - Fixed: `art_deck` and `art_ui_icons` had no art bible row; the deck is a `backdrop` in the manifest, not a sprite on the 32px grid.
  - Three new tests were wrong, not the game: the cannon aim test started wherever the last hulk was, the item card test tripped on the name "Raw spare heart", and the spares test looked for an upgrade past tier 1 that takes scrap (there is none).

## The mothership as a ship (2026-12-28; Draft 69; merged to `main`, not yet signed off)
- `ShipHub` (was HomeAgain) is the default place: `ShipRoom`, `LaunchNose`, `ShipHull`; `RoomSwitcher` in the rooms. Actions `mothership_room_1` to `_5` replace `mothership_tab_1` and `_2`. The crew list, the place tabs and their count are gone.
- `HulkBoard` replaces the pickable hulk cards; the hulk is picked in the cannon only, whose readout now says what the prize and the infestation do (`HulkReadout.tips`).
- Main keeps the last run's report until the next launch.
- Fixed: the LOAD UP and CREW tabs could not be clicked (a full-screen pane took the clicks).
- Fixed from the owner's playtest: CLEAR and SEND on the pod screen covered the line that says where your guns go; long names could run under buttons on the launch bay's strip. A stash with no room for a full pod is said before a launch (`PodRules.room_warning`), and the pod screen says so in words.
- Fixed: a quest could be taken by accident. Enter in a room no longer presses TAKE IT, and the second half of a double-click that opened a place is ignored (`MothershipScreen.is_stray_click`).

## Full test run on Draft 68, and what it found (2026-12-28; on `claude/busy-pascal-tcl8qt`)
- Unit, e2e, screenshot and perf suites run on the Linux build machine.
- Fixed: the arrow to the prize was only updated while there was a life pod to point to, so it stayed on screen after a run ended.
- Two tests did not allow for the shooters that now end a wave: the e2e wave test waits for the breath instead of a fixed time, and the waves perf probe fills the room itself.
- Plan for stage hazards, with a sketch to play: `docs/plans/stage-hazards.html`. Reworked after the owner's feedback: the hulk's own machines, still running, that consider nobody. Approved; the build plan for the first four is `docs/plans/stage-hazards-build.html`. Nothing of it is built.

## Infested hulks (2026-12-28; Draft 68; on `claude/busy-pascal-tcl8qt`, not yet playtested)
- `InfestationRules.settle` gives a small hulk its infestation from its seed and swaps its difficulty for a changed copy (`InfestationDef.applied`), so the stream, waves, horde and readouts follow without knowing of it. `SpotFiller` places the sleepers. Data and lint: `data/infestations.json`.
- LOAD UP's strip can say two lines under a title (`LoadUp.say_lines`). The cannon readout names the prize and the infestation.
- The run log has an `infestation` column. Cue: `infested` (placeholder).

## One prize on each hulk (2026-12-28; Draft 68; on `claude/busy-pascal-tcl8qt`, not yet playtested)
- `HulkDef.prize` comes from the hulk's seed (`PrizeRules.id_for`), so saves do not change. `PrizeSpot` places it after everything else in the level, from its own random stream; `LevelCheck` fails a level with no place for it. `RaidPrize` holds the rules, `PrizeView` and `PrizeGloom` draw it, `PodArrow` now has a second one for it. Data and lint: `data/prizes.json`, `PrizeDef`.
- `RoomGrid.set_vent` can take a vent away again (the Heart's gates are vents for as long as it lives); `OxygenTank.rate`, `ThreatMeter.steady`, `EnemyDef.copy_as`.
- The run log has `prize` and `prize_taken` columns. Cues: `prize_core`, `prize_cell`, `prize_heart`, `prize_heart_dead`, `prize_gates_open` (placeholders). Art: `tools/gen_prize_art.gd`.

## Pick one of three (2026-12-28; Draft 68; on `claude/busy-pascal-tcl8qt`, not yet playtested)
- `scripts/raid/picks/`: `RunPicks` (what is held and offered), `PickOffer` (the three on the floor), `PickEffects` (what they do, through the gun simulations), `PickView`, joined by `RaidPicks`. Data and lint: `data/picks.json`, `PickRules`, `PickDef` (F3, Picks).
- The run log has a `picks` column, so the old file is set aside by itself. Cues: `pick_offer`, `pick_take`, `pick_fire`, `pick_ram`, `pick_arc`, `shot_return`, `pick_rage` (placeholders).

## The horde, step 2: the slash and bullet patterns (2026-12-28; Draft 68; on `claude/busy-pascal-tcl8qt`, not yet playtested)
- `MeleeAttack.cut` and `EnemyShotSim.cut_arc` take bullets out of the air; `SlashView` draws the crescent. New numbers in `data/melee/punch.json`: `miss_cooldown`, `cut_cooldown`, `cut_seconds`, `most_cuts`.
- `ShooterTroop` commands the shooters by swarm id, `PatternShots` places the bullets, `MarkedBlasts` holds the circles, `PatternView` draws the warnings. `HordeWaves.troop` calls them up. Data and fairness checks: `data/patterns.json`, `ShotPattern`, `PatternDef` (F3, Patterns).
- `SwarmSim.death_ids`; `ThreatMeter.stir`. Cues: `shot_cut`, `pattern_tell`, `pattern_volley`, `ring_burst`, `blast_mark`, `blast_land` (placeholders).

## The menu rebuild (2026-12-28; Draft 67; on `claude/busy-pascal-tcl8qt`, not yet playtested)
- `MothershipScreen` holds two places, `LoadUp` and `Crew`, and `HomeAgain` after a run. The four tab scenes and their scripts are gone. Everything that changes a profile goes through `ShipDeeds`, so a deed is saved, cued and said the same from any screen.
- `Tracking`, `CrewNews`, `HomeTodo`, `RunReport`, `PartSources` and `PauseNotes` are plain rules with no scene. `KeyFocus` replaces each list's own arrow keys.
- `Settings` (autoload) keeps sound, window, shake, flashes and keys in `user://settings.cfg`, apart from the save slots.
- Saves still load (`tracked` and `last_hulk` are extra, optional lines).
- A story item whose quest is done can leave the stash again: THROW OUT. Without the old recycler there was no way.
- Rollback point: commit `f1f2f1c`.
- Checked: import, compile, data lint, every screen looked at, and a scripted run through launch, raid, pause, pod screen, HOME AGAIN and a death. The old tests were moved to the new screens and new ones written.
- First test run (2026-12-28): unit (2,121), e2e (385, headless), screenshots (42, every image looked at) and perf (17) pass on the Linux build machine. It has no graphics card, so the perf probes ran at a fixed 60 fps: they prove the game's own CPU cost, not the drawing. Run them once on a real PC.
- Fixed from the images of that run: the Minor ritual's odds ran under its parts with long hulk names (hulks are now one to a line), Gideon's offer ran under WORK, wave arrows were drawn over a rank up, a long gear name and a large SELL SPARES sum were cut off.

## The horde, step 1: waves (2026-12-28; Draft 66; on `claude/busy-pascal-tcl8qt`, not yet playtested)
- `HordeWaves` runs the beat (`WaveClock`), finds the ways into the fight from the flow field (`WaveRoutes`), and lays loose packs out so that every side lands together (`WavePour`). Shapes and numbers are in `data/waves.json` (F3, Waves).
- `SwarmGait` makes bodies move like animals: own size and speed, surging, wandering, flanking, pouncing, flinching.
- `ThreatMeter.held` stops threat falling in the breath; the meter's edge turns cream and the rank says HELD.
- `WaveArrows` on the HUD; cues `wave_warning` and `wave_breath` (placeholders).
- Rollback point: commit `17a9de4`.
- Checked: import, compile, data lint, and a bot that played 40 s on Easy, Medium, Hard and Extreme hulks. With waves the most enemies on screen at once was 21 against 11 without them on Easy, and 100 against 47 on Hard. `SwarmGait` adds about 0.26 ms to a swarm step with 300 enemies on the build machine (1.31 to 1.57). The new unit, e2e and perf tests were first run with the menu rebuild (above).

## Five menu fixes (2026-12-28; Draft 64; on `claude/busy-pascal-tcl8qt`, not yet playtested)
- Parts join stacks at home (`Stash.store_joined`; old part stacks are joined when the mothership opens). `PodSort.join_to` counts joining slots as room.
- `LastKit` remembers the kit at each launch with your own gear; REBUILD LAST KIT on LOADOUT; the cart is refilled from it.
- STASH sells: click or drag then SELL, or SELL SPARE PARTS with a confirm. `PartNeeds` works out what parts are for and which are spare; the tickets show it.
- Saves still load (`last_kit` is an extra, optional section).
- Checked: import, compile, data lint, and a scripted run through each fix with its screens looked at. The new unit and e2e tests are written but no test suite has been run.

## Every screen in the new look (2026-12-27; Draft 63; merged to `main` 2026-12-27 from `merge/ui-restyle`, not yet playtested or signed off)
- Title, slot cards, licences, mothership (LOADOUT, STASH, COMMS, LAUNCH), altar, cannon, entry banner, raid HUD, raid prompts, pause, run end and pod screen use the design system. `brethren_theme.tres` is the project theme; `mothership_theme.tres` is gone.
- New parts: Receipt, ItemTicket, KindFilter, ConfirmBox, HullBackdrop, WorldTag, GunSlot, NodeMark and RaidCallouts (rank ups, rare loot and the life pod, drawn under enemy fire). SaleLines writes the receipt.
- Quests are teal; bulkhead markers are cream (sheet regenerated). On merging with Stage 12: STASH has no recycler (one grid, 21 across, and the item ticket), and the shops, the bench and the EPIC mark use the design system.
- Rollback point: commit `03931df`.
- Playtest fixes (2026-12-27): the LOADOUT list keeps scrolling after it is rebuilt (FitPanel makes its scroll area measure again) and follows the arrow keys; yellow there is only what is on, and the row the keys are on has a cream edge and a ">"; the EPIC mark no longer covers an NPC's role on COMMS.
- Checked after the merge and these fixes: unit (2,009), e2e (357, headless) and screenshots (42) pass; perf 14 of 16, with two probes on their limit (`docs/performance.md`).

## UI design system (2026-12-27; Draft 62)
- `docs/ui-style.md`, UiStyle, five fonts, `brethren_theme.tres` (from `tools/gen_ui_theme.gd`) and the parts CompanySign, PriceBurst, TapeNote, ActionButton and UiMotion, all on show in `scenes/dev/ui_gallery.tscn`. No game screen uses them yet.

## Stage 12: shops and a first balance pass (2026-12-27; `claude/busy-pascal-tcl8qt`, Draft 60; merged 2026-12-27, not yet playtested or signed off)
- Four NPC shops on COMMS (ShopPanel). ShopStock rolls the lots from the clock's window, ShopRules buys and sells, ShopDef reads and checks `data/shops.json`. HoldRepeat is the hold-to-buy timing, shared with vending machines.
- The recycler is only on the pod screen, at a quarter of the value; STASH lost its recycler and shows the whole stash.
- Ten recipes are known from the start (`known_blueprints` in `data/crafting.json`); their blueprints never drop.
- A Major ritual stocks the shops again. F9 profiles start with fresh stock.
- The save is version 6: start a new game.
- Four placeholder cues: `shop_buy`, `shop_sell`, `shop_refuse`, `shop_restock`.
- Balance pass from a model (`tools/economy_model.gd`, `docs/balance.md`): raid bits, upgrade costs, shop prices, epic values, gear, two mods, monster part drops.
- The commit hook is now marked executable, so it also runs on Linux.
- Checked 2026-12-27: import, every script compiles, the shops tried by hand in the running game, unit (1,984) and e2e (341) pass, counting reruns of four e2e tests: two were out of date after Stage 12 (epic gauntlets are 8% now; opening the mothership saves, because the shops stock up) and are updated. Run e2e headless: two gun tests failed in a window, probably because the real mouse moves the aim, and pass headless. Screenshots and perf were first run after the new UI look was merged on top.

## Stage 11: rituals (2026-12-24; `stage/11-rituals`, Draft 59; merged 2026-12-24, not yet signed off)
- The altar (AltarScreen, AltarView, OddsBar) opens from RITUAL on LAUNCH. RitualDef reads `data/rituals.json`; RitualRules does the odds, payment and results; AltarState holds what lies on the altar. HulkSummon is one called hulk, saved until its clock runs out.
- HulkOffer rolls small hulks from the ritual level's odds and the event hulk from its two hardest. The paid reroll and the low-and-high guarantee are gone; both clocks are 2 hours.
- Monster parts: 15 parts in three kinds and five rarities, plus the black heart. PartDrops decides drops, capped by difficulty, with a rising chance after extractions without one.
- The Deepening changes a copy of the difficulty for that raid: elites on Extreme, two pack leaders, toughness, NestWrath, elite brutes, and the follower (StalkBehaviour, StalkerCall). Six new mods with blueprints come only from it.
- Mother Umbra and five quests; objectives can ask for a called hulk or a ritual level. *Close work* asks for spitters; repeat quests that need Hard hulks or brutes wait for rituals.
- The save is version 5: start a new game. The run log gained `ritual_level` and `parts`. F9 has a RITUALS profile, a level step and 3 OF EACH PART.
- Twelve placeholder cues: `part_drop`, `altar_open`, `altar_place`, `altar_charge`, `altar_release`, `ritual_minor`, `ritual_major`, `ritual_deepen`, `nest_answered`, `follower_arrive`, `follower_mark`, `follower_blink`. `offer_reroll` is gone.
- Playtest fixes (2026-12-24, after the check below): hovering a hulk no longer reads every item file (140 ms), the raid is built on a worker thread and under the impact's frozen frame, so play starts under a second after the hit (about 3.6 s before), the raid music starts on the crash into the level, and a called hulk's readout shows its loot line again. Checked again after them: lint, unit (1,940), e2e (341, headless), screenshots (39, every image looked at) and perf (16) pass; no new export.
- Biome fade fixed (2026-12-24; a Stage 7b bug): tile_blend.gdshader multiplied the tile's colour in twice, so fading tiles were darker than either biome and the border was a hard edge. `tile_blend_test` reads the pixels back; it was added after the full run.
- Checked 2026-12-24: lint, unit (1,927), e2e (340, headless), screenshots (39, every image looked at) and perf (16) pass, and `build/windows/Game.exe` is exported and starts.

## Stage 10: loadout and mods (2026-12-22; `stage/10-loadout-mods`, Draft 58; merged 2026-12-22, not yet playtested or signed off)
- LOADOUT is a picture of your character (BodyPanel) with two GunPanels and a list of what fits (FitPanel), by click, keys or drag. LoadoutPlace and LoadoutEdit hold the rules, FitText the words. The gear panel and the choosers are gone, and the tabs lost their numbers.
- 27 weapon mods (`data/mods/`, ModDef): 12 metal, 6 flesh, 9 signature. WeaponMods works them into one copy of the gun at launch, so they cost nothing per frame beyond what they do. ModRules fits, moves and strips them; ModKills pays for kills.
- Dual wielding: a gun carries a second in its off hand (`PodSlot.off_hand`); Armament takes turns at 1.28x the rate.
- Mabel's tree has four more nodes: feed, utility and signature slots, then dual wielding. The bench and stash have a Mods filter, loot has a `mod` type, and the item frame has a cog shape.
- The save is version 4: start a new game. The run log gained `mods`. F9 has ALL MODS.
- Five placeholder cues: `mod_fit`, `gun_pair`, `crit_shot`, `motherlode`, `kickback`.
- Checked 2026-12-22: unit (1,879), e2e (322), screenshots (37) and perf (15) pass; `mods_perf_test` is new.

## Stage 9: weapons and gear (2026-12-22; `stage/09-weapons-gear`, Drafts 53-57; merged and signed off 2026-12-22)
- Twenty-three new guns in nine niches (`data/weapons/`), on a small engine: shot traits in ProjectileSim (bounce, home, cut through, splinter, stick, pin), GunStrikes (cones, beams, arcs, tethers), LobSim, PuddleSim, GadgetSim (mines and turrets) and SwarmStatus (burning, plague, slow, nails). GunRig drives them; GunView and GunFx draw them.
- Flesh guns feed on kills through three stages (FedMeter); their blueprints drop only with the Doctor's `bio_flesh_guns`.
- Gear: four pieces and six implants in four rarities, one main effect and two random buffs per copy (`scripts/gear/`, `data/gear.json`), worn on LOADOUT, lost on death. Doctor nodes `bio_implant_3` and `bio_implant_4`.
- Loot tables name groups (guns, gear and their blueprints), so a new gun or piece of gear drops without editing each table. The bench has filters and pictures.
- The save is version 3: start a new game. The run log gained `gear`. F9 has ALL GEAR.
- Thirty-seven new cues, all placeholders: a shot cue per gun, plus `small_blast`, `minigun_spin`, `rail_charge`, `nail_pin`, `bolt_stick`, `mine_set`, `turret_set`, `turret_fire`, `puddle_splat`, `plague_jump`, `gun_fed`, `adrenal_rush`, `static_shock` and `spare_heart`.
- Playtest fixes (Draft 54): an item's frame shape says what it is and its colour how rare (ItemLook), blueprints show what they teach, an Implants filter, and stims and grenades on a white plate with a FULL tag (FullTags) when you have no room.
- Playtest fix (Draft 55): the raid camera is not clamped at the map edge; a star field shows outside the hull (SpaceBackdrop).
- Playtest fix (Draft 56): loot rolls type first (LootTypes), about a quarter of the guns on Easy and an eighth on Extreme; blueprints drop on every difficulty with their own cue, never repeat, and become top parts when none are left.
- Draft 57: blueprints take the rarity of the item they build; the hulk card never promises a rarity no item has.
- Not built: weapon mods (no design yet) and dual wielding (waits for mods).

## Stage 8: progression (2026-12-22; `stage/08-progression`, Drafts 51-52; merged and signed off 2026-12-22)
- Three straight-line trees on COMMS cards (`data/trees/`): Chief Engineer Lee (pod 16 to 30, run-start buff slots, cheaper rerolls, hulk readout), the Good Doctor (health, dash, magnet, oxygen, stims, a second dash charge) and Mabel Brasswell (the bench, a better freebie kit). `Upgrades` turns owned nodes into numbers; `UpgradeRules` buys them.
- The bench: learn a blueprint, then craft at the full recipe with one click (`BenchRules`).
- Twelve side quests (`data/side_quests/`), each opening a tier, then seeded radiant quests (`data/radiant/`). One `QuestTracker` counts kills, extracts and bring-backs against each objective's filters.
- Run-start buffs on the cannon (keys 1-6, 60 bits), one-gesture weapon switching on the mouse wheel, and an F9 "all upgrades" profile. The run log gained `upgrades` and `power`.
- The save is version 2: older saves need a new game. New cues: `upgrade_buy`, `blueprint_learn`, `craft_done`, `quest_progress`, `start_buff_pick` (placeholders); the wheel reuses `weapon_swap`.

## Stage 7d: the ram launch (2026-12-21; `stage/07d-ram-entry`, Draft 50; merged 2026-12-21, signed off 2026-12-22)
- The bullet hell is cut (owner: no design goal beyond "a shmup first is cool"). The entry is a ~3.1 s code-drawn launch (EntrySequence, EntryBackdrop, EntryOverlay, EntryDebris; `data/entry.json`): flash, a chase-view flight with the cannon's picture of the target hulk growing ahead, an overdrive with PREPARE FOR INSERTION, the hull plating rushing up, and the impact (hit-stop, white flash, breach with glowing cracks, sparks and shards, a 16 px shake). The dock landing follows: about 3.7 s from the cannon to play. No input, pause or skip.
- Removed: the shmup's runner, foes, waves, bullets, power-ups and panels, the skip (`entries_finished` in the save), GO IN NOW, the entry input actions, eight shmup cues and the enemy bullet art, and the entry perf probes.
- Raid buffs now drop in the raid (BuffDrops, RaidPowerUps, BuffPickups; `data/raid.json`): a destroyed nest always, an elite at 25%. The power-up hangs, flies to you and is taken; stats change at once. New cues `entry_overdrive` and `power_up_drop` (placeholder audio).

## Stage 7c: doors (2026-12-19; `stage/07c-doors`, Draft 49; merged 2026-12-21, signed off 2026-12-22)
- Bulkheads drawn from an in-house sheet (`tools/gen_bulkhead_art.gd`, BulkheadArt): front-facing shutters in horizontal walls, floor blades in vertical walls, one 32 px piece per door cell. Open, two in-between frames, shut, battered (half HP or less) and broken. BulkheadFrames picks the picture; BulkheadView plays the open and shut animation (`anim_seconds` 0.2).
- Cues unchanged: `bulkhead_open`, `bulkhead_close`, `bulkhead_hit`, `bulkhead_break`, `bulkhead_blocked`. Tests: frame logic, the sheet (size, palette, teal marker, up to date on disk), the view's animation.

## Stage 7b: tiles, blends and props (2026-12-14; `stage/07b-render`, Drafts 46-48; signed off and merged 2026-12-14)
- Real tiles: ansimuz's Warped Top-Down Tech Lab (CC0) recoloured per biome by `tools/gen_tile_recolours.gd` (`data/tile_recolour.json`) and laid out as a 32 px atlas (HulkTiles): front-facing wall faces, wall tops with trim, three floors. Preview and picks: `docs/plans/stage-07b-in-situ.html`.
- HulkTilePainter paints the raid on one TileMapLayer; each biome fades into its neighbour over about a room (BiomeBlend, `tile_blend.gdshader` alternatives); Flesh growth (`tools/gen_flesh_growth.gd`, placeholder) on a layer above.
- Five biome props from Jannax's Sci-Fi Object Set (CC0): containers with their own loot tables that stay standing once broken (`solid_when_broken`, broken regions), drawn in their biome's colours, placed by the generator where they cannot pinch a passage (PropPlacer).
- Cues: props use `container_hit`, `container_break` and `loot_burst` (e2e test). Tests: hulk tiles, blend, painter, prop placer, container props, recolours, a sweep that props appear in every biome, and the passage sweep now counts props as blocking.

## Music (2026-12-13; `audio/music-pass`)
- Ambient "Pondering the Cosmos" (Ruskerdax) on the title, mothership, cannon and pod screen; nene's "Boss Battle #2 [Symphonic Metal]" in the entry; nene's "Boss Battle #9 [Metal]" in the raid, all CC0.
- The entry music plays 8 dB louder than the raid's setting, because it was mastered that much quieter.
- The raid music cuts in at full volume on the exact frame the ship smashes into the hull (`hull_impact`, or `insertion_crash` when the entry is skipped; straight away when there is no insertion). Intro-then-loop tracks play seamlessly (AudioStreamInteractive). `MusicPlayer` in Main, data in `data/music.json` (linted: tracks, intros and start cues must exist). The first third-party assets, so the Licences screen lists credits. Sound options: `docs/plans/sound-options.html`, `docs/plans/music-options.html`.

## Stage 7a: the cannon and the offer (2026-12-13; `stage/07-map-and-tiles`, Drafts 43-45)
- The LAUNCH tab is a launch bay: ENTER SHIP (or Enter), REROLL HULKS for 100 bits, and two countdowns (new small hulks every 30 minutes; the event hulk leaves after 2 hours). The hulk cards and `hulk_select` are gone.
- The offer is worked out from the clock: an event hulk (12x8, every biome, 6:00 of air) and three small hulks, with at least one Easy or Medium and one Extreme or Good Luck! across the four (`HulkOffer`, `OfferRules`, `data/offer.json`). The save keeps the windows seen and the rerolls bought; a clock set back never brings an old offer back.
- A hulk is a set of conditions: it stays on offer after a raid, and each launch builds a new part of it (`HulkDef.for_launch`, `launches` in the save).
- The launch cannon (`CannonScreen`, `data/cannon.json`): the mothership pushes in, the captured mouse swings a keyhole view over the field, a hulk under the reticle shows its readout (name, biomes, size, difficulty, best loot, a quest marker, the event clock), holding fire for 2 s locks on and fires with zoom, shake and a white flash; letting go resets; Esc goes back. Hulk pictures are code-drawn, tinted by biome and turned at random.
- The level is built on a worker while the entry plays (`LevelPrebuild`).
- Cues: `cannon_enter`, `cannon_exit`, `cannon_hover`, `cannon_charge`, `cannon_release`, `cannon_fire`, `offer_reroll`. A cue can now cut another off (`stops` in `cues.json`): letting go or firing ends the charge whine.
- Tests changed because the design changed: the "always an Easy hulk" sweep became the low and high guarantee across four hulks; the Session offer tests now cover windows, rerolls and launches; the hulk card tests became cannon and launch bay tests; launches in flow tests go through the cannon (`TestCannon`).

## Third playtest fixes (2026-12-13; `fix/stage-06-third-playtest`, Draft 42)
- Life pods only on exterior walls: the planner keeps a pod's way in opposite a side with no room behind it, and a level with too few such dead ends is rebuilt from the next seed (sweeps: every pod on the hull, every level has all its pods).
- Nothing spawns near a pod (`pod_no_spawn_radius`, 480 px): the stream and the horde no longer arrive from the dead end behind you when you push out.
- The flickering frame probes traced to multi-tick frames. The frame probes now judge the sim per tick and game CPU per one-tick frame, and fail if over 10% of frames catch up (`FrameBudget`, performance.md).

## What difficulty means (2026-12-12, on trial; `fix/stage-06-second-playtest`, Draft 41)
- Owner's playtest note: every hulk felt the same once at S. Threat still sets how much loot you get; difficulty now sets the best rarity (Easy rare, Medium and Hard epic, Extreme and Good Luck! prismatic), with a super rare lucky drop past it (`top_rarity`, `lucky_chance`; LootRoller, cue `lucky_drop`). The hulk card shows it.
- Who you fight is data per difficulty (`arrivals`, `tough_arrivals`, `sleeper_kinds`, `pack_leader`), replacing the two fixed mixes in RaidLevel; crowd size too (`crowd`: 90 awake at S on Easy, 300 on Good Luck!).
- Elites on Good Luck! hulks: swarm types of their own (`EnemyDef.elite_of`), so one more draw per kind and no extra work per enemy.
- New perf probe: the Good Luck! horde at its cap (sim p95 5.74 ms, game CPU 6.99 ms, within budget).

## Threat is pace, life pods end the raid, no ammo (2026-12-12, on trial; `fix/stage-06-second-playtest`, Draft 40)
- Threat: ThreatMeter is now the pace you kill at (climbs with kills and containers, holds for 2 s, then falls 1.5 a second). Its ranks C, B, A and S set loot quality and amount (x1, x1.5, x2, x3). StyleMeter, the angered horde, the cool-off and the chain timer are gone.
- Enemies arrive all raid from off screen: a stream that grows with threat (HordeSpawner). Setting off a life pod locks threat and brings a horde that never stops and gets tougher.
- Life pods: four one-door pod corridors (`data/chunks/pod_corridor_*.json`) replace the pod bay and lift. The generator puts each at a dead end with no bulkhead or vent. F sets one off, it is ready after 30 s wherever you are and then waits; a second in its half circle boards. LevelLayout works out which wall each is set into.
- Difficulty: hulks are Easy, Medium, Hard, Extreme or Good Luck! (`data/difficulties/`), setting enemy numbers, tough kinds, sleepers, nests, the entry and a loot bonus. One hulk on offer is always Easy. This replaces base threat.
- No ammo: guns never run out. Two weapon slots picked with 1 and 2, both risked and both brought home. The revolver is the Last Resort: found in raids, not crafted. Ammo boxes, machines, rations and lots are gone; stims and grenades drop more often, and stay on the ground while you are full.
- HUD: the threat meter is drawn like a slot machine (lights, sparks, rank colours), with the rank under it, an arrow to the nearest pod, and both weapons.
- Saves: the loadout is now `guns` (two slots) and the run section lists the guns at risk. An older save should still load.
- Cues: `threat_lock` and `pod_ready` added; `ammo_empty`, `threat_warning`, `horde_calmed` and `pod_alarm_end` removed. Run log columns changed (an older log is set aside).
- Found by the first test run: a bulkhead could stand in the middle of a big room (between two slots of one chunk) and pinch it to one tile; older than Draft 40, now never placed there. The pod arrow no longer covers its distance.
- Tests: the tests of the removed rules (style chain, angered horde and cool-off, ammo pool and sidearm, ammo machines and rations, standing in a pod to start it) are replaced by tests of the new ones.

## The horde as a wave (2026-12-12, on trial; `fix/stage-06-second-playtest`, Draft 39)
- ThreatMeter: `horde_size` kills beat an angered horde, then a `horde_cool_seconds` lock at base threat; `peak` drives loot quality. The angered drain (`threat_angered_drain_per_second`) and `style_threat_share` are gone. Enemies the horde brought are marked in SwarmSim (`horde_born`) and add no threat.
- Threat per kill 0.6 to 0.8 after the first try: the horde took a bit too long to trigger.
- HUD: the banner counts the kills left; the thermometer shows the horde left, then a blue cool-off, with a gold peak notch. Run log columns `peak_threat_pct` and `hordes_beaten`.

## Third playtest round (2026-12-12, not signed off; `fix/stage-06-second-playtest`, Draft 38)
- Dialled back, too hard: entry patterns smaller, slower and rarer (same waves, still firing in the first second; a dodging bot takes 0.3 hits at threat 69, was 3.2); threat per kill 0.6, style ranks give threat half their bonus, oxygen 4:00, extraction horde at 0.2 of the angered rate.

## Second playtest round (2026-12-12, not signed off; `fix/stage-06-second-playtest`, Draft 37)
- Entry: 21 overlapping waves from the first moment, bigger and more frequent patterns on every foe, density 1.0x / 1.5x / 2.7x at threat 0 / 45 / 100.
- Bug: stash items shared ids between raids, so picking one picked two and recycling one deleted both. Ids are made unique on extraction (`Profile.separate_uids`) and repaired when an old save loads; the save format is unchanged.
- Raid: StyleMeter (C, B, A, S) multiplies bits, item chance and threat per kill; threat per kill 0.8; oxygen 3:30, +20 s per nest, bar, callouts and final countdown; a pod alarm pours in the horde at half the angered rate. Run log column `best_chain` (an older log is set aside and a new one started).
- HUD: OxygenBar under the health bar (bits and haul moved up into its old place), StyleBadge under the thermometer. Six new placeholder cues: `oxygen_callout`, `oxygen_count`, `oxygen_gain`, `style_b`, `style_a`, `style_s`.
- Dev: F9 on the mothership opens the debug profile panel (ProfileDebugPanel, ProfileDebug): ready-made profiles from `data/dev_profiles/`, a quick save and load of the whole profile, quest states, quest items, bits, guns, components, empty stash.

## Stage 5 and 6 playtest fixes (2026-12-12, not signed off; `fix/stage-06-second-playtest`, Draft 36)
- Entry: threat density curve plus `min_threat` and `fixed` waves; quick-cut sequence (about 7 s of visuals down to about 2.3 s) with a punch-in on each cut and shorter sounds; buff stacks as three symbols per slot; the shmup is 20 s (its own commit, on trial).
- Raid: one punch opens any container (`container_damage`); ammo cap and start 500, boxes +90, free ration 200, freebie 250; quiet threat drain off; the RPG is a quad launcher (`volley`, `volley_pause` on any weapon).
- Data schema supports true/false fields. Ideas for rewarding speed: `docs/plans/going-fast-ideas.html`.

## Stage 6: the entry (merged 2026-12-12, not signed off; `stage/06-entry`, built on Stage 5 and its playtest feedback)
- Plan `docs/plans/stage-06-plan.html` (answers D1-D10 in Draft 34, all as recommended; bombs renamed Defence Pulses).
- Data: `data/entry.json` (timings, ship, weapons, pulses, slots, caps, threat boost), four void-adapted foes in `data/entry_foes/` drawn from the raid atlases, 15 waves in `data/entry_waves.json` with carriers, six buffs in `data/buffs/`; all linted.
- Rules (pure): EntryRun (the shmup), BulletField (pooled packed arrays, cap 1,500), BulletPatterns (aimed, fan, ring, spiral), EntryFoes (dive, sweep, hover paths), EntryShip (core hitbox, pulses, guard, laser slow), PowerUps, RunBuffs (3 slots, stacks of 3, oldest replaced, newest lost on a hit), EntryWaves (threat-scaled, seeded), EntrySequence (flash, flight, shmup, warning, rush, impact).
- Scene `scenes/entry/entry_level.tscn`: the 405x540 column with side panels (EntryHud), the starfield (EntryBackdrop), one MultiMesh of enemy bullets (EntryView), the smash-in overlay (EntryOverlay), Esc pause with GO IN NOW, hold Space to skip after a finished entry (`entries_finished` in the save stats, no version bump).
- Flow: MOTHERSHIP to ENTRY to RAID; the raid opens on the insertion (InsertionIntro: white fade, the wreck in the nearest wall, debris, the character hopping out) and applies the buffs (damage, fire rate, move speed, magnet, max health, oxygen); the HUD lists them. Run log columns `entry` (played, skipped, quit) and `buffs`.
- Art and audio (placeholders, in-house): `tools/gen_entry_art.gd` (ship, enemy bullet, power-up, wreck) and 14 cues in `tools/gen_placeholder_audio.gd`. Bibles and manifest updated.
- Tests: 11 entry unit suites plus additions; e2e entry level, entry flow and raid buffs; perf `entry_bullets` and `entry_peak`; entry screenshots.
- Early playtest (Draft 35): the shmup starfield runs as fast as the flight; foe health cut about 40%; a closing blast bursts the foes left when the clock runs out (no drops); the raid opens with the ship streaking in and crashing into the dock wall (new cue `insertion_crash`, full shake, debris) before the character jumps out. Tests: closing-blast unit and scene tests, `tests/e2e/raid/insertion_test.gd`, starfield speed, three insertion screenshots.
- First full test run (2026-12-12, `fix/stage-06-first-test-run`): nest stim and grenade weights 10 to 8 (the SMG leaving the uncommon tier had made both more common than ammo); the ship and wreck sprites padded to the 32px grid; the item fixture and the slot summary's date test fixed. Unit 1437, e2e 262, screenshots 29 pass.

## Stage 5: mothership (merged 2026-12-12, not signed off; `stage/05-mothership`)
- Plan `docs/plans/stage-05-plan.html` (answers D1-D11 in Draft 29).
- Step 1, the save: Profile (stash, bit pool, loadout, claims, unlocks, quests, stats, run flag, hulk offer), SaveCodec (version 1, upgrade chain with a version 0 fixture, newer saves refused, items and unlocks never mixed, unknown items refused) and SaveStore (temp file, backup, rename; main then backup then temp on load; damaged and too-new slots never overwritten without a confirm; three independent slots). Session holds the profile. Probe: save write with a full stash, p95 7.2 ms throttled (budget 10). Merged to `main` part way (no tag).
- Step 2, the game flow: GameFlow (title, mothership, raid, pod screen, mothership; pure) and Main driving it. The raid no longer opens the pod screen or the hulk picker: under Main it hands back a RaidResult (outcome, haul or what was lost, pod rules, run log row) and Main shows the pod screen (now its own screen, with its own audio pool) or goes home. Until the title and mothership screens exist the game opens at the mothership, which is the hulk picker. The end panel says "F  to the pod" or "F  to the mothership"; F8 still switches the raid between generated and test level. The pod screen and picker e2e tests moved to `tests/e2e/flow` and run through Main. All probes rerun (the raid scene changed): within budget.
- Step 3, launch, result and pause (plan `docs/plans/stage-05-step3-plan.html`, answers in Draft 30): `data/mothership.json` (free ration 100, ammo lots of 50 for 15 bits, stims and grenades 40, the freebie kit SMG/150/1/1) with lint and an F3 tab; Quartermaster, Loadout, RunKit, LaunchRules (S2: gun out of the loadout slot, supplies paid, run flag on) and ResultRules (S3: gun back or the freebie gun yours via loadout, stash or claim queue; only bought supplies refund; stats; flag off). Main writes S2 at launch and S3 at the pod screen's LAUNCH or on leaving the death panel, for slotted profiles (slots arrive with the title, step 4). The raid starts from the kit; the pod screen shows where the gun goes and the refund (panels moved down 20 px, recycler 6 rows); the death panel names a lost gun. Pause menu (Esc): RESUME or QUIT TO MOTHERSHIP with a confirm, ending the run as ABANDONED (a death). Cues `ui_select` and `run_lost`. Run log columns kit, supplies_bits, refund_bits, slot. Until the loadout tab, a launch takes your gun if you have one, else the freebie, with the free ration only. Flow field search about 4% faster (its probe had started failing at 1.51 ms). Unit and e2e 1346/1346, perf 8/8, screenshots 23/23.
- Playtest fixes (2026-12-11): the pause menu ignored every key and click in the real game (the paused GameScreen stopped passing input on; it now always runs and its content pauses); enemies could land inside gaps (knocks add up past one tile per step; GridMover now splits long steps); patrolling packs walked straight at a turn point behind a wall and stayed pinned there (PatrolRoute finds a walking route once per pack).
- Step 4, the title screen (plan `docs/plans/stage-05-step4-plan.html`, answers in Draft 31): the game opens on three save slot cards (bit pool, stash, gun or freebie kit, runs and extractions, last played). NEW GAME writes a slot at once; CONTINUE loads it, first showing "Last run lost" (naming the gun, from the save's new run section) if the game closed mid-raid, counted once; DELETE asks first, naming what goes, focus on CANCEL. A damaged slot offers NEW GAME HERE or DELETE behind confirms; a newer-build slot offers nothing and is never touched. Esc on the mothership returns to the title. The hulk offer survives a reload. LICENCES opens a list built from the manifest (tools/gen_licences.gd into data/licences.json, checked by the lint and a test) with the Godot engine licence. Saving is now live in play: slots go to `user://saves`. New probe: the title reads three full slots in 2.5 ms (budget 30).
- Steps 5-7, the mothership screen (plan `docs/plans/stage-05-steps5-7-plan.html`, answers in Draft 32): one screen with four tabs (1-4; Esc to the title) and a top bar (slot, bit pool, stash, runs) replaces the hulk picker. LOADOUT: YOUR GEAR / FREEBIE KIT, the primary (click for a list of the stash's guns; picking one swaps it with the equipped gun, cue `equip`), the sidearm and the quartermaster (+/-, totals and refusals; the cart resets every run). STASH: the pod screen's grids over the stash with filters, multi-select and the recycler behind a confirm. Spare story items whose quest is done are recyclable for 0 bits (also on the pod screen). COMMS: Bay Boss Gideon (placeholder portrait, lines in data), the flight recorder quest card and HAND IN (250 bits and a rifle, cue `quest_complete`; the quest is then done for good and leaves the hulk offers), and claims that settle into the stash on their own, oldest first, with a line and a tab dot. LAUNCH: the hulk cards (Left/Right or a click selects, cue `hulk_select`); LAUNCH or Enter sends you (cue `ship_launch`). Every change autosaves. Quest rewards and the giver are in the quest file and checked by the lint; `data/npcs/` is new. Close: unit and e2e 1482/1482, screenshots 27/27 (all looked at), Windows export starts clean; perf 8/9: the ground loot probe fails on this PC today by the same amount on pre-Stage-5 code (see `docs/performance.md`), so it needs a rerun on a healthy PC.
- Stage 5 playtest feedback (2026-12-11, Draft 33): quests are available and accepted on COMMS (ACCEPT, cue `quest_accept`, Gideon's pitch; an available quest's room is not placed and it can't be handed in); the freebie SMG is grey and dropped from every loot table; a fourth gun, the RPG (epic): its rocket bursts on enemies, walls, containers or at range in a 108 px blast (grenade 72), with sprite `bullet_rocket.png`, icon, recipe, blueprint and cues `rpg_shot` and `rocket_blast`; the HUD counts shotgun ammo in shells and RPG ammo in rockets (the pool stays in rounds); every item has a flavour line, shown second on hover (lint: required, at most 64 characters); the gun card loses "lost on death" and the freebie note reads "If you extract you keep the SMG".

## Stage 4: procgen (merged 2026-12-11, tag `stage-04`; `stage/04-procgen`, built on `stage/03b-pod-screen`)
- Plan (`docs/plans/stage-04-plan.html`, all ten calls as recommended; DESIGN Draft 27).
- Chunk format: JSON in `data/chunks/` (tags, slots, doors, weight, rows in the level legend plus spot marks), ChunkDef with its structural lint, LevelContent (chunks, biomes, quests, `generator.json`) with the set-wide lint (every implemented biome can fill any slot). 23 starter chunks: dock, two pod rooms, a vault and the Industrial black-box quest room shared or placed by purpose, six Industrial, six Science (a 2x2 atrium) and five Flesh (a 2x1 hive) rooms and corridors. Seven biomes in data, three implemented; one dev quest (recover the flight recorder).
- Generator (pure, seeded): SlotGraph (grow from the dock, loops, vents, distances, zones), LevelPlanner (biome zones, vault, quest rooms, pods by size, nests by base threat, bulkheads on zone borders), ChunkPlacer (multi-slot rooms, weighted chunk choice, stitching, walled-off doors, bulkhead and bit door cells, vents carved through walls), SpotFiller (nests, vending, containers, packs, sleepers from the biome mix, quest items), LevelCheck (solvability) and retries. HulkSet offers three hulks covering every implemented biome.
- In the raid: vents (the swarm walks them, the player cannot; grates code-drawn), bit doors (E with 60 bits; cue `bit_door_open`, refusal `kit_deny`), biome-tinted floor and wall layers, the quest item on the floor of its room, base threat as the meter's start. After the pod screen or a death a three-card hulk picker (keys 1-3 or a click; cue `hulk_select`) chooses the next hulk. The game plays generated levels; tests and probes keep the test level; F8 switches. Run log gains `level`, `level_seed` and `base_threat`. F3 has a Generator tab (applies next raid).
- Playtest fixes (Drafts 28 and 29): no one-tile passages, 2-wide vents under their grates, 2-tile bulkhead doorways, about 2.6x the sleepers (cap 300) with a weighted mix, one-tile lockers and machines, quest items in gold; swarm feel: wake chains, gunfire noise, hunters after a quiet spell, threat that drains when quiet and an angered horde that is a capped full swarm and calms back at base threat, brutes smash crates, nothing wakes through walls; damage feedback (hit flash, lagging health bar, low-health heartbeat, hurt hit-stop), a blue stim pulse, nest hit throb and health bar; F interacts and E throws grenades; more ammo; prismatic blueprints that never dupe. Fixed: bulkhead bashes repeating every tick, walled-off enemies grinding into walls, nests spawning into holes. Final check: unit and e2e 1222/1222, perf 7/7, screenshots 21/21, the Windows export starts clean.
- Tools: `tools/render_levels.gd` draws every chunk to a PNG sheet and renders a hulk offer's three levels with their stats (`out/levels/`).

## Stage 3b: pod screen (merged 2026-12-11, tag `stage-03b`; `stage/03b-pod-screen`, built on `stage/03-loot`)
- Plan and mockup (Drafts 25 and 26, `docs/plans/stage-03b-plan.html`): quest items can never be got rid of; no lock, leave-behind or overflow button.
- Pod rules (pure): `data/pod.json` (pod 12, stash 60, recycle rate 1.0, F3), PodRules (limit = smaller of pod and free stash, never below the quest items carried; a stack fills one slot up to its stack size), PodSort (picking, moving, quest refusals, recycle, launch), Stash and BitPool in a session-only `Session` autoload.
- Pod screen (`scenes/ui/pod_screen.tscn`): take-home and recycler grids (PodGridView, one draw each), striped "Stash full" and dashed "Pod full" slots, click to pick, drag to pick a group, Shift+click to send one, Ctrl+A, Esc, filters, RECYCLE with a confirm (R), LAUNCH (Enter). Cues `pod_move`, `pod_recycle`, `pod_launch`; refusals play `kit_deny`.
- Flow: extraction shows the run end panel ("E  to the pod"), E opens the pod screen, launch stores the kept slots and bits and starts the next raid; death skips it. Dev keys F6 (flight recorder quest item) and F7 (empty the stash). Run log gains `kept_slots` and `recycled_bits`.

## Stage 3: loot (merged 2026-12-11, tag `stage-03`; `stage/03-loot`)
- 2b playtest fixes: a lot more shooters (test level spitters 8 to 32; nests spit a spitter every 5th creature via `nest_spawn_alt`; about 1 in 6 horde spawns is a spitter); sleepers mill about their placed spot (IdleBehaviour: slow drift within 1.5 tiles, turns and pauses, seeded, only within half the field box of the player, a quarter of them per tick).
- Design: Draft 17 with the Stage 3 plan answers.
- Guns: SMG (20 shots/s, 30 degree spread, 300 range) and shotgun (9 pellets per shot, 34 degree spray, 220 range, 4 ammo per shot, heavy knockback) beside the rifle; weapons gain `pellets`. Dev key F4 cycles the primary (rifle, SMG, shotgun) until loadouts exist. Three placeholder sounds (SMG shot, shotgun shot, weapon swap).
- Item model and data: `data/items/` (bits, ammo box, stim, grenade; 12 components in four families and three tiers each; rifle, SMG and shotgun with recipes; three blueprints), `data/loot/` (crate, locker, nest, small and medium creature, brute; every enemy names its table) and `data/crafting.json` (2-4 components). ItemDef, LootTableDef, Rarity and ItemCatalog. The lint now fails on: an item with no use, run power without power, a component with no family or in no loot table, a weapon with no weapon file, no blueprint or a recipe outside 2-4, a recyclable story item, a table that cannot drop bits, unknown rarities, entries naming unknown items, an enemy with no loot table. Rarity colours keep 25 degrees of hue from the reserved raid colours (tested).
- Loot roller: pure and seeded; bits roll on their own, then item rolls pick a rarity from weights blended by threat and an entry of that rarity (falling back to the nearest tier the table has; a guaranteed roll falls back upwards first).
- Ground loot, magnet and haul: kills burst their creature's loot table (threat-blended) onto the floor; pieces bounce for 0.35 s, then the magnet (72 px) pulls them in and they are collected automatically. Bits and stacks merge; at the 500 cap the oldest common piece merges into the nearest bits pile, keeping its value. Drawn as three batched layers: rarity beams (rare and up), diamond rarity frames and 16px icons (generated by `tools/gen_loot_art.gd`). Run power applies on pickup (ammo box to the ammo pool, stims and grenades to the kit); everything else goes into the haul. The HUD shows BITS and HAUL top right with a 2 s toast for rare and better pickups. Death loses the haul ("Haul LOST" on the run end panel); extraction lists it. The dev run log records the haul value. Five placeholder sounds (loot burst, bits, run power, item, rare sting) and their effects.
- Stage 3 playtest fixes (Draft 18): every gun pierces and hits harder (rifle 14/pierce 2, SMG 9/1, shotgun 12/1, revolver 55/4); `threat_kill_scale` 0.5 halves the climb; melee creatures hop back after a bite (`bite_recoil`) and the player has a 0.35 s contact guard with a blink; howlers cut from 3 to 2 in the test level, screams +3 threat and summon 6 swarmers out of sight (with the pack alert cue); magnet pieces fly straight in (they could orbit a strafing player). Brutes stop piercing shots (`stops_pierce`).
- Perf pass (7 steps; see `docs/performance.md`): section profiler in the probes, per-behaviour member lists, flow-field lookups every second tick, separation every third tick, grid caches updated round a changed cell (removes a 27 ms hitch while bulkheads are bashed), a per-tick gore droplet budget, and off-screen enemies stepped at half rate. Raid frame about 35% cheaper.
- Containers: crates (40 HP, 1x1) and lockers (120 HP, 1x2) as data, placed with `C` and `L` in level rows; solid until broken (block the player, the swarm and enemy fire; the fields route round them). Player shots, melee and bloater blasts break them; a break bursts the loot table at the current threat, throws debris cut from the sprite (no blood) and reopens the cells with one field rebuild. White hit flash; two placeholder sounds (container hit, container break). The test level has 28 crates and 8 lockers.
- Bits as prismatic pixels (Draft 23): bits leave GroundLoot for BitGrains, one square per bit (4x4 game pixels, `grain_size`) starting on a seeded random colour and cycling the prismatic wheel every 3 s, pastel, done in the shader (BitGrainView, one draw); first tried 1x1 with fixed hues and a twinkle. Pixels never merge; the magnet pulls each in and BITS counts up one at a time. 1500-pixel cap with constant-cost folds into 2x2 nuggets; items folded at the item cap become up to 8 pixels. `bits_chips_max` removed; seven `grain_*` rules in `loot_rules.json`. The ivory bits fleck is gone. Ground loot probe gains the pixel field at its cap.
- Kit and vending playtest fixes (Draft 22): ammo cap 350 with a full start; the magnet leaves ammo boxes on the ground while the pool is full and ammo machines refuse; the HUD's HAUL counts carried items only, not bits.
- Vending machines (Draft 21): one machine, one product (`data/vending/`: ammo box 20 bits, stim 40, grenade 40; unlimited stock). Legend `A`, `H`, `G`, two cells tall, solid and indestructible. E within 40 px buys one; holding E repeats after 0.4 s, then every 0.3 s; short of bits or at the stim or grenade cap plays the deny click and spends nothing. The price sits above the machine (ivory, or amber with the machine dimmed when you can't afford it) with an E prompt in reach. Three machines in the test level; `bits_spent` in the dev run log (older logs are set aside). Lint checks a machine sells an existing run-power item at a price of at least 1. One placeholder sound (purchase).
- Ammo, stims and grenades (Draft 20): the test level's ammo is finite (450, revolver when dry, an ammo box hands back). Q uses a stim (40 HP over 1 s; refused at full health, mid-heal or with none, with a deny click). G throws a frag grenade to the cursor (224 px cap, stops at walls, 1 s fuse, 72 px blast: 120 to enemies, 30 to you, breaks containers, chains bloaters). A raid starts with 2 of each; the HUD now shows STIM and GRENADE counts (they were never updated before). Blasts take a radius and damages, so bloaters and grenades share one code path. New `data/kit.json`; `player.json` gains caps and the starting kit. The dev run log gains ammo_spent, ammo_found and ammo_left (an old log with the previous header is renamed aside). Code-drawn grenade (arc, shadow, blinking fuse), blast ring, stim rings and deny cross; four placeholder sounds (stim, deny, throw, blast).
- Enemy and nest drops (Draft 19): every kill rolls its creature's table, spawned creatures included (now covered by tests for every creature). A destroyed nest's loot comes out as a fountain: 3 waves 0.2 s apart, flung 1.6x as far, with an ivory ring and a `loot_jackpot` placeholder chime (loot tables gain optional `burst_waves`, `burst_speed_scale` and `burst_cue`; the lint checks the ranges and that the cue exists). The loot burst sound now plays only for drops that carry an item.
- Stage 3 close (Draft 24, `docs/plans/stage-03-close-plan.html`): the run end panel shows bits and items apart with a red LOST line on death (RichTextLabel); the run log splits loot into `loot_value` (carried out, 0 on death) and `loot_lost`; F3 Save writes only files with a real change (untouched `1.0` values no longer rewrite every data file); a docs consistency test checks the manifest, both bibles, the README credits and licences agree.

## Stage 2b: roster (merged, tag `stage-02b`; playtested)
- 2a playtest fixes: blood back to red with a near-black border, and gaps drawn over the blood; enemies about 15-20% faster (swarmer 125, drifter 155, spitter 95, brute 68); test level sleepers up from 185 to 289; spitter with no wind-up, shots 12px and 260 px/s, every 0.7 s, range 260; drifter redrawn as a manta ray; infinite ammo in the test level (HUD shows INF).
- Roster: bloater (bursts on death or contact; the blast hurts the player and enemies, so blasts chain), lasso (fast visible tendril with no wind-up, reels the player in, broken by a dash, 25 damage or its death, one holder at a time, 3 s cooldown), howler (scream charges only while awake and on screen, shown by amber ripples and force lines; a scream adds 4 threat and wakes nests within 640px), nests (anchored, 320 HP, spawn rounds that grow with threat up to a budget of 40, active in agro range or for good once woken; +6 threat when destroyed) and roaming packs (6 swarmers patrolling in formation; one alerted member alerts the pack and wakes nests within 640px). CreatureDirector runs them in a fixed order.
- Three looks-only variants per creature (base, plated cyborg, blistered experiment) in one atlas each, picked per enemy by a shader from the level seed; still one draw per creature.
- Threat: swarmer and drifter kills 0.25 (was 0.15) so the test level reaches the angered line. The test level has 3 nests, 3 roaming packs, 6 bloaters, 4 lassos and 3 howlers. Lint now checks that `nest_spawn` and `pack_creature` name an enemy file.
- Design: level design direction added (tight corridors, swarm-only vents, plenty of chances to get cornered); DESIGN Draft 16.

## Stage 2a: raid systems (played and merged, tag `stage-02a`)
- Teal two-tone blood and creature gibs; reserved raid palette (magenta enemy fire, red angered vignette, amber threat warning, cyan oxygen, teal bulkheads) with hue-gap tests.
- One swarm with a creature type column; spitter (holds at range, line of sight, 0.5 s wind-up tell, slow magenta shot), drifter (flyer on the air field, crosses gaps, floor shadow) and brute (64px, 400 HP, bashes bulkheads x4, footfalls). Each creature draws as one MultiMesh.
- Ground and air flow fields bounded to a 60x40 box (data), rebuilt on different ticks; gaps block walkers only; closed bulkheads are costed field cells.
- Agro and sleepers: placed enemies sleep until within agro range or hurt, then chase for good; the pod alarm widens agro.
- Bulkheads: F toggles the nearest, refused if anything stands in the doorway; enemies bash closed ones down; HP bar and F prompt.
- Threat thermometer (starts at 25%, warning at 75%, angered at 90%); horde angered spawns ramp off screen inside the field box, with a pulsing red vignette and banner.
- Oxygen countdown (6 min), low warning, one-second damage pulses at zero.
- Escape pods: 10 s launch timer that pauses when you leave, alarm that lingers 4 s; extraction, run end panel (E to raid again) and a dev run log (`user://run_log.csv`).
- Throwaway hand-made test level (`scenes/raid/raid_level.tscn`, layout as text rows in `scripts/levels/test_level.gd`); the game now starts there. The Stage 1 sandbox stays for its tests and probe.
- 18 new placeholder sounds and 4 sprites plus a gap tile, all in the manifest and bibles.
- Perf: 300 mixed enemies at 3.7 ms sim p95 / 4.4 ms game CPU p95 on the throttled profile.

## Stage 1: raid sandbox (done, tag `stage-01`)
- Raid sandbox scene: 60x34 test room, player (WASD, mouse aim, dash), rifle with an ammo pool, pistol fallback, punch with knockback, swarm of melee swarmers, HUD, debug population keys (F1/F2).
- Swarm runs as packed arrays: shared ground flow field, sorted-key spatial hash, overlap separation with crowd damping, one MultiMesh draw.
- Data: JSON for player, swarmer, rifle, pistol, punch and cues, with schema validation, the data lint command (`tools/lint.ps1`) and readable errors.
- Cues: CueBus autoload, audio pool with per-cue voice caps, code-drawn effects. 11 synthesised placeholder sounds and 5 generated placeholder sprites (tools/gen_placeholder_*.gd), all in the manifest.
- Perf probe and throttle profile: 300 enemies at 4.8 ms sim p95 (budget 6 ms).
- Feel pass (after first playtest): swarmers faster (105) and one-shot by the rifle (health 10); rifle 15 shots/s with 16 degree spread; pistol replaced by a revolver (40 damage, 1.6 shots/s, big shots that pierce one enemy, heavy kick); starting ammo 450; bullet knockback. Game-feel data (`data/feel.json`): screen shake, camera lead and kick, recoil, bigger muzzle flash, hitstop on kills and melee hits, exaggerated back-splatter gore (blood thrown out of the back of each kill, coating the floor for good). Two new placeholder sounds (gore splat, blood spatter). F3 tuning panel: live sliders for every number in player, swarmer, rifle, pistol, punch and feel data, with save back to `godot/data/`.

## Stage 0: setup (done, tag `stage-00`)
- Docs moved into `docs/`; build order, performance and changelog docs added.
- Godot 4.7 project in `godot/`: Compatibility renderer, raid and entry input map, `GameScreen` scaler (960x540 to 1080p/1440p/4K, sharp-bilinear at fractional scales), dev scale test pattern.
- gdUnit4 6.2.3 added (MIT, `godot/addons/gdUnit4/`).
- Pre-commit hook running GDScript Formatter 0.28.0 (MIT, not committed; lives in `.tools/`).
- `assets/manifest.csv` created (empty).
- Data format decided: JSON in `godot/data/`.
