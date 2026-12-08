# DESIGN.md (working title: TBD)

Draft 16. Single source of truth for the design. Tags: [DECIDED] (owner said so), [PROPOSED] (Claude's lean, not yet approved), [OPEN] (unanswered; do not build on it).

## 1. Pillars
1. **Smash and grab.** Everything is quick. [DECIDED]
2. **You can't sneak.** Enemies within range come for you. You are wading through hell. Going aggressive pays (loot quality rises with threat); knowing when to peel off is the skill. [DECIDED]
3. **Cinematic entry, scrappy raid.** The entry is spectacle and a chance to buy power for the raid; the raid is where the game is played. [DECIDED]
4. **Always a way back in.** Death costs what you carry, never your ability to play (freebie kit, free ship). [DECIDED]
5. **Build matching.** The depth is matching power-ups and gear to your loadout and playstyle. [DECIDED]
6. **Loot never slows you down.** Everything is picked up automatically while you fight; sorting happens after you extract. [DECIDED]
7. **Casual-friendly.** Bend the usual extraction-genre rules where it keeps play fast and fun (for example, all loot auto-collects and carry space in the raid is unlimited). [DECIDED]

## 2. Core loop [DECIDED unless tagged]
1. Mothership: talk to NPCs (comms), take light quests, spend unlocks, craft with blueprints, manage stash and loadout, spend the bit pool.
2. Map: solar-system-style view; mouse over hulks, read their base threat, pick one.
3. Launch straight into the **entry**: about 30 seconds of DoDonPachi-style vertical bullet hell, collecting power-ups.
4. Cutscene: overdrive, smash into the hulk, inject the player.
5. **Raid**: top-down twin-stick against a swarm. Loot bursts out of containers and enemies and is pulled in automatically. Threat rises as you kill.
6. Extract through an **escape pod** before the oxygen runs out. The **pod screen** opens: sort and recycle until your loot fits the pod and your stash. Then back to the mothership.
- No exit flight and no free-flight ship section. The inertia dogfighting pitch is dropped. [DECIDED]

## 3. Entry (bullet hell)
- Roughly 30 seconds, vertical scroller, fast, visceral, low stakes. [DECIDED]
- Weapons: rapid **spread shot** (left click), concentrated **laser** (right click), **3 bombs** that screen-clear and fire only when you are hit. WASD to move. [DECIDED]
- Power-ups collected here are buffs **for the raid**. More can be found inside the raid. The depth is matching them to your loadout. [DECIDED]
- The Spacers' ship tree upgrades entry weapon strength, bomb count and starting buff slots. [DECIDED]
- Dying in the entry loses nothing carried; the ship is free at base. [DECIDED]
- [PROPOSED] The target's base threat sets the entry's difficulty. The laser slows movement. Getting hit with no bombs left loses the buffs gathered and you still enter.
- [PROPOSED] A data-driven timeline of waves and bullet patterns. Bullets pooled and drawn in bulk with simple circle hit checks (perf spike first).
- [OPEN] Buff list, durations, and how buffs are tagged to match loadouts (see 9).

## 4. Raid
- Top-down twin stick: WASD move, mouse aim. Dash to move quickly (not invincible). [DECIDED]
- [PROPOSED] Dash goes in the movement direction, or towards the aim when standing still. Holding fire or melee repeats at the weapon's rate or cooldown. Enemies never push the player: the swarm surrounds and hurts you but cannot shove you around (revisit in playtest).
- **Agro range** (contextualised as noise or "sense"): enemies within about one screen beeline for you and tear through anything in the way, including closed bulkheads. [DECIDED]
- Swarm enemies in good-sized swarms. [DECIDED] All enemies are biological (aliens, bio experiments, mutated crew and similar) and burst into gore when killed. There are no robots, but **cyborgs** (biological enemies with machine parts) are allowed and still burst into gore. [DECIDED]
- Gore is capped, pooled and drawn beneath enemy fire and loot. [PROPOSED] Gore must read clearly against each biome's environment. [DECIDED] **Blood is red with a border**: a deep red core with a near-black border, so it carries its own contrast on light and dark floors and on the red Flesh biome; kept clearly darker than the angered vignette's bright red. [DECIDED, 2a playtest; teal was tried and dropped] Blood and gibs never draw over gaps (the gap stays readable). [DECIDED] Kills also throw **chunks of the creature** (gibs) into the viscera. [DECIDED] [PROPOSED] gibs are a few pieces per creature from its own atlas, pooled and capped, slide and settle with the droplets, then stay as part of the floor; they are dark-rimmed and never glow or beam, so they can never be mistaken for loot.
- **Containers** (crates, lockers and similar) are shot or meleed open and burst into loot. [DECIDED]
- General engagement rules: **melee**, **ranged** and **flyers**. It is a spaceship, so nobody goes over walls. Rooms contain **tears in the ground and water** (gaps) that only flyers can cross. The player cannot cross gaps but can shoot over them. Ranged enemies **set up and hold**; their projectiles must be readable over the top of the swarm. [DECIDED]
- **Nests/spawners**: walking within range of one makes it spew enemies until you destroy it. **Roaming packs** alert nests. [DECIDED]
- **Bulkheads**: doors are bulkheads that the player can close to funnel enemies. [DECIDED]
- Nests spawn enemies and destroying a nest stops it. The number of nests is fixed at generation (from the target's base threat). Rising threat increases how many enemies come out of each nest; it does not add nests. [DECIDED]
- Nests spend from the same threat budget as wave spawns, so threat is one difficulty dial for both. Walking into range activates a nest; leaving range pauses it; what it already spawned stays aggroed. Destroying a nest gives a big loot reward and a big threat bump. [DECIDED]
- Roaming packs patrol cheaply and aggro on agro range like any enemy. An alerted pack wakes nests within a set radius. [DECIDED]
- [PROPOSED, 2b] How 2b builds nests and packs: a nest is an anchored member of the swarm (shootable, bursts into gore, never moves). Walking within agro range activates it and leaving pauses it; once a nest is **woken** (shot, a howler scream or an alerted pack) it stays active for good. Each spawn round puts out 1 creature plus 1 per 34 threat, up to a per-nest spawn budget in data. The shared threat budget with wave spawns, and the nest count from the target's base threat, arrive with procgen (Stage 4); the nest loot reward arrives with loot (Stage 3). A roaming pack patrols back and forth between its start and a waypoint in formation with plain straight moves (no field); any member waking (agro range or hurt) alerts the whole pack.
- [PROPOSED] Ground enemies use the shared flow field; flyers use a second field on the same grid that treats gaps as passable but still respects walls; ranged enemies approach on the ground field, stop at their range and need line of sight. Ranged projectiles travel slower than the player's dash so they can be read and dodged. **Enemy fire is hot magenta with a white core**, on a top layer. [DECIDED]
- Bulkheads: one key (F) closes or opens the nearest one. A closed bulkhead has HP; enemies cannot open it, only break it. The fields treat it as passable at a cost based on its HP, so enemies take open routes unless the detour is much longer. Brutes break bulkheads faster. [DECIDED] HP and bash timings start as data and are set in playtest.
- Elites are semi-rare, tough and act as loot piñatas. [DECIDED]
- Defence: **armour** negates damage against a **health pool**. **Stim shots** heal; bring them or pick them up. [DECIDED]
- Grenades exist (vending machines, loot). [DECIDED]
- Vending machines sell ammo, grenades and power-ups for bits. Special doors unlock with bits. [DECIDED]
- **Ammo is finite**; you must equip it to bring it in. Ammo capacity comes from the bandolier. [DECIDED] [PROPOSED] mods on the bandolier can modify it.
- Out of ammo you fall back to a **pistol**. A **melee attack** is always available (a punch by default); melee weapons improve it. Melee knocks enemies back to make space and does damage based on the weapon, balanced between damage and knockback. [DECIDED]
- The fallback pistol is a **revolver**: infinite ammo, slow fire, big shots that hit hard and knock back. [DECIDED] Its shots punch through a second enemy, and its damage per second stays well under the primary's (about 64 vs 150), so running dry is still a worse position, not a dead end. [PROPOSED] Melee has a short cooldown so it is a spacing tool, not the main attack. [PROPOSED]
- Raid input map: WASD move, mouse aim, left click fire, right click melee, Space dash, Q stim, G grenade, F toggle nearest bulkhead, E use (vending machines and bit doors; pods are proximity), Esc pause. **No reloading**: each weapon draws from an ammo pool and you only shoot. [DECIDED]
- [PROPOSED] Swarm crowding: enemies resolve overlaps with neighbours, and an enemy packed against others slows its own walk, so a crowd forms a thick ring round the player instead of crushing into one point.
- Swarm tech: shared grid flow fields (ground, plus air for flyers), no per-enemy navigation agents. The fields update when a bulkhead opens, closes or breaks. **Fields are bounded** to a box round the player (60x40 tiles to start; the size is data), and the ground and air fields rebuild on different frames so no frame pays for both; awake enemies outside the box head straight for the player. **One swarm holds every creature type** (a type id per enemy in the shared packed arrays, per-type data from JSON, small behaviour scripts per type run on index lists), so mixed crowds share one spatial hash. [DECIDED] Target 300 active enemies at 60fps on the reference PC with both fields.
- Aggro is sticky: once awake, an enemy chases until it dies. Sleeping enemies outside range stay at their placed positions. [DECIDED] Special (bit) doors are separate from bulkheads, indestructible and cannot be closed or opened without bits. [PROPOSED]
- **First enemy roster** [DECIDED]: **swarmer** (small melee, the bulk of the swarm), **spitter** (ranged bio experiment: sets up and holds, cannot cross gaps; aggressive: no wind-up, big fast shots, fires often [DECIDED, 2a playtest]), **drifter** (alien flyer: fragile, follows the air field over gaps), **brute** (big, slow, takes a lot of damage, knockback-immune, breaks bulkheads fast), **bloater** (fat and waddling; explodes on death or on contact, and the blast hurts enemies too, so chain reactions are a tool), **lasso** (grabs the player from range and pulls them in) and **howler** (screams if not killed fast enough; each scream ratchets up threat and wakes nests nearby).
- **Lasso** [DECIDED]: no wind-up telegraph. The grab is breakable: a dash or enough damage to the lasso breaks it, the pull stops short of the lasso, only one lasso can hold the player at a time, and it has a cooldown. [PROPOSED] the tendril travels as a fast, visible shot, so a dash can still dodge it; numbers in data.
- **Howler** [DECIDED]: the scream timer runs only while the howler is on screen and aggroed. Each scream adds threat and wakes nests within its radius. Its tell is a visualisation of shouting: ripples emitted outward with force lines pointing away from the creature, building as the scream charges and bursting when it screams.
- Stats, numbers and threat weights for each creature start as data from the Stage 2 plan and are tuned in playtest. [PROPOSED]
- Each base creature has **three visual variants**: looks only (same stats, silhouette and size, so the read stays honest), drawn from one atlas per creature so the swarm stays one draw, rolled from the level seed. [DECIDED] Biomes can later pick their own variant sets. [PROPOSED]
- [OPEN] Elite variants, which enemies belong to which biome, and enemies added later.

## 5. Threat, oxygen, extraction
- **Threat is a thermometer.** It fills as you kill, weighted by enemy type (elites worth much more); pickups do not count. More and harder enemies spawn as it climbs, loot quality rises with it, and nests put out more enemies. A target's base threat sets where the meter starts. When it passes the top 10% of the meter the horde is **angered**: enemies spawn continuously off screen, a sudden death. You die if you do not leave quickly. [DECIDED]
- No decay; the 90% line is marked on the meter as the warning; the red screen-edge vignette is reserved for the angered state. [DECIDED] [PROPOSED] a warning sound plays once when the meter crosses 75% (`threat_warning` in data), so the line is heard as well as seen. **Horde angered ramps**: continuous off-screen spawns that rise over time (to start, doubling every 15 s), with a pulsing red vignette plus a banner; pods still work. [DECIDED] [OPEN] kill weights (first-pass values in data), anything that lowers the meter (howler screams raise it). [PROPOSED, 2b] swarmers and drifters raised to 0.25 each (the 2a playtest never reached the angered line), with howler screams +4 and destroyed nests +6 on top.
- **Oxygen** is a fixed, set countdown, set at launch from the target and upgradable. At zero, a punishing damage-over-time you can heal through at a cost. [DECIDED] [PROPOSED] the damage lands in one-second pulses (one hit and one cue each), not every frame.
- **Escape pods** are plentiful, scale with level size. Standing near one triggers an **alarm** and a **10 second timer**; the alarm attracts enemies. Leaving the pod zone **pauses** the timer, and the alarm keeps going for a few seconds after you leave, so abandoning a pod is costly. [DECIDED]
- The alarm widens agro range while it is active. [DECIDED] [PROPOSED] Pods are visible on the map from the start.

## 6. Death, loadouts, stakes
- Death loses everything carried, including equipped weapons, armour and carried bits. [DECIDED] There is no safe pocket; the game is balanced to be more casual than Tarkov-style extraction, and a safe pocket can be added later by retooling the inventory screens.
- **Balance goal:** combat must be satisfying, which needs real danger; balance as we go. It is a solo game, so deaths come only from enemies. [DECIDED] [PROPOSED] a dev-only run log (CSV) records outcome, death cause, threat percentage at death, oxygen left, loot value and run length.
- A **freebie kit** is always available: a locked loadout you cannot add to. If you survive with it, its contents become yours. [DECIDED]
- The ship is free at base if lost. [DECIDED]
- [PROPOSED] Permanent **unlocks** (upgrade trees) and carried **items** are separate systems, never mixed in code or save data.

## 7. NPCs, quests, progression
- Comms system with NPCs who give the main quests; NPCs are story, effectively upgrade trees disguised as quests and dialogue (ship / character / guns). [DECIDED]
- Light quests first: extract N times, kill 200 enemies, bring back 10 of an item. A main story comes later. [DECIDED]
- Market comes later; first version has fixed sell prices at an NPC. [DECIDED]
- Quests use two item types: **story quest items** (tied to the quest's story; cannot be recycled) and **normal item requests** (quest givers ask for ordinary items). Story quest items take pod capacity and stash space and are handed in manually at the mothership, so the player must sacrifice something to bring one home. [DECIDED]
- Story quest items are tied to rooms that appear in certain biomes (for example the water filtration chip in the biodome). [DECIDED]
- [PROPOSED] A story quest item left behind is offered again in a later raid; minimum pod capacity never drops below the most story items one quest needs in one run.
- Some items are **blueprints**, rare in raids or given as quest rewards; they let the player craft. [DECIDED]

## 8. Levels
- **Level design direction** [DECIDED, 2b]: tighter corridors, lots of **vents** the swarm can use and the player cannot, and plenty of chances to get cornered. Open halls are the exception, not the rule; the threat should come from many directions through spaces the player cannot follow into. [PROPOSED] Vents are cells only enemies pass (ground swarm through floor vents, flyers through ceiling ducts), shown on the floor as grates so the player can read where the swarm will come from; the fields treat them as floor for enemies and the player's collision as wall. Mechanics and art land with level chunks (Stage 4); vent ambushes (enemies queued in a vent, bursting out when the player passes) are a Stage 7 content idea. [OPEN] whether vents can be sealed (welded, or a bulkhead-like cover).
- First version: procedural from tile sets with set loot tables; hulks mix tile sets and blend between them. [DECIDED]
- One big hulk and three small hulks are available at a time. The big hulk is set (hand-built); the small hulks are procedural, each a different combination of biomes. Every biome must exist among the available hulks; biomes the big hulk already has can be dropped from the small-hulk list, but doubling up is fine. [DECIDED]
- Biomes (seven): **Industrial** (dirty, metal, cold; nuts, bolts, machinery), **Science** (clean, white, colourful set dressing; chemicals, ampules), **Flesh** (red, purple and yellow; organs; themed as a massive space creature merged with the hulk), **Church** (grand, gothic, golden, precious items), **Biodome** (bio terraforming: plants and organic matter, green, lush, vibrant), **Broken cryolab** (frozen, human corpses, life support tech) and **Mycelium outbreak** (mushrooms and mould that breached containment and infected a ship). Flesh and Biodome are deliberately rival organic themes (flesh versus flower). [DECIDED]
- The first version implements **Industrial, Science and Flesh**; the other four are added later as content. Each small hulk blends 2-3 biomes. [DECIDED] [PROPOSED] the biome list is data; chunks are tagged by biome and room type; the generator places a quest's room when a quest needs it; the map shows each hulk's biomes and its quest rooms. A seed-sweep test checks the biome guarantee for the implemented biomes and that every active quest's room exists in at least one available hulk. In the first version (all procgen, no big hulk) the three procgen hulks must cover every implemented biome on their own.
- [PROPOSED] Organic creep: Flesh, Mycelium and Biodome can partly be built as overlays on another biome's floor and walls (an infection spreading through a host biome), giving natural blends and less tile art.
- [PROPOSED] Biome ecology: each biome has its own enemy mix, gap hazard (flesh tears, biodome water, cryolab ice cracks, industrial pits) and signature quest rooms. Cyborg kills can drop Mechanical components and creatures Organic ones.
- [OPEN] Enemy roster and gap hazard per biome, and how often the available hulks refresh.
- **Procgen levels always reset** (a new part of the hulk). [DECIDED]
- Later: a hand-built finite level taking multiple runs, with 2-3 smaller procgen levels holding specific supplies (heals, ammo, armour). Whether it persists is decided later; the format must allow it. [DECIDED]
- [PROPOSED] Procgen assembles authored chunks on a graph; hand-built and procgen share chunk and tile-set data. Generator guarantees reachable pods spread by level size, placeable quest items, vending machines and bit doors.

## 9. Loot, containers, pod screen, stash, crafting
- Two loot streams. **Run power** is automatic and instant: ammo, stims, grenades, power-ups and bits. **Take-home loot** is items for crafting, quests and unlocks, collected automatically and sorted only after extraction. [DECIDED]
- No search time. Loot is never opened or inspected during the raid. [DECIDED]
- Containers are shot or meleed open and burst into loot. Enemies, elites and nests also drop loot bursts. **Bits come out of every loot source** and are part of every loot table. For now ammo and weapons drop everywhere, from containers and enemies; specific loot boxes may come later. [DECIDED]
- Pick-up is automatic with a **magnet radius**: decently sized so it is not fiddly, small enough not to hoover up whole rooms. Gear can carry attributes that increase it, and power-ups can buff it briefly. [DECIDED] [PROPOSED] a base radius that is never zero, a cap on the total, bursts that bounce outward before the pull, ground loot capped and bits and stackables merged.
- **Carry space in the raid is unlimited.** There are no pick-up prompts, no backpack screen and no combat lock. [DECIDED]
- [PROPOSED] A loot value number on the HUD rises as you collect. Common loot is bits or stackable materials; only gear, mods, blueprints, components, quest items and rare items are individual items.
- Death loses everything carried. There is no safe pocket; the game is balanced to be more casual than Tarkov-style extraction. A safe pocket can be added later by retooling the inventory screens. [DECIDED]
- Bits are spent in the raid at vending machines (ammo, grenades, power-ups) and on bit doors. There is no sell-everything button; the player always sees what they recycle. Carried bits are lost on death; bits taken home go into the bit pool at the mothership. [DECIDED]
- **Pod screen.** After a successful extraction the pod screen opens. The pod has a limited capacity (a Spacers ship-tree upgrade) and the stash at home has limited free space; the player can only take out as much as **both** allow, and must recycle or leave items until what they carry fits, or they cannot proceed. The screen always shows the pod's full capacity, and slots beyond what the stash can take are redded out with a hover such as "Stash full" (a 30-slot pod with 3 free stash spaces shows 27 red slots). [DECIDED]
- [PROPOSED] Pod limit rule: at most the smaller of pod capacity and free stash space, counting stash-bound items. Story quest items count against both. Moving an item when the pod itself is full shows "Pod full". Run-power consumables count against neither.
- The screen shows the inventory grid with a second **recycler** grid to its right. Shift+click sends a whole stack across; the player can also mark several items and move them; a big **Recycle** button converts the recycler's contents to bits. Sorting must be fast: multi-select and similar. [DECIDED]
- **Story quest items take pod capacity and stash space** and cannot be recycled; the player hands them in manually at the mothership. To bring one home the player must sacrifice something else. [DECIDED] [PROPOSED] a left-behind story item is offered again later, and minimum pod capacity never drops below the most story items one quest needs in a run.
- [PROPOSED] Click, Ctrl+click and drag-select; sort and filter by type, rarity and use; select-all-in-filter; lock an item to protect it from recycling; a slot counter against the limit; recycling is permanent and shows the total bits before confirming. Items take one slot (a stack takes one slot).
- **Every item is used by the game**: crafting input, quest requirement, unlock cost, or recycling for bits. The highest-value items are worth keeping for higher-level crafts and later missions. [DECIDED]
- **Stash:** the stash at home is finite, and managing it is the player's job: there is no warning at launch when free stash space is below pod capacity. [DECIDED] [PROPOSED] the recycler is also available at the mothership; quest rewards wait in a claim queue if the stash is full. [OPEN] capacity numbers and upgrades.
- **Crafting:** some items are **blueprints**, rare in raids or given as quest rewards. A blueprint lets the player combine raid items to create guns, gear and consumables. Recipes are authored. [DECIDED]
- **Craftable rule:** whenever a craftable is added, break it into **2-4 components** of varying rarities based on its rarity, power, strength and game impact, and add those components to the loot pool. The 2-4 limit is a data constant so bigger crafts can be added later. [DECIDED]
- [PROPOSED] A blueprint is an item (takes a pod slot, lost on death), consumed when learned at the mothership, and becomes a permanent unlock; crafting happens at the mothership. Components come from four shared families (Mechanical, Chemical, Organic, Precious) with rarity tiers that map onto the biomes (one icon serves many recipes); craftables mix families so players target-farm biomes; unique components are kept for high-impact craftables. The data lint fails on: an item with no use, a craftable whose component count is outside the allowed range (2-4 now; a data constant), a component in no loot table, a craftable with no blueprint.
- [OPEN] Crafting station UI, crafting cost (if any), blueprint drop rates, component rarity ladder, which consumables are craftable, and the larger maximum component count for bigger crafts later.
- Items are authored base items with some randomisation (mods and attributes). [DECIDED]
- [OPEN] Recycle payout rate, pod capacity numbers and upgrade steps, mod slots per item, rarity tiers and tags for buff matching, caps for stims, grenades and carried bits.
- Weapons, armour and gear are **items**: scavenged, taken home, equipped on later runs. [DECIDED] Found and crafted weapons overlap by about 80-90% for now; balance later. [DECIDED] [OPEN] what crafting offers that finding does not.
- Component families: **Mechanical**, **Chemical**, **Organic** and **Precious**. Until Church exists, Precious components are super-rare drops. [DECIDED] [PROPOSED] each biome has a primary and secondary family: Industrial = Mechanical then Chemical; Science = Chemical then Mechanical; Flesh = Organic then Chemical; Biodome = Organic then Chemical; Broken cryolab = Mechanical then Chemical; Mycelium = Organic then Chemical; Church = Precious then Mechanical.
- The market comes later. [DECIDED]

## 10. Technology and hard-to-change decisions
- Godot 4.7, 2D, static-typed GDScript only; confirm in the perf spike. [DECIDED]
- Top-down orthographic raid. Entry is a separate scene. [DECIDED]
- Seeded RNG for procgen. [PROPOSED]
- Content lives in `godot/data/` as **JSON** (inside the Godot project so exports pack it), loaded into typed `RefCounted` classes and checked by a lint command. JSON over Godot Resources: diffable, lintable outside the editor, and it keeps rules in pure scripts. [DECIDED: owner delegated]
- Renderer: Compatibility (OpenGL), for the widest Windows and Linux hardware and low 2D overhead. Revisit if the swarm perf probe needs Forward+ features. [PROPOSED]
- Stage 1 swarm probe (GDScript only): 300 enemies in a 60x34-tile room cost 4.8 ms p95 of simulation per frame on the throttled dev profile, within budget. GDScript stays for now. Per-enemy cost is about 11 us, and a flow field rebuild costs about 0.7 us per tile, so fields are bounded from Stage 2 (see 4) and their cost no longer grows with level size. If the probe cannot meet budget, a native swarm core (GDExtension) is the fallback, and that is a decision for the owner. [PROPOSED]
- **Saves:** 3 save slots. The game autosaves after every important action. Older saves cannot be reloaded. Closing the game during a run counts as a loss. [DECIDED]
- [DECIDED] On launch, the loadout leaves the stash in the same write that sets a "run in progress" flag; extraction or death writes the result. No mid-run save is needed (you cannot resume a run), and a crash cannot duplicate items. Writes are atomic, with a rolling backup used only to recover from a corrupt file, not to roll back. Pause (Esc) is allowed in a run; quitting from the pause menu asks for confirmation and counts as a loss.
- Free online assets are allowed; every asset is tracked in a manifest, credited in the README and listed in the art and audio bibles. The bibles are written as a replacement brief, so a human artist or audio specialist can replace everything if the game is pursued towards release. [DECIDED] Licence rules (permissive only, no NC or share-alike) are in CLAUDE.md. [PROPOSED]
- Everything is 32px (tiles 32x32, characters and props on a 32px grid). [DECIDED]
- Anything that must be consistent and readable (projectiles, the horde angered vignette, HUD and UI icons, rarity frames, gap and bulkhead markers, effects, gameplay-critical audio cues) is generated in-house; free assets cover characters, enemies, tiles, props, ambience and music. [DECIDED]
- A **Licences** button on the main menu and credits screen shows all credits and licence texts, generated from the manifest. [DECIDED]
- Internal render resolution is 960x540 (30x17 tiles on screen), scaled to the largest size that fits the window and letterboxed if the aspect differs. 1080p (2x) and 4K (4x) are pixel-exact; 1440p (2.67x) uses a sharp-bilinear upscale shader so pixels stay crisp without uneven widths. The HUD renders inside the same 960x540 viewport. Re-check in the Stage 1 sandbox that ranged shots and swarm stay readable, and whether the camera needs sub-pixel smoothing. [DECIDED]
- Save file format and versioning. [OPEN]
- Hardest to change: item data model, level/chunk format, input scheme, pod, stash and recycler rules, crafting and component model, unlock-versus-item split, save format. Stop and bring options first.

## 11. Proposed build order
1. Raid sandbox: player, one weapon, pistol, melee knockback, dash, 100+ melee swarm enemies, ground flow field, perf probe.
2. In two parts, each ending in a playtest [DECIDED]. 2a: agro range, bulkheads, bounded ground and air fields, gaps, spitter, drifter and brute, threat thermometer and horde angered, oxygen timer, escape pods and alarm, blood and gibs, magenta enemy fire, in a throwaway hand-made test level (a Godot scene, not the chunk format). 2b: bloater, lasso, howler, nests and roaming packs, three visual variants per creature.
3. Loot: item model, containers, drop bursts, magnet pick-up, bits in every loot table, unlimited carry, loot value HUD, vending machine. 3b. Pod screen: capacity and stash gate, inventory and recycler grids, multi-select, lock, finite stash.
4. Procgen from authored chunks, one tile set, biome and room tags (Industrial, Science, Flesh) and the biome guarantee sweep.
5. Mothership: freebie kit, stash, bit pool, loadout, one quest.
6. Bullet-hell entry plus the smash-in cutscene.
7. Map screen, second tile set and blends.
8. NPC comms, unlock trees, crafting, blueprints and the component pool (after crafting is designed), market, hand-built level, story, credits and Licences screens, polish.

## 12. Open questions (current)
- Crafting UI and details: crafting station UI, whether crafting costs bits, blueprint drop rates, component rarity ladder, which consumables (if any, including ammo) are craftable, and how the UI scales when the maximum component count rises.
- Enemy roster per biome, elite variants, gap hazard per biome, how often the available hulks refresh, and what crafting offers that finding does not.
- Stash capacity numbers and upgrades; pod capacity numbers and upgrade steps; recycle payout rate.
- Threat details: kill weights per enemy type, whether anything lowers the meter, where each target's starting fill sits.
- How the quest re-offer works (if accepted).
- Consumable caps; bulkhead HP and bash timings; mod slots, rarity tiers and tags for buff matching; buff list; save format; palette and lighting.

## Changelog
- Draft 16 (Stage 2b): level design direction added (§8: tight corridors, many swarm-only vents, plenty of chances to get cornered; vent mechanics proposed for Stage 4). How 2b builds nests (anchored swarm members, woken nests stay active, per-nest budget until the shared threat budget in Stage 4) and roaming packs (cheap formation patrol, one alert wakes the pack). Kill weights: swarmer and drifter 0.25 so threat reaches the angered line in the test level.
- Draft 15 (2a playtest): blood back to red with a near-black border (teal dropped), and never drawn over gaps; spitter made aggressive (no wind-up, bigger and faster shots, fires about twice as often); all enemies about 15-20% faster so kiting and dash keep-away stop working; test level enemy density up about 1.6x; the test level has infinite ammo until ammo drops exist (Stage 3); drifter redrawn as a manta ray.
- Draft 14 (Stage 2a build): proposed a 75% threat warning sound and one-second oxygen damage pulses; bulkheads cost the flow fields less as their HP drops, so a battered door draws the swarm more; the run end panel restarts the raid with E (dev flow until the mothership exists).
- Draft 13 (Stage 2 plan answers): Stage 2 split into 2a and 2b; teal two-tone blood plus creature chunks (gibs); hot magenta enemy fire; lasso with no telegraph but breakable; howler screams only on screen, wake nests, and show shouting ripples and force lines; bloater blast hurts enemies too; E kept as a use key; throwaway test level scene; fields bounded to a 60x40 box with ground and air on different frames; one swarm with a type column; three looks-only variants per creature; bulkheads, horde angered ramp, agro, nests, packs and alarm rules confirmed.
- Draft 12 (loot redesign brief, revision 6, plus owner calls): looting simplified: containers burst into loot, auto-pickup with magnet radius, unlimited raid carry, bits from every source; post-raid pod screen limited by pod capacity and free stash space, with a recycler; finite stash (managing it is the player's job, no launch warning); no swag bag (casual balance); threat becomes a thermometer with a top-10% "horde angered" sudden death and base threat as starting fill; blueprint crafting with authored recipes and a 2-4 component rule; story quest items tied to biome rooms; one big hulk and three small hulks available with every implemented biome (seven designed; the first three are Industrial, Science and Flesh) guaranteed across them; four component families; all enemies biological and bursting into gore, with a new blood colour to read in every biome; first enemy roster (spitter, drifter, brute, bloater, lasso, howler) with a few visual variants per creature; ammo and weapons drop everywhere; bandolier sets ammo capacity; combat lock, backpack screen and pick-up prompt removed.
- Draft 11: feel playtest: the fallback pistol becomes a slow, hard-hitting revolver (was low damage); weapons gain pierce, hit radius and punch (feel scale).
- Draft 10: Stage 1 notes: dash and hold-to-repeat rules, enemies do not push the player, swarm crowding, swarm perf result and the large-level flow field risk.
- Draft 9: data format is JSON in `godot/data/`; resolution scaling defined for 1080p, 1440p and 4K (sharp-bilinear at fractional scales); Compatibility renderer proposed.
- Draft 8: free assets allowed with manifest, credits and Licences button; bibles are a replacement brief; everything 32px; readable-critical assets made in-house.
- Draft 7: nest count fixed at generation and threat scales output per nest; no reloading; raid input map confirmed; ranged cannot cross gaps; crash-counts-as-loss accepted; save flow confirmed.
- Draft 6: gaps (tears and water) only flyers cross; ranged hold position; nests stop when destroyed and threat sets their number; ammo capacity from gear; pistol fallback; always-on melee with knockback; 3 save slots, autosave, no reloading, closing in a run is a loss.
- Draft 5: consumables auto-collect in combat; nests and roaming packs; melee/ranged/flyer rules; doors become closable bulkheads; alarm lingers after leaving a pod; casual-friendly pillar.
- Draft 4: agro range replaces noise; combat disables looting (red vignette); ammo finite and equipped; authored items with some randomisation; pod timer pauses; bit pool at mothership; confirms on death, oxygen, quest items.
- Draft 3: loot flow, bits, vending machines, armour/stims/dash/grenades, pod alarm timer, shmup controls and buffs, solo/no timeline.
- Draft 2: entry changed to a 30s bullet hell; no exit flight; escape pods; threat from kills; ship free at base; procgen resets.
- Draft 1: initial design.
