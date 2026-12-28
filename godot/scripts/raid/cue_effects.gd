extends Node2D
## Code-drawn placeholder effects for cues on CueBus: muzzle flashes,
## cut bullets, hit sparks, wall sparks and dash streaks. Capped so a swarm wipe
## cannot flood it. Deaths are drawn by the gore views. See art bible (fx_*
## entries).

const MAX_EFFECTS := 256
const LIFETIMES := {
	&"rifle_shot": 0.05,
	&"revolver_shot": 0.09,
	&"smg_shot": 0.04,
	&"shotgun_shot": 0.1,
	&"minigun_shot": 0.04,
	&"nailgun_shot": 0.05,
	&"sawn_off_shot": 0.1,
	&"rail_lance_shot": 0.12,
	&"harpoon_cannon_shot": 0.1,
	&"hand_cannon_shot": 0.09,
	&"grenade_launcher_shot": 0.08,
	&"cluster_mortar_shot": 0.12,
	&"prospector_shot": 0.05,
	&"turret_fire": 0.04,
	&"shot_cut": 0.3,
	&"blast_land": 0.35,
	&"ring_burst": 0.3,
	&"enemy_hit": 0.06,
	&"bullet_wall": 0.08,
	&"dash": 0.15,
	&"enemy_aggro": 0.3,
	&"spitter_windup": 0.5,
	&"spitter_shot": 0.1,
	&"enemy_shot_wall": 0.15,
	&"bulkhead_hit": 0.08,
	&"bulkhead_break": 0.4,
	&"bulkhead_blocked": 0.4,
	&"brute_footfall": 0.3,
	&"pod_alarm_start": 0.6,
	&"pod_alarm_tick": 0.4,
	&"extraction": 0.8,
	&"bloater_burst": 0.35,
	&"lasso_throw": 0.12,
	&"lasso_grab": 0.3,
	&"lasso_break": 0.25,
	&"howler_scream": 0.6,
	&"nest_wake": 0.6,
	&"nest_spawn": 0.3,
	&"nest_destroyed": 0.7,
	&"pack_alert": 0.5,
	&"loot_burst": 0.25,
	&"loot_jackpot": 0.8,
	&"lucky_drop": 1.6,
	&"blueprint_drop": 1.2,
	&"stim_use": 0.6,
	&"kit_deny": 0.3,
	&"grenade_blast": 0.4,
	&"rocket_blast": 0.5,
	&"pickup_power": 0.2,
	&"pickup_item": 0.2,
	&"pickup_rare": 0.4,
}
const BLAST := Color("e6f0a0")
## Reach of the bloater blast ring; set from data by the raid scene.
const DEFAULT_BLAST_RADIUS := 72.0
const DUST := Color("8a8478")
const RING := Color(1, 1, 1, 0.8)
const FLASH := Color("fff2a8")
## Muzzle flash size per shot cue, times feel.muzzle_flash_size.
const FLASH_SCALE := {
	&"rifle_shot": 1.0,
	&"revolver_shot": 2.2,
	&"smg_shot": 0.8,
	&"shotgun_shot": 2.8,
	&"rpg_shot": 3.2,
	&"minigun_shot": 0.9,
	&"nailgun_shot": 0.8,
	&"sawn_off_shot": 3.2,
	&"rail_lance_shot": 2.6,
	&"harpoon_cannon_shot": 2.4,
	&"hand_cannon_shot": 2.6,
	&"grenade_launcher_shot": 1.8,
	&"cluster_mortar_shot": 2.8,
	&"prospector_shot": 1.0,
	&"turret_fire": 0.7,
}
const SPARK := Color("ffe9b0")
const STREAK := Color("86a6c0")
## Bits and loot burst effects: the bits chip colour.
const LOOT_IVORY := Color("e8e2c8")

## Muzzle flash size comes from this (shared, tuned live); set by the raid
## scene.
var feel: FeelDef

var blast_radius: float = DEFAULT_BLAST_RADIUS
## Reach of the frag grenade's blast ring; set from data by the raid scene.
var grenade_radius: float = DEFAULT_BLAST_RADIUS
## Reach of the last RPG blast ring; the raid sets it before each blast cue.
var rocket_radius: float = DEFAULT_BLAST_RADIUS
## Reach of a marked blast; set from data by the raid scene.
var marked_radius: float = 42.0
var _lifetimes: Dictionary = LIFETIMES.duplicate()
var _ids: Array[StringName] = []
var _positions := PackedVector2Array()
var _directions := PackedVector2Array()
var _ages := PackedFloat32Array()


