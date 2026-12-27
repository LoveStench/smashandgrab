---
name: game-ui
description: Design, restyle, critique or build any player-facing UI in this game - HUD, mothership tabs, pod screen, altar, title, pause, dialogs, item cards, icons, themes. Use before drawing a UI mockup, before editing godot/scenes/ui, godot/scripts/ui or godot/resources/ui, and when asked why a screen looks weak or is hard to use.
---

# Game UI

Status: first draft. The tags mean the same as in `docs/DESIGN.md`. If this file disagrees with
`docs/DESIGN.md` or `docs/art-bible.md`, those win; fix this file.

**The direction is decided; the exact values are not.** DESIGN §12 "UI look and feel" (Draft 60) has the
owner's decisions: Bargain Brethren, a discount supermarket brand on old machines the crew keeps alive.
`docs/plans/style-board-1.html` shows it, but its colours, fonts and layouts are [PROPOSED] until the
owner approves them. New mockups follow the board. Game screens keep the current look, and the colour
and type tables below, until then. Once it is approved, move its values here and into the art bible.

## Procedure

1. **Read.** The DESIGN sections the screen touches, §1 (pillars), its row in the art bible, and the
   current scene and script. Look at an existing screenshot if there is one.
2. **Frame.** Write down: what the player is deciding here, the one main action, what they must see
   first, and how long they should need. Ask the owner about anything that changes the design, and
   push back on weak ideas with a reason and an alternative.
3. **Mock up.** One HTML file in `docs/plans/` with a fixed 960x540 stage per screen. For a new
   screen or a restyle, show 2-3 directions that differ in layout or idea, not just colour, and
   recommend one. For a small change, one before and after is enough. Use real item names, real
   numbers and the longest realistic text. Include the states below.
4. **Wait for approval** of the mockup. Contained fixes (alignment, a clipped label) skip steps 3-4.
5. **Build** in Godot (see Building).
6. **Check** (see Final check), then report.

## Other design skills

This skill leads. The skills below are advice from web and app design; use them one at a time, for
the job named, and drop anything that conflicts with this file, DESIGN.md or the art bible.

| Job | Skill |
|---|---|
| Pick a visual direction | `frontend-design` if installed, then `ui-ux-pro-max` for style and palette ideas |
| Layout and hierarchy of dense screens (stash, loadout, bench) | `interface-design` |
| Critique, simplify or polish a screen | `impeccable` (`critique`, `distill`, `layout`, `typeset`, `polish`) |
| Mock up several versions | `prototype`, as HTML in `docs/plans/` |
| Decide whether and how something moves | `emil-design-eng`, `choreograph`, `improve-animations` |
| Stress a screen with worst-case data | `break-ui` |

- Translate, do not copy: CSS and React advice becomes theme styles, containers and `Tween`s. Skip
  phone, touch, responsive, ARIA, web font and landing-page rules. Pixel art overrides advice on
  soft shadows, rounded corners, blur and sub-pixel scaling.
- They must not create their own source of truth: no root `DESIGN.md` or `PRODUCT.md`, no
  `design-system/`, no `.interface-design/`. Decisions go in `docs/DESIGN.md`, the art bible and here.
- `impeccable` is installed without its scripts on purpose. Do not download its engine; use its
  "Launcher unavailable" path. Its `init`, `document`, `live` and `hooks` commands are not for this project.

## What good means here

- **Quick.** Pillar 1 applies to menus too. Count the clicks for the common path and cut them. A
  returning player should get from the pod screen to the next launch without reading.
- **One main action per screen.** It is the strongest thing on it. Everything else is quieter.
- **Hierarchy before decoration.** Rank with size, position, space and brightness first. A border
  round every group makes everything equal; use space, and keep boxes for things you can act on.
- **Show the change, not only the value.** Comparing guns, mods or upgrades shows better or worse.
- **Say why not.** A blocked action names its reason and what fixes it ("Stash full", "Pod full").
- **Diegetic where it is free.** Ship machinery, a cannon, a stone altar. Never at the cost of
  reading speed.
- **Reward moments get the motion.** Loot, rank up, extraction. Routine navigation stays instant.

**Raid HUD:** the middle belongs to the fight. Nothing opaque goes there except brief, critical
callouts. Read it in a glance at the edge of vision: shape and fill first, digits second. There is
no inventory UI in the raid [DECIDED].

## Fixed limits

- 960x540, everything inside the `GameScreen` viewport, nearest-neighbour. Shown at 2x (1080p),
  2.67x (1440p) and 4x (4K), so it must work at 2x. [DECIDED]
