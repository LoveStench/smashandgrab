extends GdUnitTestSuite
## Perf probe: one save write (temp, backup copy, rename) with a full stash
## of 60 stacks plus a loadout and claims (Stage 5 plan). Writes happen on
## actions, never per frame; the result write must not hitch the pod screen.

const WRITES := 40
const BUDGET_P95_MS := 10.0


func test_save_write_full_stash_within_budget() -> void:
	var root: String = SaveScratch.make()
	var store := SaveStore.new(root, GameData.catalog())
	var profile: Profile = Profile.new_game(1, PackedStringArray(["recover_flight_recorder"]), 1)
	var kept: Array[PodSlot] = []
	for k: int in 60:
		kept.append(PodSlot.make(profile.take_uid(), "scrap_plating", 50))
	profile.stash.store(kept)
	profile.loadout_primary = PodSlot.make(profile.take_uid(), "rifle", 1)
	var times := PackedFloat32Array()
	for k: int in WRITES:
		profile.bit_pool.bits = k
		var start: int = Time.get_ticks_usec()
		store.write(profile)
		times.append((Time.get_ticks_usec() - start) / 1000.0)
	SaveScratch.remove(root)
	times.sort()
	var p95: float = times[int(times.size() * 0.95)]
	print("PERF save_write stash=60 p95_ms=%.2f budget=%.1f" % [p95, BUDGET_P95_MS])
	assert_float(p95).is_less_equal(BUDGET_P95_MS)


## The title reads all three slots once when it opens (Stage 5 step 4).
const READS := 30
const READ_BUDGET_P95_MS := 30.0


func test_title_reads_three_full_slots_within_budget() -> void:
	var root: String = SaveScratch.make()
	var store := SaveStore.new(root, GameData.catalog())
	for slot: int in range(1, SaveStore.SLOTS + 1):
		var profile: Profile = Profile.new_game(
			slot,
			PackedStringArray(["recover_flight_recorder"]),
			1,
		)
		var kept: Array[PodSlot] = []
		for k: int in 60:
			kept.append(PodSlot.make(profile.take_uid(), "scrap_plating", 50))
		profile.stash.store(kept)
		store.write(profile)
	# The title loads the catalog once and keeps it (GameData.catalog() reads
	# every item file).
	var catalog: ItemCatalog = GameData.catalog()
	var times := PackedFloat32Array()
	for k: int in READS:
		var start: int = Time.get_ticks_usec()
		for slot: int in range(1, SaveStore.SLOTS + 1):
			SlotSummary.read(store, slot, catalog, 60, "2026-12-11T21:00:00")
		times.append((Time.get_ticks_usec() - start) / 1000.0)
	SaveScratch.remove(root)
	times.sort()
	var p95: float = times[int(times.size() * 0.95)]
	print("PERF title_read slots=3 stash=60 p95_ms=%.2f budget=%.1f" % [p95, READ_BUDGET_P95_MS])
	assert_float(p95).is_less_equal(READ_BUDGET_P95_MS)
