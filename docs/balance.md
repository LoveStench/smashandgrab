# Balance

How the numbers were set, and how to set them again. Design rules are in `DESIGN.md`; this page is about the economy and power numbers.

## The model
`tools/economy_model.gd` plays thirty careers of 30 hours in about ten seconds. It uses the real levels, loot tables, threat meter, spawn rates, pod, shop prices, upgrade trees and part drops. Run it from the project root:

`& $env:GODOT_BIN --headless --path godot -s ../tools/economy_model.gd`

The same data always gives the same answer. It prints what a run brings in on each difficulty, how strong the best gear is, when each milestone falls, and where the bits go.

**It is a model, not a playtest.** The player in it is a guess: 12 raids an hour, 170 s before the pod, a room every 18 s, 36% of what is in reach killed, and 85% of Easy raids survived down to 35% of Good Luck! ones. Those guesses (constants at the top of `tools/economy_raid.gd` and `tools/economy_career.gd`) were chosen so a run earns about the 400 to 1,800 the old run log showed. It never gets better or worse at the game, and wastes nothing. Read its hours as "no sooner than".

**Not covered:** whether fights are fun or fair, how hard each difficulty is to survive, how a gun feels. No enemy, weapon or difficulty numbers were changed.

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
A run log from real play: `run_log.csv` in the game's user folder. Survival per difficulty, bits per run, kills and nests per run replace the guesses above, and the numbers can be set again in an hour.
