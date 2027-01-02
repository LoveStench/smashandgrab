# Balance

How the numbers were set, and how to set them again. Design rules are in `DESIGN.md`; this page is about the economy and power numbers.

## The model
`tools/economy_model.gd` plays thirty careers of 30 hours in about twelve seconds. It uses the real levels, loot tables, threat meter, spawn rates, waves, infestations, prizes, pod, shop prices, upgrade trees and part drops. Run it from the project root:

`& $env:GODOT_BIN --headless --path godot -s ../tools/economy_model.gd`

The same data always gives the same answer. It prints what a run brings in on each difficulty with the freebie kit and with a full epic one, where that comes from, what items it finds, how strong the best gear is, when each milestone falls, and where the bits go.

**Fit it to real runs** after a playtest. This plays every extracted run of the run logs again in the model, prints real and modelled kills and loot side by side, and counts survival. It only reads the logs:

`& $env:GODOT_BIN --headless --path godot -s ../tools/economy_model.gd -- fit 2026-12-28`

The date is the first day to read. The data must be the data those runs were played with: check out that commit first.

**What is fitted and what is a guess.** Kills a second (6 on the freebie, 9 in full epic) and how much is picked up match real runs from 13 to 28 December. On starting kits (9 runs) modelled kills are 0.93 of the real ones and loot 0.90, though single runs differ by up to two and a half times. **The epic half rests on one run**: the other four were played on a debug profile (the owner confirmed it), and the fit leaves such runs out. Still guesses: 12 raids an hour, 110 s before the pod, a room every 18 s, how often each difficulty is picked, how fast your kit gets better, and **survival** (24 runs are far too few). The model wastes nothing, so read its hours as "no sooner than".

**Not covered:** whether fights are fun or fair, how hard each difficulty is to survive, how a gun feels, bullet patterns, picks and buffs.

**How long it all takes at a success rate** (`tools/economy_sweep.gd`): sixty players at each rate given, with the real quests, rituals, Deepenings, hearts and Scorpion recipes. Raid lengths and parts on Extreme are set from the run logs of 28 December to 1 January. `any` picks any hulk, `called` never lets a Scorpion met by chance die. Results and what is guessed: `docs/plans/playthroughs.html`. Start one process for each rate, about ten at a time.

`& $env:GODOT_BIN --headless --path godot -s ../tools/economy_model.gd -- sweep 50`

## Draft 71: the speculative pass (2026-12-29, not playtested)
The old model was fitted to a log from before the waves. Real Easy runs on the freebie kit brought back about 1,300, and it said 350, so Draft 60's prices were set against the wrong income.

| | Target | Before | After |
|---|---|---|---|
| A run on the freebie kit: Easy / Medium / Hard | - | 1,750 / 3,350 / 3,650 | 1,070 / 1,610 / 2,080 |
| The same: Extreme / Good Luck! | - | 5,970 / 7,700 | 2,980 / 3,830 |
| A run in full epic: Medium / Hard / Extreme | - | 5,340 / 6,710 / 10,800 | 2,210 / 2,950 / 5,490 |
| All upgrades bought | about 25 h (Draft 51) | 7.3 h | 11.0 h |
| The dearest upgrade, in Hard runs with a good kit | 3-4 | 0.9 | 3.1 |
| Bits never spent, after 30 h | few | 1,166,000 | 350,000 |
| Containers' share of income, freebie: Easy / Medium | - | 14% / 11% | 20% / 22% |
| Stims found in a Medium run | scarce | 19 | 12 |

**What changed and why**
- **Creatures drop much less** (`data/loot/`): small ones drop bits 10% of the time, not 28%; medium ones 35%, not always; brutes roll one item 60% of the time, not two always. Kills were three quarters of all income and grew with every wave, so breaking things open hardly paid.
- **More of a creature's items are stims and grenades** (34%, was 20%), or this cut would have made raids much harder. Even so a run finds about a third to a half fewer stims, and up to 60% fewer grenades.
- **Difficulty sets more of the quality, threat less**: ranks give 0/20/40/60 (was 0/25/50/75), difficulties 0/10/20/30/40 (was 0/5/10/15/25). Most logged runs reach S (15 of 24), so S on Medium paid as well as Hard.
- **Upgrades from tier 3 cost more** (`data/trees/`): 52,910 bits in all is now 76,610.

