class_name PodGridView
extends Control
## One grid of the pod screen (take-home or recycler), drawn in one _draw:
## slot cells with the item icon at 2x, a frame whose shape says what the item
## is and whose colour is its rarity (ItemLook), the count, a yellow corner on a
## part you track, a yellow edge with a tick when selected, and past the limit the red "Stash full" (striped) and
## "Pod full" (dashed, with a "!") states. Click toggles a slot, Shift+click sends it
## across, a drag picks every slot it touches, the wheel scrolls rows. The
## screen owns the rules (PodSort); this only shows them and reports input.

signal slot_clicked(uid: int, shift: bool)
signal slots_dragged(uids: Array[int])
signal cell_hovered(index: int)
## A double click.
signal slot_opened(uid: int)

const CELL := 40
const GAP := 4
## The yellow corner on a part of what you track.
const CORNER := 11.0
const BAR := 3.0
const ICON_SCALE := 2
const DRAG_START := 4.0
## Where a slot could be, once you own a bigger pod.
const EMPTY_FILL := Color(UiStyle.WELL, 0.35)
const SLOT_FILL := UiStyle.WELL
const SLOT_EDGE := UiStyle.PLATE_HOVER
const RED := UiStyle.DANGER
const RED_FILL := Color("2a0a0e")
const SELECTED := UiStyle.BRAND
const HOVERED := UiStyle.PAPER
const DIM := Color(1, 1, 1, 0.3)
const COUNT_SIZE := UiStyle.SMALL

@export var columns: int = 11
@export var rows: int = 6
@export var gap: int = GAP
## A filled cell can be picked up and carried (the LAUNCH BAY); a drag that starts on
## one then picks no block.
@export var carries: bool = false

var catalog: ItemCatalog
var slots: Array[PodSlot] = []
var states: Array[int] = []
var cells: int = 0
var selected: Dictionary[int, bool] = { }
var dimmed: Dictionary[int, bool] = { }
## Item ids that get the yellow corner.
var tracked: Dictionary = { }
var first_row: int = 0
var _atlas: Texture2D = load(LootIcons.ATLAS)
var _shapes: Texture2D = load(ItemLook.ATLAS)
var _press_at := Vector2(-1, -1)
var _drag_to := Vector2(-1, -1)
var _hovered: int = -1


func _ready() -> void:
	mouse_exited.connect(_set_hovered.bind(-1))


## Shows `shown` in order in `total` cells; `cell_states` holds a
## PodRules.SlotState per cell (empty for the recycler).
func show_slots(
	shown: Array[PodSlot],
	total: int,
	cell_states: Array[int],
	picked: Dictionary[int, bool],
	faded: Dictionary[int, bool],
) -> void:
	slots = shown
	cells = maxi(total, shown.size())
	states = cell_states
	selected = picked
	dimmed = faded
	first_row = clampi(first_row, 0, maxi(_row_count() - rows, 0))
	queue_redraw()


## Cell index under a local position, or -1.
func cell_at(local: Vector2) -> int:
	var column: int = floori(local.x / (CELL + gap))
	var row: int = floori(local.y / (CELL + gap))
	if column < 0 or column >= columns or row < 0 or row >= rows:
		return -1
	var inside := Vector2(local.x - column * (CELL + gap), local.y - row * (CELL + gap))
	if inside.x > CELL or inside.y > CELL:
		return -1
	var index: int = (first_row + row) * columns + column
	return index if index < cells else -1


## Local centre of a cell (tests click here).
func cell_center(index: int) -> Vector2:
	var row: int = index / columns - first_row
	return Vector2((index % columns) * (CELL + gap), row * (CELL + gap)) + Vector2(CELL, CELL) / 2.0


func uid_at(index: int) -> int:
	return slots[index].uid if index >= 0 and index < slots.size() else -1


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null:
		_on_button(button)
		return
	var motion := event as InputEventMouseMotion
	if motion != null:
		_set_hovered(cell_at(motion.position))
		cell_hovered.emit(_hovered)
		if _press_at.x >= 0.0 and not (carries and uid_at(cell_at(_press_at)) >= 0):
			_drag_to = motion.position
			queue_redraw()


