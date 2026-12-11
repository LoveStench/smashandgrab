extends GdUnitTestSuite
## RunBuffs (Stage 6, D3-D5): slots, stacks, replacing the oldest, losing
## the newest and the stat totals.


func _buff(id: String, stat: String, amount: float) -> BuffDef:
	var def := BuffDef.new()
	def.id = id
	def.short = id.to_upper()
	def.stat = stat
	def.amount = amount
	return def


func _buffs() -> RunBuffs:
	var defs: Array[BuffDef] = [
		_buff("dmg", "damage", 0.1),
		_buff("rate", "fire_rate", 0.1),
		_buff("hp", "max_health", 15.0),
		_buff("o2", "oxygen", 20.0),
	]
	return RunBuffs.new(defs, 3, 3)


func test_run_buffs_first_pickup_fills_a_slot() -> void:
	var buffs: RunBuffs = _buffs()
	assert_int(buffs.add("dmg")).is_equal(RunBuffs.Added.ADDED)
	assert_array(buffs.slots).is_equal(["dmg"])


func test_run_buffs_same_kind_stacks() -> void:
	var buffs: RunBuffs = _buffs()
	buffs.add("dmg")
	assert_int(buffs.add("dmg")).is_equal(RunBuffs.Added.STACKED)
	assert_int(buffs.stacks["dmg"]).is_equal(2)
	assert_int(buffs.slots.size()).is_equal(1)


func test_run_buffs_stacks_stop_at_the_cap() -> void:
	var buffs: RunBuffs = _buffs()
	for k: int in 3:
		buffs.add("dmg")
	assert_int(buffs.add("dmg")).is_equal(RunBuffs.Added.MAXED)
	assert_int(buffs.stacks["dmg"]).is_equal(3)


func test_run_buffs_full_slots_replace_the_oldest() -> void:
	var buffs: RunBuffs = _buffs()
	buffs.add("dmg")
	buffs.add("rate")
	buffs.add("hp")
	assert_int(buffs.add("o2")).is_equal(RunBuffs.Added.REPLACED)
	assert_str(buffs.replaced).is_equal("dmg")
	assert_array(buffs.slots).is_equal(["rate", "hp", "o2"])
	assert_bool(buffs.stacks.has("dmg")).is_false()


func test_run_buffs_unknown_kind_is_ignored() -> void:
	var buffs: RunBuffs = _buffs()
	assert_int(buffs.add("nope")).is_equal(RunBuffs.Added.UNKNOWN)
	assert_bool(buffs.is_empty()).is_true()


func test_run_buffs_lose_newest_takes_the_last_stack_gained() -> void:
	var buffs: RunBuffs = _buffs()
	buffs.add("dmg")
	buffs.add("rate")
	buffs.add("dmg")
	assert_str(buffs.lose_newest()).is_equal("dmg")
	assert_int(buffs.stacks["dmg"]).is_equal(1)
	assert_str(buffs.lose_newest()).is_equal("rate")
	assert_array(buffs.slots).is_equal(["dmg"])


func test_run_buffs_lose_newest_with_none_is_empty() -> void:
	assert_str(_buffs().lose_newest()).is_empty()


func test_run_buffs_lose_newest_skips_a_replaced_kind() -> void:
	var buffs: RunBuffs = _buffs()
	buffs.add("dmg")
	buffs.add("rate")
	buffs.add("hp")
	buffs.add("o2")
	buffs.lose_newest()
	buffs.lose_newest()
	buffs.lose_newest()
	assert_bool(buffs.is_empty()).is_true()
	assert_str(buffs.lose_newest()).is_empty()


func test_run_buffs_total_sums_stacks_of_one_stat() -> void:
	var buffs: RunBuffs = _buffs()
	buffs.add("dmg")
	buffs.add("dmg")
	buffs.add("hp")
	assert_float(buffs.total("damage")).is_equal_approx(0.2, 0.0001)
	assert_float(buffs.total("max_health")).is_equal(15.0)
	assert_float(buffs.total("oxygen")).is_equal(0.0)


func test_run_buffs_stack_count_counts_every_stack() -> void:
	var buffs: RunBuffs = _buffs()
	buffs.add("dmg")
	buffs.add("dmg")
	buffs.add("o2")
	assert_int(buffs.stack_count()).is_equal(3)


func test_run_buffs_labels_one_per_slot_oldest_first() -> void:
	var buffs: RunBuffs = _buffs()
	buffs.add("hp")
	buffs.add("dmg")
	buffs.add("dmg")
	assert_array(Array(buffs.labels())).is_equal(["HP +15", "DMG +20%"])


func test_run_buffs_clear_empties_everything() -> void:
	var buffs: RunBuffs = _buffs()
	buffs.add("hp")
	buffs.clear()
	assert_bool(buffs.is_empty()).is_true()
	assert_int(buffs.stack_count()).is_equal(0)