- Keyboard and mouse only, through input-map actions. No gamepad or touch patterns. [DECIDED]
- Whole-pixel positions and sizes. No blur, soft shadows, sub-pixel lines or rounded web cards.
- UI icons, frames and rarity frames are made in-house by scripts in `tools/`. [DECIDED]
- Fonts: Godot's default is a placeholder. Any replacement needs the owner's approval, an OFL or
  similar licence, and a manifest row and credit.

## Colour

Colours carry meaning. Reuse these; do not add a near-duplicate.

| Role | Hex |
|---|---|
| Strong text / body text / secondary text | `ebe7de` / `d9d4c8` / `a29e95` |
| Action, selected, on | `35d6a9` |
| Panel fill / panel edge / disabled edge | `11141a` / `262a33` / `3a3f4a` |
| Warning message | `ffb04a` |
| Shortfall or loss, as text | `ff8f8f` |
| Destructive button | `ff6b9a` |
| Bits on the mothership | `c9a7ff` |
| Oxygen, life pod pointer | `7fe0ff` |
| Something is waiting for you, quest | `ffd23f` |

- **Reserved:** `e01e2b` is the angered vignette, low oxygen and "over the limit". Magenta is enemy
  fire. Neither is decoration.
- **Rarity** comes only from `Rarity.color()` (`godot/scripts/loot/rarity.gd`) and only marks items.
- Never signal with colour alone: add a word, icon, shape or pattern (the pod's blocked slots use
  red plus stripes or dashes).
- Contrast [PROPOSED]: at least 4.5:1 for text the player must read. On `11141a`, `a29e95` passes at
  6.9; `6f6c66` (3.5) and `e01e2b` (3.9) do not, so keep them for large shapes and marks.

## Type and spacing [PROPOSED]

The scenes now use sixteen different font sizes from 9 to 56. Move to a short scale as screens are touched:

- 12 secondary, 13 body, 16 panel title, 20 or 24 screen title, 44 and up for title and callouts.
- Nothing below 12 in new player-facing UI. If text does not fit at 12, cut words or change layout.
- At most three sizes and two weights of emphasis on one screen.
- Spacing in steps of 4: 4 inside a group, 8 between items, 16 between groups.
- Align numbers right so they compare; keep the unit or icon beside them.
- Click targets at least 24 px high; main buttons 34 or more.

## States

Design each that applies: empty, one item, full, over the limit, longest text, cannot afford,
locked, hover, pressed, selected, disabled, dragging with valid and invalid targets, new or waiting.
Destructive actions confirm, name exactly what is lost, and default to CANCEL.

## Words

Plain and short. Buttons are verbs that name the result (RECYCLE, LAUNCH). Use the game's terms
exactly as DESIGN does: bits, haul, stash, pod, hulk, threat. One term per thing.

## Building

- Shared look goes in `godot/resources/ui/mothership_theme.tres`, using theme type variations
  (`TabButton`, `ModalPanel` exist). Avoid per-node overrides; if two screens need one, it belongs
  in the theme. The title and pod screens do not use the theme yet.
- Reuse `ScreenParts`, `LoadoutCell`, `PodGridView` and `SlotCard` before writing a new part.
- Lay out with containers and anchors so long text cannot overlap. Code-draw only gauges and grids.
- UI scripts display and send signals. Rules and numbers stay in the logic classes and `godot/data/`.
- Keep `.tscn` edits small and name the nodes touched. Static typing; functions under ~40 lines.
- Mouse and keyboard both work: hover, press, Esc backs out, and key hints match the input map.
- Add a cue for each new thing the player does (`ui_select` is the default one) and a test for it.
- HUD elements redraw when their value changes or while animating, not every frame for nothing.
- Update the art bible row, plus the manifest and credits if an asset was added.

## Final check

Look at real rendered images, not the scene file. The screenshot tests are in
`godot/tests/screenshots/` and write to `out/screenshots/`; add the new screen and its hard states.
Follow the owner's current instruction on when to run tests. If nothing was rendered, say so and do
not claim the screen looks right.

1. Squint: is the main action still the first thing you see?
2. Is any text clipped, overlapping, below 12 or low in contrast?
3. Does it hold with the longest text and a full grid?
4. In greyscale, can you still tell the states apart?
5. HUD: is it readable over a full swarm, and on the red Flesh biome?
6. Does it match the approved mockup? List every difference.
7. What can be removed? Remove it.

For a critique, rank findings by harm to the player. For each: what is wrong, why it matters, the
exact change. Give the worst five, not a long list.
