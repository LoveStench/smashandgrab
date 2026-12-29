class_name InsertionIntro
extends Node2D
## The raid's opening after the entry's impact (D8, Draft 34; owner playtest,
## Draft 35: show the ship crash in and the character jump out). The screen
## fades in from white at the dock; your ship streaks in from beyond the
## nearest hull wall and crashes into it (cue `insertion_crash`, a big
## shake, debris flying out); it lies there as the wreck, nose first into the room; then your
## character jumps out of it to the start (cue `insertion_land` on landing).
## The raid (clock, swarm, input) waits until the landing. Placeholder art:
## art_entry_ship (flying in), art_entry_wreck; trail and debris in code.

const SHIP := preload("res://assets/art/entry/ship.png")
const WRECK := preload("res://assets/art/entry/wreck.png")
## The sheet: the ship, nose to the right, then the hole it made.
const SHIP_WRECK := Rect2(0, 0, 96, 96)
const BREACH := Rect2(96, 0, 32, 96)
## How far outside the wall tile's middle the ship's own middle lies, and the
## hole's.
const SHIP_OUT := 10.0
const BREACH_OUT := 18.0
const BREACH_AT := Vector2(-34, -48)
const FADE_SECONDS := 0.08
const FLY_START := 0.0
const CRASH_AT := 0.12
const DEBRIS_SECONDS := 0.28
const JUMP_START := 0.18
const HOLD_SECONDS := 0.4
const FLY_DISTANCE := 460.0
const SHIP_SCALE := 2.0
const HOP_HEIGHT := 26.0
const SEARCH_CELLS := 5
const DEBRIS := 14
const DEBRIS_REACH := 64.0
const TRAIL := Color(1.0, 0.75, 0.35, 0.8)
const DEBRIS_COLOURS := [Color("8a93a3"), Color("4a505c"), Color("c4cad4")]

var time: float = 0.0
var start := Vector2.ZERO
## Where the wreck sits (the nearest wall cell to the start, or above it).
var wreck_at := Vector2.ZERO
## Where the ship flies in from: beyond the wall, off screen.
var fly_from := Vector2.ZERO
var crashed: bool = false
var landed: bool = false

var _player: Node2D
var _fade: ColorRect
var _debris := PackedVector2Array()


func setup(player: Node2D, start_at: Vector2, grid: RoomGrid, seed_value: int) -> void:
	_player = player
	start = start_at
	wreck_at = nearest_wall(grid, start_at)
	var inward: Vector2 = (wreck_at - start_at).normalized()
	if inward == Vector2.ZERO:
		inward = Vector2.UP
	fly_from = wreck_at + inward.rotated(0.25) * FLY_DISTANCE
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for k: int in DEBRIS:
		var angle: float = rng.randf_range(0.0, TAU)
		_debris.append(Vector2.from_angle(angle) * rng.randf_range(16.0, DEBRIS_REACH))
	_add_fade()
	_player.position = wreck_at
	_player.modulate.a = 0.0
	z_index = 1


## True while the raid should wait (the crash and the jump).
func holding() -> bool:
	return time < HOLD_SECONDS


func advance(delta: float) -> void:
	time += delta
	_fade.color.a = clampf(1.0 - time / FADE_SECONDS, 0.0, 1.0)
	if not crashed and time >= CRASH_AT:
		crashed = true
		CueBus.play(&"insertion_crash", wreck_at)
	_jump()
	queue_redraw()
	if not holding():
		_player.position = start
		_fade.visible = false
		z_index = 0
		if not landed:
			landed = true
			CueBus.play(&"insertion_land", start)


## The ship's position while it flies in (before the crash).
func ship_position() -> Vector2:
	var t: float = clampf((time - FLY_START) / (CRASH_AT - FLY_START), 0.0, 1.0)
	return fly_from.lerp(wreck_at, t * t)


## The way the wreck's nose points: into the room, the way it flew.
func nose() -> Vector2:
	return (start - wreck_at).normalized()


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


func _add_fade() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_fade = ColorRect.new()
	_fade.color = Color.WHITE
	_fade.size = Vector2(GameScreen.SOURCE_SIZE)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fade)


## The character hops from the wreck to the start, hidden until then.
func _jump() -> void:
	if time < JUMP_START:
		return
	var t: float = clampf((time - JUMP_START) / (HOLD_SECONDS - JUMP_START), 0.0, 1.0)
	_player.modulate.a = 1.0
	_player.position = wreck_at.lerp(start, t) + Vector2(0, -sin(t * PI) * HOP_HEIGHT)


func _draw() -> void:
	if not crashed:
		_draw_flying()
		return
	var t: float = clampf((time - CRASH_AT) / DEBRIS_SECONDS, 0.0, 1.0)
	var spread: float = 1.0 - (1.0 - t) * (1.0 - t)
	for k: int in _debris.size():
		draw_rect(
			Rect2(wreck_at + _debris[k] * spread - Vector2(2, 2), Vector2(4 + k % 3, 3 + k % 2)),
			DEBRIS_COLOURS[k % 3],
		)
	_draw_wreck()
	if t < 1.0:
		draw_circle(wreck_at, 20.0 + 50.0 * t, Color(1, 1, 1, 0.6 * (1.0 - t)))


## The wreck, burst through the wall from outside. It does not block, so only its
## nose reaches out over the floor.
func _draw_wreck() -> void:
	var out: Vector2 = -nose()
	draw_set_transform(wreck_at + out * BREACH_OUT, out.angle())
	draw_texture_rect_region(WRECK, Rect2(BREACH_AT, BREACH.size), BREACH)
	draw_set_transform(wreck_at + out * SHIP_OUT, nose().angle())
	draw_texture_rect_region(WRECK, Rect2(-SHIP_WRECK.size * 0.5, SHIP_WRECK.size), SHIP_WRECK)
	draw_set_transform(Vector2.ZERO)


func _draw_flying() -> void:
	if time < FLY_START:
		return
	var at: Vector2 = ship_position()
	var heading: Vector2 = (wreck_at - fly_from).normalized()
	draw_line(at - heading * 90.0, at, TRAIL, 6.0)
	draw_set_transform(at, heading.angle() + PI / 2.0, Vector2(SHIP_SCALE, SHIP_SCALE))
	draw_texture(SHIP, -SHIP.get_size() / 2.0)
	draw_set_transform(Vector2.ZERO)
