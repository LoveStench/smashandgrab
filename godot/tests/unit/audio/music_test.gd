extends GdUnitTestSuite
## Background music (data/music.json): which track each flow state plays,
## the lint checks, and the player's crossfade rules.


func _def(fade: float = 0.0) -> MusicDef:
	var def := MusicDef.from_dict(
		{
			"fade_seconds": fade,
			"tracks": {
				"space": {
					"stream": "res://assets/audio/music/space_pondering_the_cosmos.mp3",
					"volume_db": -14.0,
				},
				"hulk": {
					"stream": "res://assets/audio/music/hulk_infestation_control_room.mp3",
					"volume_db": -12.0,
				},
			},
			"states": { "mothership": "space", "raid": "hulk" },
		},
	)
	return def


func _player(def: MusicDef) -> MusicPlayer:
	var player: MusicPlayer = auto_free(MusicPlayer.new())
	player.setup(def)
	add_child(player)
	return player


func test_music_track_for_a_state() -> void:
	assert_array([_def().track_for("MOTHERSHIP"), _def().track_for("raid")]).is_equal(
		["space", "hulk"]
	)


func test_music_unknown_state_is_silence() -> void:
	assert_str(_def().track_for("nowhere")).is_equal("")


func test_music_shipped_data_covers_every_flow_state() -> void:
	var def: MusicDef = GameData.music()
	for state: String in MusicDef.flow_state_names():
		assert_bool(def.streams.has(def.track_for(state))).override_failure_message(state).is_true()


func test_music_shipped_data_raid_is_hulk_and_mothership_is_space() -> void:
	var def: MusicDef = GameData.music()
	assert_array([def.track_for("raid"), def.track_for("mothership")]).is_equal(["hulk", "space"])


func test_music_lint_reports_missing_state_unknown_track_and_stream() -> void:
	var problems: PackedStringArray = MusicDef.cross_check(
		{ "tracks": { "a": { "stream": "res://nope.ogg" } }, "states": { "title": "b" } },
		PackedStringArray(["title", "raid"]),
	)
	var text: String = "\n".join(problems)
	assert_str(text).contains("track 'a' stream res://nope.ogg does not exist")
	assert_str(text).contains("state 'title' plays 'b', which is not a track")
	assert_str(text).contains("state 'raid' has no track")


func test_music_player_starts_the_track_looping() -> void:
	var player: MusicPlayer = _player(_def())
	player.play_for_state("raid")
	assert_str(player.current).is_equal("hulk")
	assert_bool(player._player.stream.get("loop")).is_true()
	assert_float(player._player.volume_db).is_equal(-12.0)


func test_music_player_same_track_does_not_restart() -> void:
	var player: MusicPlayer = _player(_def())
	player.play("space")
	var first: AudioStreamPlayer = player._player
	var started: Array[String] = []
	player.track_started.connect(
		func(id: String) -> void:
			started.append(id),
	)
	player.play("space")
	assert_object(player._player).is_same(first)
	assert_array(started).is_empty()


func test_music_player_switching_fades_the_old_track_out() -> void:
	var player: MusicPlayer = _player(_def(0.05))
	player.play("space")
	var old: AudioStreamPlayer = player._player
	player.play("hulk")
	assert_object(player._player).is_not_same(old)
	await get_tree().create_timer(0.2).timeout
	assert_bool(is_instance_valid(old)).is_false()


func test_music_player_empty_id_is_silence() -> void:
	var player: MusicPlayer = _player(_def())
	player.play("space")
	player.play("")
	assert_bool(player.is_playing()).is_false()
	assert_str(player.current).is_equal("")
