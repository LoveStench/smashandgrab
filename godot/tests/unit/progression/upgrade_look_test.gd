extends GdUnitTestSuite
## What an upgrade says on its cartridge (Draft 70).


func _base(owned: Array[UpgradeNode] = []) -> UpgradeBase:
	var made := UpgradeBase.new()
	made.pod_slots = 12
	made.implants = 1
	made.minor_parts = 4
	made.dash_seconds = 0.6
	made.buffs = ["Damage, Max health", "Oxygen"]
	for node: UpgradeNode in owned:
		made.upgrades.add(node)
	return made


func test_look_every_upgrade_has_a_picture_and_a_name() -> void:
	for tree: TreeDef in GameData.progression().trees:
		for node: UpgradeNode in tree.nodes:
			assert_bool(UpgradeLook.LOOKS.has(node.effect)) \
					.override_failure_message(node.effect) \
					.is_true()
			var icon: String = UpgradeLook.icon_of(node)
			assert_bool(UiIcons.NAMES.has(icon) or LootIcons.NAMES.has(icon)) \
					.override_failure_message(icon) \
					.is_true()


func test_look_value_counts_from_what_is_owned() -> void:
	var first: UpgradeNode = TestProgress.node("a", 1, "pod_slots", 4.0)
	var second: UpgradeNode = TestProgress.node("b", 2, "pod_slots", 4.0)
	assert_str(UpgradeLook.value_of(first, false, _base())).is_equal("12 > 16")
	assert_str(UpgradeLook.value_of(second, false, _base([first]))).is_equal("16 > 20")
	assert_str(UpgradeLook.value_of(first, true, _base([first]))).is_equal("16")


func test_look_value_falls_for_a_dash_and_a_ritual() -> void:
	var dash: UpgradeNode = TestProgress.node("a", 1, "dash_cooldown", 0.05)
	assert_str(UpgradeLook.value_of(dash, false, _base())).is_equal("0.60 > 0.55 s")
	var ritual: UpgradeNode = TestProgress.node("b", 1, "minor_discount", 1.0)
	assert_str(UpgradeLook.value_of(ritual, false, _base())).is_equal("4 > 3 parts")


func test_look_buff_slot_names_the_buffs_it_brings() -> void:
	var slot: UpgradeNode = TestProgress.node("a", 1, "buff_slots", 1.0)
	assert_str(UpgradeLook.value_of(slot, false, _base())).is_equal("Damage, Max health")
	assert_str(UpgradeLook.value_of(slot, false, _base([slot]))).is_equal("Oxygen")
	assert_str(UpgradeLook.value_of(slot, false, _base([slot, slot]))).is_empty()


func test_look_plain_gains_have_a_plus() -> void:
	var health: UpgradeNode = TestProgress.node("a", 1, "max_health", 10.0)
	assert_str(UpgradeLook.value_of(health, false, _base())).is_equal("+10")
