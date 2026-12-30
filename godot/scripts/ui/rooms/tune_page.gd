class_name TunePage
extends BenchPage
## TUNE at the bench (Draft 88): pick a piece, then one of its lines. The first two
## are rerolled for bits: the new line comes up beside the old and you keep either.
## The third is inherited: pick a piece to use up, and which of its lines to carry
## over. Rules: GearTuning.

const COLUMNS := 3
const GRID := Rect2(24, 114, 292, 336)
const LINES := Rect2(334, 160, 290, 66)
const LINE_STEP := 70.0
const NEW_LINE := Rect2(334, 376, 290, 70)
const DONOR_LINES := Rect2(646, 222, 282, 62)
const DONOR_STEP := 65.0
const MOST_LINES := 3

var _picked: int = 0
var _line: int = 0
var _donor: int = 0
var _donor_line: int = 0
## What the last reroll made, until you choose; null for none.
var _rolled: GearLine
var _shown: Array[PodSlot] = []
var _tiles: Array[FaceButton] = []
var _lines: Array[FaceButton] = []
var _donor_lines: Array[FaceButton] = []
var _scroll: ScrollContainer
var _grid: Control
var _go: Button
var _keep: Button
var _confirm: ConfirmBox


func build() -> void:
	_scroll = ScrollContainer.new()
	_scroll.position = GRID.position - Vector2(4, 4)
	_scroll.size = GRID.size + Vector2(14, 8)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	_grid = Control.new()
	_scroll.add_child(_grid)
	for k: int in MOST_LINES:
		var box := Rect2(LINES.position + Vector2(0, LINE_STEP * k), LINES.size)
		_lines.append(FaceButton.make(self, box, pick_line.bind(k), _draw_line.bind(k)))
		box = Rect2(DONOR_LINES.position + Vector2(0, DONOR_STEP * k), DONOR_LINES.size)
		var does: Callable = pick_donor_line.bind(k)
		_donor_lines.append(FaceButton.make(self, box, does, _draw_donor_line.bind(k)))
	_go = yellow("REROLL", Rect2(638, 466, 298, 56), act, 24)
	_keep = ScreenParts.button(self, "KEEP OLD", keep_old)
	_keep.position = Vector2(638, 466)
	_keep.size = Vector2(134, 56)
	_confirm = ConfirmBox.new()
	add_child(_confirm)
	_confirm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_confirm.confirmed.connect(_use_up)
	_confirm.refused.connect(_close_confirm)


## The piece on the bench, or null when you own no gear.
func piece() -> PodSlot:
	return GearTuning.find(screen.profile, _picked, screen.catalog)


func donor() -> PodSlot:
	return GearTuning.find(screen.profile, _donor, screen.catalog)


func rolled() -> GearLine:
	return _rolled


func act_button() -> Button:
	return _go


func keep_button() -> Button:
	return _keep


func confirm_box() -> ConfirmBox:
	return _confirm


func line_button(k: int) -> Button:
	return _lines[k]


func donor_line_button(k: int) -> Button:
	return _donor_lines[k]


func tile(uid: int) -> FaceButton:
	for k: int in _shown.size():
		if _shown[k].uid == uid:
			return _tiles[k]
	return null


func is_modal_open() -> bool:
	return _confirm.visible


func step_back() -> bool:
	if _confirm.visible:
		_close_confirm()
	elif _rolled != null:
		keep_old()
	elif _is_inheriting():
		pick_line(0)
	else:
		return false
	return true


func confirm() -> void:
	if not _confirm.visible and not _go.disabled:
		act()


## Leaves nothing half done: an unanswered reroll keeps the old line.
func leave() -> void:
	_rolled = null
	_donor = 0
	_line = 0
	_confirm.hide()


## Puts a piece on the bench; while inheriting, picks the one to use up.
func pick(uid: int) -> void:
	screen.play(&"ui_select")
	_rolled = null
	if _is_inheriting():
		_donor = uid
		# Its build line, the one worth carrying, if it has one.
		_donor_line = mini(1, donor().buffs.size() - 1)
	else:
		_picked = uid
	refresh()


