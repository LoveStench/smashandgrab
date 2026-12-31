# UI design system: Bargain Brethren

How every player-facing screen looks and behaves. The direction is the owner's (DESIGN §12, "UI look and feel"); the look was approved on 2026-12-27 from `docs/plans/style-board-1.html`. Details here that the board does not show are Claude's calls and tagged [PROPOSED].

**Changed in Draft 96** (owner, 2026-12-30, `docs/plans/title-and-deck-look.html`): the company is a background joke now. Its signs are worn steel, not yellow, and nothing of it is lit. The altar, the rift and the hulks carry the look.

**The idea.** A discount supermarket company made the ship's machines. Its design is loud, simple and badly out of place. The company is gone; the crew has kept the machines running for decades with tape and a marker pen. **The company's design is bold. The crew's repairs are rough. The information is always clean.**

See it working: open `godot/scenes/dev/ui_gallery.tscn` and press F6.

## 1. Three voices

Everything on a screen is one of these. If it is none of them, it probably should not be there.

| Voice | Looks like | Says | Never |
|---|---|---|---|
| Company | Worn steel signs, faded paint, Bungee capitals | Names, prices, actions, big events. Always polite; it does not know it is funny | Apologises, swears or explains the lore |
| Paper | Cream tickets and receipts, ink text | Facts: names, numbers, comparisons, totals | Jokes, except an item's own flavour line and one line at the foot of a receipt |
| Crew | Tape and marker | Jokes and warnings, rude and short, no strong swearing | Anything the player needs in order to play |

At most two pieces of tape on a screen, on edges, signs and empty space. Never over a list, a number or a button. No tape and no jokes in the raid HUD. There is no mascot.

## 2. Colour

Values live in `UiStyle` (`godot/scripts/ui/style/ui_style.gd`). Use the constant, never the hex.

| Constant | Hex | Only for |
|---|---|---|
| `BRAND` | `ffd60a` | The main button and the picked item. |
| `STEEL` | `5b6068` | The plate a screen's name stands on (`Steel.plate`), with `PAPER` letters |
| `BONE` | `d8cdb4` | The open tab, with `INK` letters |
| `INK` | `14120f` | Text on yellow, paper, tape and accents |
| `PAPER` | `f1e8d2` | Tickets and receipts; main text on dark |
| `TAPE` | `cdbd92` | Crew notes |
| `HULL` / `PLATE` / `WELL` | `1b1e21` / `262a2e` / `17191c` | Screen, panels, item slots |
| `SEAM` | `3d4449` | Edges |
| `MUTE` | `a9a59b` | Second text on dark |
| `PAPER_MUTE` | `4a453a` | Second text on paper |
| `WARN_TEXT` | `ff8f8f` | A reason, a loss or a price you cannot pay, as text |
| `DANGER` | `e01e2b` | Over the limit, the horde, low oxygen. Large shapes only: too dark for small text |
| `QUEST` | `35d6a9` | Quests and quest items, and nothing else |
| `BITS` | `c9a7ff` | The player's own bits |

- **The track corner.** A part the player is saving up for has a yellow corner on its slot (Draft 67), and nothing else has one.
- **Yellow is scarce.** On a menu: one main button and the picked items. Where many buttons do the same thing (TAKE on the quest board), only the one you point at is yellow. If a screen has more, something is shouting for no reason.
- **A second way out is grey** (`ActionButton.quiet`, note in the theme type `QuietNote`), so the main button keeps the yellow. A note that warns turns red (`ActionButton.warns`), and the button still works.
- **In the raid, yellow belongs to the player's bullets** and to the prize you are after. The brand does not show there.
- Rarity comes only from `Rarity.color()`, and magenta is only enemy fire.
- **Never colour alone** [DECIDED]: add a shape, word, mark or pattern.
- Text needs 4.5:1 contrast. The unit test holds the pairs to it.

- **Teal means a quest, nowhere else.** In the raid, bulkheads and minimap doors are cream so they never look like one [PROPOSED]. A price you cannot pay is `WARN_TEXT`.

## 3. Type

Pixels only: no smoothing. The two Jersey fonts have one true size each; any other size breaks their pixels.

| Theme type | Font and size | For |
|---|---|---|
| `Label` | Jersey 10, 16 | All normal text. Nothing is smaller |
| `LargeText` | Jersey 15, 27 | The one fact that matters in a panel |
| `TitleS` / `TitleM` / `TitleL` / `TitleXL` | Bungee 14 / 20 / 28 / 40 | Panel titles and buttons / main button / signs / callouts and big totals |
| `TapeText` | Permanent Marker 16 | Tape only |
| `AltarTitle` | Jacquard 24, 43 | The altar only |

- Bungee has capitals only. Never use it for a sentence.
- At most three sizes on a screen, not counting tape.
- Numbers align right, with the unit beside them.
- The fonts have no symbols such as ticks, arrows or squares, and no system fallback. Draw marks; do not type them.