func _enter_tree() -> void:
	CueBus.cue.connect(_on_cue)


func _exit_tree() -> void:
	CueBus.cue.disconnect(_on_cue)


func active_count() -> int:
	return _ids.size()


## Effects currently showing for cue `id` (tests).
func active_of(id: StringName) -> int:
	return _ids.count(id)


## Matches an effect's length to data (the spitter tell lasts its wind-up).
func set_lifetime(id: StringName, seconds: float) -> void:
	if _lifetimes.has(id):
		_lifetimes[id] = maxf(seconds, 0.01)


func _on_cue(id: StringName, at: Vector2, direction: Vector2) -> void:
	if not _lifetimes.has(id):
		return
	if _ids.size() >= MAX_EFFECTS:
		_remove(0)
	_ids.append(id)
	_positions.append(at)
	_directions.append(direction)
	_ages.append(0.0)


func _process(delta: float) -> void:
	var i: int = _ids.size() - 1
	while i >= 0:
		_ages[i] += delta
		if _ages[i] >= _lifetimes[_ids[i]]:
			_remove(i)
		i -= 1
	queue_redraw()


func _remove(i: int) -> void:
	_ids.remove_at(i)
	_positions.remove_at(i)
	_directions.remove_at(i)
	_ages.remove_at(i)


func _draw() -> void:
	for i: int in _ids.size():
		var t: float = _ages[i] / _lifetimes[_ids[i]]
		if _draw_raid(_ids[i], _positions[i], t):
			continue
		if FLASH_SCALE.has(_ids[i]):
			_draw_flash(_positions[i], _directions[i], t, FLASH_SCALE[_ids[i]])
			continue
		match _ids[i]:
			&"shot_cut":
				_draw_cut(_positions[i], _directions[i], t)
			&"enemy_hit", &"bullet_wall":
				draw_rect(Rect2(_positions[i] - Vector2(1, 1), Vector2(2, 2)), SPARK)
			&"dash":
				draw_line(
					_positions[i],
					_positions[i] - _directions[i] * 24.0,
					STREAK * Color(1, 1, 1, 1.0 - t),
					3.0,
				)


## A disc plus a short streak along the shot, shrinking over the flash's life.
func _draw_flash(at: Vector2, facing: Vector2, t: float, scale: float) -> void:
	var size: float = (feel.muzzle_flash_size if feel != null else 4.0) * scale
	var radius: float = size * 0.5 * (1.0 - t) + 1.0
	draw_circle(at, radius, FLASH)
	if facing != Vector2.ZERO:
		draw_line(at, at + facing * size * 1.5 * (1.0 - t), FLASH, maxf(radius * 0.8, 1.0))


## A bullet cut by the slash (Draft 68): cream squares thrown on along the
## swing and a yellow ring. Never magenta: it is not enemy fire any more.
func _draw_cut(at: Vector2, facing: Vector2, t: float) -> void:
	for k: int in 8:
		var way: Vector2 = Vector2.from_angle(facing.angle() + (k - 3.5) * 0.4)
		var spot: Vector2 = at + way * (8.0 + 42.0 * t)
		draw_rect(Rect2(spot - Vector2(2, 2), Vector2(5, 5)), Color(UiStyle.PAPER, 1.0 - t))
	draw_arc(at, 4.0 + 18.0 * t, 0.0, TAU, 20, Color(UiStyle.BRAND, 1.0 - t), 3.0)