**Left alone:** S pays x3 and threat climbs as it did (your decision, and it drives the waves you have not signed off), every enemy, gun, gear and mod number, containers, nests, prizes, shop prices and quest pay.

**What numbers cannot fix**
- **Two targets fight.** With the top upgrade at 3-4 Hard runs, the trees take about 11 hours, not 25. Reaching 25 needs a second thing to spend on, or much dearer upgrades.
- **Nothing to buy after the trees.** Income carries on, and shop lots are capped by the half-hour stock.
- **The cannon's loot estimate is too low on Extreme and Good Luck!**: it only follows the quality bonus, not the bigger crowds.

## Draft 60: the first pass (2026-12-27)

| | Target | Before | After |
|---|---|---|---|
| All upgrades bought | about 25 h (Draft 51) | 8.1 h | 11.7 h |
| Bits never spent, after 30 h | few | 451,000 | 171,000 |
| Bits a run, items sold included: Easy / Medium / Hard | - | 410 / 1,000 / 2,060 | 350 / 800 / 1,700 |
| The dearest upgrade, in Hard runs | 3-4 | 0.6 | 3.5 |
| Best epic set, two implants / four | 1.6x (Draft 51) | 1.78x / 2.09x | 1.55x / 1.75x |
| First Major ritual | about 1 h (Draft 59) | 1.0-1.7 h | 0.8-1.3 h |
| Fourth Major ritual | about 12 h (Draft 59) | 11-16 h | 9-12 h |

"Before" has the shops with their first prices (5x and 8x) but nothing buying lots, so part of the drop in unspent bits is the model now shopping. The ritual hours are from the pacing check in `part_drops_test.gd`, for a player who breaks one or two nests a run and one who breaks two or three; the career model, which mixes difficulties, has the first at 1.4 h and the fourth at 22 h or later. Upgrades still finish well before the 25 h aim, but the model never wastes a minute; a real player will take longer.

**What changed and why**
- **Bits in raids down about a quarter** (`data/loot/`). Three quarters of all income was bits off the floor, so what you carried home and sold hardly mattered.
- **Upgrades from tier 2 up cost more** (`data/trees/`): 15,060 bits in all is now 59,310. Tier 1 is the same. Parts are the same.
- **Shop prices rise with rarity** (`data/shops.json`): one flat rate made an epic gun cost less than one Hard run.
- **Epic guns, gear and mods are worth 120-130 bits**, not 80-90: they sold for less than the parts in them.
- **Repeat quests pay twice the bits** (`data/radiant/`), to keep up with the prices.
- **Best gear weaker** (`data/gear.json`, armour and gauntlets in `data/items/`): damage buffs 1/1/2/3%, health buffs 1/2/3/4, gauntlets 2/4/6/8%, armour 3/6/9/12%.
- **Splitter's splinters do 12% of the hit, not 18%; Bloodrush tops out at 18%, not 24%.** Together they were worth about 1.7x against a planned 1.2x for a full set of mods.
- **Nests leave a monster part half the time, not 40%, and dry spells help more** (`pity` 0.45, was 0.35).
- The cannon's loot estimate follows (`loot_per_room` 35, was 45).

**Left alone:** the pod's 12 slots and the quarter-rate recycler (the model hardly ever has to recycle, so the harsher rate costs little), run-start buffs (60 bits), stims and grenades (40), and the prismatic mods.

## What would make it better
- **More runs, played on real careers**, not debug profiles: about 10 a difficulty before survival means anything. Then run the fit above.
- **The run log now records** (since Draft 72) damage taken by cause, seconds each gun was in hand, the second S was reached, stims and grenades used, and whether the debug panel ever changed the save (F9 marks it for good, and the fit skips it). Play balance runs on a save you have never used F9 on.

## Biome loot (2027-01-02, Draft 109)
Every container of 40 generated hulks with all three biomes, each rolled 20 times, before and after. Bits (493 and 495 a hulk), the number of parts and Precious parts stayed the same. Parts a hulk at loot quality 30:

| Family | Before | After |
|---|---|---|
| Mechanical | 13.4 | 8.2 |
| Chemical | 8.7 | 6.0 |
| Organic | 0 | 7.9 |

In Industrial rooms alone Mechanical went up by about a quarter. Flesh rooms were the largest share of these hulks, so a real offer with less Flesh loses less. The careers model has not been run again yet.
