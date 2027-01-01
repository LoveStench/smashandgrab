class_name BladeView
extends Node2D
## The Tail blade in your hands (art bible fx_tail_blade): it rests on the side the last
## cut ended, sweeps across with a thick bone crescent behind it, and shoots straight out
## on the stab. A child of the player. Code-drawn from the gun's own picture.

const SIZE_STEP := 2
## Where the hand is on the picture, and how far that hand is from your middle.
const GRIP := 14.0
const HAND := 8.0
const SWEEP_SECONDS := 0.13
const TRAIL_SECONDS := 0.22
const STAB_SECONDS := 0.24
## The blade's own length past the hand.
const LENGTH := 92.0
const EDGE := Vector2(5.0, 30.0)
const BLADE := Vector2(0.0, 20.0)

var combo: BladeCombo
var player: RaidPlayer
var _picture: Texture2D


func _process(_delta: float) -> void:
	var gun: WeaponDef = player.armament.current()
	visible = gun != null and gun.stab_every > 0 and not player.state.is_dead()
	if visible:
		queue_redraw()


func _draw() -> void:
	var gun: WeaponDef = player.armament.current()
	if gun == null or gun.stab_every == 0:
		return
	if _picture == null:
		_picture = GunLooks.gun(gun.id, SIZE_STEP)
	var half: float = deg_to_rad(gun.arc_degrees) * 0.5
	var out: float = 0.0
	var turn: float = player.aim.angle() + rest_angle(half)
	if combo.stabbing and combo.age < STAB_SECONDS:
		turn = combo.aim.angle()
		out = (gun.stab_reach - LENGTH) * sin(PI * ease(combo.age / STAB_SECONDS, 0.5))
		_draw_stab(turn, out, gun)
	elif not combo.stabbing and combo.age < TRAIL_SECONDS:
		turn = combo.aim.angle() + swept(combo.age, half)
		_draw_trail(half, gun)
	# Turned over on the far side, so the edge always leads.
	draw_set_transform(Vector2.ZERO, turn, Vector2(1.0, -combo.side))
	draw_texture(_picture, Vector2(HAND + out - GRIP, -_picture.get_height() * 0.5))


## Where it hangs between blows, from your aim: out to the side it last went to.
func rest_angle(half: float) -> float:
	return -combo.side * half * 0.8


## How far round from the aim the blade is, `age` seconds into a cut.
func swept(age: float, half: float) -> float:
	var gone: float = ease(clampf(age / SWEEP_SECONDS, 0.0, 1.0), 0.45)
	return lerpf(combo.side * half, -combo.side * half, gone)


func _draw_trail(half: float, gun: WeaponDef) -> void:
	var t: float = combo.age / TRAIL_SECONDS
	draw_set_transform(Vector2.ZERO, combo.aim.angle(), Vector2(1.0, -combo.side))
	var reach: float = gun.max_range + RaidPlayer.MUZZLE_OFFSET
	for layer: Vector2 in [EDGE, BLADE]:
		var ink: Color = UiStyle.INK if layer == EDGE else gun.tint()
		var shape: PackedVector2Array = SlashView.crescent(t, half * 2.0, reach + layer.x, layer.y)
		draw_colored_polygon(shape, Color(ink, 1.0 - t))


## A long white needle of air ahead of the point.
func _draw_stab(turn: float, out: float, gun: WeaponDef) -> void:
	var fade: float = 1.0 - combo.age / STAB_SECONDS
	var tip: float = HAND + LENGTH + out
	draw_set_transform(Vector2.ZERO, turn)
	draw_colored_polygon(
		PackedVector2Array(
			[Vector2(20, -gun.line_width), Vector2(tip, 0), Vector2(20, gun.line_width)]
		),
		Color(gun.tint(), 0.7 * fade),
	)