func pick_line(k: int) -> void:
	screen.play(&"ui_select")
	_rolled = null
	_donor = 0
	_line = k
	_scroll.scroll_vertical = 0
	refresh()


func pick_donor_line(k: int) -> void:
	screen.play(&"ui_select")
	_donor_line = k
	refresh()


func _is_inheriting() -> bool:
	return _line >= screen.catalog.gear.buff_count


func refresh() -> void:
	if piece() == null:
		var all: Array[PodSlot] = GearTuning.pieces(screen.profile, screen.catalog)
		_picked = all[0].uid if not all.is_empty() else 0
		leave()
	_shown = GearTuning.pieces(screen.profile, screen.catalog)
	if _is_inheriting():
		var on: PodSlot = piece()
		_shown = _shown.filter(
			func(each: PodSlot) -> bool:
				return each != on,
		)
	_lay_tiles()
	_refresh_buttons()
	redraw_faces()


func _lay_tiles() -> void:
	while _tiles.size() < _shown.size():
		var k: int = _tiles.size()
		var at := Vector2(4, 4) + STEP * Vector2(k % COLUMNS, k / COLUMNS)
		_tiles.append(FaceButton.make(_grid, Rect2(at, TILE), _on_tile.bind(k), _draw_tile.bind(k)))
	for k: int in _tiles.size():
		_tiles[k].visible = k < _shown.size()
		_tiles[k].disabled = k < _shown.size() and _is_dim(_shown[k])
		_tiles[k].queue_redraw()
	var rows: int = ceili(float(_shown.size()) / COLUMNS)
	_grid.custom_minimum_size = Vector2(GRID.size.x, STEP.y * rows)


func _refresh_buttons() -> void:
	var on: PodSlot = piece()
	var from: PodSlot = donor()
	for k: int in MOST_LINES:
		_lines[k].visible = on != null
		_donor_lines[k].visible = from != null and k < from.buffs.size()
	_keep.visible = _rolled != null
	_go.visible = on != null
	_go.position.x = 780.0 if _rolled != null else 638.0
	_go.size.x = 156.0 if _rolled != null else 298.0
	if _rolled != null:
		_go.text = "TAKE NEW"
		_go.disabled = false
	elif _is_inheriting():
		_go.text = "INHERIT"
		_go.disabled = not GearTuning.can_inherit(
			screen.profile,
			on,
			from,
			_donor_line,
			screen.catalog,
			bench_def(),
		)
	else:
		_go.text = "REROLL"
		_go.disabled = not GearTuning.can_reroll(
			screen.profile,
			on,
			_line,
			screen.catalog,
			bench_def(),
		)


func _is_dim(each: PodSlot) -> bool:
	return _is_inheriting() and not GearTuning.can_give(each, piece(), screen.catalog)


func _on_tile(k: int) -> void:
	pick(_shown[k].uid)


## REROLL, TAKE NEW, or INHERIT, which asks first.
func act() -> void:
	if _rolled != null:
		var new: GearLine = _rolled
		_rolled = null
		screen.deeds.take_line(piece(), _line, new)
	elif _is_inheriting():
		_ask()
	else:
		# Set before the deed redraws the page.
		screen.deeds.reroll(
			piece(),
			_line,
			func(new: GearLine) -> void:
				_rolled = new,
		)


func keep_old() -> void:
	screen.play(&"ui_select")
	_rolled = null
	refresh()


func _ask() -> void:
	var from: PodSlot = donor()
	var rules: GearRules = screen.catalog.gear
	var tier: int = item_of(piece()).tier
	var words: String = "%s is gone for good." % item_of(from).name
	words += "\n%s" % LineFace.words(GearLine.of(from, _donor_line), tier, rules)
	var old: GearLine = GearLine.of(piece(), rules.buff_count)
	if old != null:
		words += "\nreplaces %s" % LineFace.words(old, tier, rules)
	_confirm.ask("USE UP THIS PIECE?", words, "USE IT UP")
	screen.play(&"ui_select")