## Stage 2a effects; returns false if `id` is not one of them.
func _draw_raid(id: StringName, at: Vector2, t: float) -> bool:
	var fade := Color(1, 1, 1, 1.0 - t)
	match id:
		&"enemy_aggro":
			draw_arc(at, 6.0 + 10.0 * t, 0.0, TAU, 12, RING * fade, 1.5)
		&"spitter_windup":
			draw_arc(at, 20.0 - 12.0 * t, 0.0, TAU, 16, RaidPalette.ENEMY_FIRE, 2.0)
			draw_circle(at, 2.0 + 3.0 * t, RaidPalette.ENEMY_FIRE)
		&"spitter_shot":
			draw_circle(at, 6.0 * (1.0 - t) + 1.0, RaidPalette.ENEMY_FIRE)
		&"enemy_shot_wall":
			for k: int in 4:
				var out: Vector2 = Vector2.from_angle(k * TAU / 4 + 0.6) * (2.0 + 8.0 * t)
				draw_rect(
					Rect2(at + out - Vector2.ONE, Vector2(2, 2)),
					RaidPalette.ENEMY_FIRE * fade,
				)
		&"bulkhead_hit":
			draw_rect(Rect2(at - Vector2(2, 2), Vector2(4, 4)), SPARK)
		&"bulkhead_break":
			draw_arc(at, 8.0 + 40.0 * t, 0.0, TAU, 24, RaidPalette.BULKHEAD * fade, 3.0)
		&"bulkhead_blocked":
			draw_line(at + Vector2(-6, -6), at + Vector2(6, 6), RING * fade, 2.0)
			draw_line(at + Vector2(-6, 6), at + Vector2(6, -6), RING * fade, 2.0)
		&"brute_footfall":
			draw_arc(at, 10.0 + 18.0 * t, 0.0, TAU, 16, DUST * fade, 2.0)
		&"pod_alarm_start", &"pod_alarm_tick":
			draw_arc(at, 16.0 + 56.0 * t, 0.0, TAU, 32, RING * fade, 2.0)
		&"blast_land":
			var reach: float = marked_radius * (0.7 + 0.3 * t)
			draw_circle(at, reach, Color(RaidPalette.ENEMY_FIRE, 0.75 * (1.0 - t)))
			draw_circle(at, reach * 0.5 * (1.0 - t), Color(1, 1, 1, 1.0 - t))
		&"ring_burst":
			draw_arc(at, 12.0 + 26.0 * t, 0.0, TAU, 24, RaidPalette.ENEMY_FIRE * fade, 4.0)
		&"extraction":
			draw_arc(at, 16.0 + 200.0 * t, 0.0, TAU, 48, RING * fade, 4.0)
		_:
			return _draw_roster(id, at, t)
	return true


## Stage 2b effects; returns false if `id` is not one of them.
func _draw_roster(id: StringName, at: Vector2, t: float) -> bool:
	var fade := Color(1, 1, 1, 1.0 - t)
	match id:
		&"bloater_burst":
			draw_circle(at, blast_radius * minf(t * 3.0, 1.0), Color(BLAST, 0.35 * (1.0 - t)))
			draw_arc(at, blast_radius * minf(t * 3.0, 1.0), 0.0, TAU, 32, BLAST * fade, 3.0)
		&"lasso_throw":
			draw_circle(at, 5.0 * (1.0 - t) + 1.0, RaidPalette.ENEMY_FIRE)
		&"lasso_grab":
			draw_arc(at, 14.0 - 4.0 * t, 0.0, TAU, 16, RaidPalette.ENEMY_FIRE * fade, 2.5)
		&"lasso_break":
			for k: int in 5:
				var out: Vector2 = Vector2.from_angle(k * TAU / 5 + 0.3) * (4.0 + 14.0 * t)
				draw_rect(
					Rect2(at + out - Vector2.ONE, Vector2(2, 2)),
					RaidPalette.ENEMY_FIRE * fade,
				)
		&"howler_scream":
			for r: int in 3:
				var radius: float = 20.0 + (140.0 + r * 30.0) * t
				draw_arc(at, radius, 0.0, TAU, 40, RaidPalette.WARNING * fade, 3.0 - r)
			for k: int in 12:
				var out: Vector2 = Vector2.from_angle(k * TAU / 12)
				draw_line(
					at + out * (24.0 + 90.0 * t),
					at + out * (40.0 + 120.0 * t),
					RaidPalette.WARNING * fade,
					2.0,
				)
		&"nest_wake", &"pack_alert":
			draw_arc(at, 20.0 + 60.0 * t, 0.0, TAU, 32, RING * fade, 2.0)
			draw_arc(at, 10.0 + 30.0 * t, 0.0, TAU, 24, RING * fade, 1.0)
		&"nest_spawn":
			draw_arc(at, 22.0 + 10.0 * t, 0.0, TAU, 24, RaidPalette.BLOOD_CORE * fade, 2.0)
		&"nest_destroyed":
			draw_arc(at, 20.0 + 90.0 * t, 0.0, TAU, 40, RaidPalette.BLOOD_CORE * fade, 4.0)
		_:
			return _draw_loot(id, at, t)
	return true


