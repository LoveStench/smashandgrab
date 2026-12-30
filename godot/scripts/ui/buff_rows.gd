class_name BuffRows
extends Control
## What makes you stronger this raid (art bible hud_buffs; Draft 101): a column
## under the status plate, one row each, with the total it gives you now and a pip
## for every one you hold. What you find, then what you bought at the cannon, then
## the power-ups you picked. Taking one lights and nudges its row, so nothing has to
## be written across the middle of the screen.

enum Group {
	FOUND,
	BOUGHT,
	PICKED,
}

const ROW := 18.0
const DOT := Rect2(0, 4, 8, 8)
const TEXT_X := 14.0
const BASELINE := 14.0
const PIP := Vector2(5, 8)
const PIP_GAP := 2.0
const LIT_SECONDS := 1.2
const NUDGE_SECONDS := 0.15
const NUDGE := 8.0
const BOUGHT_HEAD := "RUN START"


class Row:
	extends RefCounted
	var words: String = ""
	var colour: Color = UiStyle.PAPER
	## How many are held, of `most`; no pips with a `most` of 1 or less.
	var count: int = 1
	var most: int = 0
	var lit: float = 0.0


	static func make(line: String, ink: Color, held: int = 1, cap: int = 0) -> Row:
		var made := Row.new()
		made.words = line
		made.colour = ink
		made.count = held
		made.most = cap
		return made


var _groups: Array[Array] = [[], [], []]


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Rows for the buffs held, oldest first.
static func of_buffs(held: RunBuffs) -> Array[Row]:
	var made: Array[Row] = []
	for id: String in held.slots:
		var def: BuffDef = held.buff_def(id)
		var count: int = held.stacks[id]
		made.append(Row.make(def.label(count), Color(def.colour), count, held.max_stacks))
	return made


static func of_picks(held: RunPicks) -> Array[Row]:
	var made: Array[Row] = []
	for pick: PickDef in held.taken():
		made.append(Row.make(pick.name, UiStyle.BRAND, held.held(pick.id), PickDef.MOST))
	return made


static func of_words(lines: PackedStringArray, colour: Color) -> Array[Row]:
	var made: Array[Row] = []
	for line: String in lines:
		made.append(Row.make(line, colour))
	return made


## New rows for `group`; one that is new or has grown lights up.
func show_rows(group: Group, rows: Array[Row]) -> void:
	for row: Row in rows:
		var before: Row = _same(group, row)
		if before == null or before.count < row.count:
			row.lit = LIT_SECONDS
		else:
			row.lit = before.lit
	_groups[group] = rows
	queue_redraw()


func rows(group: Group) -> Array:
	return _groups[group]


## The row's place on the list does not matter: it is known by its first word, since
## its number changes as it stacks.
func _same(group: Group, row: Row) -> Row:
	for old: Row in _groups[group]:
		if _name_of(old) == _name_of(row):
			return old
	return null


static func _name_of(row: Row) -> String:
	return row.words.get_slice(" +", 0)


func _process(delta: float) -> void:
	for group: Array in _groups:
		for row: Row in group:
			if row.lit > 0.0:
				row.lit = maxf(row.lit - delta, 0.0)
				queue_redraw()


func _draw() -> void:
	var y: float = 0.0
	for group: int in _groups.size():
		if group == Group.BOUGHT and not _groups[group].is_empty():
			HudParts.words(self, Vector2(0, y + BASELINE), BOUGHT_HEAD, UiStyle.MUTE)
			y += ROW
		for row: Row in _groups[group]:
			_draw_row(row, y)
			y += ROW


func _draw_row(row: Row, y: float) -> void:
	var since: float = LIT_SECONDS - row.lit
	var x: float = 0.0
	if row.lit > 0.0:
		x = roundf(NUDGE * maxf(1.0 - since / NUDGE_SECONDS, 0.0))
	var on: bool = row.lit > 0.0
	var dot := Rect2(DOT.position + Vector2(x, y), DOT.size)
	draw_rect(dot.grow(2.0), UiStyle.INK)
	draw_rect(dot, row.colour)
	var ink: Color = Color.WHITE if on else row.colour.lightened(0.35)
	HudParts.words(self, Vector2(x + TEXT_X, y + BASELINE), row.words, ink)
	if row.most <= 1:
		return
	var from: float = x + TEXT_X + ceilf(HudParts.wide(row.words)) + 8.0
	for k: int in row.most:
		var pip := Rect2(Vector2(from + k * (PIP.x + PIP_GAP), y + DOT.position.y), PIP)
		draw_rect(pip.grow(1.0), UiStyle.INK)
		draw_rect(pip, ink if k < row.count else HudParts.STEEL_DARK)
