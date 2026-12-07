extends Node2D
## Code-drawn placeholder effects for cues on CueBus: muzzle flashes, melee
## arc, hit sparks, wall sparks and dash streaks. Capped so a swarm wipe
## cannot flood it. Deaths are drawn by the gore views. See art bible (fx_*
## entries).

const MAX_EFFECTS := 256
const LIFETIMES := {
	&"rifle_shot": 0.05,
	&"revolver_shot": 0.09,
	&"melee_swing": 0.12,
	&"enemy_hit": 0.06,
	&"bullet_wall": 0.08,
	&"dash": 0.15,
}
const FLASH := Color("fff2a8")
## Muzzle flash size per shot cue, times feel.muzzle_flash_size.
const FLASH_SCALE := { &"rifle_shot": 1.0, &"revolver_shot": 2.2 }
const SPARK := Color("ffe9b0")
const SWING := Color(1, 1, 1, 0.8)
const STREAK := Color("86a6c0")

## Melee arc and muzzle flash size come from these (shared, tuned live);
## set by the raid scene.
var melee_def: MeleeDef
var feel: FeelDef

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
			&"rifle_shot", &"revolver_shot":
				_draw_flash(_positions[i], _directions[i], t, FLASH_SCALE[_ids[i]])
			&"melee_swing":
				_draw_swing(_positions[i], _directions[i], t)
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


func _draw_swing(at: Vector2, facing: Vector2, t: float) -> void:
	var reach: float = melee_def.reach if melee_def != null else 40.0
	var arc: float = melee_def.arc_degrees if melee_def != null else 110.0
	var half: float = deg_to_rad(arc) * 0.5
	var angle: float = facing.angle()
	draw_arc(at, reach, angle - half, angle + half, 12, SWING * Color(1, 1, 1, 1.0 - t), 2.0)
