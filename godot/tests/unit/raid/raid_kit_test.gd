extends GdUnitTestSuite
## Stims (Q) and grenades (G): the starting kit, refusals that spend
## nothing, and use that spends one.

const FROM := Vector2(160, 160)

var _grid: RoomGrid
var _state: PlayerState
var _kit: RaidKit


func before_test() -> void:
	_grid = TestDefs.open_grid(40, 12)
	var player: PlayerDef = TestDefs.player(
		{ "stim_cap": 5.0, "grenade_cap": 5.0, "starting_stims": 2.0, "starting_grenades": 2.0 }
	)
	_state = PlayerState.new(player)
	_kit = RaidKit.new(KitDef.new(), player)


func test_kit_starts_with_the_starting_kit() -> void:
	assert_int(_kit.consumables.stims).is_equal(2)
	assert_int(_kit.consumables.grenades).is_equal(2)


func test_kit_starting_kit_is_capped() -> void:
	var player: PlayerDef = TestDefs.player({ "stim_cap": 1.0, "starting_stims": 4.0 })
	assert_int(RaidKit.new(KitDef.new(), player).consumables.stims).is_equal(1)


func test_kit_real_data_starts_with_two_of_each() -> void:
	var kit := RaidKit.new(GameData.kit(), GameData.player())
	assert_int(kit.consumables.stims).is_equal(2)
	assert_int(kit.consumables.grenades).is_equal(2)


func test_kit_stim_heals_and_spends_one() -> void:
	_state.take_damage(50.0)
	assert_bool(_kit.use_stim(_state)).is_true()
	assert_int(_kit.consumables.stims).is_equal(1)
	assert_bool(_state.is_healing()).is_true()


func test_kit_stim_refused_at_full_health() -> void:
	assert_bool(_kit.use_stim(_state)).is_false()
	assert_int(_kit.consumables.stims).is_equal(2)


func test_kit_stim_refused_while_one_is_healing() -> void:
	_state.take_damage(80.0)
	_kit.use_stim(_state)
	assert_bool(_kit.use_stim(_state)).is_false()
	assert_int(_kit.consumables.stims).is_equal(1)


func test_kit_stim_refused_with_none_left() -> void:
	_kit.consumables.stims = 0
	_state.take_damage(50.0)
	assert_bool(_kit.use_stim(_state)).is_false()
	assert_bool(_state.is_healing()).is_false()


func test_kit_stim_refused_when_dead() -> void:
	_state.take_damage(500.0)
	assert_bool(_kit.use_stim(_state)).is_false()
	assert_int(_kit.consumables.stims).is_equal(2)


func test_kit_grenade_throw_spends_one() -> void:
	assert_bool(_kit.throw_grenade(FROM, FROM + Vector2(100, 0), _grid)).is_true()
	assert_int(_kit.consumables.grenades).is_equal(1)
	assert_int(_kit.grenades.count()).is_equal(1)


func test_kit_grenade_refused_with_none_left() -> void:
	_kit.consumables.grenades = 0
	assert_bool(_kit.throw_grenade(FROM, FROM + Vector2(100, 0), _grid)).is_false()
	assert_int(_kit.grenades.count()).is_equal(0)


func test_kit_grenade_refused_with_too_many_in_the_air_spends_nothing() -> void:
	_kit.consumables.add_grenades(5)
	for k: int in _kit.def.grenade_max_in_air:
		_kit.throw_grenade(FROM, FROM + Vector2(100, 0), _grid)
	var left: int = _kit.consumables.grenades
	assert_bool(_kit.throw_grenade(FROM, FROM + Vector2(100, 0), _grid)).is_false()
	assert_int(_kit.consumables.grenades).is_equal(left)


func test_kit_step_bursts_grenades_after_the_fuse() -> void:
	_kit.throw_grenade(FROM, FROM + Vector2(100, 0), _grid)
	for k: int in 70:
		_kit.step(1.0 / 60.0)
	assert_int(_kit.grenades.blasts.size()).is_equal(1)


func test_kit_def_real_data_passes_schema_and_cross_check() -> void:
	var errors := PackedStringArray()
	var data: Dictionary = GameData.read_json("res://data/kit.json", errors)
	assert_array(Array(DataSchema.validate(data, KitDef.SCHEMA))).is_empty()
	assert_array(Array(KitDef.cross_check(data))).is_empty()


func test_kit_def_fuse_shorter_than_flight_is_rejected() -> void:
	var problems := KitDef.cross_check(
		{ "grenade_flight_seconds": 0.5, "grenade_fuse_seconds": 0.3 }
	)
	assert_str("\n".join(problems)).contains("grenade_fuse_seconds")
