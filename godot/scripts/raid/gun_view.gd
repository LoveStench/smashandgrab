class_name GunView
extends Node2D
## Draws what GunRig keeps (Draft 53, code-drawn). The raid makes two: `under`
## the creatures for puddles, mines and turrets, and one over them for shells,
## beams, strings, bolts, burning and plague, the wind-up bar and the feeding
## pips by the player.

const PLAGUE := Color("a6e05e")
const FIRE := Color("ff8a1e")
const FIRE_CORE := Color("fff0a0")
const DARK := Color("14141a")
const STEEL := Color("8a93a0")
const TURRET := Color("5fd8d0")
const NAIL := Color("d8dce2")
const LOB_HEIGHT := 46.0
const BAR := Vector2(26.0, 3.0)
const BAR_AT := Vector2(-13.0, 19.0)
const PIP_AT := Vector2(-7.0, 25.0)

var under: bool = false
var rig: GunRig
var swarm: SwarmSim
var player: RaidPlayer

var _time: float = 0.0


func setup(gun_rig: GunRig, sim: SwarmSim, holder: RaidPlayer, below: bool) -> void:
	rig = gun_rig
	swarm = sim
	player = holder
	under = below


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	if rig == null:
		return
	if under:
		_draw_puddles()
		_draw_gadgets()
		return
	_draw_afflicted()
	_draw_bolts()
	_draw_lobs()
	_draw_beam()
	_draw_tethers()
	_draw_fx()
	_draw_meters()


func _draw_puddles() -> void:
	for k: int in rig.puddles.count():
		var size: float = rig.puddles.size(k)
		var colour: Color = rig.puddles.guns[k].tint()
		var squash := Vector2(1.0, 1.0 / PuddleSim.FLATNESS)
		draw_set_transform(rig.puddles.positions[k], 0.0, squash)
		draw_circle(Vector2.ZERO, size, Color(colour.darkened(0.55), 0.8))
		draw_circle(Vector2(-1.0, -2.0), size * 0.82, Color(colour, 0.62))
		for bubble: int in 4:
			var phase: float = fmod(_time * 0.8 + bubble * 0.27 + k * 0.13, 1.0)
			var at := Vector2.from_angle(bubble * 1.9 + k) * size * 0.55
			draw_circle(at, 1.0 + phase * 2.0, Color(colour.lightened(0.45), 1.0 - phase))
	draw_set_transform(Vector2.ZERO)


func _draw_gadgets() -> void:
	for k: int in rig.gadgets.count():
		var at: Vector2 = rig.gadgets.positions[k]
		if rig.gadgets.is_turret(k):
			_draw_turret(k, at)
		else:
			_draw_mine(at, rig.gadgets.ages[k], rig.gadgets.guns[k].tint())


func _draw_mine(at: Vector2, age: float, colour: Color) -> void:
	draw_circle(at + Vector2(0, 1), 7.0, DARK)
	draw_circle(at, 5.5, STEEL.darkened(0.3))
	for spoke: int in 4:
		var way := Vector2.from_angle(TAU * spoke / 4.0 + PI / 4.0)
		draw_line(at + way * 5.0, at + way * 8.0, STEEL, 2.0)
	var lit: bool = age >= GadgetSim.ARM_SECONDS and fmod(_time, 0.5) < 0.3
	draw_circle(at, 2.5, colour if lit else colour.darkened(0.6))


func _draw_turret(k: int, at: Vector2) -> void:
	var gun: WeaponDef = rig.gadgets.guns[k]
	var way := Vector2.from_angle(rig.gadgets.facings[k])
	for leg: int in 3:
		var foot := Vector2.from_angle(TAU * leg / 3.0 + PI / 2.0) * 10.0
		draw_line(at, at + foot, DARK, 4.0)
		draw_line(at, at + foot, STEEL.darkened(0.2), 2.0)
	draw_line(at, at + way * 13.0, DARK, 6.0)
	draw_line(at + way * 3.0, at + way * 12.0, STEEL, 3.0)
	draw_circle(at, 7.0, DARK)
	draw_circle(at, 5.5, TURRET.darkened(0.25))
	draw_circle(at - Vector2(1, 1), 2.5, TURRET)
	var left: float = 1.0 - rig.gadgets.ages[k] / gun.life_seconds
	draw_arc(at, 11.0, -PI / 2.0, -PI / 2.0 + TAU * left, 20, Color(TURRET, 0.7), 1.0)


## Flames, plague and nails on whatever carries them.
func _draw_afflicted() -> void:
	var status: SwarmStatus = swarm.status
	for i: int in swarm.count:
		if status.on[i] == 0:
			continue
		var at: Vector2 = swarm.positions[i]
		var radius: float = swarm.radius_of(i)
		if status.burn[i] > 0.0:
			var flicker: float = absf(sin(_time * 17.0 + i))
			draw_circle(at + Vector2(0, -radius * 0.5), 3.0 + flicker * 2.0, Color(FIRE, 0.8))
			draw_circle(at + Vector2(1, -radius * 0.5 - flicker * 4.0), 1.8, FIRE_CORE)
		if status.plague[i] > 0.0:
			for spot: int in 3:
				var way := Vector2.from_angle(_time * 2.0 + spot * TAU / 3.0 + i)
				draw_circle(at + way * radius * 0.8, 1.8, PLAGUE)
		if status.nailed[i] != SwarmStatus.NONE:
			draw_line(at - Vector2(5, 0), at + Vector2(5, 0), DARK, 4.0)
			draw_line(at - Vector2(5, 0), at + Vector2(5, 0), NAIL, 2.0)


