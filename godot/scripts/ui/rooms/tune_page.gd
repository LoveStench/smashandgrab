class_name TunePage
extends Room
## TUNE on the bench (Draft 88): your gear at the left, the piece picked at the
## right. Pick one of its two rolled lines to roll it again and keep either, or the
## third to carry a line over from a piece that is used up. Rules: GearTune.

const COLUMNS := 3
const LIST := Rect2(24, 114, 300, 410)
const PANEL := Rect2(336, 58, 600, 470)
const LINES := 3
const LINE := Rect2(348, 166, 576, 44)
const LINE_STEP := 50.0
const UNDER := Vector2(348, 332)
const DONOR_LINE := Rect2(440, 332, 484, 38)
const GO := Rect2(636, 468, 288, 56)
const KEEP := Rect2(348, 468, 280, 56)
## A new line's buttons do nothing for this long, so the second half of a
## double-click on REROLL never answers for you.
const SETTLE_MS := 350

var settle_ms: int = SETTLE_MS
var line: int = 1
## The new line paid for and not answered yet, or null.
var offered: GearTune.Line
var donor_line: int = 0

var _uid: int = -1
var _donor: int = -1
var _shown: Array[PodSlot] = []
var _tiles: Array[FaceButton] = []
var _lines: Array[FaceButton] = []
var _donor_lines: Array[FaceButton] = []
var _scroll: ScrollContainer
var _grid: Control
var _go: Button
var _keep: FaceButton
var _ask: ConfirmBox
var _offered_at: int = 0
var _rng := RandomNumberGenerator.new()


func build() -> void:
	_rng.randomize()
	_scroll = ScrollContainer.new()
	_scroll.position = LIST.position - Vector2(4, 4)
	_scroll.size = LIST.size + Vector2(8, 8)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	_grid = Control.new()
	_scroll.add_child(_grid)
	for k: int in LINES:
		var box := Rect2(LINE.position + Vector2(0, LINE_STEP * k), LINE.size)
		_lines.append(FaceButton.make(self, box, pick_line.bind(k), _draw_line.bind(k)))
		var under := Rect2(DONOR_LINE.position + Vector2(0, 42.0 * k), DONOR_LINE.size)
		var does: Callable = pick_donor_line.bind(k)
		_donor_lines.append(FaceButton.make(self, under, does, _draw_donor_line.bind(k)))
	_go = yellow("REROLL", GO, act)
	_keep = grey_button("KEEP OLD LINE", KEEP, keep_old)
	_ask = ConfirmBox.new()
	add_child(_ask)
	_ask.confirmed.connect(_use_up)
	_ask.refused.connect(_shut_ask)


## The piece being worked on, or null with no gear at all.
func piece() -> PodSlot:
	return _by_uid(_uid)


## The piece picked to be used up, or null.
func donor() -> PodSlot:
	return _by_uid(_donor) if is_inheriting() else null


func is_inheriting() -> bool:
	return line == screen.catalog.gear.buff_count


func act_button() -> Button:
	return _go


func keep_button() -> Button:
	return _keep


func donor_line_button(k: int) -> Button:
	return _donor_lines[k]


func confirm_box() -> ConfirmBox:
	return _ask


func _by_uid(uid: int) -> PodSlot:
	for each: PodSlot in GearTune.owned(screen.profile, screen.catalog):
		if each.uid == uid:
			return each
	return null


func is_modal_open() -> bool:
	return _ask.visible


## Esc: the question, the new line (you keep the old), then the used-up piece.
func step_back() -> bool:
	if _ask.visible:
		_shut_ask()
	elif offered != null:
		keep_old()
	elif is_inheriting():
		pick_line(1)
	else:
		return false
	return true


## Enter: the yellow button. A question waits for a click: it uses a piece up.
func confirm() -> void:
	if not _ask.visible and _go.visible and not _go.disabled:
		act()


func pick_piece(uid: int) -> void:
	if offered != null:
		return
	screen.play(&"ui_select")
	if is_inheriting():
		_donor = uid
		donor_line = 0
	else:
		_uid = uid
	refresh()


func pick_line(to: int) -> void:
	if offered != null:
		return
	screen.play(&"ui_select")
	line = to
	_donor = -1
	donor_line = 0
	_scroll.scroll_vertical = 0
	refresh()


