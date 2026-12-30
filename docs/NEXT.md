# This is what you need to do next

**First tomorrow: the arrows again (owner playtest, 2026-12-30).** Beside the health plate they are now too far out of the way. The owner: "I think I want them on the sides of the screen still, just more like the outer 15% and I just dont want them to move as much." Not built yet.

- The outer 15% is 144 px at the left and right, 81 px at the top and bottom. Before Draft 105 they ran on a 760x280 frame, well inside that.
- Keep from Draft 105: eight directions, turning only when the way has clearly changed, no nudge, distance in steps of 5 m.
- Watch for the plates in the corners, the horde's bar at the right (from x 800), the minimap and the wave arrows.
- When built, update DESIGN.md section 4, `docs/ui-style.md` and the three arrow rows in the art bible.

**Second tomorrow: Gideon's hint comes too early (owner playtest, 2026-12-30).** He said to go to the launch bay for a monster part while the owner still had upgrades and other things to do. The hints (`ShipGuide._holds_between_jobs`) look only at bounties.

- Proposed: no hint to launch while any other place has a teal number (`DeckNews.count`), and point at that place instead.
- The lessons that light the launch bay and block everything else (`doctor_go`, `lee_go`, `umbra_go`, `hall_done`, `to_work`) have the same fault: check them too.

**Third tomorrow: no monster part in 5 or 6 raids, and it holds up the first run (owner playtest, 2026-12-30).** The run log agrees: 5 extractions in a row on slot 1 (3 Easy, 2 Medium), 3,867 kills, 0 parts. The other four first bounties are done, so only Mother Umbra is left and she needs a part.

- The drops work (other runs in the log have parts). Ordinary creatures never leave one. A nest does half the time, a howler 15%, a brute 5%, a lasso 3%, an elite 4% (`godot/data/rituals.json`).
- `pity` does not help here: it makes a rarity the next Major needs likelier, never the drop itself (`PartDrops.roll`).
- Nothing tells the player that nests are the place to look. The run log does not count nests broken, so we cannot tell if few were broken or the luck was bad.
- **The owner says they have not seen a single nest** (same night). So "first nest always leaves a part" is not enough: they must be found first. By the rules an Easy hulk (danger 10) asks for 2 nests, put at random at least 3 rooms from the dock, and nothing points to them. Check first, before any design:
  - Generate the owner's five hulks again (seeds in `run_log.csv`, slot 1, 2026-12-30 from 22:19) and look at how many nests they have and how far they are from the dock, the pods and the prize.
  - Check that a nest really appears in the raid. The save has the lesson `nest` ("A nest. Kill it. You get air back.") as seen: find out if a nest was on the screen then, or if the lesson was only marked. If it was on the screen, it does not read as a nest.
- Proposed as well: while Umbra waits, one nest on the way between the dock and the nearest pod, or an arrow to it.
- Proposed: while Umbra is waiting for a part, the first nest you break always leaves one; Gideon's hint and the NEXT BOUNTY paper say to break a nest; the run log counts nests. For everybody else, let `pity` raise the drop chance too (a balance change: ask first).

**The first run's gaps, calm arrows and the mess hall's door (Draft 105, 2026-12-30)** are built on `fix/first-run-gaps-calm-arrows`, not merged. **No tests, lint or screenshots were run: they wait for the owner's go.** Rollback point: `main` at `74b7139`.

1. **After each bounty.** Do you always know where to go? Is the hint on the deck enough, or too much?
2. **The NEXT BOUNTY paper.** Does it answer the question?
3. **The arrows:** answered, see above.
4. **The door.** Do you know it is the mess hall without its name?
5. **Inherit.** The question is in the middle now.

**Next: a performance audit (owner, 2026-12-30).** Go through everything and find low-hanging fruit to clean up. Start with clean probe numbers on an idle PC; what is over budget now is at the end of `docs/performance.md`.

**The launch has no white flash and no freeze (Draft 104, 2026-12-30)**, merged to `main` from `fix/launch-smooth`. Rollback point: `main` at `ac6d38d`. Unit, e2e and screenshot tests pass. The performance probes are no slower than `main`, but `main` itself is over some of its budgets (end of `docs/performance.md`).