func _close_confirm() -> void:
	screen.play(&"ui_select")
	_confirm.hide()


func _use_up() -> void:
	_confirm.hide()
	var from: PodSlot = donor()
	_donor = 0
	screen.deeds.inherit(piece(), from, _donor_line)

# --- Drawing ---


func _draw_tile(it: FaceButton, k: int) -> void:
	if k < _shown.size():
		var each: PodSlot = _shown[k]
		var chosen: int = _donor if _is_inheriting() else _picked
		draw_piece(it, each, each.uid == chosen, _is_dim(each))


func _draw_line(it: FaceButton, k: int) -> void:
	_draw_choice(it, GearLine.of(piece(), k), k == _line)


## At the size it would have on the piece it goes to.
func _draw_donor_line(it: FaceButton, k: int) -> void:
	_draw_choice(it, GearLine.of(donor(), k), k == _donor_line)


func _draw_choice(it: FaceButton, line: GearLine, on: bool) -> void:
	var plain: Color = UiStyle.PLATE_HOVER if it.is_hovered() else UiStyle.PLATE
	it.draw_rect(it.area(), UiStyle.SEAM if on else plain)
	if line != null and piece() != null:
		LineFace.draw(it, line, item_of(piece()).tier, screen.catalog.gear, it.area())
	else:
		Ink.say(it, "+", it.area(), &"LargeText", UiStyle.MUTE, Ink.CENTRE)
	if on:
		Ink.edge(it, it.area(), UiStyle.BRAND, 4.0)


func _draw() -> void:
	var on: PodSlot = piece()
	if on == null:
		Ink.say(self, "No gear yet", Rect2(GRID.position, Vector2(290, 30)), &"LargeText")
		return
	_draw_name(on)
	if _rolled != null:
		draw_rect(NEW_LINE, UiStyle.PAPER)
		LineFace.draw(self, _rolled, item_of(on).tier, screen.catalog.gear, NEW_LINE, true)
	var tier: int = item_of(on).tier
	var price := Rect2(654, 420, 266, 28)
	if not _is_inheriting():
		draw_head(on)
		draw_price(bench_def().reroll_price(tier), price)
		return
	_draw_donor()
	draw_price(bench_def().inherit_price(tier), price)


## Whose lines these are, over them.
func _draw_name(on: PodSlot) -> void:
	var item: ItemDef = item_of(on)
	Ink.item(self, item, screen.catalog, Vector2(354, 134), 2.0)
	Ink.say(self, item.name, Rect2(384, 114, 240, 22), &"TitleS")
	var kind: String = ItemStats.type_line(item)
	Ink.say(self, kind, Rect2(384, 136, 240, 18), &"Label", ItemCard.text_colour(item.tier))


func _draw_donor() -> void:
	var from: PodSlot = donor()
	var well := Rect2(PANEL.position + Vector2(16, 16), Vector2(266, 88))
	if from == null:
		draw_empty(self, Rect2(well.get_center() - Vector2(40, 40), Vector2(80, 80)))
		var words := Rect2(654, 176, 266, 28)
		Ink.say(self, "Pick a piece to use up", words, &"Label", UiStyle.PAPER, Ink.CENTRE)
		return
	draw_rect(well, UiStyle.SHADOW)
	Ink.item(self, item_of(from), screen.catalog, well.get_center(), 4.0)
	Ink.say(self, item_of(from).name, Rect2(654, 176, 266, 22), &"TitleS")
	var tint: Color = ItemCard.text_colour(item_of(from).tier)
	var kind: String = ItemStats.type_line(item_of(from))
	Ink.say(self, kind, Rect2(654, 200, 266, 18), &"Label", tint)
