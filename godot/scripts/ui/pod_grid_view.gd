class_name PodGridView
extends Control
## One grid of the pod screen (take-home or recycler), drawn in one _draw:
## slot cells with the item icon at 2x, a frame whose shape says what the item
## is and whose colour is its rarity (ItemLook), the count, a white
## outline when selected, and the red "Stash full" (striped) and "Pod full"
## (dashed) states past the limit. Click toggles a slot, Shift+click sends it
## across, a drag picks every slot it touches, the wheel scrolls rows. The
## screen owns the rules (PodSort); this only shows them and reports input.

signal slot_clicked(uid: int, shift: bool)
signal slots_dragged(uids: Array[int])
signal cell_hovered(index: int)

const CELL := 40
const GAP := 4
const ICON_SCALE := 2
const DRAG_START := 4.0
const EMPTY_FILL := Color("18191f")
const SLOT_FILL := Color("1f2129")
const SLOT_EDGE := Color("2c2f38")
const RED := RaidPalette.VIGNETTE
const RED_FILL := Color("2a0a0e")
const SELECTED := Color.WHITE
const DIM := Color(1, 1, 1, 0.3)
const COUNT_SIZE := 10

@export var columns: int = 11
@export var rows: int = 6

var catalog: ItemCatalog
var slots: Array[PodSlot] = []
var states: Array[int] = []
var cells: int = 0
var selected: Dictionary[int, bool] = { }
var dimmed: Dictionary[int, bool] = { }
var first_row: int = 0
var _atlas: Texture2D = load(LootIcons.ATLAS)
var _shapes: Texture2D = load(ItemLook.ATLAS)
var _press_at := Vector2(-1, -1)
var _drag_to := Vector2(-1, -1)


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
	var column: int = floori(local.x / (CELL + GAP))
	var row: int = floori(local.y / (CELL + GAP))
	if column < 0 or column >= columns or row < 0 or row >= rows:
		return -1
	var inside := Vector2(local.x - column * (CELL + GAP), local.y - row * (CELL + GAP))
	if inside.x > CELL or inside.y > CELL:
		return -1
	var index: int = (first_row + row) * columns + column
	return index if index < cells else -1


## Local centre of a cell (tests click here).
func cell_center(index: int) -> Vector2:
	var row: int = index / columns - first_row
	return Vector2((index % columns) * (CELL + GAP), row * (CELL + GAP)) + Vector2(CELL, CELL) / 2.0


func uid_at(index: int) -> int:
	return slots[index].uid if index >= 0 and index < slots.size() else -1


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null:
		_on_button(button)
		return
	var motion := event as InputEventMouseMotion
	if motion != null:
		cell_hovered.emit(cell_at(motion.position))
		if _press_at.x >= 0.0:
			_drag_to = motion.position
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
	elif event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_press_at = event.position
		_drag_to = event.position
	elif event.button_index == MOUSE_BUTTON_LEFT and _press_at.x >= 0.0:
		_release(event)
	accept_event()


func _release(event: InputEventMouseButton) -> void:
	if _press_at.distance_to(event.position) >= DRAG_START:
		slots_dragged.emit(_uids_in(Rect2(_press_at, Vector2.ZERO).expand(event.position)))
	else:
		var uid: int = uid_at(cell_at(event.position))
		if uid >= 0:
			slot_clicked.emit(uid, event.shift_pressed)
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
	if _press_at.x >= 0.0 and _press_at.distance_to(_drag_to) >= DRAG_START:
		var area: Rect2 = Rect2(_press_at, Vector2.ZERO).expand(_drag_to)
		draw_rect(area, Color(1, 1, 1, 0.08))
		draw_rect(area, SELECTED, false, 1.0)


func _draw_cell(index: int) -> void:
	var rect := Rect2(cell_center(index) - Vector2(CELL, CELL) / 2.0, Vector2(CELL, CELL))
	var state: int = states[index] if index < states.size() else PodRules.SlotState.OK
	var has_slot: bool = index < slots.size()
	if index >= cells:
		draw_rect(rect, EMPTY_FILL)
		return
	draw_rect(rect, SLOT_FILL if has_slot else EMPTY_FILL)
	if state == PodRules.SlotState.STASH_FULL:
		_draw_stripes(rect)
	if has_slot:
		_draw_item(rect, slots[index])
	if state == PodRules.SlotState.POD_FULL:
		draw_dashed_line(rect.position, Vector2(rect.end.x, rect.position.y), RED, 1.0, 3.0)
		draw_dashed_line(Vector2(rect.position.x, rect.end.y), rect.end, RED, 1.0, 3.0)
		draw_dashed_line(rect.position, Vector2(rect.position.x, rect.end.y), RED, 1.0, 3.0)
		draw_dashed_line(Vector2(rect.end.x, rect.position.y), rect.end, RED, 1.0, 3.0)
	elif state == PodRules.SlotState.STASH_FULL:
		draw_rect(rect, RED, false, 1.0)
	elif not has_slot:
		draw_rect(rect, SLOT_EDGE, false, 1.0)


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
		var font: Font = ThemeDB.fallback_font
		var text := str(slot.count)
		var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, COUNT_SIZE).x
		var spot := Vector2(rect.end.x - width - 2.0, rect.end.y - 3.0)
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
		draw_rect(rect.grow(1.0), SELECTED, false, 2.0)