func _draw_bolts() -> void:
	for k: int in rig.bolt_ids.size():
		var host: int = swarm.index_of_id(rig.bolt_ids[k])
		if host < 0:
			continue
		var tip: Vector2 = swarm.positions[host] + rig.bolt_at[k]
		var tail: Vector2 = tip - rig.bolt_along[k] * 16.0
		draw_line(tail, tip, DARK, 5.0)
		draw_line(tail, tip, STEEL, 3.0)
		var beat: bool = fmod(rig.bolt_left[k], 0.2) < 0.1
		draw_circle(tail, 3.0, FIRE_CORE if beat else FIRE)


func _draw_lobs() -> void:
	for k: int in rig.lobs.count():
		var flown: float = rig.lobs.flown(k)
		var at: Vector2 = rig.lobs.positions[k]
		var small: bool = rig.lobs.small[k] == 1
		var height: float = sin(flown * PI) * LOB_HEIGHT * (0.4 if small else 1.0)
		var size: float = 2.5 if small else 5.0
		var colour: Color = rig.lobs.guns[k].tint()
		draw_circle(at, size * 0.8, Color(0, 0, 0, 0.35))
		draw_circle(at - Vector2(0, height), size + 1.0, DARK)
		draw_circle(at - Vector2(0, height), size, colour)
		draw_circle(at - Vector2(1, height + 1), size * 0.4, colour.lightened(0.5))


func _draw_beam() -> void:
	if rig.beam_left <= 0.0 or rig.beam_gun == null:
		return
	var from: Vector2 = player.position + player.aim * RaidPlayer.MUZZLE_OFFSET
	var to: Vector2 = from + player.aim * rig.beam_length
	var pulse: float = 1.0 + 0.15 * sin(_time * 40.0)
	_draw_glow(from, to, rig.beam_gun.line_width * pulse, rig.beam_gun.tint(), 1.0)


func _draw_glow(from: Vector2, to: Vector2, half: float, colour: Color, alpha: float) -> void:
	draw_line(from, to, Color(colour, 0.35 * alpha), half * 2.0 + 4.0)
	draw_line(from, to, Color(colour, 0.85 * alpha), maxf(half * 1.4, 2.0))
	draw_line(from, to, Color(1, 1, 0.92, alpha), maxf(half * 0.5, 1.0))


func _draw_tethers() -> void:
	if rig.tether_left <= 0.0:
		return
	var from: Vector2 = player.position + player.aim * RaidPlayer.MUZZLE_OFFSET
	for id: int in rig.tethered:
		var host: int = swarm.index_of_id(id)
		if host < 0:
			continue
		var to: Vector2 = swarm.positions[host]
		var side: Vector2 = from.direction_to(to).orthogonal()
		var path := PackedVector2Array()
		for step: int in 9:
			var along: float = step / 8.0
			var sway: float = sin(along * PI) * sin(_time * 14.0 + along * 7.0) * 6.0
			path.append(from.lerp(to, along) + side * sway)
		draw_polyline(path, Color("5e1a28"), 4.0)
		draw_polyline(path, Color("e0485e"), 2.0)
		var beat: float = fmod(_time * 2.5, 1.0)
		draw_circle(to.lerp(from, beat), 3.0, Color("ff9aa8"))


func _draw_fx() -> void:
	var fx: GunFx = rig.fx
	for k: int in fx.count():
		var fade: float = 1.0 - fx.ages[k] / fx.lives[k]
		var colour: Color = fx.colours[k]
		var at: Vector2 = fx.points[k][0]
		match fx.kinds[k]:
			GunFx.Kind.LINE:
				if fx.points[k].size() == 2:
					_draw_glow(at, fx.points[k][1], fx.sizes[k] * fade, colour, fade)
				else:
					draw_polyline(fx.points[k], Color(colour, fade), fx.sizes[k])
			GunFx.Kind.RING:
				var size: float = fx.sizes[k] * (1.0 - fade * 0.5)
				draw_circle(at, size, Color(colour, 0.35 * fade))
				draw_arc(at, size, 0.0, TAU, 28, Color(colour, fade), 2.0)
			GunFx.Kind.ARC:
				var from: float = fx.angles[k] - fx.halves[k]
				var to: float = fx.angles[k] + fx.halves[k]
				for ring: int in 3:
					var reach: float = fx.sizes[k] * (1.0 - fade * 0.7) * (0.6 + ring * 0.2)
					draw_arc(at, reach, from, to, 16, Color(colour, fade), 2.0)


## The wind-up or charge bar, and the feeding pips.
func _draw_meters() -> void:
	if player.state.is_dead() or not player.visible:
		return
	var gun: WeaponDef = player.armament.current()
	var full: float = player.armament.spin if gun.spin_seconds > 0.0 else player.armament.charge
	if full > 0.0:
		var at: Vector2 = player.position + BAR_AT
		draw_rect(Rect2(at - Vector2.ONE, BAR + Vector2.ONE * 2.0), DARK)
		draw_rect(Rect2(at, Vector2(BAR.x * full, BAR.y)), FIRE_CORE if full >= 1.0 else FIRE)
	if gun.flesh:
		for pip: int in WeaponDef.FED_STAGES:
			var at: Vector2 = player.position + PIP_AT + Vector2(pip * 7.0, 0.0)
			draw_circle(at, 3.0, DARK)
			var on: bool = pip < rig.fed.stage()
			draw_circle(at, 2.0, Color("e0485e") if on else Color("4a2030"))
