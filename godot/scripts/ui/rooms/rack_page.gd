class_name RackPage
extends BenchPage
## FABRICATOR at the bench (Draft 88): a bay for each place you wear gear. Lock a
## piece in and make copies of it; a tick says you have one. WHOLE SET makes one of
## each you have none of, in one press. Rules: Fabricator.

const BAYS := GearRules.WORN_SLOTS
## WHOLE SET is picked like a bay.
const SET := BAYS
const COLUMNS := 4
const BAY := Rect2(24, 114, 142, 124)
const BAY_STEP := Vector2(150, 130)
const SET_BOX := Rect2(24, 374, 592, 78)
const CHOICE_WIDE := 258.0
const CHOICE_HEAD := 46.0
const CHOICE_GAP := 6.0
const LIST := Rect2(650, 104, 278, 344)

var _bay: int = SET
var _bays: Array[FaceButton] = []
var _choices: Array[PodSlot] = []
var _choice_tiles: Array[FaceButton] = []
var _scroll: ScrollContainer
var _list: Control
var _go: Button
var _out: Button


func build() -> void:
	for k: int in BAYS:
		var at: Vector2 = BAY.position + BAY_STEP * Vector2(k % COLUMNS, k / COLUMNS)
		var box := Rect2(at, BAY.size)
		_bays.append(FaceButton.make(self, box, pick_bay.bind(k), _draw_bay.bind(k)))
	_bays.append(FaceButton.make(self, SET_BOX, pick_bay.bind(SET), _draw_set))
	_scroll = ScrollContainer.new()
	_scroll.position = LIST.position
	_scroll.size = LIST.size
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	_list = Control.new()
	_scroll.add_child(_list)
	_go = yellow("FABRICATE", Rect2(638, 466, 182, 56), act)
	_out = ScreenParts.button(self, "TAKE OUT", take_out)
	_out.position = Vector2(828, 466)
	_out.size = Vector2(108, 56)


func picked_bay() -> int:
	return _bay


func bay_button(k: int) -> Button:
	return _bays[k]


func act_button() -> Button:
	return _go


func out_button() -> Button:
	return _out


## The pieces that could go in the picked bay.
func choices() -> Array[PodSlot]:
	return _choices


func choice_button(k: int) -> Button:
	return _choice_tiles[k]


func pick_bay(k: int) -> void:
	screen.play(&"ui_select")
	_bay = k
	_scroll.scroll_vertical = 0
	refresh()


func step_back() -> bool:
	return false


func confirm() -> void:
	if _go.visible and not _go.disabled:
		act()


func _held() -> PodSlot:
	return screen.profile.rack[_bay] if _bay < BAYS else null


## The bays the yellow button would copy.
func _wanted() -> Array[int]:
	if _bay == SET:
		return Fabricator.missing(screen.profile)
	return [_bay]


func _is_bare() -> bool:
	return screen.profile.rack.all(
		func(held: PodSlot) -> bool:
			return held == null,
	)


func refresh() -> void:
	if _bay == SET and _is_bare():
		_bay = 0
	_bays[SET].disabled = _is_bare()
	_choices.clear()
	if _bay < BAYS and _held() == null:
		_choices = Fabricator.choices(screen.profile, _bay, screen.catalog)
	_lay_choices()
	_refresh_buttons()
	redraw_faces()


func _lay_choices() -> void:
	_scroll.visible = not _choices.is_empty()
	while _choice_tiles.size() < _choices.size():
		var k: int = _choice_tiles.size()
		var box := Rect2(4, 4, CHOICE_WIDE, CHOICE_HEAD)
		_choice_tiles.append(FaceButton.make(_list, box, lock_in.bind(k), _draw_choice.bind(k)))
	var y: float = 4.0
	for k: int in _choice_tiles.size():
		var it: FaceButton = _choice_tiles[k]
		it.visible = k < _choices.size()
		if not it.visible:
			continue
		# As tall as its lines need.
		var wide: float = CHOICE_WIDE - 14.0
		var lines: float = LineFace.list_tall(_choices[k], screen.catalog, wide)
		it.position.y = y
		it.size = Vector2(CHOICE_WIDE, CHOICE_HEAD + lines + 6.0)
		y += it.size.y + CHOICE_GAP
		it.queue_redraw()
	_list.custom_minimum_size = Vector2(CHOICE_WIDE + 6.0, y)


func _refresh_buttons() -> void:
	var whole: bool = _bay == SET
	var wanted: Array[int] = _wanted()
	_out.visible = _held() != null
	_go.visible = whole or _held() != null
	_go.size.x = 298.0 if whole else 182.0
	_go.text = "FABRICATE"
	if whole:
		_go.text = "REBUILD %d" % wanted.size() if not wanted.is_empty() else "COMPLETE"
	_go.disabled = not Fabricator.can_make(screen.profile, wanted, screen.catalog, bench_def())


func act() -> void:
	screen.deeds.fabricate(_wanted())


func lock_in(k: int) -> void:
	screen.deeds.lock_in(_bay, _choices[k])


func take_out() -> void:
	screen.deeds.take_out(_bay)

# --- Drawing ---


