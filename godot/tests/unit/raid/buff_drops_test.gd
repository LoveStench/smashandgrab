extends GdUnitTestSuite
## BuffDrops (Draft 50): nests always drop a buff, elites by chance, the
## rest of the swarm never.

const IDS := ["damage_up", "oxygen_up"]


func _drops(elite: float = 0.25, nest: float = 1.0, seed_value: int = 1) -> BuffDrops:
	return BuffDrops.new(PackedStringArray(IDS), elite, nest, seed_value)


func _enemy(behaviour: String = "chase", is_elite: bool = false) -> EnemyDef:
	var def := EnemyDef.new()
	def.behaviour = behaviour
	def.elite = is_elite
	return def


func test_buff_drops_nest_always_drops_at_full_chance() -> void:
	var drops: BuffDrops = _drops()
	for k: int in 50:
		assert_array(IDS).contains([drops.roll(_enemy("nest"))])


func test_buff_drops_plain_kill_never_drops() -> void:
	var drops: BuffDrops = _drops(1.0, 1.0)
	for k: int in 50:
		assert_str(drops.roll(_enemy())).is_empty()


func test_buff_drops_elite_drops_about_its_chance() -> void:
	var drops: BuffDrops = _drops(0.25)
	var got: int = 0
	for k: int in 2000:
		if not drops.roll(_enemy("chase", true)).is_empty():
			got += 1
	assert_int(got).is_between(400, 600)


func test_buff_drops_zero_chance_never_drops() -> void:
	var drops: BuffDrops = _drops(0.0, 0.0)
	assert_str(drops.roll(_enemy("nest"))).is_empty()
	assert_str(drops.roll(_enemy("chase", true))).is_empty()


func test_buff_drops_chance_is_clamped() -> void:
	var drops: BuffDrops = _drops(-1.0, 5.0)
	assert_float(drops.chance_for(_enemy("chase", true))).is_equal(0.0)
	assert_float(drops.chance_for(_enemy("nest"))).is_equal(1.0)


func test_buff_drops_no_buffs_never_drops() -> void:
	var drops := BuffDrops.new(PackedStringArray(), 1.0, 1.0, 1)
	assert_str(drops.roll(_enemy("nest"))).is_empty()


func test_buff_drops_null_enemy_never_drops() -> void:
	assert_float(_drops().chance_for(null)).is_equal(0.0)


func test_buff_drops_same_seed_same_drops() -> void:
	var a: BuffDrops = _drops(0.5, 1.0, 4)
	var b: BuffDrops = _drops(0.5, 1.0, 4)
	for k: int in 20:
		assert_str(a.roll(_enemy("chase", true))).is_equal(b.roll(_enemy("chase", true)))


func test_buff_drops_data_drops_from_every_nest() -> void:
	assert_float(GameData.raid().buff_nest_chance).is_equal(1.0)
	assert_float(GameData.raid().buff_elite_chance).is_between(0.01, 1.0)
