extends GdUnitTestSuite
## The slash and the bullet patterns in the raid level (Draft 68).

const LEVEL := preload("res://scenes/raid/raid_level.tscn")

var _cues: Array[StringName] = []
var _level: RaidLevel


func before_test() -> void:
	_cues.clear()
	CueBus.cue.connect(_record_cue)
	_level = auto_free(LEVEL.instantiate())
	_level.invulnerable = true
	_level.write_run_log = false
	_level.arrivals = false
	_level.place_sleepers = false
	_level.restart_on_interact = false
	scene_runner(_level)
	await _ticks(2)


func after_test() -> void:
	CueBus.cue.disconnect(_record_cue)
	Input.action_release("melee")


func _record_cue(id: StringName, _at: Vector2, _direction: Vector2) -> void:
	_cues.append(id)


func _ticks(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


## Calls up one pattern and puts its shooters in sight of the player.
func _bring(pattern_id: String) -> void:
	for pattern: ShotPattern in _level.troop.def.patterns:
		pattern.weight = 1.0 if pattern.id == pattern_id else 0.0
	_level.troop.call_up(2, 100, 100)
	var ids := PackedInt32Array()
	var type: int = _level._roll_type(_level.troop.pattern.creature)
	for k: int in _level.troop.pattern.group:
		var at: Vector2 = _level.player.position + Vector2(70 + k * 8, 0)
		ids.append(_level.swarm.ids[_level.swarm.spawn(at, type, true)])
	_level.swarm.reindex()
	_level.troop.placed(ids)


func test_patterns_slash_cuts_a_bullet_in_the_air() -> void:
	var player: RaidPlayer = _level.player
	Input.action_press("melee")
	await _ticks(2)
	_level.shots.fire(player.position + player.aim * 30.0, -player.aim, 60.0, 5.0, 5.0)
	await _ticks(3)
	assert_array(_cues).contains([&"melee_swing", &"shot_cut"])
	assert_int(_level.shots.count).is_equal(0)


func test_patterns_fan_glows_then_fires() -> void:
	_bring("fan")
	await _ticks(60)
	assert_array(_cues).contains([&"pattern_tell", &"pattern_volley"])


func test_patterns_marked_blast_is_marked_then_lands() -> void:
	_bring("marked_blast")
	await _ticks(120)
	assert_array(_cues).contains([&"blast_mark", &"blast_land"])


func test_patterns_ring_bursts_when_its_carrier_dies() -> void:
	_bring("death_ring")
	await _ticks(2)
	for i: int in _level.swarm.count:
		_level.swarm.damage(i, 10000.0, Vector2.ZERO)
	await _ticks(2)
	assert_array(_cues).contains([&"ring_burst"])