func pick_donor_line(to: int) -> void:
	screen.play(&"ui_select")
	donor_line = to
	refresh()


## REROLL, TAKE NEW LINE or INHERIT.
func act() -> void:
	if offered != null:
		_take_new()
	elif is_inheriting():
		_ask_first()
	else:
		var made: GearTune.Line = screen.deeds.reroll(piece(), line, _rng)
		if made != null:
			offered = made
			_offered_at = Time.get_ticks_msec()
			refresh()


func _is_settling() -> bool:
	return Time.get_ticks_msec() - _offered_at < settle_ms


func _take_new() -> void:
	if _is_settling():
		return
	var made: GearTune.Line = offered
	offered = null
	screen.deeds.take_line(piece(), line, made)


func keep_old() -> void:
	if offered == null or _is_settling():
		return
	offered = null
	screen.play(&"ui_select")
	refresh()


func _ask_first() -> void:
	var from: PodSlot = donor()
	var to: PodSlot = piece()
	if from == null:
		return
	var words := PackedStringArray([screen.catalog.item(from.item_id).name])
	words.append(_words(from, donor_line))
	if to.buffs.size() > line:
		words.append("Replaces: %s" % _words(to, line))
	screen.play(&"ui_select")
	_ask.ask("USE UP THIS PIECE?", "\n".join(words), "USE IT UP")


## Line `k` of `from`, at the size it would be on the piece worked on.
func _words(from: PodSlot, k: int) -> String:
	var tier: int = screen.catalog.item(_uid_item()).tier
	var rules: GearRules = screen.catalog.gear
	return GearRules.stat_text(
		from.buffs[k],
		rules.buff_amount(from.buffs[k], tier, from.grade_of(k)),
	)


func _uid_item() -> String:
	return piece().item_id


func _shut_ask() -> void:
	screen.play(&"ui_select")
	_ask.hide()


func _use_up() -> void:
	_ask.hide()
	var from: PodSlot = donor()
	_donor = -1
	screen.deeds.inherit(piece(), from, donor_line)


func refresh() -> void:
	_ask.hide()
	var all: Array[PodSlot] = GearTune.owned(screen.profile, screen.catalog)
	if piece() == null:
		_uid = all[0].uid if not all.is_empty() else -1
		offered = null
		line = 1
	_shown = all
	if is_inheriting():
		_shown = all.filter(
			func(each: PodSlot) -> bool:
				return each.uid != _uid,
		)
	_lay_tiles()
	_refresh_buttons()
	redraw_faces()


func _lay_tiles() -> void:
	while _tiles.size() < _shown.size():
		var k: int = _tiles.size()
		var at := Vector2(4, 4) + GearInk.STEP * Vector2(k % COLUMNS, k / COLUMNS)
		var box := Rect2(at, GearInk.TILE)
		_tiles.append(FaceButton.make(_grid, box, _on_tile.bind(k), _draw_tile.bind(k)))
	for k: int in _tiles.size():
		_tiles[k].visible = k < _shown.size()
		if _tiles[k].visible:
			_tiles[k].disabled = offered != null or not _can_pick(_shown[k])
		_tiles[k].queue_redraw()
	var rows: int = ceili(float(_shown.size()) / COLUMNS)
	_grid.custom_minimum_size = Vector2(LIST.size.x, GearInk.STEP.y * rows)


func _can_pick(each: PodSlot) -> bool:
	return not is_inheriting() or GearTune.can_donate(piece(), each, screen.catalog)


func _on_tile(k: int) -> void:
	pick_piece(_shown[k].uid)


func _refresh_buttons() -> void:
	var on: PodSlot = piece()
	var from: PodSlot = donor()
	_go.visible = on != null
	_keep.visible = offered != null
	for k: int in LINES:
		_lines[k].visible = on != null
		_lines[k].disabled = offered != null
		_donor_lines[k].visible = from != null and k < from.buffs.size()
		var able: bool = from != null and GearTune.can_carry(from, k, screen.catalog)
		_donor_lines[k].disabled = not able
		_donor_lines[k].modulate.a = 1.0 if able else 0.35
	if on == null:
		return
	if offered != null:
		_go.text = "TAKE NEW LINE"
		_go.disabled = false
	elif is_inheriting():
		_go.text = "INHERIT"
		_go.disabled = from == null or _price() > screen.profile.bit_pool.bits
	else:
		_go.text = "REROLL"
		_go.disabled = not GearTune.can_reroll(screen.profile, on, line, screen.catalog)


