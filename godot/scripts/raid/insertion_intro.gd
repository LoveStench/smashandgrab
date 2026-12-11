class_name InsertionIntro
extends Node2D
## The raid's first second after the entry's impact (D8, Draft 34): the
## screen fades in from white at the dock, your wrecked ship stuck in the
## nearest hull wall with debris around it, and your character jumps out of
## the wreck to the start. The raid (clock, swarm, input) waits until the
## jump lands. Placeholder art: art_entry_wreck, debris drawn in code.

const WRECK := preload("res://assets/art/entry/wreck.png")
const FADE_SECONDS := 0.6
const HOP_START := 0.3
const HOLD_SECONDS := 0.9
const HOP_HEIGHT := 18.0
const SEARCH_CELLS := 5
const DEBRIS := 14
const DEBRIS_COLOURS := [Color("8a93a3"), Color("4a505c"), Color("c4cad4")]

var time: float = 0.0
var start := Vector2.ZERO
## Where the wreck sits (the nearest wall cell to the start, or above it).
var wreck_at := Vector2.ZERO

var _player: Node2D
var _fade: ColorRect
var _debris := PackedVector2Array()


func setup(player: Node2D, start_at: Vector2, grid: RoomGrid, seed_value: int) -> void:
	_player = player
	start = start_at
	wreck_at = nearest_wall(grid, start_at)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for k: int in DEBRIS:
		_debris.append(
			start_at.lerp(wreck_at, 0.5)
			+ Vector2(rng.randf_range(-56, 56), rng.randf_range(-40, 40))
		)
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_fade = ColorRect.new()
	_fade.color = Color.WHITE
	_fade.size = Vector2(GameScreen.SOURCE_SIZE)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fade)
	_player.position = wreck_at
	z_index = -1


## True while the raid should wait (the fade and the jump).
func holding() -> bool:
	return time < HOLD_SECONDS


func advance(delta: float) -> void:
	time += delta
	_fade.color.a = clampf(1.0 - time / FADE_SECONDS, 0.0, 1.0)
	var t: float = clampf((time - HOP_START) / (HOLD_SECONDS - HOP_START), 0.0, 1.0)
	_player.position = wreck_at.lerp(start, t) + Vector2(0, -sin(t * PI) * HOP_HEIGHT)
	if not holding():
		_player.position = start
		_fade.visible = false


## The fade's alpha now (tests).
func fade_alpha() -> float:
	return _fade.color.a if _fade.visible else 0.0


## The centre of the nearest wall cell to `at` straight up, down, left or
## right (within SEARCH_CELLS), else a cell above `at`.
static func nearest_wall(grid: RoomGrid, at: Vector2) -> Vector2:
	var cell: Vector2i = RoomGrid.world_to_cell(at)
	for reach: int in range(1, SEARCH_CELLS + 1):
		for dir: Vector2i in [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]:
			var probe: Vector2i = cell + dir * reach
			if grid.in_bounds(probe) and grid.is_solid(probe):
				return RoomGrid.cell_center(probe)
	return RoomGrid.cell_center(cell + Vector2i.UP)


func _draw() -> void:
	for k: int in _debris.size():
		draw_rect(
			Rect2(_debris[k] - Vector2(2, 2), Vector2(4 + k % 3, 3 + k % 2)),
			DEBRIS_COLOURS[k % 3],
		)
	draw_texture(WRECK, wreck_at - WRECK.get_size() / 2.0)