## Carrying something ends the press it started with.
func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_BEGIN:
		_press_at = Vector2(-1, -1)


func _set_hovered(index: int) -> void:
	if index != _hovered:
		_hovered = index
		queue_redraw()


func _on_button(event: InputEventMouseButton) -> void:
	# With every row in view the wheel is for whatever scrolls around the grid.
	if (
		_row_count() <= rows
		and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]
	):
		return
	if event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		first_row = mini(first_row + 1, maxi(_row_count() - rows, 0))
		queue_redraw()
	elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
		first_row = maxi(first_row - 1, 0)
		queue_redraw()
	elif event.button_index == MOUSE_BUTTON_LEFT and event.double_click:
		_press_at = Vector2(-1, -1)
		if uid_at(cell_at(event.position)) >= 0:
			slot_opened.emit(uid_at(cell_at(event.position)))
	elif event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_press_at = event.position
		_drag_to = event.position
	elif event.button_index == MOUSE_BUTTON_LEFT and _press_at.x >= 0.0:
		_release(event)
	accept_event()


func _release(event: InputEventMouseButton) -> void:
	var held: bool = carries and uid_at(cell_at(_press_at)) >= 0
	if _press_at.distance_to(event.position) >= DRAG_START and not held:
		slots_dragged.emit(_uids_in(Rect2(_press_at, Vector2.ZERO).expand(event.position)))
	else:
		var uid: int = uid_at(cell_at(event.position))
		if uid >= 0:
			slot_clicked.emit(uid, event.shift_pressed or event.is_command_or_control_pressed())
	_press_at = Vector2(-1, -1)
	queue_redraw()


func _uids_in(area: Rect2) -> Array[int]:
	var picked: Array[int] = []
	for index: int in slots.size():
		var row: int = index / columns - first_row
		if row < 0 or row >= rows:
			continue
		var cell := Rect2(cell_center(index) - Vector2(CELL, CELL) / 2.0, Vector2(CELL, CELL))
		if cell.intersects(area, true):
			picked.append(slots[index].uid)
	return picked


func _row_count() -> int:
	return ceili(float(cells) / columns)


func _draw() -> void:
	for row: int in rows:
		for column: int in columns:
			_draw_cell((first_row + row) * columns + column)
	_draw_bar()
	if _press_at.x >= 0.0 and _press_at.distance_to(_drag_to) >= DRAG_START:
		var area: Rect2 = Rect2(_press_at, Vector2.ZERO).expand(_drag_to)
		draw_rect(area, Color(SELECTED, 0.1))
		draw_rect(area, SELECTED, false, 1.0)


## Where you are in a grid with more rows than fit.
func _draw_bar() -> void:
	if _row_count() <= rows:
		return
	var tall: float = rows * (CELL + gap) - gap
	var right: float = columns * (CELL + gap) - gap - BAR
	draw_rect(Rect2(right, 0, BAR, tall), UiStyle.HULL)
	var share: float = float(rows) / _row_count()
	var top: float = tall * first_row / _row_count()
	draw_rect(Rect2(right, roundf(top), BAR, roundf(tall * share)), UiStyle.PAPER)


func _draw_corner(rect: Rect2) -> void:
	var at: Vector2 = rect.position
	draw_colored_polygon(
		PackedVector2Array([at, at + Vector2(CORNER, 0), at + Vector2(0, CORNER)]),
		SELECTED,
	)


## Brings the row of cell `index` into view.
func show_cell(index: int) -> void:
	var row: int = index / columns
	first_row = clampi(first_row, row - rows + 1, row)
	queue_redraw()


