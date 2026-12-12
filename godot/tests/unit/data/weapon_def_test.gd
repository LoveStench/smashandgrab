extends GdUnitTestSuite
## Shots-left counting for guns with an ammo unit (shells, rockets) and the
## exploding-shot flag (owner feedback 2026-12-11).


func _gun(unit: String, per_shot: int) -> WeaponDef:
	return TestDefs.weapon({ "ammo_unit": unit, "ammo_per_shot": per_shot })


func test_weapon_shown_ammo_counts_shells_not_rounds() -> void:
	assert_int(_gun("shell", 4).shown_ammo(100)).is_equal(25)


func test_weapon_shown_ammo_rounds_down_a_part_shell() -> void:
	assert_int(_gun("shell", 4).shown_ammo(7)).is_equal(1)


func test_weapon_shown_ammo_zero_is_zero() -> void:
	assert_int(_gun("rocket", 25).shown_ammo(0)).is_equal(0)


func test_weapon_shown_ammo_without_unit_is_rounds() -> void:
	assert_int(_gun("", 1).shown_ammo(250)).is_equal(250)


func test_weapon_shown_ammo_free_gun_is_rounds() -> void:
	assert_int(_gun("shell", 0).shown_ammo(40)).is_equal(40)


func test_weapon_ammo_word_is_plural_except_for_one() -> void:
	var gun: WeaponDef = _gun("rocket", 25)
	assert_array([gun.ammo_word(0), gun.ammo_word(1), gun.ammo_word(3)]).is_equal(
		["ROCKETS", "ROCKET", "ROCKETS"]
	)


func test_weapon_ammo_word_without_unit_is_empty() -> void:
	assert_str(_gun("", 1).ammo_word(5)).is_empty()


func test_weapon_explodes_only_with_a_blast_radius() -> void:
	assert_bool(TestDefs.weapon({ "blast_radius": 50.0 }).explodes()).is_true()
	assert_bool(TestDefs.weapon().explodes()).is_false()


func test_weapon_data_shotgun_counts_shells() -> void:
	var shotgun: WeaponDef = GameData.weapon("shotgun")
	assert_str(shotgun.ammo_unit).is_equal("shell")
	assert_int(shotgun.shown_ammo(shotgun.ammo_per_shot * 3)).is_equal(3)


func test_weapon_data_rpg_blast_is_bigger_than_a_grenade() -> void:
	var rpg: WeaponDef = GameData.weapon("rpg")
	assert_bool(rpg.explodes()).is_true()
	assert_str(rpg.ammo_unit).is_equal("rocket")
	assert_float(rpg.blast_radius).is_greater(GameData.kit().grenade_radius)


## Draft 36 (owner playtest): the RPG is a quad launcher.
func test_weapon_data_rpg_fires_volleys_of_four_with_a_pause() -> void:
	var rpg: WeaponDef = GameData.weapon("rpg")
	assert_int(rpg.volley).is_equal(4)
	assert_float(rpg.volley_pause).is_greater(1.0 / rpg.fire_rate)


func test_weapon_data_rpg_point_blank_volley_hurts_but_does_not_kill() -> void:
	var rpg: WeaponDef = GameData.weapon("rpg")
	var volley_damage: float = rpg.volley * rpg.blast_player_damage
	assert_float(volley_damage).is_between(30.0, GameData.player().max_health - 1.0)


func test_weapon_without_a_volley_fires_singly() -> void:
	assert_int(TestDefs.weapon().volley).is_equal(1)
	assert_float(TestDefs.weapon().volley_pause).is_equal(0.0)
