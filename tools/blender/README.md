# Blender sprites
Models written as Python, rendered to pixel sprites in the game's palette. `build.ps1` renders the raid's creatures and player into `godot/assets/art/raid/`; run the Godot import after it.

- `kit.py`: shapes, the two renders (which part is it, how is it lit) and `pix`, which turns them into ramp colours and an outline.
- `creatures.py`: one function per creature, its colours, sheet size and the three looks. `hero.py`: the player.
- `props.py`, `gore.py`: mock-ups for the reactor, a pump and blood. Not in the game.

To add a creature: write its function, add it to `P` and `SHEETS`, and to `$all` in `build.ps1`. Facing +x, 1 unit = 32 px.