1. **Leaving the cannon.** Do you see any jump as the barrel is gone and the flight starts?
2. **The hit.** Does it still hit hard with only the glow, the sparks and the shake?
3. **Any hitch in the flight?** The raid is built during it now (`BUILD_USEC` in `main.gd`). The game's log has a `SLOW` line for each thing that held a frame up.
4. **Opening the cannon.** Is the black moment too long now?

**Both PCs' work is together on `main` (Draft 100, 2026-12-30).** Rollback point: `backup/main-before-merge-2026-12-30` (this PC alone) or `54ee8bd` (the other). One bench was kept of the two; see the changelog.

**The mess hall, the first run and the crew who come one by one are built (Drafts 94 and 95, 2026-12-30)** merged to `main` from `stage/15-mess-hall-first-run`. Unit, e2e and screenshot tests pass; the perf probes were not run (they need a real graphics card). Rollback point: `main` at `062c63f`. Play from the editor: start a new game, or F9, FIRST RUN, START IT.

1. **The first run.** Do you ever not know what to press? Is any step too much?
2. **The four pauses in the raid.** Do they come at the right time?
3. **The hall.** Do you find the person you look for? Is the "!" enough?
4. **The talk.** Rewrite any line: `talk` in `godot/data/side_quests/` and `line_idle`, `line_next` in `godot/data/npcs/`.
5. **Umbra** comes with a monster part, after Lee. Does it feel like an arrival?
6. **One new person each trip home.** Too slow, too fast? F9, FIRST RUN, NEXT PERSON brings the next one.
7. **The first bounties.** One or two runs each? Counts are in `godot/data/side_quests/`.

Still to design from the story: Gideon's own bounties against hulks, his talk after the third Major ritual, and the endings of the three side stories. The super hulk plan has the old last boss: Umbra replaces Ma Gullet.

**The biomes come before the super hulks (owner, 2026-12-30).** The plan is `docs/plans/biomes.html`, not built and waiting for the owner's answers: read it before designing anything new for Church, Biodome, Cryolab or Mycelium. The super hulks may use them, so look at that plan again afterwards.

**The super hulks have a draft plan, not built (Draft 92, 2026-12-30)**, on `plan/super-hulks`. Open `docs/plans/super-hulks.html`, pick keep, change or drop for each idea, answer the six questions and paste the answers back.

**The launch is one shot now and quicker (Drafts 90 and 91, 2026-12-30)**, merged to `main`. Its tests pass. Rollback point: `main` at `c997dab`.

1. **The hulk and its hull.** Do you still see one picture change to the other?
2. **The afterburners.** Do they sell the speed? And the new sound?
3. **2.2 seconds.** Still enough of a show? Times are in `godot/data/entry.json`.

**Beefy guns (Draft 99, 2026-12-30)** are merged to `main`, tests pass. Rollback point: `68fd6ba`.

1. **Hold the trigger** with each gun. Heavy enough? More bass is one number: `bass_db` in `godot/data/gun_bus.json`.
2. **Rank S with the minigun.** Can you still hear yourself get hit, and the wave warnings? If not, turn the `Guns` `volume_db` down in the same file.
3. **Then the other 15 guns:** the flesh guns, saw launcher, tar gun and the rest still have the old sounds.

**The raid HUD (Draft 98, 2026-12-30)** is built and merged to `main`. Rollback point: `main` at `16f67b4`.

1. **The skull.** Do you know how angry they are without reading anything?
2. **Rank S.** Is the shaking S with the burning skull right in motion, or still too much?
3. **The arrows.** Do you see a wave coming in the Flesh biome?
4. **The growls** at each rank up. Do they sound like the horde?

**The new look, steps 1 to 3 (Draft 96, 2026-12-30)**, is built and merged to `main`, with the OVER / HAUL title (Draft 97). Rollback point: `main` at `6946f46`.

1. **The title** (now OVER / HAUL, Draft 97). Does it make you think of the game now? The name is taken on Steam, so it needs a final pick; it is one line in `tools/blender/frontend.py`.
2. **The deck.** Is the launch bay still the first thing you see, and is anything too dark to find?
3. **The headers.** Is the main button easier to spot now that it is the only yellow?

**The bench is built (Draft 88, 2026-12-30)** and merged to `main`. Its tests pass. Rollback point: `main` at `44b5b35`. Your save still works. To try it, press F9 on the mothership and load BENCH START (the fabricator has just opened) or BENCH (a finished set); to try a rebuild, die in a raid with the set on.

