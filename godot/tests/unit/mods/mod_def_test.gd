extends GdUnitTestSuite
## Mods (Draft 58): every mod in data, what each may go on, and the data checks.


func test_mod_data_every_mod_fits_at_least_one_gun() -> void:
	var catalog: ItemCatalog = GameData.catalog()
	for id: String in catalog.mods:
		var fitting: int = 0
		for item: ItemDef in catalog.items.values():
			if item.kind == "weapon" and catalog.mod(id).fits_gun(catalog.gun(item.weapon)):
				fitting += 1
		assert_int(fitting).override_failure_message(id).is_greater(0)


func test_mod_data_every_mod_changes_the_gun_it_fits() -> void:
	var catalog: ItemCatalog = GameData.catalog()
	for id: String in catalog.mods:
		for item: ItemDef in catalog.items.values():
			if item.kind != "weapon":
				continue
			var gun: WeaponDef = catalog.gun(item.weapon)
			if catalog.mod(id).fits_gun(gun):
				var made: WeaponDef = WeaponMods.apply(gun, [catalog.mod(id)])
				assert_object(made).override_failure_message(id).is_not_same(gun)


func test_mod_fits_metal_mods_never_go_on_flesh_or_the_other_way() -> void:
	var catalog: ItemCatalog = GameData.catalog()
	var maw: WeaponDef = GameData.weapon("maw")
	var rifle: WeaponDef = GameData.weapon("rifle")
	for id: String in catalog.mods:
		var mod: ModDef = catalog.mod(id)
		if mod.fits == ModDef.METAL:
			assert_bool(mod.fits_gun(maw)).override_failure_message(id).is_false()
		elif mod.fits == ModDef.FLESH:
			assert_bool(mod.fits_gun(rifle)).override_failure_message(id).is_false()


func test_mod_fits_signature_goes_on_its_own_gun_only() -> void:
	var mod: ModDef = GameData.catalog().mod("cluster_warhead")
	assert_bool(mod.fits_gun(GameData.weapon("rpg"))).is_true()
	assert_bool(mod.fits_gun(GameData.weapon("rifle"))).is_false()


func test_mod_data_has_nine_signature_mods() -> void:
	var catalog: ItemCatalog = GameData.catalog()
	var found: int = 0
	for id: String in catalog.mods:
		found += 1 if catalog.mod(id).slot_index() == ModDef.SIGNATURE else 0
	assert_int(found).is_equal(9)


func test_mod_slot_name_flesh_has_its_own_words() -> void:
	assert_str(ModDef.slot_name(0, false)).is_equal("MUZZLE")
	assert_str(ModDef.slot_name(0, true)).is_equal("MOUTH")


func test_mod_cross_check_unknown_gun_and_field_are_reported() -> void:
	var data: Dictionary = {
		"id": "odd",
		"slot": "muzzle",
		"fits": "banana",
		"text": "x",
		"set": { "no_such_field": 1 },
	}
	assert_array(ModDef.cross_check(data, PackedStringArray(["rifle"]))).is_not_empty()
