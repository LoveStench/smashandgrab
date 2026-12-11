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