1. **TUNE.** Is it clear that you keep either line? Are 150 bits a try on an epic too much, or too little?
2. **Inherit.** Do you know what you lose before you press USE IT UP?
3. **The fabricator.** After a death, is REBUILD the first thing you go for?
4. **SELL SPARES** keeps the parts for one copy of each racked piece. Right amount?

**Rank S, the extra hulk and the last four rooms are built (Draft 87, 2026-12-29)** and merged to `main`; all tests and performance probes pass. Rollback point: `main` at `85b0373`.

1. **Rank S.** Two shapes at once: is there always a way out you can see?
2. **Overlap.** Bodies with bullets still in the air: fun, or too much? (`overlap_share`, F3.)
3. **The captain.** Do you go for it?
4. **The extra hulk** (after three Major rituals). Do you use it to gear up?
5. **The rooms.** Is anything on the quest board, bench, upgrades or altar harder to read than before?

**The hulk's machines are built (Draft 86, 2026-12-29) and merged to `main`**; tests pass. Rollback point: `6c4499d`.

1. **Rank S.** Could you read every machine with the screen full?
2. **Did you use one on purpose?**
3. **Did one ever hit you unfairly?**
4. **Which would you cut?**
5. Machine kills should be a quarter of all kills or less (`machine_kills` in the run log). If not, the quiet time gets longer first.

**The front end is drawn from Blender now (Draft 84, 2026-12-29), merged to `main`, and waits for your playtest.** Rollback point: `feature/blender-frontend` (everything but this).

1. **CONTINUE.** Is the flight into the ship quick enough every time?
2. **The shop.** Can you tell what each thing is on the shelf, and what it costs?
3. **The launch bay.** Is the plain list of hulks enough before you go to the cannon?
4. **You, with no helmet.** Is the cyborg's face right?
5. The quest board, bench, upgrades and altar rooms only have the new icons. Do you want them in this style too?

**The cannon and the launch are drawn from Blender now (Draft 83, 2026-12-29), merged to `main`, and wait for your playtest.** Rollback point: `feature/blender-cannon` (the mock-up and the playtest fixes, without this). No new game needed. Play from the editor. All its tests pass.

1. **The hulks.** Can you tell what is in one before you read its ticket?
2. **The light and the swarm.** Do you see that a hulk has a prize, or is infested?
3. **The lamps.** Do they tell you how long to hold?
4. **The hit.** Do you notice that you go through the hull of the biome you land in?

**Fixes from your playtest (Draft 82) are on `fix/playtest-deck-and-crash`**, merged to `main`. Their tests pass.

**The whole raid is drawn from Blender now (Drafts 78, 80 and 81, 2026-12-29), merged to `main`, and waits for your playtest.** Rollback points: `feature/blender-blood-prizes` (everything but the world), `feature/blender-art` (creatures and player only), then `feature/gear-builds` (the old art). Play from the editor. All tests and performance probes were run on `main` on 2026-12-29 and pass (`docs/changelog.md`).

1. **Getting stuck.** Does it still happen? If so, on what?
2. **The edge that lights up** when you push at a crate, door, vent or gap. Useful, or noise?
3. **Behind tall things.** Do enemies behind a locker catch you out?
4. **Blood.** Enough? F3, Feel, `gore_amount`: 1, 2 (now) or 3.
5. **The howler** runs, then calls a wave. Do you go after it? Is 4 seconds enough?
6. **The prizes.** Do you know each one from the door?
7. **Crowds.** Can you still tell creatures apart when 200 are on you?

**The endgame is answered (Drafts 73 and 74) but not built** (`docs/plans/endgame.html`). The gear lines are built and merged (Draft 77) and wait for a playtest: F9 has MELEE BUILD, FIRE BUILD and DASH BUILD. The bench and the extra hulk for gearing up are built too. Only the free kit on Hard is open.

**For balance runs, use a save you have never pressed F9 on.** The run log now records what hurt you, which guns you held and the supplies you used, and skips debug saves.

**A speculative balance pass (Draft 71, 2026-12-29) is merged to `main`.** Data only, so an old save works. Rollback point: commit `12f0b76`. Reasons and numbers: `docs/balance.md`.

