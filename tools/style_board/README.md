# Style board generator

Draws the UI mockups in `docs/plans/style-board-1.html` at a true 960x540, without antialiasing, from the
game's own art and item data. Mockups only: nothing here ships in the game.

Needs Python 3 with `pillow`, `fonttools` and `brotli`. Run in an empty working folder:

1. For each of `bungee`, `jersey-10`, `jersey-15`, `jacquard-24` (OFL) and `permanent-marker` (Apache-2.0):
   `npm pack @fontsource/<name>`, then unpack it to `fonts/<name>/package`.
2. `python <repo>/tools/style_board/conv.py`, then `pod.py`, `raid.py`, `parts.py` and `board.py`.

`kit.py` holds the colours and the shared parts.
