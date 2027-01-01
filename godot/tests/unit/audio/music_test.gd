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
				"entry": {
					"intro": "res://assets/audio/music/entry_boss_battle_2_opening.wav",
					"stream": "res://assets/audio/music/entry_boss_battle_2_loop.wav",
					"volume_db": -8.0,
				},
				"raid": {
					"intro": "res://assets/audio/music/raid_boss_battle_9_opening.wav",
					"stream": "res://assets/audio/music/raid_boss_battle_9_loop.wav",
					"volume_db": -8.0,
					"start_cues": ["hull_impact", "insertion_crash"],
				},
			},
			"states": { "mothership": "space", "entry": "entry", "raid": "raid" },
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
		["space", "raid"]
	)


func test_music_unknown_state_is_silence() -> void:
	assert_str(_def().track_for("nowhere")).is_equal("")


func test_music_shipped_data_covers_every_flow_state() -> void:
	var def: MusicDef = GameData.music()
	for state: String in MusicDef.flow_state_names():
		assert_bool(def.streams.has(def.track_for(state))).override_failure_message(state).is_true()


## Owner, 2026-12-13: ambient at home, Boss Battle #2 in the entry, Boss
## Battle #9 from the crash into the level (owner, 2026-12-24).
func test_music_shipped_data_space_at_home_boss_battles_out() -> void:
	var def: MusicDef = GameData.music()
	assert_array([def.track_for("mothership"), def.track_for("entry"), def.track_for("raid")]).is_equal(
		["space", "entry", "raid"]
	)
	assert_array(Array(def.start_cues["raid"])).contains_exactly(["insertion_crash"])


func test_music_lint_reports_missing_state_unknown_track_and_stream() -> void:
	var problems: PackedStringArray = MusicDef.cross_check(
		{
			"tracks": {
				"a": {
					"stream": "res://nope.ogg",
					"intro": "res://nointro.ogg",
					"start_cues": ["boom"],
				}
			},
			"states": { "title": "b" },
		},
		PackedStringArray(["title", "raid"]),
		PackedStringArray(["hull_impact"]),
	)
	var text: String = "\n".join(problems)
	assert_str(text).contains("track 'a' stream res://nope.ogg does not exist")
	assert_str(text).contains("track 'a' intro res://nointro.ogg does not exist")
	assert_str(text).contains("track 'a' start cue 'boom' is not a cue")
	assert_str(text).contains("state 'title' plays 'b', which is not a track")
	assert_str(text).contains("state 'raid' has no track")


func test_music_player_loop_track_loops() -> void:
	var player: MusicPlayer = _player(_def())
	player.play_for_state("mothership")
	assert_str(player.current).is_equal("space")
	assert_bool(player._player.stream.get("loop")).is_true()


func test_music_player_intro_track_plays_intro_then_loop() -> void:
	var stream: AudioStream = MusicPlayer.build_stream(_def(), "entry")
	assert_object(stream).is_instanceof(AudioStreamInteractive)
	var both := stream as AudioStreamInteractive
	assert_int(both.initial_clip).is_equal(0)
	assert_int(both.get_clip_auto_advance(0)).is_equal(AudioStreamInteractive.AUTO_ADVANCE_ENABLED)
	assert_int(both.get_clip_auto_advance_next_clip(0)).is_equal(1)
	var loop := both.get_clip_stream(1) as AudioStreamWAV
	assert_int(loop.loop_mode).is_equal(AudioStreamWAV.LOOP_FORWARD)
	assert_int(loop.loop_end).is_greater(0)


func test_music_raid_state_waits_in_silence_for_the_impact() -> void:
	var player: MusicPlayer = _player(_def())
	player.play_for_state("mothership")
	player.play_for_state("raid")
	assert_str(player.current).is_equal("")


func test_music_hull_impact_cuts_straight_to_the_raid_at_full_volume() -> void:
	var player: MusicPlayer = _player(_def(1.5))
	player.play_for_state("entry")
	var entry_player: AudioStreamPlayer = player._player
	CueBus.play(&"hull_impact", Vector2.ZERO)
	assert_str(player.current).is_equal("raid")
	assert_float(player._player.volume_db).is_equal(-8.0)
	assert_bool(player.is_playing()).is_true()
	assert_bool(entry_player.is_queued_for_deletion()).is_true()


func test_music_insertion_crash_starts_the_raid_when_the_entry_was_skipped() -> void:
	var player: MusicPlayer = _player(_def())
	player.play_for_state("raid")
	CueBus.play(&"insertion_crash", Vector2.ZERO)
	assert_str(player.current).is_equal("raid")


