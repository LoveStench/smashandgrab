# Changelog

Milestone history. Design changes are in the DESIGN.md changelog.

## Stage 3: loot (in progress, `stage/03-loot`)
- 2b playtest fixes: a lot more shooters (test level spitters 8 to 32; nests spit a spitter every 5th creature via `nest_spawn_alt`; about 1 in 6 horde spawns is a spitter); sleepers mill about their placed spot (IdleBehaviour: slow drift within 1.5 tiles, turns and pauses, seeded, only within half the field box of the player, a quarter of them per tick).
- Design: Draft 17 with the Stage 3 plan answers.
- Guns: SMG (20 shots/s, 30 degree spread, 300 range) and shotgun (9 pellets per shot, 34 degree spray, 220 range, 4 ammo per shot, heavy knockback) beside the rifle; weapons gain `pellets`. Dev key F4 cycles the primary (rifle, SMG, shotgun) until loadouts exist. Three placeholder sounds (SMG shot, shotgun shot, weapon swap).
- Item model and data: `data/items/` (bits, ammo box, stim, grenade; 12 components in four families and three tiers each; rifle, SMG and shotgun with recipes; three blueprints), `data/loot/` (crate, locker, nest, small and medium creature, brute; every enemy names its table) and `data/crafting.json` (2-4 components). ItemDef, LootTableDef, Rarity and ItemCatalog. The lint now fails on: an item with no use, run power without power, a component with no family or in no loot table, a weapon with no weapon file, no blueprint or a recipe outside 2-4, a recyclable story item, a table that cannot drop bits, unknown rarities, entries naming unknown items, an enemy with no loot table. Rarity colours keep 25 degrees of hue from the reserved raid colours (tested).
- Loot roller: pure and seeded; bits roll on their own, then item rolls pick a rarity from weights blended by threat and an entry of that rarity (falling back to the nearest tier the table has; a guaranteed roll falls back upwards first).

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
