# DESIGN.md (working title: TBD)

Draft 11. Single source of truth for the design. Tags: [DECIDED] (owner said so), [PROPOSED] (Claude's lean, not yet approved), [OPEN] (unanswered; do not build on it).

## 1. Pillars
1. **Smash and grab.** Everything is quick. [DECIDED]
2. **You can't sneak.** Enemies within range come for you. You are wading through hell. Going aggressive pays (loot quality rises with threat); knowing when to peel off is the skill. [DECIDED]
3. **Cinematic entry, scrappy raid.** The entry is spectacle and a chance to buy power for the raid; the raid is where the game is played. [DECIDED]
4. **Always a way back in.** Death costs what you carry, never your ability to play (freebie kit, free ship). [DECIDED]
5. **Build matching.** The depth is matching power-ups and gear to your loadout and playstyle. [DECIDED]
6. **Fight, then loot.** Combat and looting are separate phases; the swarm resolves quickly so the loot phase arrives fast. [DECIDED]
7. **Casual-friendly.** Bend the usual extraction-genre rules where it keeps play fast and fun (for example, consumables auto-collect). [DECIDED]

## 2. Core loop [DECIDED unless tagged]
1. Mothership: talk to NPCs (comms), take light quests, spend unlocks, manage stash and loadout, spend the bit pool.
2. Map: solar-system-style view; mouse over hulks, read their base threat, pick one.
3. Launch straight into the **entry**: about 30 seconds of DoDonPachi-style vertical bullet hell, collecting power-ups.
4. Cutscene: overdrive, smash into the hulk, inject the player.
5. **Raid**: top-down twin-stick against a swarm. Fight, then loot in the gaps. Threat rises as you kill.
6. Extract through an **escape pod** before the oxygen runs out. Back to the mothership.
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
- Swarm enemies (aliens, bio experiments, robots, etc.), in good-sized swarms. [DECIDED]
- General engagement rules: **melee**, **ranged** and **flyers**. It is a spaceship, so nobody goes over walls. Rooms contain **tears in the ground and water** (gaps) that only flyers can cross. The player cannot cross gaps but can shoot over them. Ranged enemies **set up and hold**; their projectiles must be readable over the top of the swarm. [DECIDED]
- **Nests/spawners**: walking within range of one makes it spew enemies until you destroy it. **Roaming packs** alert nests. [DECIDED]
- **Bulkheads**: doors are bulkheads that the player can close to funnel enemies. [DECIDED]
- Nests spawn enemies and destroying a nest stops it. The number of nests is fixed at generation (from the target's base threat). Rising threat increases how many enemies come out of each nest; it does not add nests. [DECIDED]
- [PROPOSED] Nests spend from the same threat budget as wave spawns, so threat is one difficulty dial for both. Walking into range activates a nest; leaving range pauses it (otherwise the level floods while you are elsewhere); what it already spawned stays aggroed. Destroying a nest gives a big loot reward and a big threat bump.
- [PROPOSED] Roaming packs patrol cheaply and aggro on agro range like any enemy. An alerted pack wakes nests within a set radius.
- [PROPOSED] Ground enemies use the shared flow field; flyers use a second field on the same grid that treats gaps as passable but still respects walls; ranged enemies approach on the ground field, stop at their range and need line of sight. Ranged projectiles draw on a top layer, in a colour reserved for enemy fire, and travel slower than the player's dash so they can be read and dodged.
- [PROPOSED] Bulkheads: one key closes or opens the nearest one. A closed bulkhead has HP; enemies cannot open it, only break it. The field treats it as passable at a cost based on its HP, so enemies take open routes unless the detour is much longer.
- Elites are semi-rare, tough and act as loot piñatas. [DECIDED]
- Defence: **armour** negates damage against a **health pool**. **Stim shots** heal; bring them or pick them up. [DECIDED]
- Grenades exist (vending machines, loot). [DECIDED]
- Vending machines sell ammo, grenades and power-ups for bits. Special doors unlock with bits. [DECIDED]
- **Ammo is finite**; you must equip it to bring it in. Ammo capacity comes from your gear (helmet, armour, swag bag, bandolier, mods). [DECIDED]
- Out of ammo you fall back to a **pistol**. A **melee attack** is always available (a punch by default); melee weapons improve it. Melee knocks enemies back to make space and does damage based on the weapon, balanced between damage and knockback. [DECIDED]
- The fallback pistol is a **revolver**: infinite ammo, slow fire, big shots that hit hard and knock back. [DECIDED] Its shots punch through a second enemy, and its damage per second stays well under the primary's (about 64 vs 150), so running dry is still a worse position, not a dead end. [PROPOSED] Melee has a short cooldown so it is a spacing tool, not the main attack. [PROPOSED]
- Raid input map: WASD move, mouse aim, left click fire, right click melee, Space dash, Q stim, G grenade, F toggle nearest bulkhead, E pick up, Esc pause. **No reloading**: each weapon draws from an ammo pool and you only shoot. [DECIDED]
- [PROPOSED] Swarm crowding: enemies resolve overlaps with neighbours, and an enemy packed against others slows its own walk, so a crowd forms a thick ring round the player instead of crushing into one point.
- Swarm tech: [PROPOSED] shared grid flow fields (ground, plus air for flyers), no per-enemy navigation agents. The fields update when a bulkhead opens, closes or breaks. Target 300 active enemies at 60fps on the reference PC with both fields (confirm in the first perf spike).
- [PROPOSED] Aggro is sticky: once awake, an enemy chases until it dies. Sleeping enemies outside range stay at their placed positions. Special (bit) doors are separate from bulkheads, indestructible and cannot be closed or opened without bits.
- [OPEN] Enemy roster beyond "swarm and elite" (ranged, flying, enemies that cannot reach you).

## 5. Threat, oxygen, extraction
- **Threat rises as you kill**, weighted by enemy type (elites worth much more); pickups do not count. More and harder enemies spawn as it climbs. Targets have a base threat. Loot quality rises with threat. Eventually unmanageable. [DECIDED]
- **Oxygen** is a fixed, set countdown, set at launch from the target and upgradable. At zero, a punishing damage-over-time you can heal through at a cost. [DECIDED]
- **Escape pods** are plentiful, scale with level size. Standing near one triggers an **alarm** and a **10 second timer**; the alarm attracts enemies. Leaving the pod zone **pauses** the timer, and the alarm keeps going for a few seconds after you leave, so abandoning a pod is costly. [DECIDED]
- [PROPOSED] Threat does not decay. Pods are visible on the map from the start. The alarm widens agro range while it is active.

## 6. Death, loadouts, stakes
- Death loses everything carried, including equipped weapons and armour. [DECIDED]
- A **freebie kit** is always available: a locked loadout you cannot add to. If you survive with it, its contents become yours. [DECIDED]
- The ship is free at base if lost. [DECIDED]
- [PROPOSED] Permanent **unlocks** (upgrade trees) and carried **items** are separate systems, never mixed in code or save data.

## 7. NPCs, quests, progression
- Comms system with NPCs who give the main quests; NPCs are story, effectively upgrade trees disguised as quests and dialogue (ship / character / guns). [DECIDED]
- Light quests first: extract N times, kill 200 enemies, bring back 10 of an item. A main story comes later. [DECIDED]
- Market comes later; first version has fixed sell prices at an NPC. [DECIDED]
- Quest items cannot be converted to bits. [DECIDED]

## 8. Levels
- First version: procedural from tile sets with set loot tables; hulks mix tile sets and blend between them. [DECIDED]
- **Procgen levels always reset** (a new part of the hulk). [DECIDED]
- Later: a hand-built finite level taking multiple runs, with 2-3 smaller procgen levels holding specific supplies (heals, ammo, armour). Whether it persists is decided later; the format must allow it. [DECIDED]
- [PROPOSED] Procgen assembles authored chunks on a graph; hand-built and procgen share chunk and tile-set data. Generator guarantees reachable pods spread by level size, placeable quest items, vending machines and bit doors.

## 9. Items, looting, backpack, bits
- Weapons, armour and gear are **items**: scavenged, taken home, equipped on later runs. [DECIDED]
- Items are **authored base items with some randomisation** (mods). [DECIDED]
- Loot flies out of enemies and chests (Diablo/PoE style). [DECIDED]
- **Looting and the backpack are disabled while in combat.** A slight red vignette around the screen edge shows you are in combat. All active enemies are swarming you, so combat should resolve quickly and you loot when it ends. It must be clear at a glance that looting is locked. [DECIDED]
- Out of combat: walk over an item to get a pick-up prompt. If the backpack is full, its screen opens and you click an item to eject; the pickup completes once there is space. Slot backpack. [DECIDED]
- Items can be **converted to bits** instead. Bits carried in the run are lost on death; bits taken home go into a **bit pool at the mothership**. Bits are spent in-run at vending machines and on special doors. [DECIDED]
- [PROPOSED] Conversion pays less than an item's value. Ground loot is capped and bits auto-merge. A "take all / convert all nearby" key for the post-combat pile.
- **Consumables auto-collect, even in combat**: ammo, stims and carried bits are picked up by walking over them, with no popup and no backpack slot. [DECIDED] Grenades are consumables too. [PROPOSED]
- [PROPOSED] Combat definition: in combat while any aggroed enemy or active nest is within about one screen, ending a couple of seconds after the last one dies, leaves or is destroyed. Combat lock is shown by the vignette plus a greyed pick-up prompt, so it is not colour-only.
- [OPEN] Caps for stims, grenades and carried bits. [PROPOSED] the swag bag also sets backpack slots.
- [OPEN] Mod slots per item, rarity tiers, and tags for buff matching.

## 10. Technology and hard-to-change decisions
- Godot 4.7, 2D, static-typed GDScript only; confirm in the perf spike. [DECIDED]
- Top-down orthographic raid. Entry is a separate scene. [DECIDED]
- Seeded RNG for procgen. [PROPOSED]
- Content lives in `godot/data/` as **JSON** (inside the Godot project so exports pack it), loaded into typed `RefCounted` classes and checked by a lint command. JSON over Godot Resources: diffable, lintable outside the editor, and it keeps rules in pure scripts. [DECIDED: owner delegated]
- Renderer: Compatibility (OpenGL), for the widest Windows and Linux hardware and low 2D overhead. Revisit if the swarm perf probe needs Forward+ features. [PROPOSED]
- Stage 1 swarm probe (GDScript only): 300 enemies in a 60x34-tile room cost 4.8 ms p95 of simulation per frame on the throttled dev profile, within budget. GDScript stays for now. Headroom is moderate: per-enemy cost is about 11 us, and a flow field rebuild costs about 0.7 us per tile, so large procgen levels need a bounded or incremental field (Stage 2 or 4). If those cannot meet budget, a native swarm core (GDExtension) is the fallback, and that is a decision for the owner. [PROPOSED]
- **Saves:** 3 save slots. The game autosaves after every important action. Older saves cannot be reloaded. Closing the game during a run counts as a loss. [DECIDED]
- [DECIDED] On launch, the loadout leaves the stash in the same write that sets a "run in progress" flag; extraction or death writes the result. No mid-run save is needed (you cannot resume a run), and a crash cannot duplicate items. Writes are atomic, with a rolling backup used only to recover from a corrupt file, not to roll back. Pause (Esc) is allowed in a run; quitting from the pause menu asks for confirmation and counts as a loss.
- Free online assets are allowed; every asset is tracked in a manifest, credited in the README and listed in the art and audio bibles. The bibles are written as a replacement brief, so a human artist or audio specialist can replace everything if the game is pursued towards release. [DECIDED] Licence rules (permissive only, no NC or share-alike) are in CLAUDE.md. [PROPOSED]
- Everything is 32px (tiles 32x32, characters and props on a 32px grid). [DECIDED]
- Anything that must be consistent and readable (projectiles, vignette, HUD and UI icons, rarity frames, gap and bulkhead markers, effects, gameplay-critical audio cues) is generated in-house; free assets cover characters, enemies, tiles, props, ambience and music. [DECIDED]
- A **Licences** button on the main menu and credits screen shows all credits and licence texts, generated from the manifest. [DECIDED]
- Internal render resolution is 960x540 (30x17 tiles on screen), scaled to the largest size that fits the window and letterboxed if the aspect differs. 1080p (2x) and 4K (4x) are pixel-exact; 1440p (2.67x) uses a sharp-bilinear upscale shader so pixels stay crisp without uneven widths. The HUD renders inside the same 960x540 viewport. Re-check in the Stage 1 sandbox that ranged shots and swarm stay readable, and whether the camera needs sub-pixel smoothing. [DECIDED]
- Save file format and versioning. [OPEN]
- Hardest to change: item data model, level/chunk format, input scheme, backpack model, combat-lock rules, unlock-versus-item split, save format. Stop and bring options first.

## 11. Proposed build order
1. Raid sandbox: player, one weapon, pistol, melee knockback, dash, 100+ melee swarm enemies, ground flow field, perf probe.
2. Agro range, bulkheads, ranged and flying enemies (air field, gaps), nests and roaming packs, threat meter, oxygen timer, escape pods and alarm.
3. Combat state and vignette, loot drops, item model, pick-up, backpack, bits, vending machine.
4. Procgen from authored chunks, one tile set.
5. Mothership: freebie kit, stash, bit pool, loadout, one quest.
6. Bullet-hell entry plus the smash-in cutscene.
7. Map screen, second tile set and blends.
8. NPC comms, unlock trees, market, hand-built level, story, credits and Licences screens, polish.

## 12. Open questions (current)
Consumable caps; bulkhead HP and bash timings; enemy roster; mod and tag model; buff list; save format; palette and lighting.

## Changelog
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