## 4. Space and layout

- The page is 960x540 with a 12 px edge. Gaps: 4 inside a group, 8 between items, 16 between groups.
- Whole pixels only. Square corners; paper may have cut corners.
- **Slant only the company's signs**, always the same way (10 px). Lists, grids and buttons are square and level. Only tape is rotated, by 4 degrees at most.
- **Light** [Draft 96]: in space scenes the rift lights things violet (on the title only the O of the name does, Draft 97); on the ship candles light them orange. Both are stepped and dithered, baked into the picture by `glow` in `tools/blender/frontend.py`.
- Reading order on every menu: the sign at the top left says where you are, the work is in the middle, the main button is at the lower or middle right. On the mothership the header names the place and the foot has the yellow button.
- The player's bits are always top right, in `BITS`.

## 5. Parts

| Part | Use | Rules |
|---|---|---|
| `CompanySign` | Names a screen, or a department with its aisle number and accent | One a screen |
| `ActionButton` | The main action | One a screen. `block("Recycle 2 more")` greys it and prints the reason on it |
| `Button` | Every other action | Plate grey |
| `DangerButton` | Destroys something | Hazard stripes. Always asks first, names what is lost, and defaults to CANCEL |
| `TabButton` | Tabs and filters | The open one is bone |
| `TabSmall` | Small switches: page buttons, - and +, key buttons | `TabButton` in plain text with a low height |
| `PriceBurst` | A price. No screen uses it now | One on a menu |
| `TapeNote` | The crew | §1 |
| `TicketPanel` | The paper an item ticket is on | It covers nothing you are choosing between |
| `ReceiptPanel` | A sum the player is about to agree to | Rows, a line, then the total in `TitleL` |
| `Receipt` | The receipt with its heading, rows and total drawn for you | `show_sum` puts it up, `print_sum` prints it. The paper is as long as its lines |
| `ItemCard` | The item ticket: icon, name, type and rarity, numbers, effects, worth | `show_item(thing, catalog, worn, worth)`. **About the item only**: never whether you need it, own it or can make it. With `worn` it shows better and worse |
| `FaceButton` | A button that draws its own face: shop tiles, cartridges, notices, places on the deck | Give it the drawing; it has hover, press, focus and the cue |
| `Ink` | Writes text and icons in `_draw`: `say`, `wrap`, `icon`, `wide` | Use it in place of a font call, so sizes and cutting off are the same everywhere |
| `UiIcons` | The 12 px interface icons (`ui_icons.png`) | An icon in place of a word where the player sees it often |
| `RoomHeader` | The 46 px header of a place: back, sign, "i", the six places, bits | The same everywhere on the mothership, the altar too |
| `HowTo` | What "i" opens: three pictures with a few words each | Never opens by itself |
| `KindFilter` | ALL and one button for each item shape | The screen shows the name of the one picked |
| `ConfirmBox` | "Are you sure?" | The screen that opens it owns the keys |
| `SaleBox` | The list and total before a sale | CANCEL is the default |
| `LevelBar` | A setting from 0 to 100 | Ten blocks, click or drag, or - and + |
| `KeyFocus` | The arrow keys on any menu | A cream frame that goes to the nearest thing it can press that way and scrolls to it. Point it at a screen's root; do not write arrow keys for one list |
| `HullBackdrop` | Behind every menu | Department patterns stay under 15% |
| `WorldTag` | A price or a key to press, on something in the raid | The key is ink on a cream block |
| `StoneButton` / `StoneTab` / `StonePanel` | The altar only | |
| `ScreenParts` | Labels, chips, cards and buttons for lists built in code | `paint_choice` marks the button the keys are on: yellow and a ">". Mothership screens use `KeyFocus` instead |
| `PanelContainer` / `HullPanel` / `WellPanel` | Groups / dialogs / grids | Use space before you use another panel |

**Item slots** (40 px) show the icon, the rarity shape and the count, nothing else. States: empty is a dark well; picked is a yellow edge with a tick; over the limit is a red dashed edge with a "!"; blocked is red stripes. Item shapes stay as `ItemLook` has them.

**Buttons** stand 4 px off the screen and drop 4 px when pressed.

**A person talks** (`TalkBox`, Draft 94): close-up at the left, paper with their name and one or two short lines, one yellow button. You never pick an answer.

**A lesson** (`LessonMask`, Draft 94): dark over everything but one part, a yellow line round it, a small box with a face. One lesson, one press. Never put two in a row on the same part. It uses the real control (a double-click where the game wants one), the whole head shows, and it leads on to the next step until the thing is done (Draft 101).

## 6. Departments

The mothership is places, not people (Draft 70). A character's accent marks what is theirs: their department in the SHOP and their paper on the bounty board. The sign, texture and tape below are for art that shows them later; no screen uses them now.