1. **Does a raid still rain loot?** Creatures drop much less. This is the biggest risk.
2. **Is Hard worth it over Medium now?**
3. **Do you run out of stims?** A run finds about a third to a half fewer.

**The mothership is by function now (Draft 70, 2026-12-28), merged to `main` on 2026-12-29, and waits for your playtest.** Rollback point: commit `cc0f980`. Play from the editor. Its tests were run on 2026-12-29 and what they found is fixed (`docs/changelog.md`). Where older entries here say LOAD UP, CREW, COMMS, HOME AGAIN, the ship or the rooms, they mean the places on the deck.

1. **The deck.** Do you know where to click without reading?
2. **UPGRADES.** Does the console read as "pick any of these"? Can you tell what you can buy?
3. **Mod slots come much sooner and cheaper** (tiers 2 to 4; 400, 800 and 1,400 bits). Too generous?
4. **Tracking** as much as you like, and quests follow themselves. Do the yellow corners help when the pod is full, or are there too many?
5. **Item tickets** say nothing about whether you need the thing. Do you miss it?
6. **The "i".** Did you need it, and did it answer the question?

**Four things that make raids differ are built (Draft 68, 2026-12-28), on `claude/busy-pascal-tcl8qt`, and wait for your playtest.** Rollback point: commit `e84efcd` (before all four; each is its own commit, so one can go alone). No new game needed. Play from the editor. The tests were run on 2026-12-28 (`docs/changelog.md`).

**Next to build:** the hulk's machines, step 1 (hauler, fire pipe, arc coil, maw). Approved on 2026-12-28, nothing built. `docs/plans/stage-hazards-build.html` has everything a new session needs, with the words to paste at the top; `docs/plans/stage-hazards.html` is the sketch to play.

1. **The slash cuts bullets.** Swing just before they land; a miss leaves you open. Is it hard enough, and is melee worth it now?
2. **Bullet patterns** (from rank A, at the end of a wave). Do you see the magenta glow in time? Do you go for the shooters, or dodge?
3. **Pick one of three** (every third wave). Which of the eight do you never take? Do they change how you play?
4. **Prizes.** Read the cannon readout. Did it change which hulk you went to? Was taking the prize worth what came after?
   - Reactor core: is the dark fun, or only hard to see in?
   - Specimen vault: do you stop after one or two cells?
   - The Heart: is being shut in with it exciting or unfair?
5. **Infested hulks** (red tag under AVAILABLE HULKS). Can you feel which creature it is without reading? Is any of the six no fun?

Numbers: `godot/data/melee/punch.json`, `patterns.json`, `picks.json` (F3 has these three), `prizes.json`, `infestations.json`. The run log has new columns (`picks`, `prize`, `prize_taken`, `infestation`), so the old file is set aside by itself.

**The menu rebuild is built (Draft 67, 2026-12-28), on `claude/busy-pascal-tcl8qt`, and waits for your playtest.** Rollback point: commit `f1f2f1c`. Your save still works. Play from the editor.

1. **HOME AGAIN.** From the pod screen to the next raid is two presses if you want it. Do you use the rows, or skip them?
2. **LOAD UP.** Hulk, kit and stash on one screen. Is anything hard to find, or too small?
3. **The number on CREW.** When it says 2, are there two things worth your time?
4. **TRACK something**, then raid. Does it change what you pick up or how long you stay?
5. **After a death.** Is it quick to be back in a raid with something decent?
6. **SETTINGS** (title, or Esc in a raid). Is anything missing?

**Tests for both builds (2026-12-28):** unit (2,121), e2e (385, headless), screenshots (42, every image looked at) and perf (17) pass on the Linux build machine. It has no graphics card, so the perf probes ran at a fixed 60 fps: they prove the game's own CPU cost, not the drawing. Run them once on a real PC.

The five menu fixes of Draft 64 are part of it: parts join stacks, the remembered cart, selling from the stash, and what a part is for.

**Horde step 1, waves, is built (Draft 66, 2026-12-28), on `claude/busy-pascal-tcl8qt`, and waits for your playtest.** Rollback point: commit `17a9de4`. No new game needed.