func _draw_bay(it: FaceButton, k: int) -> void:
	var held: PodSlot = screen.profile.rack[k]
	var on: bool = _bay == k
	var plain: Color = UiStyle.PLATE_HOVER if it.is_hovered() else UiStyle.PLATE
	it.draw_rect(it.area(), UiStyle.SEAM if on else plain)
	var middle := Vector2(BAY.size.x * 0.5, 52)
	if held == null:
		draw_empty(it, Rect2(middle - Vector2(30, 30), Vector2(60, 60)))
		Ink.say(
			it,
			"+",
			Rect2(middle - Vector2(30, 15), Vector2(60, 30)),
			&"LargeText",
			UiStyle.MUTE,
			Ink.CENTRE,
		)
	else:
		Ink.item(it, item_of(held), screen.catalog, middle, 4.0)
		if Fabricator.has_copy(screen.profile, k):
			Ink.icon(it, "tick", Vector2(BAY.size.x - 18.0, 18), 2.0)
	var title: String = GearRules.place_name(k).capitalize()
	var tint: Color = UiStyle.PAPER if held != null else UiStyle.MUTE
	Ink.say(it, title, Rect2(0, 98, BAY.size.x, 20), &"Label", tint, Ink.CENTRE)
	if on:
		Ink.edge(it, it.area(), UiStyle.BRAND, 4.0)


## Every piece in the rack, bright where you have no copy.
func _draw_set(it: FaceButton) -> void:
	var on: bool = _bay == SET
	var plain: Color = UiStyle.PLATE_HOVER if it.is_hovered() else UiStyle.PLATE
	it.draw_rect(it.area(), UiStyle.SEAM if on else plain)
	var dull: bool = it.disabled
	Ink.say(
		it,
		"WHOLE SET",
		Rect2(16, 0, 160, it.size.y),
		&"TitleM",
		UiStyle.MUTE if dull else UiStyle.PAPER,
	)
	for k: int in BAYS:
		var held: PodSlot = screen.profile.rack[k]
		var at := Vector2(204 + 46 * k, it.size.y * 0.5)
		if held == null:
			it.draw_rect(Rect2(at - Vector2(10, 10), Vector2(20, 20)), UiStyle.HULL)
			continue
		var copied: bool = Fabricator.has_copy(screen.profile, k)
		Ink.item(it, item_of(held), screen.catalog, at, 2.0, 0.35 if copied else 1.0)
	if on:
		Ink.edge(it, it.area(), UiStyle.BRAND, 4.0)


## A piece that could be locked in: what it is and its lines.
func _draw_choice(it: FaceButton, k: int) -> void:
	if k >= _choices.size():
		return
	var piece: PodSlot = _choices[k]
	var item: ItemDef = item_of(piece)
	it.draw_rect(it.area(), UiStyle.PLATE_HOVER if it.is_hovered() else UiStyle.PLATE)
	Ink.item(it, item, screen.catalog, Vector2(24, 24), 2.0)
	Ink.say(it, item.name, Rect2(50, 4, 206, 20), &"Label", ItemCard.text_colour(item.tier))
	var marks := PackedStringArray()
	if is_worn(piece):
		marks.append("worn")
	if piece.is_copy:
		marks.append("copy")
	Ink.say(it, ", ".join(marks), Rect2(50, 22, 206, 18), &"Label", UiStyle.MUTE)
	LineFace.draw_list(it, piece, screen.catalog, Vector2(8, CHOICE_HEAD), CHOICE_WIDE - 14.0)


func _draw() -> void:
	if _bay == SET:
		_draw_whole()
	elif _held() != null:
		_draw_held()
	else:
		var title: String = GearRules.place_name(_bay)
		Ink.say(self, title, Rect2(654, 70, 266, 28), &"TitleM")
		if _choices.is_empty():
			var words := Rect2(654, 104, 266, 20)
			Ink.say(self, "None in your stash", words, &"Label", UiStyle.MUTE)


func _draw_held() -> void:
	var y: float = draw_head(_held()) + 2.0
	LineFace.draw_list(self, _held(), screen.catalog, Vector2(654, y), 270.0)
	var bays: Array[int] = [_bay]
	var price: Fabricator.Cost = _price(bays)
	_draw_parts(price.parts, 376.0, 4)
	draw_price(price.bits, Rect2(654, 424, 266, 28))


## What a new copy of each one you are missing takes together.
func _draw_whole() -> void:
	Ink.say(self, "WHOLE SET", Rect2(654, 70, 266, 28), &"TitleM")
	var bays: Array[int] = _wanted()
	if bays.is_empty():
		Ink.icon(self, "tick", PANEL.get_center(), 6.0)
		return
	var price: Fabricator.Cost = _price(bays)
	_draw_parts(price.parts, 124.0, 3)
	draw_price(price.bits, Rect2(654, 420, 266, 28))


func _price(bays: Array[int]) -> Fabricator.Cost:
	return Fabricator.cost(screen.profile, bays, screen.catalog, bench_def())


## `across` to a row, each with how many you have of how many it takes.
func _draw_parts(parts: Dictionary, y: float, across: int) -> void:
	var step: float = 266.0 / across
	var k: int = 0
	for part: String in parts:
		var have: int = screen.profile.stash.count_of(part)
		var need: int = int(parts[part])
		var at := Vector2(654.0 + step * (k % across), y + 72.0 * (k / across))
		var middle: Vector2 = at + Vector2(step * 0.5, 0)
		Ink.item(self, screen.catalog.item(part), screen.catalog, middle, 2.0)
		var ink: Color = UiStyle.PAPER if have >= need else UiStyle.WARN_TEXT
		var under := Rect2(at + Vector2(0, 22), Vector2(step, 20))
		Ink.say(self, "%d/%d" % [have, need], under, &"Label", ink, Ink.CENTRE)
		k += 1
