class_name AltarView
extends Control
## The altar's pentagram (Draft 59; art bible ui_altar): five points on a ring,
## the ritual's slots on the first of them, parts lying in the slots. Once the
## Deepening begins the middle falls away into a pit, one step deeper each time.
## Clicking a laid part lifts it. Code-drawn.

signal slot_clicked(index: int)

const RADIUS := 136.0
## The slab goes this far past the ring.
const SLAB := 44.0
const SLOT := 30.0
const ICON := 32.0
const STONE := UiStyle.STONE
const STONE_EDGE := UiStyle.STONE_EDGE
const BLOOD := Color("a8121e")
const BLOOD_DIM := Color("4a1118")
const HOT := Color("ff5a3c")
const PIT := Color("050508")
## The order slots take the points in, so few slots still sit evenly.
const POINTS := { 2: [1, 4], 3: [0, 2, 3], 4: [1, 4, 2, 3], 5: [0, 1, 2, 3, 4] }

var catalog: ItemCatalog
var slots: int = 4
var laid := PackedStringArray()
## Deepenings done, plus one while the next is on offer (0: a closed altar).
var depth: int = 0
## How far the hold has got (0-1), and the flash after a ritual (1 to 0).
var charge: float = 0.0
var flash: float = 0.0

var _time: float = 0.0


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	flash = maxf(0.0, flash - delta * 1.2)
	queue_redraw()


func slot_position(index: int) -> Vector2:
	var order: Array = POINTS.get(slots, [0])
	return _point(int(order[index % order.size()]))


func _point(k: int) -> Vector2:
	return size * 0.5 + Vector2.from_angle(-PI / 2.0 + k * TAU / 5.0) * RADIUS


func _draw() -> void:
	var centre: Vector2 = size * 0.5
	draw_circle(centre, RADIUS + SLAB, STONE)
	draw_arc(centre, RADIUS + SLAB, 0.0, TAU, 72, STONE_EDGE, 3.0)
	if depth > 0:
		_draw_pit(centre)
	var line: Color = BLOOD_DIM.lerp(BLOOD, _lit()).lerp(HOT, charge)
	draw_arc(centre, RADIUS, 0.0, TAU, 72, line, 2.0 + charge * 2.0)
	for k: int in 5:
		draw_line(_point(k), _point((k + 2) % 5), line, 2.0 + charge * 2.0)
	if charge > 0.0:
		draw_arc(centre, RADIUS + 38.0, -PI / 2.0, -PI / 2.0 + TAU * charge, 72, HOT, 6.0)
	for k: int in slots:
		_draw_slot(k)
	if flash > 0.0:
		draw_circle(centre, RADIUS + SLAB, Color(1.0, 0.85, 0.75, flash * 0.8 * Settings.flash()))


## How lit the lines are: more with each part laid, breathing slowly.
func _lit() -> float:
	var share: float = float(laid.size()) / maxf(slots, 1.0)
	return clampf(share + 0.12 * sin(_time * 2.0), 0.0, 1.0)


func _draw_pit(centre: Vector2) -> void:
	var rings: int = depth + 1
	for k: int in rings:
		var share: float = 1.0 - float(k) / float(rings)
		var tone: Color = STONE.lerp(PIT, float(k + 1) / float(rings))
		draw_circle(centre, 88.0 * share, tone)
		draw_arc(centre, 88.0 * share, 0.0, TAU, 48, BLOOD_DIM.darkened(0.3), 1.0)
	draw_circle(centre, 5.0 + sin(_time * 1.3) * 1.5, Color(BLOOD, 0.5 + 0.4 * sin(_time * 1.3)))


func _draw_slot(k: int) -> void:
	var at: Vector2 = slot_position(k)
	draw_circle(at, SLOT, PIT)
	if k >= laid.size():
		draw_arc(at, SLOT, 0.0, TAU, 32, STONE_EDGE, 2.0)
		return
	var item: ItemDef = catalog.item(laid[k])
	draw_arc(at, SLOT, 0.0, TAU, 32, Rarity.color(item.tier), 3.0)
	var frame: Rect2 = Rect2(LootIcons.frame(item.icon) * LootIcons.FRAME, 0, 16, 16)
	draw_texture_rect_region(
		load(LootIcons.ATLAS),
		Rect2(at - Vector2.ONE * ICON * 0.5, Vector2.ONE * ICON),
		frame,
	)


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	for k: int in laid.size():
		if click.position.distance_to(slot_position(k)) <= SLOT:
			slot_clicked.emit(k)
			accept_event()
			return
