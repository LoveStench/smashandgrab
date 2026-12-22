extends GdUnitTestSuite
## A gun with its mods worked in (Draft 58).


func _mod(data: Dictionary) -> ModDef:
	var all: Dictionary = { "id": "m", "slot": "muzzle", "fits": "metal", "text": "x" }
	all.merge(data, true)
	return ModDef.from_dict(all)


func test_apply_no_mods_gives_the_same_gun() -> void:
	var gun: WeaponDef = TestDefs.weapon()
	assert_object(WeaponMods.apply(gun, [])).is_same(gun)


func test_apply_leaves_the_original_gun_alone() -> void:
	var gun: WeaponDef = TestDefs.weapon({ "damage": 10.0 })
	var made: WeaponDef = WeaponMods.apply(gun, [_mod({ "scale": { "damage": 1.5 } })])
	assert_float(made.damage).is_equal_approx(15.0, 0.001)
	assert_float(gun.damage).is_equal(10.0)


func test_apply_order_of_mods_does_not_matter() -> void:
	var gun: WeaponDef = TestDefs.weapon({ "damage": 10.0 })
	var a: ModDef = _mod({ "id": "a", "set": { "damage": 40.0 } })
	var b: ModDef = _mod({ "id": "b", "scale": { "damage": 1.5 } })
	assert_float(WeaponMods.apply(gun, [a, b]).damage).is_equal_approx(60.0, 0.001)
	assert_float(WeaponMods.apply(gun, [b, a]).damage).is_equal_approx(60.0, 0.001)


func test_apply_rate_shortens_the_waits_too() -> void:
	var gun: WeaponDef = TestDefs.weapon({ "volley": 4, "volley_pause": 0.5 })
	var made: WeaponDef = WeaponMods.apply(gun, [_mod({ "scale": { "rate": 1.25 } })])
	assert_float(made.volley_pause).is_equal_approx(0.4, 0.001)


func test_apply_splinters_on_a_heavy_gun_are_capped() -> void:
	var gun: WeaponDef = TestDefs.weapon({ "damage": 200.0 })
	var made: WeaponDef = WeaponMods.apply(
		gun,
		[_mod({ "splinter_share": 0.3, "add": { "splinters": 2 } })],
	)
	assert_float(made.splinter_damage).is_equal(WeaponMods.SPLINTER_MOST)
	assert_int(made.splinters).is_equal(2)


func test_splinter_carries_no_fire() -> void:
	var made: WeaponDef = WeaponMods.apply(
		TestDefs.weapon(),
		[_mod({ "add": { "splinters": 2 }, "set": { "burn_dps": 7, "burn_seconds": 2 } })],
	)
	assert_float(made.burn_seconds).is_equal(2.0)
	assert_float(made.splinter().burn_seconds).is_equal(0.0)


func test_source_two_copies_with_different_mods_are_told_apart() -> void:
	var gun: WeaponDef = TestDefs.weapon({ "id": "rifle" })
	var one: WeaponDef = WeaponMods.apply(gun, [_mod({ "id": "a", "scale": { "damage": 1.1 } })])
	assert_str(one.source()).is_equal("rifle:a")
	assert_str(gun.source()).is_equal("rifle")
	var sim := ProjectileSim.new(4)
	assert_int(sim.source_of(one)).is_not_equal(sim.source_of(gun))