1. **Reach rank B.** Do the arrows and the growl tell you where to look in time?
2. **The five shapes.** Can you tell them apart in rooms and corridors? Which one is dull?
3. **Density.** Does the crowd feel thick enough, on Easy too?
4. **The breath** (3 s, HELD under the rank). Long enough to loot, short enough to keep the pace?
5. **Bodies.** Do they move like animals now? Is the pounce fair?

All numbers are in `godot/data/waves.json`, or press F3 in a raid, tab Waves.

**Every screen has the new UI look (Draft 63); it is built and merged to `main` (2026-12-27, from `merge/ui-restyle`).** It waits for your playtest. Rollback point: `main` before the merge, commit `41fe5c9`.

1. **The raid.** Do the yellow burst (rank up, life pod) and the loot ticket help, or are they in the way?
2. **The HUD.** Are health and oxygen quick to read? Guns are now bottom left.
3. **Pod.** Is the smaller recycler with its receipt quick to use? (STASH has no recycler: sell in a shop.)
4. **COMMS.** Is each department clearly its own place? The shops were put into the new look during the merge, without a mockup: do they fit?
5. **Doors.** Bulkhead lights are cream now, because teal means a quest. Do doors still stand out?

**Tests after the merge (2026-12-27):** unit (2,009), e2e (357, headless) and screenshots (42) pass. 14 of 16 perf probes pass; two sit on their limit and fail in some runs: one flow field rebuild (1.39 to 1.55 ms of 1.5) and building an 8x6 level (99 to 112 ms of 100). This branch does not change that code (`docs/performance.md`).

**Fixed after your first look (2026-12-27):** the old LOADOUT list on the right stopped scrolling after any change, its top row was yellow with nothing on, and the EPIC mark covered Mother Umbra's role on COMMS.

**Checked on its own branch, before the merge (2026-12-27):** lint, e2e (341) and screenshots (42, every image looked at) pass. Unit (1,965) passes; the owner allowed the Apache-2.0 licence for the tape font (Permanent Marker). Perf is not run: it needs a real PC.

**Stage 12, shops and a first balance pass, is built and merged to `main` (2026-12-27), and waits for your playtest.** It gets the tag `stage-12` when you sign off. Rollback point: `main` before the merge, commit `ad63fab`. Stages 10 and 11 still wait for their sign-off.

**Tests (2026-12-27):** every unit (1,984) and e2e (341) test passes, counting reruns: four e2e tests failed in the full run and passed when their files were rerun headless, two of them after updating tests that Stage 12 had made out of date. Screenshots and perf were first run after the new UI look was merged on top (above).

## Stage 12: what to look at as you play

**Start a new game**: the save format changed. To try the shops with money, press F9 on the mothership and load "Rich".

1. **The shops** (COMMS, pick someone, SHOP). Is it clear what each one sells, and which one has the epic?
2. **After a death.** Can you get back to a nailgun and uncommon gear in a run or two without it being a chore?
3. **Selling.** Do you sell most of what you bring home, and does the price feel worth the click?
4. **The recycler** pays a quarter now. Does a full pod make you choose, or just annoy you?
5. **Epics.** An epic item is 2,160 or 2,340 bits, an epic part 900 or 1,350. Worth saving for?
6. **Upgrades cost about four times as much** from tier 2 up, and raids leave about a quarter fewer bits. Too slow?
7. **Best gear is weaker** (about 1.6x, was about 2x). Still worth chasing?