| Character | Sign | Accent | Texture | Tape |
|---|---|---|---|---|
| Chief Engineer Lee | Aisle 1, HARDWARE | `7fa3b5` | Tread plate | "Lee. knock first." |
| Mabel Brasswell | Aisle 2, HOME & GARDEN | `b9804f` | Pegboard | "guns" |
| The Good Doctor | Aisle 3, MEAT COUNTER | `e2a59b` | Tiles | "the Doctor is IN" |
| Bay Boss Gideon | Aisle 4, TROLLEY RETURN | `97a562` | Chevrons | "mind the trolley" |

**Mother Umbra and the altar** have no aisle, yellow, burst, price tag, tape or joke; only the header above it is the company's. Stone, wax and dried blood; Jacquard for her words; slow light. Costs are still plain numbers in `Label`, because the player must read them. The company never went in there.

## 7. Raid HUD

Approved from `docs/plans/raid-hud.html` (Draft 98). Everything is one of three plain parts, from `HudParts`:

- **Plate** (theme type `HudPlate`): dark, in a black edge and a thin steel frame. Health and oxygen, bits and haul, the guns, messages, the life pod.
- **Bar:** health, oxygen, the pod's countdown. The horde's bar is the same thing standing up.
- **Arrow:** one bold notched shape with a black edge, never in a box. Red for a wave (three together), cyan for the pod, yellow for a prize, teal for a bounty's item. The pod, prize and bounty are 20x18 and stand at the edge of the screen on the side of the exit to take, with plain coloured words beside them.

One font: Jersey 10 at 16, 32 and 48 px. Shape and fill first, digits second. Nothing covers the middle of the screen. The one thing laid over it is the minimap, if the player asks for it with Tab: a see-through line and no plate (`Minimap`, Draft 102). The company has no place here: no yellow star, no lights, no paper.

**One thing has a face:** the flat icon of a burning alien skull on the horde's bar. Its fire runs from cool to hot, and it is angrier at each rank. The bar, the letter of the rank you are in, LOOT X2 and the messages all take the fire's colour (`RaidPalette.RANKS`, `RANK_TEXT`). Only the skull burns.

**Buffs** (`BuffRows`, Draft 101) are a column under the status plate: the total, and a pip for each one held. Taking one lights its row; it is never written across the middle.

There are two messages: THE HORDE IS ANGRY with ALL LOOT X2, at the top centre, and rare or better loot, to the right of it. Each lasts under a second, never stops play and never takes input. They never show at once: the later one waits, and loot gives way to the horde. **Enemy fire always draws on top** [PROPOSED].

The red edge of the screen only ever means a pod is set off.

## 8. Movement

Things slap on and stop dead. Nothing bounces, floats or fades slowly. `UiMotion` has both moves.

| Moment | Move | Time |
|---|---|---|
| Open a screen or tab | The sign slaps in from the left; everything else is already there | 0.12 s |
| Point at an item | The ticket swaps at once | 0 s |
| Press a button | Drops 4 px | at once |
| A total or a price burst appears | Stamps down from 1.4x | 0.12 s |
| Recycle | The receipt prints line by line, then the total stamps; a click skips it | 0.05 s a line, 0.6 s at most |
| Rank up, rare loot | Stamps, holds, goes | 0.9 s |
| Altar | Light only | 1 s or more |

Input always works during a movement. Something the player does often never makes them wait.

## 9. Sound [PROPOSED]

The machines are old shop equipment: a till bell for a sale, a label gun for picking, a rubber stamp for totals, a dull buzzer for "no", a fluorescent hum behind the menus. The altar has none of these. Each new cue follows the audio bible.

## 10. Words

- **No text that explains** [DECIDED, owner, Draft 70]. Players do not read it. If a screen needs a sentence to be understood, change the screen; what is left goes behind the "i".
- **Company:** cheerful, formal, exact. "Thank you for shopping with us." "No refunds. No survivors. Keep this receipt."
- **Crew:** short, tired, lower case. "till sticks. hit it." "do NOT feed it"
- Buttons are verbs that name the result: RECYCLE, LAUNCH. Never a joke on a button.
- A blocked action says what to do, not only what is wrong: "Recycle 2 more".
- One joke in view at a time, besides an item's flavour line. A joke seen on every run has to be very short.

## 11. Building with it

1. `brethren_theme.tres` is the project's theme, so every Control has it; use the theme types above. No colour, font or size overrides in a scene; if two screens need something new, it goes in the system. A Node2D has no theme: use `WorldTag` or `UiStyle.font()`.
2. The theme and fonts are generated. Change `UiStyle` or `tools/gen_ui_theme.gd`, then run `& $env:GODOT_BIN --headless --path godot -s ..\tools\gen_ui_theme.gd`.
3. Add any new part to the gallery and to §5.
4. Every screen uses this look since Draft 63. A new screen, or a new layout for an old one, starts with a mockup. In a raid, `RaidCallouts` does all the shouting, and it is a node of the level under `EnemyShots`, not of the HUD.
5. Hold a texture in a variable, never `load` it inside `_draw`: it is freed before it is shown.
