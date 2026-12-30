extends GdUnitTestSuite
## Every cue the code plays must exist in data/cues.json with a real stream.

const CUE_CALL := "CueBus\\.play\\(&\"([a-z_]+)\""


func test_cue_table_every_stream_loads() -> void:
	for cue: CueDef in CueDef.load_all().values():
		assert_object(load(cue.stream)).override_failure_message(cue.stream).is_not_null()


func test_cue_table_covers_every_cue_played_in_code() -> void:
	var cues: Dictionary[String, CueDef] = CueDef.load_all()
	for id: String in _cue_ids_in_code():
		assert_bool(cues.has(id)) \
				.override_failure_message("cue '%s' not in cues.json" % id) \
				.is_true()


## Cues raised as events by the raid rules (played by id, not as literals).
func test_cue_table_covers_raid_event_cues() -> void:
	var cues: Dictionary[String, CueDef] = CueDef.load_all()
	for id: String in [
		"bulkhead_close",
		"bulkhead_open",
		"bulkhead_blocked",
		"bulkhead_hit",
		"bulkhead_break",
		"pod_alarm_start",
		"pod_alarm_tick",
		"pod_ready",
		"threat_lock",
		"style_b",
		"style_a",
		"style_s",
		"extraction",
	]:
		assert_bool(cues.has(id)).override_failure_message(id).is_true()


func test_cue_table_covers_weapon_fire_cues() -> void:
	var cues: Dictionary[String, CueDef] = CueDef.load_all()
	for id: String in ["rifle", "revolver", "smg", "shotgun", "rpg"]:
		assert_bool(cues.has(GameData.weapon(id).fire_cue)).is_true()


## Cues played through the mothership screen by id (not as CueBus literals).
func test_cue_table_covers_mothership_cues() -> void:
	var cues: Dictionary[String, CueDef] = CueDef.load_all()
	var wanted: Array[String] = [
		"equip",
		"ship_launch",
		"quest_accept",
		"quest_complete",
		"upgrade_buy",
		"blueprint_learn",
		"craft_done",
		"gear_reroll",
		"gear_line_set",
		"gear_inherit",
		"rack_lock",
		"gear_copy",
		"quest_progress",
		"start_buff_pick",
		"track_on",
		"shop_buy",
		"shop_sell",
		"shop_refuse",
		"shop_restock",
	]
	for id: String in wanted:
		assert_bool(cues.has(id)).override_failure_message(id).is_true()


func _cue_ids_in_code() -> PackedStringArray:
	var ids := PackedStringArray()
	var regex := RegEx.create_from_string(CUE_CALL)
	for path: String in _scripts("res://scripts"):
		for found: RegExMatch in regex.search_all(FileAccess.get_file_as_string(path)):
			ids.append(found.get_string(1))
	assert_array(Array(ids)).is_not_empty()
	return ids


func _scripts(dir: String) -> PackedStringArray:
	var found := PackedStringArray()
	for file: String in DirAccess.get_files_at(dir):
		if file.ends_with(".gd"):
			found.append(dir.path_join(file))
	for sub: String in DirAccess.get_directories_at(dir):
		found.append_array(_scripts(dir.path_join(sub)))
	return found


func test_cue_table_covers_mod_and_pair_cues() -> void:
	var cues: Dictionary[String, CueDef] = CueDef.load_all()
	for id: String in ["mod_fit", "gun_pair", "crit_shot", "motherlode", "kickback"]:
		assert_bool(cues.has(id)).override_failure_message(id).is_true()


func test_cue_check_missing_loop_file_and_lone_hold_are_problems() -> void:
	var good: String = "res://assets/audio/guns/rifle_shot.res"
	assert_array(CueDef.check({ "stream": good })).is_empty()
	assert_array(CueDef.check({ "stream": good, "hold": 0.1 })).has_size(1)
	assert_array(CueDef.check({ "stream": good, "loop": "res://no.res", "hold": 0.1 })).has_size(1)


func test_cue_table_every_cue_passes_its_check() -> void:
	var table: Dictionary = GameData.read_json("res://data/cues.json", PackedStringArray())
	for id: String in table:
		assert_array(CueDef.check(table[id])).override_failure_message(id).is_empty()
