# Changelog

Milestone history. Design changes are in the DESIGN.md changelog.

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
