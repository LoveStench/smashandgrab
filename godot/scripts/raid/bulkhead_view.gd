class_name BulkheadView
extends Node2D
## Draws the bulkheads from the in-house door sheet (Draft 49, art bible
## art_bulkheads; BulkheadFrames picks the picture): a shutter in horizontal
## walls, a floor blade in vertical ones, animating open and shut, battered
## below half HP, torn when broken. A shut door shows its HP bar; the
## bulkhead the player can reach shows an F prompt.

const HP_BACK := Color(0, 0, 0, 0.6)
const PROMPT_FONT_SIZE := 10

## Seconds an open or shut animation takes (looks only; the state changes at once).
@export var anim_seconds: float = 0.2

var bulkheads: Bulkheads
## Bulkhead in the player's reach (shows the prompt), or -1.
var highlight: int = -1

var _sheet: Texture2D
var _cells: Array[Array] = []
var _horizontal: Array[bool] = []
var _last_state := PackedByteArray()
var _since := PackedFloat32Array()


func _ready() -> void:
	_sheet = load(BulkheadArt.PATH)


func sync(doors: Bulkheads, reachable: int, delta: float) -> void:
	if doors != bulkheads:
		_track(doors)
	bulkheads = doors
	highlight = reachable
	_advance(delta)
	queue_redraw()


## The frame bulkhead i shows now (tests).
func frame_of(i: int) -> int:
	return BulkheadFrames.frame(
		bulkheads.states[i],
		_since[i],
		bulkheads.hp[i] / bulkheads.max_hp(),
		anim_seconds,
	)


func _track(doors: Bulkheads) -> void:
	_cells.clear()
	_horizontal.clear()
	_last_state = doors.states.duplicate()
	_since.resize(doors.count())
	_since.fill(INF)
	for i: int in doors.count():
		var cells: Array[Vector2i] = BulkheadFrames.sorted(doors.cells(i))
		_cells.append(cells)
		_horizontal.append(BulkheadFrames.is_horizontal(cells))


func _advance(delta: float) -> void:
	for i: int in bulkheads.count():
		if bulkheads.states[i] != _last_state[i]:
			_last_state[i] = bulkheads.states[i]
			_since[i] = 0.0
		else:
			_since[i] += delta


func _draw() -> void:
	if bulkheads == null or _sheet == null:
		return
	for i: int in bulkheads.count():
		_draw_door(i, frame_of(i))
		if bulkheads.states[i] == Bulkheads.State.CLOSED:
			_draw_hp(i)
	if highlight >= 0:
		_draw_prompt(bulkheads.bounds(highlight))


func _draw_door(i: int, frame: int) -> void:
	var cells: Array = _cells[i]
	for k: int in cells.size():
		var piece: int = BulkheadFrames.piece(k, cells.size())
		var coords: Vector2i = BulkheadFrames.coords(_horizontal[i], piece, frame)
		var tile := Vector2.ONE * BulkheadFrames.TILE
		draw_texture_rect_region(
			_sheet,
			Rect2(Vector2(cells[k] as Vector2i) * BulkheadFrames.TILE, tile),
			Rect2(Vector2(coords) * BulkheadFrames.TILE, tile),
		)


func _draw_hp(i: int) -> void:
	var fraction: float = bulkheads.hp[i] / bulkheads.max_hp()
	var top: Rect2 = bulkheads.bounds(i)
	var at := Vector2(top.get_center().x - 16, top.position.y - 8)
	draw_rect(Rect2(at, Vector2(32, 4)), HP_BACK)
	draw_rect(Rect2(at + Vector2(1, 1), Vector2(30 * fraction, 2)), RaidPalette.BULKHEAD)


## Drawn above the bulkhead (above its HP bar when closed).
func _draw_prompt(bounds: Rect2) -> void:
	var font: Font = ThemeDB.fallback_font
	var spot := Vector2(bounds.get_center().x - 4, bounds.position.y - 14)
	draw_rect(Rect2(spot + Vector2(-3, -10), Vector2(14, 14)), HP_BACK)
	draw_string(font, spot, "F", HORIZONTAL_ALIGNMENT_LEFT, -1, PROMPT_FONT_SIZE, Color.WHITE)
