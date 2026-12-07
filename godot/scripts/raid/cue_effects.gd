extends Node2D
## Code-drawn placeholder effects for cues on CueBus: muzzle flashes, melee
## arc, hit sparks, death splats, wall sparks and dash streaks. Capped so a
## swarm wipe cannot flood it. See art bible (fx_* entries).

const MAX_EFFECTS := 256
const LIFETIMES := {
	&"rifle_shot": 0.05,
	&"pistol_shot": 0.07,
	&"melee_swing": 0.12,
	&"enemy_hit": 0.06,
	&"enemy_death": 0.3,
	&"bullet_wall": 0.08,
	&"dash": 0.15,
}
const FLASH := Color("fff2a8")
const SPARK := Color("ffe9b0")
const SPLAT := Color("8d4a6c")
const SWING := Color(1, 1, 1, 0.8)
const STREAK := Color("86a6c0")

## Reach of the melee arc drawn for melee_swing; set by the raid scene.
var melee_reach: float = 40.0
var melee_arc_degrees: float = 110.0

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


func _on_cue(id: StringName, at: Vector2, direction: Vector2) -> void:
	if not LIFETIMES.has(id):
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
		if _ages[i] >= LIFETIMES[_ids[i]]:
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
		var t: float = _ages[i] / LIFETIMES[_ids[i]]
		match _ids[i]:
			&"rifle_shot", &"pistol_shot":
				draw_circle(_positions[i], 4.0 * (1.0 - t) + 1.0, FLASH)
			&"melee_swing":
				_draw_swing(_positions[i], _directions[i], t)
			&"enemy_hit", &"bullet_wall":
				draw_rect(Rect2(_positions[i] - Vector2(1, 1), Vector2(2, 2)), SPARK)
			&"enemy_death":
				_draw_splat(_positions[i], t)
			&"dash":
				draw_line(
					_positions[i],
					_positions[i] - _directions[i] * 24.0,
					STREAK * Color(1, 1, 1, 1.0 - t),
					3.0,
				)


func _draw_swing(at: Vector2, facing: Vector2, t: float) -> void:
	var half: float = deg_to_rad(melee_arc_degrees) * 0.5
	var angle: float = facing.angle()
	draw_arc(at, melee_reach, angle - half, angle + half, 12, SWING * Color(1, 1, 1, 1.0 - t), 2.0)


func _draw_splat(at: Vector2, t: float) -> void:
	var spread: float = 4.0 + 10.0 * t
	var colour: Color = SPLAT * Color(1, 1, 1, 1.0 - t)
	for k: int in 6:
		var offset: Vector2 = Vector2.RIGHT.rotated(TAU * k / 6.0 + 0.4) * spread
		draw_rect(Rect2(at + offset - Vector2(1.5, 1.5), Vector2(3, 3)), colour)