**Afterwards, send me `run_log.csv`** (in the game's user folder). The balance pass is from a model with a guessed player (`docs/balance.md`); your log replaces the guesses.

**My calls, easy to change:** all prices (`godot/data/shops.json`), the shopkeepers' lines, who sells what, the four sounds.

**Stage 11, rituals, is built and merged to `main` (2026-12-24), and waits for your playtest.** It gets the tag `stage-11` when you sign off. Rollback point: `main` before the merge, commit `5870f13`. Stage 10 is still waiting for its sign-off too. The balance pass comes after you have played this.

## Stage 11: what to look at as you play

**Start a new game**: the save format changed. To try rituals at once, press F9 on the mothership and load "Rituals"; the RITUALS row there steps the ritual level and gives 3 of each part.

1. **The first hour.** Mother Umbra on COMMS asks for 4 monster parts; nests are the best place to look. Does the first Major come at about an hour?
2. **Minor.** Is trading one hulk worth 4 parts? Is Calmer, Any, Nastier clear without explaining?
3. **Major.** Does it feel like more than a reroll?
4. **The Deepening.** Level 5 and up. Which of the six changes do you notice in a raid, and which feels cheap?
5. **The follower** (level 10, on Extreme and Good Luck!). It marks the floor for 0.8 s before it steps out. Fair?
6. **The six new mods.** Is each worth a Deepening?

**Checked (2026-12-24):** lint, unit (1,927), e2e (340, headless), screenshots (39, every image looked at) and perf (16) pass, and `build/windows/Game.exe` is exported and starts.

**My calls, easy to change:** the drop chances, odds and costs (`godot/data/rituals.json`), the six mods, Umbra's lines and the part names. The pacing (1.0 h to the first Major, 11.1 h to the fourth) comes from a model that assumes 14 raids an hour, 7 in 10 survived and 2 or 3 nests broken in each.

**Stage 10, the loadout screen, weapon mods and dual wielding, is built and merged to `main` (2026-12-22), and waits for your playtest.** It gets the tag `stage-10` when you sign off. Rollback point: tag `stage-09`.

## Stage 10: what to look at as you play

**Start a new game**: the save format changed. To try everything at once, press F9 on the mothership, load "All upgrades", then press ALL GEAR and ALL MODS.

1. **LOADOUT.** Click a box on the body or a gun, then pick from the list on the right, or drag. Is it quick? Can you see what is better at a glance?
2. **Mods.** Do rare ones change how a gun feels? Does any seem pointless?
3. **Flesh mods** are my design: does each suit the guns?
4. **Pairs.** Two of the same one-handed gun. Worth being Mabel's last upgrade?
5. **Mabel's tree.** Three mod slots and dual wielding all sit in tier 5: too late?

**Checked (2026-12-22):** lint, unit (1,879), e2e (headless, 322), screenshots (37, every image looked at) and all 15 perf probes pass, and `build/windows/Game.exe` is exported and starts.

**My calls, easy to change:** the flesh mods, all mod numbers (`godot/data/mods/`), recipes, names, prices (500, 700, 900 and 1,200 bits). A full set of mods may be worth more than the 1.2x planned, on top of gear that is already strong.

**Stage 9, weapons and gear, is signed off and merged to `main` (2026-12-22, tag `stage-09`).** Rollback point: tag `stage-08`. The next stage is not chosen yet.

## Stage 9: what to look at as you play

**Start a new game**: the save format changed. To try everything at once, press F9 on the mothership, load "All upgrades" and press ALL GEAR. In a raid, F4 cycles through every gun.

**What to look at**
1. **The guns.** Twenty-three new ones in nine niches. Does each niche play differently? Which would you never pick?
2. **Flesh guns.** They grow as they kill and go hungry when they stop. Can you feel the three stages? Their blueprints only drop once you buy Flesh guns from the Doctor.
3. **Gear on LOADOUT.** Click a slot under the guns. Two implant sockets are open; the Doctor opens two more.
4. **Random buffs.** Two per piece, different on each copy. Craft the same thing twice to see it.
5. **The bench.** There are now 67 things to make, so it has ALL, GUNS, GEAR and READY filters.

6. **Telling items apart (new, Draft 54).** Shape is the type, colour is the rarity: diamond part, capsule weapon, shield gear, circle implant, page blueprint, hexagon story item. Stims and grenades sit on a white plate and say FULL when you have no room. Is it clear at a glance?
7. **The edge of the map (new, Draft 55).** Walk into a corner: the camera should stay with you and show stars outside the hull.
8. **Drops (new, Draft 56).** Far fewer guns, more blueprints. Does a raid still leave you with something new to try? Does a blueprint feel like an event? Bits went up 11-16%: are prices still right?

**Not built:** weapon **mods**, because they have no design yet, and **dual wielding**, which was planned to come with them.

**My calls, easy to change**
- **Gear may be too strong** (owner, 2026-12-22: balance later). A perfect epic set is worth about 1.8x with two implants and 2.1x with four; the aim was about 1.6x. I kept the numbers from the sheet.
- The prospector pays 1 extra bit a kill, not 5, which would have flooded the economy.
- The siren gun adds 0.3 threat a kill. The sawn-off does 9 damage a pellet.
- The freebie kit takes no gear: yours stays home, safe.
- Armour and the spare heart don't help when you run out of oxygen. Armour stops at 60%.
- Rarities, recipes, names and flavour text are mine.
- Numbers: `godot/data/weapons/`, `godot/data/gear.json`, `godot/data/items/`.

**Checked (2026-12-22, Draft 57):** lint, unit (1,836), e2e (headless, 318) and screenshots (37, every image looked at) pass, and `build/windows/Game.exe` is exported and starts. All perf probes are within budget, including the two that failed in Stage 8 (ground loot at the cap, the Good Luck! horde); the 8x6 level generation probe read 103 ms once against 100, then 93 twice with no level code changed.
**Open test issue (from Stage 8):** run e2e with `--ignoreHeadlessMode --headless`. In a window, six or seven older checks fail and only the pod arrow one is explained.

**Still open from 7d (DESIGN §12):** the launch music, and whether buffs feel rare below Good Luck!.

## Next

**Sound pass (branch `audio/music-pass`, 2026-12-13, merged to `main`).** Music is done: ambient on the mothership, boss-battle tracks in the entry and the raid (CC0; `docs/changelog.md`). Owner's answers: free CC0 packs only; one hulk song, not one per biome; Claude picks the order of sound replacement: **creatures and gore first, then guns**, from the CC0 OpenGameArt packs (`docs/plans/sound-options.html`). Gameplay-critical cues stay in-house. **Tried and rolled back on 2026-12-13:** the owner did not like the first CC0 picks (four guns from The Free Firearm Sound Library, rubberduck creatures, EZduzziteh squishes). The owner is choosing sounds themselves next week; all sound effects stay synthesized placeholders until then.

Owner, 2026-12-13: Stage 7a signed off; a real UI pass is wanted later (not scheduled).



## Earlier (Draft 41) notes

### Checked

Ready to playtest with F5. Data lint and the full unit and end-to-end suite pass (2026-12-12). Of the 12 performance probes, the ground loot stress probe is just over budget (about 8.3 of 8 ms), the same before and after Draft 41 (`docs/performance.md`). `build/windows/Game.exe` is still the old game.

### What changed

1. **Threat is your pace.** It starts empty, climbs with every kill and container, holds for 2 s, then falls slowly. C, B, A and S are bands on the meter and set how good and how much the loot is. Enemies keep arriving, faster the higher it is.
2. **The meter is a slot machine.** Chasing lights, sparks and a bigger letter at each rank; S shakes.
3. **Difficulty.** Hulks are Easy, Medium, Hard, Extreme or Good Luck! One of the three is always Easy. Threat sets how much loot you get; difficulty sets the best it can be (Easy rare, Medium and Hard epic, above that everything), who you fight and how many at once. Very rarely an easier hulk gives a LUCKY DROP.
4. **No ammo.** Two weapons on 1 and 2. The revolver is Last Resort: found, weak, worth 4 bits.
5. **Emergency life pods.** At the end of dead-end corridors. F sets one off: threat locks, the horde comes and never stops, and the pod is ready after 30 s and waits for you.

### What to look for

- Does S on Easy now feel different from S on Hard? Is Easy too tame?
- Can you pick out elites in a Good Luck! crowd?
- Can you reach S in about a minute of good play, and does it feel hard to lose?
- Is S worth the danger, and does C feel poor?
- Do you venture out from the pod while the horde is on, or camp it?
- Is 30 s right? Is the horde beatable on Easy and silly on Good Luck!?
- Do you ever want to swap weapons mid-fight?

### My calls, easy to change

Numbers are in `godot/data/raid.json` and `godot/data/difficulties/` unless said otherwise.
- A ready pod needs 1 s of standing in the zone to board (`pod_board_seconds`).
- The horde gets tougher by 20% a minute (`horde_tough_per_minute`), up to 60% tough kinds.
- Stims and grenades you have no room for now wait on the ground, as ammo used to.
- Last Resort does 40 damage at 1.4 shots a second (`godot/data/weapons/revolver.json`).

## Still open, not built

**Easy-only loot** (owner, backburner): parts that only spawn on easier hulks, for staple crafts.

The bandolier's new name and job, the Spacers' ship upgrades, found-in-raid buffs, buffs matched to loadouts.