func _price() -> int:
	if is_inheriting():
		return GearTune.inherit_cost(piece(), screen.catalog)
	return GearTune.reroll_cost(piece(), screen.catalog)

# --- Drawing ---


func _draw_tile(it: FaceButton, k: int) -> void:
	if k >= _shown.size():
		return
	var each: PodSlot = _shown[k]
	var on: bool = each.uid == (_donor if is_inheriting() else _uid)
	GearInk.tile(it, each, screen.catalog, screen.profile.gear.has(each), on)


func _plate(it: FaceButton, on: bool) -> void:
	var lit: bool = it.is_hovered() and not it.disabled
	it.draw_rect(it.area(), UiStyle.SEAM if on else UiStyle.PLATE_HOVER if lit else UiStyle.PLATE)
	if on:
		Ink.edge(it, it.area(), UiStyle.BRAND, 4.0)


func _draw_line(it: FaceButton, k: int) -> void:
	var on: PodSlot = piece()
	if on == null:
		return
	_plate(it, k == line)
	if k < on.buffs.size():
		_say_line(it, on.buffs[k], on.grade_of(k), it.area())
	else:
		Ink.say(it, "+", Rect2(16, 0, 40, it.size.y), &"LargeText", UiStyle.MUTE)


func _draw_donor_line(it: FaceButton, k: int) -> void:
	var from: PodSlot = donor()
	if from == null or k >= from.buffs.size():
		return
	_plate(it, k == donor_line)
	_say_line(it, from.buffs[k], from.grade_of(k), it.area())


## A line at the size it has on the piece worked on.
func _say_line(
	on: CanvasItem,
	stat: String,
	grade: int,
	box: Rect2,
	on_paper: bool = false,
) -> void:
	var tier: int = screen.catalog.item(_uid_item()).tier
	var row := Rect2(box.position + Vector2(16, 0), box.size - Vector2(32, 0))
	GearInk.line(on, stat, grade, tier, screen.catalog.gear, row, true, on_paper)


func _draw() -> void:
	draw_rect(PANEL, UiStyle.WELL)
	var on: PodSlot = piece()
	if on == null:
		Ink.say(self, "No gear yet", PANEL, &"LargeText", UiStyle.MUTE, Ink.CENTRE)
		return
	_draw_head(on)
	draw_rect(Rect2(348, 320, 576, 2), UiStyle.SEAM)
	if offered != null:
		var paper := Rect2(UNDER, LINE.size)
		draw_rect(paper, UiStyle.PAPER)
		_say_line(self, offered.stat, offered.grade, paper, true)
		return
	if is_inheriting():
		_draw_donor()
	var poor: bool = _price() > screen.profile.bit_pool.bits
	var ink: Color = UiStyle.WARN_TEXT if poor else UiStyle.BITS
	Ink.bits(self, MothershipScreen.group(_price()), Rect2(352, 480, 200, 32), true, ink)


func _draw_head(on: PodSlot) -> void:
	var item: ItemDef = screen.catalog.item(on.item_id)
	var well := Rect2(348, 70, 120, 84)
	draw_rect(well, UiStyle.SHADOW)
	Ink.item(self, item, screen.catalog, well.get_center(), 4.0)
	Ink.say(self, item.name, Rect2(484, 72, 440, 26), &"TitleM")
	var tint: Color = ItemCard.text_colour(item.tier)
	Ink.say(self, GearInk.type_line(on, screen.catalog), Rect2(484, 100, 440, 20), &"Label", tint)
	var does: String = GearRules.stat_text(item.stat, item.amount)
	Ink.say(self, does, Rect2(484, 124, 440, 20), &"Label", UiStyle.MUTE)


func _draw_donor() -> void:
	var box := Rect2(UNDER, Vector2(84, 84))
	var from: PodSlot = donor()
	draw_rect(box, UiStyle.SHADOW)
	if from != null:
		Ink.item(self, screen.catalog.item(from.item_id), screen.catalog, box.get_center(), 3.0)
		return
	Ink.edge(self, box, UiStyle.MUTE)
	var words := Rect2(448, 332, 476, 84)
	Ink.say(self, "Pick a piece to use up", words, &"Label", UiStyle.PAPER)
