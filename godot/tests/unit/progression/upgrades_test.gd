extends GdUnitTestSuite


func _owning(nodes: Array[UpgradeNode]) -> Upgrades:
	var upgrades := Upgrades.new()
	for node: UpgradeNode in nodes:
		upgrades.add(node)
	return upgrades


func test_upgrades_of_profile_sums_owned_nodes_only() -> void:
	var profile: Profile = TestProgress.profile()
	profile.unlocks["a"] = 1
	profile.unlocks["c"] = 1
	var upgrades: Upgrades = Upgrades.of(profile, TestProgress.content())
	assert_float(upgrades.total("max_health")).is_equal(15.0)
	assert_bool(upgrades.has("pod_slots")).is_false()
	assert_int(upgrades.owned).is_equal(2)


func test_upgrades_none_hand_back_the_original_defs() -> void:
	var pod := PodDef.new()
	assert_object(Upgrades.new().pod(pod)).is_same(pod)
	var mothership := MothershipDef.new()
	assert_object(Upgrades.new().mothership(mothership)).is_same(mothership)


func test_upgrades_pod_is_a_changed_copy() -> void:
	var base := PodDef.new()
	var before: int = base.pod_capacity
	var upgrades: Upgrades = _owning([TestProgress.node("x", 1, "pod_slots", 4.0)])
	assert_int(upgrades.pod(base).pod_capacity).is_equal(before + 4)
	assert_int(upgrades.pod(base).stash_capacity).is_equal(base.stash_capacity)
	assert_int(base.pod_capacity).is_equal(before)


## Draft 59: the Spacers' reroll discount became cheaper Minor rituals.
func test_upgrades_minor_ritual_cost_never_below_one() -> void:
	var upgrades: Upgrades = _owning([TestProgress.node("x", 1, "minor_discount", 99.0)])
	var cost: int = RitualRules.minor_cost(GameData.rituals(), upgrades.count("minor_discount"))
	assert_int(cost).is_equal(1)


func test_upgrades_freebie_adds_supplies_and_the_second_gun() -> void:
	var base: MothershipDef = GameData.mothership()
	var upgrades: Upgrades = _owning(
		[
			TestProgress.node("x", 1, "freebie_grenades", 1.0),
			TestProgress.node("y", 1, "freebie_stims", 1.0),
			TestProgress.node("z", 1, "freebie_shotgun", 1.0),
		]
	)
	var made: MothershipDef = upgrades.mothership(base)
	assert_int(made.freebie_grenades).is_equal(base.freebie_grenades + 1)
	assert_int(made.freebie_stims).is_equal(base.freebie_stims + 1)
	assert_array(Array(made.freebie_guns())).is_equal(
		[base.freebie_weapon, base.freebie_second_weapon]
	)
	assert_int(base.freebie_guns().size()).is_equal(1)


func test_upgrades_power_compares_health_and_carried_healing() -> void:
	var base := PlayerDef.new()
	base.max_health = 100.0
	assert_float(Upgrades.new().power(base, 40.0, 2)).is_equal(1.0)
	var upgrades: Upgrades = _owning([TestProgress.node("x", 1, "max_health", 25.0)])
	assert_float(upgrades.power(base, 40.0, 0)).is_equal(1.25)


## The real trees: what everything owned adds up to (Draft 52).
func test_upgrades_shipped_trees_reach_the_designed_totals() -> void:
	var upgrades := Upgrades.new()
	for tree: TreeDef in GameData.progression().trees:
		for node: UpgradeNode in tree.nodes:
			upgrades.add(node)
	var pod: PodDef = GameData.pod()
	assert_int(upgrades.pod(pod).pod_capacity).is_equal(pod.pod_capacity + 18)
	assert_float(upgrades.total("max_health")).is_equal(25.0)
	assert_float(upgrades.total("dash_cooldown")).is_equal_approx(0.15, 0.0001)
	assert_int(upgrades.count("buff_slots")).is_equal(3)
	assert_int(upgrades.count("dash_charges")).is_equal(1)
