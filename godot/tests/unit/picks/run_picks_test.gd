extends GdUnitTestSuite
## Pick one of three (Draft 68): when it comes and what it offers.


func _picks(rng_seed: int = 1) -> RunPicks:
	return RunPicks.new(GameData.picks(), rng_seed)


func test_run_picks_due_every_third_wave() -> void:
	var picks: RunPicks = _picks()
	var due: Array[int] = []
	for wave: int in 10:
		if picks.is_due(wave):
			due.append(wave)
	assert_array(due).is_equal([3, 6, 9])


func test_run_picks_offer_is_three_different_ones() -> void:
	for rng_seed: int in 30:
		var ids: Array[String] = []
		for pick: PickDef in _picks(rng_seed).offer():
			assert_bool(ids.has(pick.id)).is_false()
			ids.append(pick.id)
		assert_int(ids.size()).is_equal(3)


func test_run_picks_same_seed_same_offer() -> void:
	assert_array(_picks(7).offer().map(_id)).is_equal(_picks(7).offer().map(_id))


func test_run_picks_strongest_is_never_offered() -> void:
	var picks: RunPicks = _picks()
	picks.add("hot_heels")
	picks.add("hot_heels")
	assert_bool(picks.add("hot_heels")).is_false()
	for k: int in 40:
		assert_array(picks.offer().map(_id)).not_contains(["hot_heels"])


func test_run_picks_all_at_their_strongest_offers_nothing() -> void:
	var picks: RunPicks = _picks()
	for pick: PickDef in picks.rules.picks:
		picks.add(pick.id)
		picks.add(pick.id)
	assert_array(picks.offer()).is_empty()


func test_run_picks_second_one_is_stronger() -> void:
	var picks: RunPicks = _picks()
	assert_float(picks.amount("live_wire")).is_equal(0.0)
	picks.add("live_wire")
	var first: float = picks.amount("live_wire")
	picks.add("live_wire")
	assert_float(picks.amount("live_wire")).is_greater(first)
	assert_array(Array(picks.labels())).is_equal(["LIVE WIRE +"])


func test_run_picks_unknown_is_refused() -> void:
	assert_bool(_picks().add("ghost")).is_false()


func _id(pick: PickDef) -> String:
	return pick.id