## Stage 3 loot effects; returns false if `id` is not one of them.
func _draw_loot(id: StringName, at: Vector2, t: float) -> bool:
	var fade := Color(1, 1, 1, 1.0 - t)
	match id:
		&"loot_burst":
			draw_arc(at, 8.0 + 22.0 * t, 0.0, TAU, 20, LOOT_IVORY * fade, 2.0)
		&"loot_jackpot":
			_draw_jackpot(at, t, fade)
		&"lucky_drop":
			_draw_lucky(at, t, fade)
		&"blueprint_drop":
			_draw_blueprint(at, t, fade)
		&"pickup_power", &"pickup_item":
			draw_arc(at, 4.0 + 8.0 * t, 0.0, TAU, 12, RING * fade, 1.5)
		&"pickup_rare":
			draw_arc(at, 6.0 + 26.0 * t, 0.0, TAU, 24, Rarity.COLORS[Rarity.RARE] * fade, 2.5)
		_:
			return _draw_kit(id, at, t)
	return true


## Nest fountain (Draft 19, N1): an ivory double ring opening to 96px with
## eight short rays, so it reads as loot (ivory, like bits) next to the red
## nest_destroyed ring.
func _draw_jackpot(at: Vector2, t: float, fade: Color) -> void:
	var reach: float = 16.0 + 80.0 * t
	draw_arc(at, reach, 0.0, TAU, 40, LOOT_IVORY * fade, 3.0)
	draw_arc(at, reach * 0.7, 0.0, TAU, 32, LOOT_IVORY * fade, 1.5)
	for k: int in 8:
		var way: Vector2 = Vector2.from_angle(TAU * k / 8.0 + 0.2)
		draw_line(at + way * (reach + 4.0), at + way * (reach + 12.0), LOOT_IVORY * fade, 2.0)


## A lucky drop (Draft 41): a turning star of twelve rays through the
## prismatic wheel, long and wide so it cannot be missed.
func _draw_lucky(at: Vector2, t: float, fade: Color) -> void:
	var reach: float = 24.0 + 110.0 * sqrt(t)
	for k: int in 12:
		var way: Vector2 = Vector2.from_angle(TAU * k / 12.0 + t * 1.5)
		var hue := Color.from_hsv(fposmod(k / 12.0 + t, 1.0), 0.45, 1.0) * fade
		draw_line(at + way * reach * 0.35, at + way * reach, hue, 3.0)
	draw_arc(at, reach * 0.35, 0.0, TAU, 32, RING * fade, 2.0)


## A blueprint landed (Draft 56): two pages opening out, corner to corner, in
## prismatic's shifting colour, so it stands apart from the round loot rings.
func _draw_blueprint(at: Vector2, t: float, fade: Color) -> void:
	var hue := Color.from_hsv(fposmod(t, 1.0), 0.45, 1.0) * fade
	for k: int in 2:
		var half: Vector2 = Vector2(12, 15) * (1.0 + (2.0 + k) * sqrt(t))
		draw_rect(Rect2(at - half, half * 2.0), hue, false, 3.0 - k)


## Stage 3 kit effects (stim, refusal, grenade blast, RPG blast); false if `id` is not one.
func _draw_kit(id: StringName, at: Vector2, t: float) -> bool:
	var fade := Color(1, 1, 1, 1.0 - t)
	match id:
		&"stim_use":
			for k: int in 3:
				var r: float = 10.0 + 8.0 * k + 14.0 * t
				draw_arc(
					at,
					r,
					0.0,
					TAU,
					24,
					RING * Color(1, 1, 1, (0.6 - 0.15 * k) * (1.0 - t)),
					2.0,
				)
		&"kit_deny":
			var c: Vector2 = at + Vector2(0, -18)
			draw_line(c + Vector2(-4, -4), c + Vector2(4, 4), DUST * fade, 2.0)
			draw_line(c + Vector2(-4, 4), c + Vector2(4, -4), DUST * fade, 2.0)
		&"grenade_blast":
			var reach: float = grenade_radius * minf(t * 3.0, 1.0)
			draw_circle(at, reach, Color(BLAST, 0.4 * (1.0 - t)))
			draw_arc(at, reach, 0.0, TAU, 32, BLAST * fade, 3.0)
		&"rocket_blast":
			var reach: float = rocket_radius * minf(t * 4.0, 1.0)
			draw_circle(at, reach, Color(BLAST, 0.5 * (1.0 - t)))
			draw_arc(at, reach, 0.0, TAU, 40, BLAST * fade, 4.0)
			draw_arc(at, reach * 0.6, 0.0, TAU, 32, FLASH * fade, 2.0)
		_:
			return false
	return true
