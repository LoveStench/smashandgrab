extends GdUnitTestSuite
## What mods pay for kills (Draft 58).


func test_on_kill_bits_share_pays_whole_bits_on_average() -> void:
	var pay := ModKills.new()
	var gun: WeaponDef = TestDefs.weapon({ "bits_share": 0.25 })
	var bits: int = 0
	for k: int in 8:
		pay.on_kill(gun, Vector2.ZERO)
		bits += pay.bits
	assert_int(bits).is_equal(2)


func test_on_kill_jackpot_comes_every_nth_kill() -> void:
	var pay := ModKills.new()
	var gun: WeaponDef = TestDefs.weapon({ "jackpot_every": 3, "jackpot_bits": 9 })
	var paid: Array[int] = []
	for k: int in 4:
		pay.on_kill(gun, Vector2.ZERO)
		paid.append(pay.bits)
	assert_array(paid).is_equal([0, 0, 9, 0])
	assert_bool(pay.jackpot).is_false()


func test_on_kill_heal_every_gives_one_health() -> void:
	var pay := ModKills.new()
	var gun: WeaponDef = TestDefs.weapon({ "heal_every": 2 })
	pay.on_kill(gun, Vector2.ZERO)
	assert_float(pay.health).is_equal(0.0)
	pay.on_kill(gun, Vector2.ZERO)
	assert_float(pay.health).is_equal(1.0)


func test_on_kill_plain_gun_pays_nothing() -> void:
	var pay := ModKills.new()
	pay.on_kill(TestDefs.weapon(), Vector2(5, 5))
	assert_int(pay.bits).is_equal(0)
	assert_float(pay.pull_reach).is_equal(0.0)