func _draw_cell(index: int) -> void:
	var rect := Rect2(cell_center(index) - Vector2(CELL, CELL) / 2.0, Vector2(CELL, CELL))
	var state: int = states[index] if index < states.size() else PodRules.SlotState.OK
	var has_slot: bool = index < slots.size()
	if index >= cells:
		draw_rect(rect, EMPTY_FILL)
		return
	draw_rect(rect, SLOT_FILL)
	if state == PodRules.SlotState.STASH_FULL:
		_draw_stripes(rect)
	if has_slot:
		_draw_item(rect, slots[index])
		if tracked.has(slots[index].item_id):
			_draw_corner(rect)
	_draw_state(rect, state, has_slot)
	if index == _hovered and has_slot:
		draw_rect(rect.grow(-0.5), HOVERED, false, 1.0)


func _draw_state(rect: Rect2, state: int, has_slot: bool) -> void:
	if state == PodRules.SlotState.POD_FULL:
		var corners: Array[Vector2] = [
			rect.position,
			Vector2(rect.end.x, rect.position.y),
			rect.end,
			Vector2(rect.position.x, rect.end.y),
		]
		for k: int in 4:
			draw_dashed_line(corners[k], corners[(k + 1) % 4], RED, 2.0, 4.0)
		if has_slot:
			_draw_flag(rect, RED)
	elif state == PodRules.SlotState.STASH_FULL:
		draw_rect(rect, RED, false, 1.0)
	elif not has_slot:
		draw_rect(rect, SLOT_EDGE, false, 1.0)


## The mark in a slot's top right corner: "!" for over the limit.
func _draw_flag(rect: Rect2, fill: Color) -> void:
	var tab := Rect2(rect.end.x - 11.0, rect.position.y, 11.0, 13.0)
	draw_rect(tab, fill)
	draw_rect(Rect2(tab.position + Vector2(5, 2), Vector2(2, 6)), Color.WHITE)
	draw_rect(Rect2(tab.position + Vector2(5, 9), Vector2(2, 2)), Color.WHITE)


func _draw_tick(rect: Rect2) -> void:
	draw_rect(rect.grow(-1.0), SELECTED, false, 2.0)
	var tab := Rect2(rect.end.x - 13.0, rect.position.y, 13.0, 12.0)
	draw_rect(tab, SELECTED)
	var at: Vector2 = tab.position
	draw_polyline(
		PackedVector2Array([at + Vector2(3, 6), at + Vector2(5.5, 8.5), at + Vector2(10, 3)]),
		UiStyle.INK,
		2.0,
	)


func _draw_stripes(rect: Rect2) -> void:
	draw_rect(rect, RED_FILL)
	for k: int in range(0, CELL * 2, 6):
		var a := rect.position + Vector2(mini(k, CELL), maxi(0, k - CELL))
		var b := rect.position + Vector2(maxi(0, k - CELL), mini(k, CELL))
		draw_line(a, b, Color(RED, 0.45), 1.0)


func _draw_item(rect: Rect2, slot: PodSlot) -> void:
	var def: ItemDef = catalog.item(slot.item_id)
	var tint: Color = DIM if dimmed.has(slot.uid) else Color.WHITE
	var frame: int = ItemLook.icon_frame(def, catalog)
	var icon_size := float(LootIcons.FRAME * ICON_SCALE)
	var at: Vector2 = rect.position + (rect.size - Vector2(icon_size, icon_size)) / 2.0
	draw_texture_rect_region(
		_shapes,
		rect,
		ItemLook.region(ItemLook.shape(def)),
		Color(Rarity.color(def.tier), tint.a),
	)
	draw_texture_rect_region(
		_atlas,
		Rect2(at, Vector2(icon_size, icon_size)),
		Rect2(frame * LootIcons.FRAME, 0, LootIcons.FRAME, LootIcons.FRAME),
		tint,
	)
	if slot.count > 1:
		var font: Font = get_theme_font(&"font", &"Label")
		var text := str(slot.count)
		var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, COUNT_SIZE).x
		var spot := Vector2(rect.end.x - width - 1.0, rect.end.y - 2.0)
		draw_string_outline(
			font,
			spot,
			text,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			COUNT_SIZE,
			3,
			Color.BLACK,
		)
		draw_string(
			font,
			spot,
			text,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			COUNT_SIZE,
			Color(1, 1, 1, tint.a),
		)
	if selected.has(slot.uid):
		_draw_tick(rect)
