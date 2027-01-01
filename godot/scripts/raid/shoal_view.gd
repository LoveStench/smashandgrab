class_name ShoalView
extends Node2D
## Draws Her and where she is about to land. While she hunts the lights are down, and
## as she crouches the room goes dark round the two of you. Her sheet is 13 frames in a row: four
## of walking, five of her face opening and four of it raking (art bible
## art_raid_her). A hand she has lost is left out of the picture.

const SHEET := preload("res://assets/art/raid/her.png")
const SIDE := 160.0
const SIZE := 1.15
const LEAP_GROWS := 0.37
const LEAP_LIFTS := 30.0
const WALK_FPS := 3.0
const OPENS := 3.6
const SHUTS := 5.0
const DARK := Color(0.008, 0.03, 0.05, 0.72)
const DARK_IN := 6.0
## The share of that dark for as long as she hunts you.
const HUNTED := 0.6
## Fainter than the swarm's: a fast gun keeps her lit, and her face must show.
const LIT := Color(1.35, 1.35, 1.35)
const ANGRY := Color("ff5a5a")
## Her mouth is open all through these.
const GAPING: Array[ShoalHer.State] = [
	ShoalHer.State.OPEN,
	ShoalHer.State.SHRIEK,
	ShoalHer.State.CHARGE,
]
const PAD := Vector2(42, 36)
## The parts of a frame always drawn, then her two hands.
const BODY: Array[Rect2] = [
	Rect2(0, 0, 10, 160),
	Rect2(74, 0, 86, 160),
	Rect2(10, 0, 64, 10),
	Rect2(10, 63, 64, 34),
	Rect2(10, 150, 64, 10),
]
const HANDS: Array[Rect2] = [Rect2(10, 10, 64, 53), Rect2(10, 97, 64, 53)]

var shoal: Shoal
var _clock: float = 0.0
var _mouth: float = 0.0
var _dark: float = 0.0
var _her := Node2D.new()


func _ready() -> void:
	add_child(_her)
	_her.draw.connect(_draw_her)


func _process(delta: float) -> void:
	_clock += delta
	visible = shoal.is_here() or _dark > 0.0
	if not visible:
		return
	var her: ShoalHer = shoal.her
	_her.visible = her != null
	var hush: bool = her != null and (her.state == ShoalHer.State.CROUCH or her.is_airborne())
	_dark = move_toward(
		_dark,
		1.0 if hush else (HUNTED if shoal.is_hunting() else 0.0),
		delta * DARK_IN,
	)
	if her != null:
		var wide: bool = hush or her.state in GAPING
		_mouth = clampf(_mouth + (delta * OPENS if wide else -delta * SHUTS), 0.0, 1.0)
		_her.z_index = 1 if her.state == ShoalHer.State.LEAP else 0
		_her.queue_redraw()
	queue_redraw()


## The frame her face is at.
func frame() -> int:
	var state: ShoalHer.State = shoal.her.state
	if _mouth < 0.1:
		return int(_clock * WALK_FPS) % 4
	if _mouth < 1.0:
		return 4 + mini(4, int(_mouth * 5.0))
	if state in [ShoalHer.State.HAS, ShoalHer.State.OPEN, ShoalHer.State.CHARGE]:
		return 9 + int(_clock * (4.0 if state == ShoalHer.State.OPEN else 9.0)) % 4
	return 8


func _draw() -> void:
	if _dark > 0.0:
		var view: Rect2 = get_canvas_transform().affine_inverse() * get_viewport_rect()
		draw_rect(view.grow(32.0), Color(DARK, DARK.a * _dark))
	if shoal.her != null:
		_draw_landing(shoal.her)


## Her shadow where she means to come down: white while it follows you, red once
## it has stopped.
func _draw_landing(her: ShoalHer) -> void:
	var flying: bool = her.state == ShoalHer.State.LEAP
	if not flying and her.state != ShoalHer.State.CROUCH:
		return
	var near: float = 1.0 if flying else 1.0 - her.left / her.full
	draw_set_transform(her.target, 0.0, PAD / PAD.x * (0.4 + 0.6 * near))
	draw_circle(Vector2.ZERO, PAD.x, Color(0, 0, 0, 0.8))
	var colour: Color = ANGRY if flying or her.locked else Color.WHITE
	draw_arc(Vector2.ZERO, PAD.x, 0.0, TAU, 40, colour, 2.0 + 2.0 * near)
	draw_set_transform(Vector2.ZERO)


func _draw_her() -> void:
	var her: ShoalHer = shoal.her
	if her == null:
		return
	var up: float = sin(PI * her.flown) if her.state == ShoalHer.State.LEAP else 0.0
	var tremble: float = 0.0
	if her.state == ShoalHer.State.CROUCH:
		tremble = sin(_clock * 60.0) * 1.2
	elif her.state == ShoalHer.State.SHRIEK:
		tremble = sin(_clock * 70.0) * 4.0
	var at: Vector2 = her.at + Vector2(tremble, -up * LEAP_LIFTS)
	var size: float = SIZE + up * LEAP_GROWS
	_her.draw_set_transform(at, her.facing, Vector2(size, size))
	var lit: bool = her.i < shoal.swarm.count and shoal.swarm.flash[her.i] > 0.0
	for part: Rect2 in BODY + HANDS.slice(her.tier):
		_her.draw_texture_rect_region(
			SHEET,
			Rect2(part.position - Vector2(SIDE, SIDE) * 0.5, part.size),
			Rect2(part.position + Vector2(frame() * SIDE, 0), part.size),
			LIT if lit else Color.WHITE,
		)
