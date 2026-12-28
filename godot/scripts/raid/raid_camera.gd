class_name RaidCamera
extends Camera2D
## The raid camera's feel: leads towards the aim, kicks back on each shot and
## shakes on kills, melee hits, damage and the insertion crash (trauma model,
## see ScreenShake).
## Kills, melee hits and damage come from cues on CueBus; shots come from the
## player through shot(), scaled by the weapon's punch. The player sets `aim`
## and `feel`.

var feel: FeelDef
var aim := Vector2.RIGHT

var shake := ScreenShake.new(11)
var _lead := Vector2.ZERO
var _kick := Vector2.ZERO


func _enter_tree() -> void:
	CueBus.cue.connect(_on_cue)


func _exit_tree() -> void:
	CueBus.cue.disconnect(_on_cue)


func _process(delta: float) -> void:
	if feel == null:
		return
	shake.tick(delta, feel.shake_decay)
	_lead = _lead.lerp(aim * feel.camera_lead, minf(feel.camera_lead_speed * delta, 1.0))
	_kick = _kick.lerp(Vector2.ZERO, minf(feel.camera_kick_return * delta, 1.0))
	offset = (_lead + _kick).round() + shake.offset(feel.shake_max_offset * Settings.shake())


## A shot fired along `direction`; punch scales the shake and kick.
func shot(direction: Vector2, punch: float) -> void:
	if feel == null:
		return
	shake.add(feel.shake_fire * punch)
	_kick -= direction * feel.camera_kick * punch


func _on_cue(id: StringName, _at: Vector2, _direction: Vector2) -> void:
	if feel == null:
		return
	match id:
		&"enemy_death":
			shake.add(feel.shake_kill)
		&"melee_hit":
			shake.add(feel.shake_melee_hit)
		&"player_hurt", &"player_death":
			shake.add(feel.shake_hurt)
		&"insertion_crash":
			shake.add(1.0)
