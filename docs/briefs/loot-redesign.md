# Loot redesign brief, revision 6 (for Claude Code)

Put this file at `docs/briefs/loot-redesign.md` (replace any earlier copy), then tell Claude Code: "Read docs/briefs/loot-redesign.md and apply it." This revision supersedes revisions 1 to 5. If an earlier revision was already applied, follow section 7.

## How to apply this brief (instructions to Claude Code)
1. Read this whole brief, then `CLAUDE.md` and `docs/DESIGN.md` (§1, §2, §4, §5, §6, §7, §8, §9, §10, §11, §12), `docs/art-bible.md`, `docs/audio-bible.md` and `docs/build-order.md` if it exists.
2. This is a **design and docs change only. Do not write or change game code or scenes.** If code already exists for anything removed here (combat lock, backpack screen, pick-up prompt, swag bag), list it in your summary and ask before touching it.
3. Apply section 5 file by file. The repo copies may differ from the text quoted here; if so, apply the intent, keep the repo's wording style and tags, and tell the user where it differed.
4. Only change what this brief covers. Do not alter other [DECIDED] items. Do not build on [OPEN] items.
5. Bump DESIGN.md to Draft 9 and add a changelog entry (text in 5.1).
6. Run the stale-term sweep (section 6) and fix every hit that is not intentional.
7. Finish with a summary: files changed, what moved, anything that did not match, and the open items (section 4).

## 1. What is changing and why
Looting must never slow the fast, frantic raid. The slot backpack, pick-up prompt, eject flow, combat lock and swag bag are removed. In their place:
- everything is picked up automatically with a magnet radius;
- carry space in the raid is unlimited;
- containers are shot or meleed open;
- sorting happens after extraction, on a pod screen limited by pod capacity and free stash space, with a recycler;
- the stash at home is finite;
- the threat meter becomes a thermometer, and its top 10% is the "horde angered" sudden-death state;
- blueprints, found rarely, let the player craft guns, gear and consumables from authored recipes, and every craftable is broken into 2-4 components that are added to the loot pool;
- story quest items live in specific rooms that appear in specific biomes, and the available hulks always cover every biome.
Every item must have a use (crafting, quests, unlocks or recycling for bits), which is what makes players care about sorting.

