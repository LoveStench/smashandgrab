extends GdUnitTestSuite
## The raid HUD's shared shapes (Draft 91).


func test_hud_arrow_points_the_way_it_is_told() -> void:
	for turn: int in 8:
		var ahead := Vector2.from_angle(TAU * turn / 8.0)
		var shape: PackedVector2Array = HudParts.arrow_shape(Vector2.ZERO, ahead, HudParts.ARROW)
		assert_float(shape[0].dot(ahead)).is_equal_approx(HudParts.ARROW.x * 0.5, 0.01)
		for k: int in range(1, shape.size()):
			assert_float(shape[k].dot(ahead)).is_less(0.0)


func test_hud_bar_fill_stays_inside_its_well() -> void:
	var well := Rect2(1, 1, 138, 12)
	assert_float(HudParts._part(well, -1.0).size.x).is_equal(0.0)
	assert_float(HudParts._part(well, 0.5).size.x).is_equal(69.0)
	assert_float(HudParts._part(well, 2.0).size.x).is_equal(138.0)


## Bug (Draft 91 reel): the plate cut the end off long gun names.
func test_gun_slot_plate_is_wide_enough_for_its_name() -> void:
	var slot: GunSlot = auto_free(GunSlot.new())
	slot.text = "1  SMG"
	assert_float(slot.wide()).is_equal(GunSlot.PLATE.size.x)
	for words: String in ["1  FLAMETHROWER", "2  BOUNCING GRENADE LAUNCHER"]:
		slot.text = words
		assert_float(slot.wide()).is_greater_equal(HudParts.wide(words) + GunSlot.NAME_AT.x * 2.0)


func test_hud_second_gun_stands_clear_of_a_long_name() -> void:
	var hud: Node = auto_free((load("res://scenes/ui/hud.tscn") as PackedScene).instantiate())
	add_child(hud)
	hud.set_weapon(PackedStringArray(["Bouncing grenade launcher", "Smg"]), 0)
	var first: GunSlot = hud.get_node("Weapon")
	var second: GunSlot = hud.get_node("SecondWeapon")
	assert_float(second.position.x).is_greater(first.position.x + first.wide())
