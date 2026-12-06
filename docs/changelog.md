# Changelog

Milestone history. Design changes are in the DESIGN.md changelog.

## Stage 0: setup (in review)
- Docs moved into `docs/`; build order, performance and changelog docs added.
- Godot 4.7 project in `godot/`: Compatibility renderer, raid and entry input map, `GameScreen` scaler (960x540 to 1080p/1440p/4K, sharp-bilinear at fractional scales), dev scale test pattern.
- gdUnit4 6.2.3 added (MIT, `godot/addons/gdUnit4/`).
- Pre-commit hook running GDScript Formatter 0.28.0 (MIT, not committed; lives in `.tools/`).
- `assets/manifest.csv` created (empty).
- Data format decided: JSON in `godot/data/`.
