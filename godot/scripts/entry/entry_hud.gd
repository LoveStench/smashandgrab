class_name EntryHud
extends Node2D
## The entry's side panels (D1, Draft 34), left and right of the 3:4 field:
## the hulk and its base threat, the defence pulses left, progress to the
## hulk, the skip hint (D7) and the controls on the left; the raid buffs
## (slots, stacks, what they add) on the right. A slot flashes when its buff
## is replaced or lost. Hidden during the flash, flight and smash-in.
## Placeholder UI drawn in code (mockup: docs/plans/stage-06-plan.html).

const PANEL := Color("0e1016")
const EDGE := Color("262a33")
const HEAD := Color("a29e95")
const PLAIN := Color("d9d4c8")
const MUTE := Color("6f6c66")
const PULSE_ON := Color("ffb04a")
const PULSE_OFF := Color("2a2e38")
const BAR_BACK := Color("1d2028")
const BAR_FILL := Color("35d6a9")
const FLASH_REPLACED := Color(1, 1, 1, 0.35)
const FLASH_LOST := Color(1, 0.42, 0.42, 0.45)
const FLASH_SECONDS := 0.4
const PAD := 16.0
const SLOT_Y := 60.0
const SLOT_STEP := 28.0
const PIP_STEP := 18.0

var level: EntryLevel
var _font: Font = ThemeDB.fallback_font
var _flash: float = 0.0
var _flash_colour := FLASH_REPLACED


func setup(entry_level: EntryLevel) -> void:
	level = entry_level


func note_events(run: EntryRun) -> void:
	for id: StringName in run.events:
		if id == &"buff_replaced":
			_flash = FLASH_SECONDS
			_flash_colour = FLASH_REPLACED
		elif id == &"buff_lost":
			_flash = FLASH_SECONDS
			_flash_colour = FLASH_LOST


func sync(delta: float) -> void:
	_flash = maxf(_flash - delta, 0.0)
	var phase: EntrySequence.Phase = level.sequence.phase
	visible = phase == EntrySequence.Phase.SHMUP or phase == EntrySequence.Phase.WARNING
	queue_redraw()


## The left panel's pulse line, for tests: "DEFENCE PULSES 2/3".
func pulse_text() -> String:
	return "DEFENCE PULSES %d/%d" % [level.run.ship.pulses, level.run.def.pulses]


## The right panel's lines, for tests: the heading, then one per slot.
func buff_lines() -> PackedStringArray:
	var buffs: RunBuffs = level.run.buffs
	var lines := PackedStringArray(["RAID BUFFS %d/%d" % [buffs.slots.size(), buffs.max_slots]])
	lines.append_array(buffs.labels())
	return lines


## Stacks held per slot, oldest first, 0 for an empty slot (tests): how many
## of that row's `max_stacks` symbols are filled.
func filled_pips() -> Array[int]:
	var buffs: RunBuffs = level.run.buffs
	var out: Array[int] = []
	for k: int in buffs.max_slots:
		out.append(buffs.stacks[buffs.slots[k]] if k < buffs.slots.size() else 0)
	return out


## Whole seconds of the shmup left.
func seconds_left() -> int:
	return ceili(maxf(level.run.def.shmup_seconds - level.run.clock, 0.0))


func _draw() -> void:
	var left := Rect2(0, 0, level.field_origin.x, 540)
	var right_x: float = level.field_origin.x + level.def.field_width
	var right := Rect2(right_x, 0, 960.0 - right_x, 540)
	draw_rect(left, PANEL)
	draw_rect(right, PANEL)
	draw_rect(Rect2(left.end.x - 2, 0, 2, 540), EDGE)
	draw_rect(Rect2(right_x, 0, 2, 540), EDGE)
	_draw_left()
	_draw_right(right_x + PAD)


