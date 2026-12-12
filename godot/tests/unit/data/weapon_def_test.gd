extends GdUnitTestSuite
## Weapon data: the shot's look, the exploding-shot flag and the RPG's volley.


func test_weapon_explodes_only_with_a_blast_radius() -> void:
	assert_bool(TestDefs.weapon({ "blast_radius": 50.0 }).explodes()).is_true()
	assert_bool(TestDefs.weapon().explodes()).is_false()


func test_weapon_shot_style_follows_its_art() -> void:
	assert_int(TestDefs.weapon().shot_style()).is_equal(0)
	assert_int(TestDefs.weapon({ "shot_art": "slug" }).shot_style()).is_equal(1)
	assert_int(TestDefs.weapon({ "blast_radius": 50.0 }).shot_style()).is_equal(2)


## Draft 40: bad on purpose. Every other gun out-damages it.
func test_weapon_data_last_resort_is_the_weakest_gun() -> void:
	var last: WeaponDef = GameData.weapon("revolver")
	assert_str(last.display_name).is_equal("Last Resort")
	for id: String in ["rifle", "smg", "shotgun"]:
		var gun: WeaponDef = GameData.weapon(id)
		assert_float(gun.damage * gun.pellets * gun.fire_rate) \
				.override_failure_message(id) \
				.is_greater(last.damage * last.fire_rate)


func test_weapon_data_rpg_blast_is_bigger_than_a_grenade() -> void:
	var rpg: WeaponDef = GameData.weapon("rpg")
	assert_bool(rpg.explodes()).is_true()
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