## 2. Decisions ([DECIDED], from the owner)
- No item search time. Loot is never opened or inspected during the raid.
- Containers are destroyed by shooting or meleeing them and burst into loot. Bits come out of **every** loot source and are part of every loot table.
- Automatic pick-up with a magnet radius: decently sized so it is not fiddly, small enough that it does not hoover up whole rooms. Gear can carry attributes that increase the pick-up radius, and power-ups can buff it briefly.
- Unlimited in-raid carry space. No pick-up prompts, no backpack screen, no combat lock and no combat vignette for looting.
- Loot is split into two streams: **run power** (automatic, instant: ammo, stims, grenades, power-ups, bits) and **take-home loot** (items for crafting, quests and unlocks, sorted after extraction).
- No "sell all loot" button at vending machines (the player must see what they recycle). Bits drop in the raid and are spent at vending machines and on bit doors. Carried bits are lost on death.
- **No swag bag.** Death loses everything carried (the freebie kit rule is unchanged). The game is balanced to be more casual, so dying is less frequent than in something like Tarkov. A safe pocket can be added later by retooling the inventory screens.
- **Balance goal:** combat must be satisfying, which needs real danger. Balance as we go. It is a solo game, so deaths come only from enemies (many deaths in a multiplayer extraction game come from other players).
- Pod capacity is limited and is a Spacers (ship tree) upgrade. After a successful extraction the **pod screen** opens. The player must recycle or leave items until what they carry fits, or they cannot proceed.
- **The pod screen is limited by both the pod's capacity and the free space left in the stash.** It always shows the pod's full capacity; slots beyond what the stash can take are redded out with a hover explanation. Example: a 30-slot pod and 3 free stash spaces shows 30 slots, 27 of them red with "Stash full".
- Pod screen layout: the inventory grid, plus a second **recycler** grid to its right. Shift+click sends a whole stack to the recycler; the player can also mark several items and move them; a big **Recycle** button converts the recycler's contents to bits. Controls must make sorting fast (multi-select and so on).
- Every item is used by the game: crafting input, quest requirement, unlock cost, or recycling for bits. The highest-value items are worth keeping for higher-level crafts and later missions.
- **Quests have two item types:** **story quest items** (tied to a quest's story; cannot be recycled) and **normal item requests** (quest givers ask for ordinary items). **Story quest items take both pod capacity and stash space**, and the player hands them in manually at the mothership. To bring one home the player must choose to sacrifice something else.
- **Story quest items are tied to rooms that appear in certain biomes** (for example, the water filtration chip is in the biodome).
- **One big hulk and three small hulks are available at a time.** The big hulk is set (hand-built); the small hulks are procedural, each a different combination of biomes. **Every biome must exist among the available hulks.** Biomes the big hulk already has can be dropped from the small-hulk list, but doubling up is fine.
- **Biomes (seven):** **Industrial** (dirty, metal, cold; nuts, bolts, machinery), **Science** (clean, white, colourful set dressing; chemicals, ampules), **Flesh** (red, purple and yellow; organs; themed as a massive space creature merged with the hulk), **Church** (grand, gothic, golden, precious items), **Biodome** (bio terraforming: plants and organic matter, green, lush, vibrant), **Broken cryolab** (frozen, human corpses, life support tech) and **Mycelium outbreak** (mushrooms and mould that breached containment and infected a ship). [DECIDED]
- **First biomes:** the first version implements **Industrial, Science and Flesh**; the other four are added later as content. Each small hulk blends 2-3 biomes. Flesh and Biodome are deliberately rival organic themes (flesh versus flower). [DECIDED]
- **All enemies are biological** (aliens, bio experiments, mutated crew and similar) and **burst into gore** when killed. There are no robots, but **cyborgs** (biological enemies with machine parts) are allowed and still burst into gore. [DECIDED]
- **Component families to start with:** Mechanical, Chemical, Organic and Precious. Until Church exists, Precious components are **super-rare drops**. [DECIDED]
- **Gore must read clearly against each biome's environment** (its colour and contrast are tuned per biome). [DECIDED]
- **Found and crafted weapons overlap by about 80-90% for now**; balance it later. [DECIDED]
- **For now, ammo and weapons simply drop everywhere**, from containers and enemies; specific loot boxes may come later. [DECIDED]
- **Threat is a thermometer.** The meter fills as the player kills; when it goes past the top 10% of the meter it enters the **"angered the horde"** state: enemies spawn continuously off screen, like sudden death. The player dies if they do not leave quickly. A target's base threat sets where the meter **starts**, so harder targets leave less headroom.
- **Ammo capacity comes from the bandolier.**
- **Stash at home is finite.**
- **Crafting uses blueprints and authored recipes.** Some items are blueprints, rare in raids or given as quest rewards. A blueprint lets the player combine raid items to create guns, gear and consumables.
- **Content rule for craftables:** whenever a craftable is added (gun, gear, consumable and so on), break it into **2-4 components**, of varying rarities based on the craftable's rarity, power, strength and game impact, and add those components to the loot pool. The 2-4 limit is a data constant, so bigger crafts (more components) can be added later.

## 3. Proposals ([PROPOSED], not yet approved; tag them as such)
- Loot bursts bounce outward briefly, then are pulled in by the magnet. Ground loot is capped and bits and stackables merge (performance). The base pick-up radius is never zero and the total is capped.
- A **loot value** number on the HUD rises as you collect, so the risk is readable at a glance.
- Common loot drops as bits or stackable materials, not as separate items. Only gear, mods, blueprints, components, quest items and rare items are individual items.
- Items take one slot each; a stack takes one slot. Run-power consumables do not count against pod capacity or stash space.
- **Pod limit rule:** the player may take out at most the smaller of (pod capacity) and (free stash space), counting stash-bound items. Story quest items count against both. The screen shows every pod slot; unusable slots are red with the hover "Stash full", and moving an item when the pod itself is full shows "Pod full".
- Pod screen controls: click, Ctrl+click and drag-select multi-select; sort and filter by type, rarity and use; select-all-in-filter; **lock** an item to protect it from recycling; slot counter against the limit. Recycling is permanent and the screen shows the total bits before confirming.
- Story quest items that are left behind are offered again in a later raid, so a quest cannot soft-lock. Minimum pod capacity is never below the most story items one quest needs in a single run.
- Threat thermometer: kills raise it, weighted by enemy type. No decay. The 90% line is clearly marked on the meter, which is the warning. The red screen-edge vignette is reserved for the angered state.
- Blueprints: a found blueprint is an item (it takes a pod slot and is lost on death), consumed when learned at the mothership, after which the recipe is a permanent unlock. Crafting happens at the mothership.
- **Component pool:** components are tied to biomes and come from four shared families with rarity tiers, so one icon serves many recipes (the families are [DECIDED]; the mapping to biomes below is [PROPOSED]): **Mechanical** (nuts, bolts, machinery, circuits, life-support parts), **Chemical** (chemicals, ampules, reagents, cryo-fluid, spore extracts), **Organic** (organs, tissue, plant matter, fungus) and **Precious** (gold, relics, gems, ornate parts). Each biome has a primary family and a secondary one: Industrial = Mechanical then Chemical; Science = Chemical then Mechanical; Flesh = Organic then Chemical; Biodome = Organic then Chemical; Broken cryolab = Mechanical (life support) then Chemical; Mycelium = Organic then Chemical; Church = Precious then Mechanical. Precious also drops rarely in every biome. Craftables mix families (for example a gun from Mechanical plus Chemical, a stim from Organic plus Chemical), so players choose biomes to target-farm. Unique components are reserved for high-impact craftables. This limits the item count and the icon art that every new craftable would otherwise add. While only Industrial, Science and Flesh exist, Organic comes from Flesh alone and Precious comes only from super-rare drops, so recipes that need them lean on those drops until Church and Biodome exist.
- **Data lint** fails if: an item names no use; a craftable's component count is outside the allowed range (2-4 now; the maximum is a data constant); a component appears in no loot table; a craftable has no blueprint.
- Quest rewards that need stash space wait in a claim queue if the stash is full.
- The recycler is also available at the mothership.
- Ammo capacity can be modified by mods on the bandolier.
- **Biome and room tags:** level chunks are tagged by biome and room type (for example biome `biodome`, room `biodome_lab`). The generator places a quest's room when a quest needs it. The map shows each hulk's biomes and which quest rooms it holds.
- **Biome guarantee test:** across many seeds, every implemented biome is present among the big hulk and the three small hulks at any one time, and each active quest's room exists in at least one of them. In the first version (all procgen, no big hulk) the three procgen hulks must cover every implemented biome on their own.
- **Biome rollout:** the biome list is data. The first version implements Industrial, Science and Flesh, the guarantee applies to the implemented biomes, and the others are added as content.
- **Organic creep:** Flesh, Mycelium outbreak and Biodome can partly be built as overlays on another biome's floor and walls (an infection spreading through a host biome). That gives natural blends and cuts the tile art needed. Flesh and Biodome stay deliberately rival (flesh versus flower).
- **Biome ecology:** each biome has its own enemy mix, its own gap hazard (flesh tears, biodome water, cryolab ice cracks, industrial pits) and signature quest rooms. For example: Church is loot-rich and dangerous (zealot enemies), Broken cryolab holds life-support and oxygen tech and thawed corpses, Mycelium has spore bursters and infection, Flesh hosts the nests. All enemies are biological, so every biome's enemies are creatures (for example cyborgs (mutated crew with machine parts) in Industrial, bio experiments in Science). Cyborg kills can drop Mechanical components and creatures can drop Organic ones, so enemies feed the component families too. Enemy roster is [OPEN].
- **Gore:** kills burst into gore (particles and decals). Gore is capped and pooled, drawn beneath enemy fire and loot so it never hides them, uses a colour different from enemy fire, is tuned per biome so it reads against that biome's floor and walls, and has its own line in the perf probe.
- **Found versus crafted weapons:** for now they overlap by about 80-90% and are balanced later. [DECIDED] [OPEN] what crafting offers that finding does not (for example a guaranteed specific weapon and chosen mods); watch that crafting does not feel redundant.
- A dev-only run log (CSV) records outcome, death cause, threat percentage at death, oxygen left, loot value and run length, so balance can be tuned as we go.

## 4. Open questions (do not build on these)
- **Crafting UI and details:** crafting station UI, whether crafting costs bits, how often blueprints drop, rarity ladder for components, which consumables (if any, including ammo) are craftable. Authored recipes and the 2-4 component rule are decided; the rest is not, including how the crafting UI scales when the maximum component count is raised for bigger crafts later.
- The enemy roster and gap hazard per biome, how often the available hulks refresh, and what crafting offers that finding does not (found and crafted weapons overlap by about 80-90% for now).
- Stash capacity numbers and how it upgrades.
- Threat details: kill weights per enemy type, whether anything lowers the meter, where each target's starting fill sits.
- Recycle payout rate versus the item's value.
- Pod capacity numbers and upgrade steps.
- Mod slots per item, rarity tiers and tags for buff matching.
- How the quest re-offer works, if the proposal in section 3 is accepted.

## 5. File-by-file edits

### 5.1 `docs/DESIGN.md`
- **Header and changelog:** change the draft number to 9 and add at the top of the changelog:
  `- Draft 9: looting simplified: containers burst into loot, auto-pickup with magnet radius, unlimited raid carry, bits from every source; post-raid pod screen limited by pod capacity and free stash space, with a recycler; finite stash; no swag bag (casual balance); threat becomes a thermometer with a top-10% "horde angered" sudden death and base threat as starting fill; blueprint crafting with authored recipes and a 2-4 component rule; story quest items tied to biome rooms; one big hulk and three small hulks available with every implemented biome (seven designed; the first three are Industrial, Science and Flesh) guaranteed across them; four component families; all enemies biological and bursting into gore; ammo and weapons drop everywhere; bandolier sets ammo capacity; combat lock, backpack screen and pick-up prompt removed.`
- **§1 pillar 6:** replace "Fight, then loot." with: `6. **Loot never slows you down.** Everything is picked up automatically while you fight; sorting happens after you extract. [DECIDED]`
- **§2 core loop, steps 5 and 6:** replace with:
  `5. **Raid**: top-down twin-stick against a swarm. Loot bursts out of containers and enemies and is pulled in automatically. Threat rises as you kill.`
  `6. Extract through an **escape pod** before the oxygen runs out. The **pod screen** opens: sort and recycle until your loot fits the pod and your stash. Then back to the mothership.`
  In step 1, add "craft with blueprints" after "spend unlocks".
- **§4 raid:**
  - Remove `E pick up` from the input map (it becomes: WASD move, mouse aim, left click fire, right click melee, Space dash, Q stim, G grenade, F toggle nearest bulkhead, Esc pause; no reload).
  - Replace the ammo capacity sentence with: `Ammo capacity comes from the bandolier. [DECIDED]` (remove helmet, armour and swag bag as sources). If mods are mentioned, tag: `[PROPOSED] mods on the bandolier can modify it`.
  - Add: `- **Containers** (crates, lockers and similar) are shot or meleed open and burst into loot. [DECIDED]`
  - Replace the swarm enemy line's list ("aliens, bio experiments, robots, etc.") with: `All enemies are biological (aliens, bio experiments, mutated crew and similar) and burst into gore when killed. There are no robots, but **cyborgs** (biological enemies with machine parts) are allowed and still burst into gore. [DECIDED]` and add: `- Gore is capped, pooled and drawn beneath enemy fire and loot. [PROPOSED]`
- **§5 threat:** replace the threat bullet with:
  `- **Threat is a thermometer.** It fills as you kill, weighted by enemy type (elites worth much more); pickups do not count. More and harder enemies spawn as it climbs, loot quality rises with it, and nests put out more enemies. A target's base threat sets where the meter starts. When it passes the top 10% of the meter the horde is **angered**: enemies spawn continuously off screen, a sudden death. You die if you do not leave quickly. [DECIDED]`
  `- [PROPOSED] No decay; the 90% line is marked on the meter as the warning; the red screen-edge vignette is reserved for the angered state. [OPEN] kill weights, anything that lowers the meter.`
- **§6 death:** the first bullet becomes: `- Death loses everything carried (including carried bits). [DECIDED] There is no safe pocket; the game is balanced to be more casual than Tarkov-style extraction, and a safe pocket can be added later by retooling the inventory screens.` Keep the freebie-kit and free-ship bullets.
- **§7 quests:** add:
  `- Quests use two item types: **story quest items** (tied to the quest's story; cannot be recycled) and **normal item requests** (quest givers ask for ordinary items). Story quest items take pod capacity and stash space and are handed in manually at the mothership, so the player must sacrifice something to bring one home. [DECIDED]`
  `- Story quest items are tied to rooms that appear in certain biomes (for example the water filtration chip in the biodome). [DECIDED]`
  `- [PROPOSED] A story quest item left behind is offered again in a later raid; minimum pod capacity never drops below the most story items one quest needs in one run.`
  `- Some items are **blueprints**, rare in raids or given as quest rewards; they let the player craft. [DECIDED]`
- **§8 levels:** add:
  `- One big hulk and three small hulks are available at a time. The big hulk is set (hand-built); the small hulks are procedural, each a different combination of biomes. Every biome must exist among the available hulks; biomes the big hulk already has can be dropped from the small-hulk list, but doubling up is fine. [DECIDED]`
  `- Biomes (seven): **Industrial** (dirty, metal, cold; nuts, bolts, machinery), **Science** (clean, white, colourful set dressing; chemicals, ampules), **Flesh** (red, purple and yellow; organs; themed as a massive space creature merged with the hulk), **Church** (grand, gothic, golden, precious items), **Biodome** (bio terraforming: plants and organic matter, green, lush, vibrant), **Broken cryolab** (frozen, human corpses, life support tech) and **Mycelium outbreak** (mushrooms and mould that breached containment and infected a ship). [DECIDED]`
  `- [PROPOSED] Chunks are tagged by biome and room type; the generator places a quest's room when a quest needs it; the map shows each hulk's biomes and its quest rooms. A seed-sweep test checks the biome guarantee for the implemented biomes and that every active quest's room exists in at least one available hulk. In the first version (all procgen, no big hulk) the three procgen hulks must cover every implemented biome on their own. The first version implements Industrial, Science and Flesh; each small hulk blends 2-3 biomes. [DECIDED]`
  `- [OPEN] Enemy roster and gap hazard per biome, and how often the available hulks refresh.`
- **§9:** replace the whole section with the text below.

```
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
- **Stash:** the stash at home is finite. [DECIDED] [PROPOSED] the recycler is also available at the mothership; quest rewards wait in a claim queue if the stash is full. [OPEN] capacity numbers and upgrades.
- **Crafting:** some items are **blueprints**, rare in raids or given as quest rewards. A blueprint lets the player combine raid items to create guns, gear and consumables. Recipes are authored. [DECIDED]
- **Craftable rule:** whenever a craftable is added, break it into **2-4 components** of varying rarities based on its rarity, power, strength and game impact, and add those components to the loot pool. The 2-4 limit is a data constant so bigger crafts can be added later. [DECIDED]
- [PROPOSED] A blueprint is an item (takes a pod slot, lost on death), consumed when learned at the mothership, and becomes a permanent unlock; crafting happens at the mothership. Components come from four shared families (Mechanical, Chemical, Organic, Precious) with rarity tiers that map onto the biomes (one icon serves many recipes); craftables mix families so players target-farm biomes; unique components are kept for high-impact craftables. The data lint fails on: an item with no use, a craftable whose component count is outside the allowed range (2-4 now; a data constant), a component in no loot table, a craftable with no blueprint.
- [OPEN] Crafting station UI, crafting cost (if any), blueprint drop rates, component rarity ladder, which consumables are craftable, and the larger maximum component count for bigger crafts later.
- Items are authored base items with some randomisation (mods and attributes). [DECIDED]
- [OPEN] Recycle payout rate, pod capacity numbers and upgrade steps, mod slots per item, rarity tiers and tags for buff matching.
- The market comes later. [DECIDED]
```

- **§10:** in "Hardest to change", replace "backpack model" with "pod, stash and recycler rules, crafting and component model" and remove "combat-lock rules".
- **§11 build order:** replace stage 3 with:
  `3. Loot: item model, containers, drop bursts, magnet pick-up, bits in every loot table, unlimited carry, loot value HUD, vending machine. 3b. Pod screen: capacity and stash gate, inventory and recycler grids, multi-select, lock, finite stash.`
  Add "threat thermometer and horde angered" to stage 2. Move crafting, blueprints and the component pool to the late stage with the unlock trees, marked "after crafting is designed". Add the biome and room tags to the procgen stage.
- **§12 open questions:** replace with the items in section 4 of this brief plus any remaining items from the existing list (enemy roster, buff list, save and data formats, consumable caps, bulkhead HP and timings).
- **Remove** every remaining mention of: the swag bag, the combat lock, "in combat" rules for looting, the combat vignette, the greyed pick-up prompt, the backpack screen, eject, the pick-up popup, and the "take all / convert all nearby" key.

### 5.2 `CLAUDE.md`
- **Tech, loot budget line:** change to: `**Loot budget:** loot bursts, magnet pulls and containers are capped (ground loot capped, bits and stackables merge); budget set in the loot perf probe.`
  Add: `**Gore budget:** kill gore (particles and decals) is capped and pooled, drawn beneath enemy fire and loot; budget set in the swarm perf probe.`
- **Architecture rules:** add:
  `- **Loot flow:** loot is picked up automatically; the raid has no inventory UI. Sorting only happens on the pod screen and at the mothership. Every item definition names at least one use (craft input, quest requirement, unlock cost, or recycle); the data lint enforces it. [PROPOSED]`
  `- **Craftables:** whenever you add a craftable (gun, gear, consumable), also add its authored recipe of 2-4 components of varying rarities (scaled by the craftable's rarity, power, strength and game impact) and add those components to the loot tables. Reuse components from the shared pool where possible. The data lint checks the component count (2-4 now; the maximum is a data constant so bigger crafts can be added later), that every component appears in a loot table, and that a blueprint exists. [DECIDED rule; lint PROPOSED]`
  `- **Biome content:** level chunks carry biome and room-type tags. The seven biomes are Industrial, Science, Flesh, Church, Biodome (bio terraforming), Broken cryolab and Mycelium outbreak; the first version implements Industrial, Science and Flesh and the biome list is data. Quest rooms are tied to biomes; the generator must place them. One big hulk and three small hulks are available at a time, and every biome must exist among them. [PROPOSED tags; DECIDED biomes and hulk counts]`
  `- **Dev run log:** a dev-only CSV records outcome, death cause, threat percentage at death, oxygen left, loot value and run length for balancing. [PROPOSED]`
- **Testing:** add: `Loot tests cover: the pod screen limit is the smaller of pod capacity and free stash space, story quest items take pod capacity and cannot be recycled, bits drop from every source, the threat thermometer enters the angered state past the top 10%, and death loses everything carried. Procgen sweep tests cover: every biome is present among the available hulks, and every active quest's room exists in at least one.`
- **Art and audio rule:** add: `Every new component or craftable adds a row to the art bible (icon) and the manifest; reuse shared component icons where possible.`
- **Status line:** change to design Draft 9.

### 5.3 `docs/art-bible.md`
- **§2 readability:** delete the combat-lock bullet (vignette plus greyed prompt). Add:
  `- The red screen-edge vignette is reserved for the **horde angered** state. Red is avoided for large background areas. [PROPOSED]`
  `- Loot reads at a glance: bits look different from items; item rarity is shown by colour and a short beam; the magnet pull is visible. [PROPOSED]`
  `- Gore is drawn beneath enemy fire and loot, is capped, and never uses the reserved enemy-fire colour. All enemies are biological (cyborgs allowed). Gore colour and contrast are tuned per biome so it reads against that biome's floor and walls. [PROPOSED; per-biome readability DECIDED]`
  `- The pod screen always shows the pod's full slots; unusable slots are red with the hover "Stash full" (and "Pod full" when the pod itself is full). [DECIDED]`
- **§3 needs list:** remove pick-up prompt, backpack screen, combat vignette and any swag bag icon. Add: containers (several types, intact and bursting), loot beams and rarity frames, magnet pull effect, loot value HUD, the **threat thermometer** (with the marked 90% line), blueprint icons, **four component icon families (Mechanical, Chemical, Organic, Precious), each with rarity tiers** (plus unique icons for high-impact craftables), the pod screen (inventory grid, recycler grid, Recycle button, slot counter, lock icon, red blocked-slot state, stash space), the horde angered vignette and banner, biome room set pieces for the implemented biomes, and gore effects (bursts and decals for each biome's creatures).
- **"Made in-house" list:** replace "pick-up prompts" with "loot beams, the magnet effect and the threat thermometer".
- **Biome style table (add to §1 of the art bible):** one row per biome with palette, mood, signature props, gap hazard and enemy flavour. The seven biomes: **Industrial** (dirty, metal, cold; nuts, bolts, machinery), **Science** (clean, white, colourful set dressing; chemicals, ampules), **Flesh** (red, purple and yellow; organs; themed as a massive space creature merged with the hulk), **Church** (grand, gothic, golden, precious items), **Biodome** (bio terraforming: plants and organic matter, green, lush, vibrant), **Broken cryolab** (frozen, human corpses, life support tech) and **Mycelium outbreak** (mushrooms and mould that breached containment and infected a ship). Keep the three organic biomes (Flesh, Biodome, Mycelium) visually distinct by palette: Flesh red, purple and yellow; Biodome green and vibrant; Mycelium muted, spore-hazed fungal tones. Flesh and Biodome are deliberately rival organic themes (flesh versus flower). Free assets are likely easiest for Industrial and Science; check availability before committing to Church, Cryolab and the organic biomes.

### 5.4 `docs/audio-bible.md`
- **§2 gameplay-critical cues:** remove "Combat lock on and off" and "Threat milestones" if present as separate items. Add: `Threat thermometer crossing the 90% line and the horde angered state.` and `Bits pickup (rate-limited so a burst does not stack into noise).` and `Blueprint or rare drop sting.`
- **§3 cue list, raid world:** replace "item pick-up and eject, convert to bits" with: container hit and burst, gore burst (pooled and rate-limited), magnet pull, rarity sting on a rare drop, bits pickup, recycle confirm, pod screen open, blocked-slot denied click and slot counter over-limit warning.

### 5.5 `docs/build-order.md` (only if it exists)
Match DESIGN.md §11 stage 2 and 3 changes above, including the exit criteria: pod and stash limit test, story quest items take capacity, bits drop from every source, thermometer angered-state test, and the biome guarantee sweep test in the procgen stage.

## 6. Stale-term sweep
Search all docs (and code, if any) for these terms. Every hit must be removed or changed unless it is an intentional historical mention in a changelog:
`swag bag`, `swag`, `combat lock`, `combat state`, `in combat`, `vignette` (must only refer to the horde angered state), `pick-up prompt`, `pick up prompt`, `greyed`, `backpack screen`, `eject`, `E pick up`, `take all`, `convert all`, `slot backpack`, `backpack model`, `guaranteed-on-death`, `robot` (all enemies are biological; remove robots as enemies; cyborgs are allowed).
Also check that nothing still says helmet or armour sets ammo capacity, that the pick-up radius comes from one fixed slot, or that crafting is folded into the unlock trees.

## 7. If an earlier revision of this brief was already applied
Apply only these differences (cumulative from revision 1):
- Remove the swag bag everywhere (DESIGN §6 and §9, art bible icon list, any tests). Death loses everything carried; add the casual-balance note.
- Ammo capacity comes from the bandolier only; magnet radius is a gear attribute plus a brief power-up buff, not a helmet property.
- Story quest items take pod capacity **and stash space** and are handed in manually (run-power consumables count against neither).
- Replace the "threshold per target plus warning stage" wording for horde enraged with the thermometer rules (base threat sets the starting fill), and rename the state to "horde angered" if the repo used "enraged".
- Replace "crafting folded into the unlock trees" with the blueprint and authored-recipe description in §9, including the 2-4 component craftable rule; update CLAUDE.md with the craftables rule.
- Stash is finite ([DECIDED]); the pod screen limit is now the smaller of pod capacity and free stash space. The screen shows all pod slots and reds out the unusable ones with a "Stash full" hover.
- Add the biome guarantee (one big hulk plus three small hulks cover every biome), the seven-biome list, biome-tied story quest rooms and chunk tags (§7, §8 and CLAUDE.md).
- Make the component pool four families (Mechanical, Chemical, Organic, Precious) mapped onto the biomes, make the 2-4 component limit a data constant, add the casual-but-dangerous balance goal, and add the dev-only run log proposal.
- Update the tests lines in CLAUDE.md and the stage 2 and 3 text in DESIGN §11.
- Revision 5 additions: the first biomes are Industrial, Science and Flesh (seven designed; the name is Biodome, not "bio terraforming"); all enemies are biological and burst into gore (remove robots, add the gore budget and readability rules); the component families Mechanical, Chemical, Organic and Precious are decided; ammo and weapons simply drop everywhere for now.
- Revision 6 additions: cyborgs are allowed (biological enemies with machine parts); gore must read against each biome's environment; Precious components are super-rare drops until Church exists; found and crafted weapons overlap by about 80-90% for now.
- Run the stale-term sweep.