func _draw_left() -> void:
	var hulk_name: String = level.hulk.name.to_upper() if level.hulk != null else "TEST HULK"
	var hulk: HulkDef = level.hulk if level.hulk != null else HulkDef.new()
	_text(Vector2(PAD, 30), "ENTRY · %s" % hulk_name, 15, HEAD)
	_text(Vector2(PAD, 50), hulk.difficulty.name.to_upper(), 13, hulk.difficulty.tint())
	_text(Vector2(PAD, 94), "DEFENCE PULSES", 15, HEAD)
	for k: int in level.def.pulses:
		var colour: Color = PULSE_ON if k < level.run.ship.pulses else PULSE_OFF
		draw_circle(Vector2(PAD + 8 + k * 22, 114), 7.0, colour)
	_text(Vector2(PAD, 142), "go off on their own when you're hit", 11, MUTE)
	_text(Vector2(PAD, 186), "TO THE HULK", 15, HEAD)
	var share: float = clampf(level.run.clock / level.def.shmup_seconds, 0.0, 1.0)
	draw_rect(Rect2(PAD, 196, 240, 8), BAR_BACK)
	draw_rect(Rect2(PAD, 196, 240 * share, 8), BAR_FILL)
	_text(Vector2(PAD, 222), "%d s" % seconds_left(), 11, MUTE)
	if level.skip_allowed:
		_draw_skip()
	_text(Vector2(PAD, 506), "WASD move · LMB spread", 11, MUTE)
	_text(Vector2(PAD, 522), "RMB laser (slow) · Esc pause", 11, MUTE)


func _draw_skip() -> void:
	_text(Vector2(PAD, 452), "Hold SPACE to skip (no buffs)", 11, PLAIN)
	var share: float = clampf(level.skip_held / level.def.skip_hold_seconds, 0.0, 1.0)
	draw_rect(Rect2(PAD, 460, 240, 4), BAR_BACK)
	draw_rect(Rect2(PAD, 460, 240 * share, 4), PULSE_ON)


func _draw_right(x: float) -> void:
	var lines: PackedStringArray = buff_lines()
	_text(Vector2(x, 30), lines[0], 15, HEAD)
	var buffs: RunBuffs = level.run.buffs
	var filled: Array[int] = filled_pips()
	for k: int in buffs.max_slots:
		var y: float = SLOT_Y + k * SLOT_STEP
		var text_x: float = x + 8.0 + PIP_STEP * buffs.max_stacks
		if k < buffs.slots.size():
			var colour := Color(buffs.buff_def(buffs.slots[k]).colour)
			_pips(Vector2(x + 8, y - 5), colour, filled[k], buffs.max_stacks)
			_text(Vector2(text_x, y), lines[k + 1], 13, PLAIN)
		else:
			_pips(Vector2(x + 8, y - 5), MUTE, 0, buffs.max_stacks)
			_text(Vector2(text_x, y), "empty slot", 13, MUTE)
	if _flash > 0.0:
		var colour := _flash_colour
		colour.a *= _flash / FLASH_SECONDS
		draw_rect(Rect2(x - 6, SLOT_Y - 18, 250, SLOT_STEP * buffs.max_slots + 4), colour)
	_text(Vector2(x, SLOT_Y + SLOT_STEP * buffs.max_slots + 6), "last the whole raid", 11, MUTE)


## One buff's row of symbols: `filled` solid, the rest of `total` outlines, so
## how far it is from its maximum shows at a glance (owner, Draft 36).
func _pips(at: Vector2, colour: Color, filled: int, total: int) -> void:
	for k: int in total:
		var dim := colour
		dim.a = 0.45
		_diamond(at + Vector2(PIP_STEP * k, 0), colour if k < filled else dim, k < filled)


func _diamond(centre: Vector2, colour: Color, solid: bool) -> void:
	var points := PackedVector2Array(
		[
			centre + Vector2(0, -7),
			centre + Vector2(7, 0),
			centre + Vector2(0, 7),
			centre + Vector2(-7, 0),
		],
	)
	if solid:
		draw_colored_polygon(points, colour)
	else:
		draw_polyline(points + PackedVector2Array([points[0]]), colour, 1.5)


func _text(at: Vector2, text: String, size: int, colour: Color) -> void:
	draw_string(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, colour)
