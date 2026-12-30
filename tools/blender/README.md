# Blender sprites
Models written as Python, rendered to pixel sprites in the game's palette. `build.ps1` renders the raid into `godot/assets/art/`; run the Godot import after it.

- `kit.py`: shapes, the two renders (which part is it, how is it lit) and `pix`, which turns them into ramp colours and an outline.
- `creatures.py`: one function per creature, its colours, sheet size and the three looks. `hero.py`: the player.
- `props.py`: the prizes a hulk holds (and a pump, a mock-up only). `gore.py`: blood, milk and creature pieces.
- `world.py`: walls, floors, props, doors, pods, vents, vending machines, the wreck and gadgets. `PLACES` says which folder each sheet goes to. The hulk's machines are `hauler`, `fire`, `coil` and `maw`.
- `space.py`: hulks, the rift they come through, the cannon's barrel, the drop ship, and each hull, whole and torn. It also writes `godot/data/hulk_looks/`: where the ship hits each hulk and where its prize shines.
- What you can walk on is flat, dull and has no outline. What blocks stands up, has one, and fills its tile.

To add a creature: write its function, add it to `P` and `SHEETS`, and to `$all` in `build.ps1`. Facing +x, 1 unit = 32 px.

`crew.py` draws the mess hall (`mess`, and `mess_empty` with the five seats empty; the game puts each person in from `mess`, by `CrewFaces.PLACES`; each also writes `_who.png`, one flat colour a person, for picking) and the crew close up (`portraits`).

`frontend.py` draws the title, the deck and every room; `items.py` every item icon, gun and the body with its gear, at each size they are shown. Order comes from `LootIcons.NAMES` and `GunLooks.NAMES`; guns are built from `tools/gun_art.json`.