func test_music_raid_already_playing_is_not_restarted_by_the_crash_or_state() -> void:
	var player: MusicPlayer = _player(_def())
	CueBus.play(&"hull_impact", Vector2.ZERO)
	var first: AudioStreamPlayer = player._player
	player.play_for_state("raid")
	CueBus.play(&"insertion_crash", Vector2.ZERO)
	assert_object(player._player).is_same(first)


func test_music_other_cues_leave_the_music_alone() -> void:
	var player: MusicPlayer = _player(_def())
	player.play_for_state("entry")
	CueBus.play(&"ui_select", Vector2.ZERO)
	assert_str(player.current).is_equal("entry")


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
	player.play("entry")
	assert_object(player._player).is_not_same(old)
	await get_tree().create_timer(0.2).timeout
	assert_bool(is_instance_valid(old)).is_false()


func test_music_player_empty_id_is_silence() -> void:
	var player: MusicPlayer = _player(_def())
	player.play("space")
	player.play("")
	assert_bool(player.is_playing()).is_false()
	assert_str(player.current).is_equal("")


func test_music_cut_to_starts_at_full_volume_with_no_cue() -> void:
	var player: MusicPlayer = _player(_def(1.5))
	player.play_for_state("raid")
	player.cut_to("raid")
	assert_str(player.current).is_equal("raid")
	assert_float(player._player.volume_db).is_equal(-8.0)


func test_music_cut_to_unknown_track_changes_nothing() -> void:
	var player: MusicPlayer = _player(_def())
	player.play("space")
	player.cut_to("nope")
	assert_str(player.current).is_equal("space")


## The entry track is still fading when the crash comes: it must not play on
## under the raid music.
func test_music_crash_cuts_off_the_track_fading_out() -> void:
	var player: MusicPlayer = _player(_def(1.5))
	player.play("entry")
	var entry_player: AudioStreamPlayer = player._player
	player.play_for_state("raid")
	CueBus.play(&"insertion_crash", Vector2.ZERO)
	assert_bool(entry_player.is_queued_for_deletion()).is_true()
	assert_str(player.current).is_equal("raid")


func test_music_crash_after_the_fade_has_finished_still_starts_the_raid() -> void:
	var player: MusicPlayer = _player(_def(0.05))
	player.play("entry")
	player.play_for_state("raid")
	await get_tree().create_timer(0.2).timeout
	CueBus.play(&"insertion_crash", Vector2.ZERO)
	assert_str(player.current).is_equal("raid")


func test_music_stops_at_her_scream_and_comes_back_when_she_goes() -> void:
	var player: MusicPlayer = _player(_def())
	player.play("space")
	CueBus.cue.emit(&"her_scream", Vector2.ZERO, Vector2.ZERO)
	await await_millis(300)
	assert_float(player._player.volume_db).is_equal_approx(MusicPlayer.SILENT, 0.1)
	CueBus.cue.emit(&"her_leaves", Vector2.ZERO, Vector2.ZERO)
	await await_millis(1800)
	assert_float(player._player.volume_db).is_equal_approx(-14.0, 0.1)


func test_music_hunt_plays_over_the_silenced_raid_and_ends_when_it_goes() -> void:
	var player: MusicPlayer = _player(GameData.music())
	player.cut_to("raid")
	CueBus.cue.emit(&"her_scream", Vector2.ZERO, Vector2.ZERO)
	assert_object(player._over).is_null()
	CueBus.cue.emit(&"scorpion_enters", Vector2.ZERO, Vector2.ZERO)
	assert_object(player._over).is_not_null()
	assert_bool(player._over.playing).is_true()
	assert_str(player.current).is_equal("raid")
	CueBus.cue.emit(&"her_leaves", Vector2.ZERO, Vector2.ZERO)
	assert_object(player._over).is_null()


func test_music_each_hunt_is_faster_and_a_new_raid_starts_over() -> void:
	var player: MusicPlayer = _player(GameData.music())
	player.cut_to("raid")
	for speed: float in [1.0, 1.06, 1.12, 1.12]:
		CueBus.cue.emit(&"scorpion_enters", Vector2.ZERO, Vector2.ZERO)
		assert_float(player._over.pitch_scale).is_equal_approx(speed, 0.001)
	player.play_for_state("pod")
	assert_object(player._over).is_null()
	CueBus.cue.emit(&"scorpion_enters", Vector2.ZERO, Vector2.ZERO)
	assert_float(player._over.pitch_scale).is_equal(1.0)
