# Blender sprites
Models written as Python, rendered to pixel sprites in the game's palette. `build.ps1` renders the raid's creatures, player, prizes and blood into `godot/assets/art/raid/`; run the Godot import after it.

- `kit.py`: shapes, the two renders (which part is it, how is it lit) and `pix`, which turns them into ramp colours and an outline.
- `creatures.py`: one function per creature, its colours, sheet size and the three looks. `hero.py`: the player.
- `props.py`: the prizes a hulk holds (and a pump, a mock-up only). `gore.py`: blood, milk and creature pieces.

To add a creature: write its function, add it to `P` and `SHEETS`, and to `$all` in `build.ps1`. Facing +x, 1 unit = 32 px.
