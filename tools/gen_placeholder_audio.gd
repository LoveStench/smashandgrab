extends SceneTree
## Synthesises the Stage 1-6 (and Draft 50) placeholder sound effects (status: placeholder in
## the manifest). The guns and what they hit come from tools/gun_sounds/ instead. 16-bit mono 44.1 kHz WAV, peak-normalised to -1 dBFS.
## Deterministic (fixed noise seed): rerunning gives identical files.
## Run from the project root:
##   & $env:GODOT_BIN --headless --path godot -s ..\tools\gen_placeholder_audio.gd

const OUT := "res://assets/audio/raid/"
const RATE := 44100
const PEAK := 0.89

var _rng := RandomNumberGenerator.new()


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for cue: String in _recipes():
		_rng.seed = hash(cue)
		_save(_recipes()[cue].call(), cue)
	print("placeholder audio written to ", OUT)
	quit()


func _recipes() -> Dictionary:
	return {
		"saw_launcher_shot": func() -> PackedFloat32Array:
			return _mix(_square(0.35, 720, 0.12), _whoosh(0.35, 0.9, 0.5)),
		"harpoon_cannon_shot": func() -> PackedFloat32Array:
			return _mix(
				_mix(_noise(0.05, 0.015, 0.8), _sweep(0.4, 120, 45, 0.14)),
				_delay(_square(0.2, 1200, 0.06), 0.02),
			),
		"cluster_mortar_shot": func() -> PackedFloat32Array:
			return _mix(_sweep(0.45, 110, 34, 0.17), _delay(_whoosh(0.4, 0.3, 0.7), 0.04)),
		"mine_layer_shot": func() -> PackedFloat32Array:
			return _mix(_square(0.05, 420, 0.02), _sweep(0.12, 200, 120, 0.05)),
		"drop_turret_shot": func() -> PackedFloat32Array:
			return _mix(_sweep(0.25, 180, 70, 0.09), _delay(_square(0.06, 980, 0.03), 0.08)),
		"tar_gun_shot": func() -> PackedFloat32Array:
			return _squelch(0.24, 0.08, 0.2, 70),
		"plague_darts_shot": func() -> PackedFloat32Array:
			return _mix(_whoosh(0.12, 0.9, 0.3), _square(0.04, 1500, 0.015)),
		"siren_gun_shot": func() -> PackedFloat32Array:
			return _mix(_square(0.24, 440, 0.12), _square(0.24, 466, 0.12)),
		"maw_shot": func() -> PackedFloat32Array:
			return _mix(_noise(0.04, 0.01, 0.9), _delay(_squelch(0.2, 0.06, 0.45, 110), 0.02)),
		"spine_thrower_shot": func() -> PackedFloat32Array:
			return _mix(_whoosh(0.09, 0.95, 0.5), _square(0.03, 760, 0.01)),
		"bile_gland_shot": func() -> PackedFloat32Array:
			return _squelch(0.26, 0.09, 0.5, 150),
		"brood_sac_shot": func() -> PackedFloat32Array:
			return _mix(_squelch(0.2, 0.06, 0.4, 200), _delay(_sweep(0.12, 900, 1500, 0.05), 0.04)),
		"optic_nerve_shot": func() -> PackedFloat32Array:
			return _mix(_square(0.16, 210, 0.2), _square(0.16, 317, 0.2)),
		"heartstring_shot": func() -> PackedFloat32Array:
			return _concat([_sweep(0.09, 80, 50, 0.04), _silence(0.03), _sweep(0.1, 70, 44, 0.05)]),
		"minigun_spin": func() -> PackedFloat32Array:
			return _mix(_sweep(0.9, 70, 420, 0.9), _noise(0.9, 0.6, 0.15)),
		"rail_charge": func() -> PackedFloat32Array:
			return _mix(_sweep(1.1, 160, 1300, 1.4), _square(1.1, 60, 0.8)),
		"nail_pin": func() -> PackedFloat32Array:
			return _mix(_noise(0.05, 0.012, 0.8), _square(0.1, 520, 0.03)),
		"bolt_stick": func() -> PackedFloat32Array:
			return _mix(_squelch(0.16, 0.05, 0.4, 90), _square(0.12, 300, 0.05)),
		"mine_set": func() -> PackedFloat32Array:
			return _concat([_square(0.03, 1300, 0.012), _silence(0.05), _square(0.03, 1700, 0.012)]),
		"turret_set": func() -> PackedFloat32Array:
			return _concat(
				[
					_square(0.03, 500, 0.012),
					_silence(0.04),
					_square(0.03, 650, 0.012),
					_silence(0.04),
					_square(0.06, 1100, 0.03),
				]
			),
		"turret_fire": func() -> PackedFloat32Array:
			return _mix(_noise(0.05, 0.012, 0.8), _square(0.05, 480, 0.015)),
		"puddle_splat": func() -> PackedFloat32Array:
			return _squelch(0.3, 0.1, 0.3, 60),
		"plague_jump": func() -> PackedFloat32Array:
			return _mix(_squelch(0.14, 0.04, 0.6, 260), _sweep(0.14, 500, 900, 0.05)),
		"gun_fed": func() -> PackedFloat32Array:
			return _concat([_squelch(0.14, 0.05, 0.4, 90), _sweep(0.3, 70, 180, 0.14)]),
		"mod_fit": func() -> PackedFloat32Array:
			return _concat([_noise(0.02, 0.006, 0.9), _silence(0.03), _square(0.05, 620, 0.02)]),
		"gun_pair": func() -> PackedFloat32Array:
			return _concat(
				[
					_noise(0.05, 0.012, 0.6),
					_silence(0.07),
					_mix(_noise(0.05, 0.012, 0.7), _square(0.09, 310, 0.03)),
				]
			),
		"crit_shot": func() -> PackedFloat32Array:
			return _mix(_noise(0.12, 0.03, 0.5), _sweep(0.16, 520, 130, 0.06)),
		"motherlode": func() -> PackedFloat32Array:
			return _concat(
				[
					_square(0.05, 784, 0.03),
					_square(0.05, 988, 0.03),
					_square(0.05, 1175, 0.03),
					_square(0.22, 1568, 0.09),
				]
			),
		"kickback": func() -> PackedFloat32Array:
			return _mix(_whoosh(0.28, 0.1, 0.9), _sweep(0.24, 150, 45, 0.09)),
		"adrenal_rush": func() -> PackedFloat32Array:
			return _concat([_sweep(0.06, 90, 60, 0.03), _sweep(0.16, 300, 700, 0.08)]),
		"static_shock": func() -> PackedFloat32Array:
			return _mix(_noise(0.25, 0.07, 1.0), _square(0.25, 90, 0.1)),
		"spare_heart": func() -> PackedFloat32Array:
			return _concat(
				[
					_sweep(0.12, 90, 45, 0.06),
					_silence(0.08),
					_sweep(0.14, 100, 50, 0.07),
					_mix(_square(0.5, 440, 0.25), _square(0.5, 660, 0.25)),
				]
			),
		"weapon_swap": func() -> PackedFloat32Array:
			return _concat(
				[
					_square(0.02, 900, 0.01),
					_silence(0.04),
					_mix(_noise(0.05, 0.015, 0.8), _square(0.03, 600, 0.015)),
				]
			),
		"loot_burst": func() -> PackedFloat32Array:
			return _mix(_noise(0.12, 0.04, 0.6), _delay(_patter(0.25, 6, 0.9), 0.03)),
		"pickup_bits": func() -> PackedFloat32Array:
			return _square(0.04, 1600, 0.015),
		"pickup_power": func() -> PackedFloat32Array:
			return _concat([_square(0.03, 700, 0.015), _square(0.04, 1050, 0.02)]),
		"pickup_item": func() -> PackedFloat32Array:
			return _concat([_square(0.04, 880, 0.02), _square(0.06, 1320, 0.03)]),
		"pickup_rare": func() -> PackedFloat32Array:
			return _concat(
				[_square(0.06, 660, 0.04), _square(0.06, 990, 0.04), _square(0.18, 1320, 0.1)]
			),
		"loot_jackpot": func() -> PackedFloat32Array:
			var arpeggio: PackedFloat32Array = _concat(
				[
					_square(0.08, 392, 0.05),
					_square(0.08, 523, 0.05),
					_square(0.08, 659, 0.05),
					_square(0.36, 784, 0.18),
				]
			)
			var landings: PackedFloat32Array = _mix(
				_patter(0.3, 8, 0.9),
				_mix(_delay(_patter(0.3, 8, 0.9), 0.2), _delay(_patter(0.3, 8, 0.9), 0.4)),
			)
			return _mix(arpeggio, landings),
		"lucky_drop": func() -> PackedFloat32Array:
			var run: PackedFloat32Array = _silence(0.0)
			for note: float in [523.0, 659.0, 784.0, 1047.0, 1319.0, 1568.0]:
				run = _concat([run, _square(0.07, note, 0.05)])
			var shimmer: PackedFloat32Array = _mix(
				_square(0.7, 2093, 0.3),
				_delay(_square(0.6, 2637, 0.25), 0.08),
			)
			return _mix(run, _delay(shimmer, 0.42)),
		"blueprint_drop": func() -> PackedFloat32Array:
			var chord: PackedFloat32Array = _mix(
				_square(0.8, 587, 0.3),
				_mix(_square(0.8, 880, 0.3), _square(0.8, 1175, 0.3)),
			)
			return _mix(_whoosh(0.25, 0.9, 0.4), _delay(chord, 0.16)),
		"stim_use": func() -> PackedFloat32Array:
			return _mix(_whoosh(0.35, 0.9, 0.3), _delay(_sweep(0.4, 300, 700, 0.25), 0.05)),
		"pod_move": func() -> PackedFloat32Array:
			return _mix(_square(0.025, 1100, 0.012), _noise(0.02, 0.008, 0.7)),
		"pod_recycle": func() -> PackedFloat32Array:
			var crunch: PackedFloat32Array = _mix(
				_noise(0.35, 0.12, 0.5),
				_sweep(0.3, 180, 60, 0.12),
			)
			var tally: PackedFloat32Array = _concat(
				[_square(0.03, 1600, 0.015), _square(0.03, 1900, 0.015), _square(0.05, 2300, 0.03)]
			)
			return _mix(crunch, _delay(tally, 0.25)),
		"pod_launch": func() -> PackedFloat32Array:
			return _mix(_whoosh(0.9, 0.2, 0.9), _sweep(0.9, 70, 220, 0.5)),
		"bit_door_open": func() -> PackedFloat32Array:
			var clunk: PackedFloat32Array = _mix(
				_noise(0.1, 0.03, 0.35),
				_sweep(0.12, 120, 55, 0.05),
			)
			var slide: PackedFloat32Array = _mix(
				_whoosh(0.7, 0.25, 0.5),
				_sweep(0.7, 80, 150, 0.35),
			)
			var chime: PackedFloat32Array = _concat(
				[_square(0.06, 520, 0.04), _square(0.06, 780, 0.04), _square(0.22, 1040, 0.12)]
			)
			return _mix(_mix(clunk, _delay(slide, 0.08)), _delay(chime, 0.12)),
		"ui_select": func() -> PackedFloat32Array:
			return _square(0.05, 880, 0.03),
		"run_lost": func() -> PackedFloat32Array:
			return _mix(
				_concat([_square(0.12, 330, 0.1), _square(0.12, 262, 0.1), _square(0.4, 196, 0.3)]),
				_delay(_sweep(0.6, 120, 50, 0.4), 0.1),
			),
		"kit_deny": func() -> PackedFloat32Array:
			return _concat([_square(0.05, 220, 0.03), _silence(0.03), _square(0.07, 165, 0.04)]),
		"equip": func() -> PackedFloat32Array:
			return _mix(
				_concat([_noise(0.04, 0.01, 0.6), _silence(0.05), _noise(0.06, 0.015, 0.45)]),
				_delay(_sweep(0.12, 180, 120, 0.05), 0.09),
			),
		"ship_launch": func() -> PackedFloat32Array:
			return _mix(
				_mix(_sweep(1.1, 60, 140, 0.6), _whoosh(1.1, 0.2, 0.9)),
				_noise(0.25, 0.08, 0.4),
			),
		"quest_complete": func() -> PackedFloat32Array:
			return _concat(
				[
					_square(0.08, 523, 0.05),
					_square(0.08, 659, 0.05),
					_square(0.08, 784, 0.05),
					_square(0.32, 1047, 0.2),
				]
			),
		"cannon_enter": func() -> PackedFloat32Array:
			return _mix(
				_concat([_noise(0.08, 0.03, 0.4), _silence(0.08), _noise(0.12, 0.05, 0.3)]),
				_sweep(0.35, 70, 45, 0.2),
			),
		"cannon_exit": func() -> PackedFloat32Array:
			return _mix(_noise(0.1, 0.04, 0.35), _sweep(0.25, 55, 40, 0.15)),
		"cannon_hover": func() -> PackedFloat32Array:
			return _concat([_square(0.02, 1400, 0.01), _square(0.03, 1900, 0.015)]),
		"cannon_charge": func() -> PackedFloat32Array:
			return _mix(_sweep(2.0, 120, 900, 2.5), _whoosh(2.0, 0.05, 0.5)),
		"cannon_release": func() -> PackedFloat32Array:
			return _sweep(0.35, 500, 90, 0.2),
		"cannon_fire": func() -> PackedFloat32Array:
			return _mix(
				_mix(_noise(0.9, 0.3, 0.9), _sweep(0.9, 90, 30, 0.5)),
				_delay(_whoosh(0.8, 0.9, 0.1), 0.05),
			),
		"ship_board": func() -> PackedFloat32Array:
			return _mix(
				_whoosh(0.55, 0.7, 0.15),
				_delay(_mix(_noise(0.14, 0.05, 0.4), _sweep(0.3, 80, 48, 0.18)), 0.5),
			),
		"rift_crackle": func() -> PackedFloat32Array:
			return _mix(
				_mix(_sweep(1.6, 70, 38, 0.7), _whoosh(1.6, 0.25, 0.05)),
				_concat(
					[
						_silence(0.12),
						_noise(0.05, 0.012, 0.35),
						_silence(0.09),
						_noise(0.03, 0.008, 0.25),
						_silence(0.31),
						_noise(0.08, 0.02, 0.3),
					]
				),
			),
		"part_drop": func() -> PackedFloat32Array:
			return _mix(_sweep(0.45, 70, 48, 0.2), _delay(_square(0.3, 311, 0.16), 0.05)),
		"altar_open": func() -> PackedFloat32Array:
			return _mix(
				_mix(_noise(0.5, 0.2, 0.2), _sweep(1.2, 55, 41, 0.6)),
				_delay(_square(0.7, 104, 0.35), 0.1),
			),
		"altar_place": func() -> PackedFloat32Array:
			return _mix(_noise(0.06, 0.02, 0.3), _sweep(0.2, 160, 80, 0.08)),
		"altar_charge": func() -> PackedFloat32Array:
			return _mix(_sweep(1.6, 60, 420, 2.0), _whoosh(1.6, 0.03, 0.35)),
		"altar_release": func() -> PackedFloat32Array:
			return _sweep(0.3, 260, 60, 0.15),
		"ritual_minor": func() -> PackedFloat32Array:
			return _mix(
				_mix(_sweep(0.7, 90, 260, 0.35), _whoosh(0.7, 0.4, 0.1)),
				_delay(_square(0.3, 233, 0.15), 0.2),
			),
		"ritual_major": func() -> PackedFloat32Array:
			return _mix(
				_mix(_noise(1.2, 0.35, 0.7), _sweep(1.8, 110, 30, 0.8)),
				_delay(_mix(_square(1.0, 147, 0.5), _square(1.0, 208, 0.5)), 0.2),
			),
		"ritual_deepen": func() -> PackedFloat32Array:
			return _mix(
				_mix(_noise(1.6, 0.5, 0.5), _sweep(2.6, 80, 18, 1.4)),
				_delay(_mix(_square(1.6, 98, 0.8), _square(1.6, 104, 0.8)), 0.3),
			),
		"nest_answered": func() -> PackedFloat32Array:
			return _mix(
				_noise(0.4, 0.12, 0.3),
				_delay(_mix(_sweep(0.9, 140, 360, 0.5), _square(0.6, 87, 0.4)), 0.1),
			),
		"follower_arrive": func() -> PackedFloat32Array:
			return _mix(
				_sweep(2.0, 48, 36, 1.2),
				_delay(_mix(_square(0.9, 139, 0.5), _square(0.9, 147, 0.5)), 0.2),
			),
		"follower_mark": func() -> PackedFloat32Array:
			return _mix(_sweep(0.8, 200, 620, 0.9), _whoosh(0.8, 0.05, 0.3)),
		"follower_blink": func() -> PackedFloat32Array:
			return _mix(_noise(0.25, 0.06, 0.8), _sweep(0.35, 520, 60, 0.12)),
		"quest_accept": func() -> PackedFloat32Array:
			return _concat([_square(0.07, 392, 0.04), _square(0.16, 523, 0.1)]),
		"upgrade_buy": func() -> PackedFloat32Array:
			return _mix(
				_concat(
					[
						_sweep(0.14, 120, 70, 0.08),
						_square(0.09, 440, 0.05),
						_square(0.26, 880, 0.16),
					]
				),
				_delay(_noise(0.12, 0.03, 0.6), 0.02),
			),
		"blueprint_learn": func() -> PackedFloat32Array:
			return _mix(
				_noise(0.3, 0.12, 0.8),
				_delay(_concat([_square(0.06, 988, 0.04), _square(0.22, 1319, 0.14)]), 0.16),
			),
		"craft_done": func() -> PackedFloat32Array:
			return _concat(
				[
					_mix(_noise(0.06, 0.02, 0.9), _square(0.06, 1800, 0.02)),
					_silence(0.05),
					_mix(_noise(0.06, 0.02, 0.9), _square(0.06, 1800, 0.02)),
					_silence(0.05),
					_mix(_sweep(0.3, 220, 110, 0.12), _square(0.3, 660, 0.12)),
				]
			),
		"gear_reroll": func() -> PackedFloat32Array:
			return _mix(
				_patter(0.28, 9, 0.7),
				_delay(_concat([_square(0.05, 740, 0.03), _square(0.16, 1109, 0.09)]), 0.26),
			),
		"gear_line_set": func() -> PackedFloat32Array:
			return _mix(_sweep(0.16, 260, 130, 0.07), _delay(_square(0.18, 1050, 0.09), 0.04)),
		"gear_inherit": func() -> PackedFloat32Array:
			return _mix(
				_mix(_noise(0.3, 0.09, 0.8), _sweep(0.4, 180, 50, 0.16)),
				_delay(_mix(_square(0.4, 587, 0.2), _square(0.4, 880, 0.2)), 0.3),
			),
		"rack_lock": func() -> PackedFloat32Array:
			return _concat(
				[
					_mix(_noise(0.08, 0.03, 0.7), _sweep(0.1, 180, 80, 0.06)),
					_square(0.07, 520, 0.03),
				]
			),
		"gear_copy": func() -> PackedFloat32Array:
			return _concat(
				[
					_mix(_whoosh(0.3, 0.3, 0.4), _sweep(0.3, 90, 240, 0.3)),
					_mix(_sweep(0.2, 160, 80, 0.08), _noise(0.08, 0.02, 0.8)),
					_square(0.2, 784, 0.12),
				]
			),
		"shop_buy": func() -> PackedFloat32Array:
			return _mix(_noise(0.03, 0.008, 0.9), _delay(_square(0.15, 2100, 0.04), 0.02)),
		"shop_sell": func() -> PackedFloat32Array:
			return _mix(
				_whoosh(0.2, 0.2, 0.5),
				_delay(
					_concat(
						[
							_square(0.05, 1500, 0.025),
							_square(0.05, 1700, 0.025),
							_square(0.05, 1900, 0.025),
							_square(0.12, 2300, 0.05),
						]
					),
					0.13,
				),
			),
		"shop_refuse": func() -> PackedFloat32Array:
			return _concat(
				[
					_mix(_noise(0.05, 0.012, 0.4), _sweep(0.07, 260, 200, 0.03)),
					_silence(0.03),
					_mix(_noise(0.05, 0.012, 0.3), _sweep(0.12, 190, 130, 0.05)),
				]
			),
		"shop_restock": func() -> PackedFloat32Array:
			return _mix(
				_patter(0.35, 14, 0.7),
				_delay(
					_concat([_sweep(0.14, 784, 780, 0.09), _sweep(0.28, 1175, 1170, 0.16)]),
					0.33,
				),
			),
		"quest_progress": func() -> PackedFloat32Array:
			return _concat([_square(0.07, 659, 0.05), _silence(0.03), _square(0.2, 988, 0.12)]),
		"talk_line": func() -> PackedFloat32Array:
			return _concat(
				[_sweep(0.05, 190, 150, 0.03), _silence(0.02), _sweep(0.07, 165, 120, 0.04)]
			),
		"lesson": func() -> PackedFloat32Array:
			return _concat([_square(0.06, 440, 0.03), _silence(0.02), _square(0.14, 660, 0.08)]),
		"mess_murmur": func() -> PackedFloat32Array:
			return _mix(
				_mix(_whoosh(2.2, 0.06, 0.03), _patter(2.2, 26, 0.12)),
				_delay(
					_concat([_square(0.03, 2100, 0.02), _silence(0.5), _noise(0.03, 0.01, 0.4)]),
					0.6,
				),
			),
		"track_on": func() -> PackedFloat32Array:
			return _concat([_square(0.05, 988, 0.03), _silence(0.02), _square(0.16, 1319, 0.1)]),
		"start_buff_pick": func() -> PackedFloat32Array:
			return _mix(_sweep(0.12, 500, 1100, 0.08), _delay(_square(0.06, 1400, 0.04), 0.08)),
		"vend_buy": func() -> PackedFloat32Array:
			return _mix(
				_concat([_sweep(0.12, 160, 90, 0.06), _silence(0.02)]),
				_delay(_concat([_square(0.03, 2400, 0.015), _square(0.04, 3000, 0.02)]), 0.08),
			),
		"grenade_throw": func() -> PackedFloat32Array:
			return _mix(_whoosh(0.2, 0.4, 0.8), _square(0.02, 900, 0.01)),
		"power_up": func() -> PackedFloat32Array:
			return _concat(
				[_square(0.05, 784, 0.03), _square(0.05, 988, 0.03), _square(0.12, 1319, 0.08)],
			),
		"buff_replaced": func() -> PackedFloat32Array:
			return _concat([_square(0.06, 988, 0.04), _square(0.1, 784, 0.06)]),
		"entry_flight": func() -> PackedFloat32Array:
			return _whoosh(0.65, 0.3, 0.95),
		"afterburner": func() -> PackedFloat32Array:
			return _mix(
				_mix(_noise(0.25, 0.06, 0.55), _sweep(0.3, 150, 45, 0.12)),
				_delay(_mix(_whoosh(0.78, 0.2, 0.8), _sweep(0.78, 55, 190, 0.7)), 0.04),
			),
		"entry_overdrive": func() -> PackedFloat32Array:
			return _mix(
				_mix(_sweep(0.5, 60, 140, 0.3), _whoosh(0.5, 0.25, 0.95)),
				_noise(0.45, 0.2, 0.7),
			),
		"power_up_drop": func() -> PackedFloat32Array:
			return _concat(
				[_square(0.04, 1319, 0.02), _square(0.04, 1760, 0.02), _square(0.06, 2093, 0.04)]
			),
		"insertion_warning": func() -> PackedFloat32Array:
			var beep: PackedFloat32Array = _square(0.1, 880, 0.1)
			return _concat([beep, _silence(0.05), beep, _silence(0.05), beep]),
		"hull_impact": func() -> PackedFloat32Array:
			return _mix(
				_mix(_noise(0.6, 0.18, 0.5), _sweep(0.6, 90, 25, 0.25)),
				_delay(_noise(0.3, 0.08, 0.95), 0.01),
			),
		"insertion_crash": func() -> PackedFloat32Array:
			return _mix(
				_mix(_noise(0.5, 0.14, 0.35), _sweep(0.5, 160, 35, 0.18)),
				_delay(_noise(0.25, 0.07, 0.9), 0.02),
			),
		"insertion_land": func() -> PackedFloat32Array:
			return _mix(_sweep(0.18, 110, 50, 0.07), _noise(0.06, 0.02, 0.6)),
		"melee_swing": func() -> PackedFloat32Array:
			return _mix(_whoosh(0.2, 0.12, 0.85), _delay(_sweep(0.12, 900, 260, 0.03), 0.03)),
		"melee_hit": func() -> PackedFloat32Array:
			return _mix(
				_mix(_sweep(0.2, 130, 38, 0.08), _noise(0.05, 0.012, 0.9)),
				_delay(_squelch(0.16, 0.05, 0.5, 34.0), 0.015),
			),
		"dash": func() -> PackedFloat32Array:
			return _whoosh(0.22, 0.3, 0.9),
		"enemy_death": func() -> PackedFloat32Array:
			return _mix(_noise(0.3, 0.09, 0.2), _sweep(0.3, 300, 70, 0.12)),
		"player_hurt": func() -> PackedFloat32Array:
			return _mix(_square(0.25, 110, 0.1), _noise(0.12, 0.04, 0.4)),
		"player_death": func() -> PackedFloat32Array:
			return _mix(_sweep(0.9, 220, 40, 0.4), _noise(0.9, 0.35, 0.1)),
		"gore_spatter": func() -> PackedFloat32Array:
			return _patter(0.3, 9, 0.35),
		"enemy_aggro": func() -> PackedFloat32Array:
			return _mix(_squelch(0.35, 0.15, 0.4, 22.0), _sweep(0.35, 180, 320, 0.15)),
		"bulkhead_close": func() -> PackedFloat32Array:
			return _concat(
				[_whoosh(0.12, 0.2, 0.5), _mix(_sweep(0.4, 70, 40, 0.12), _noise(0.06, 0.02, 0.6))]
			),
		"bulkhead_open": func() -> PackedFloat32Array:
			return _concat(
				[_mix(_noise(0.05, 0.02, 0.6), _sweep(0.08, 60, 70, 0.05)), _whoosh(0.25, 0.5, 0.2)]
			),
		"bulkhead_blocked": func() -> PackedFloat32Array:
			return _concat([_square(0.08, 220, 0.05), _silence(0.04), _square(0.08, 180, 0.05)]),
		"bulkhead_hit": func() -> PackedFloat32Array:
			return _mix(_sweep(0.2, 120, 90, 0.07), _noise(0.05, 0.015, 0.4)),
		"bulkhead_break": func() -> PackedFloat32Array:
			return _mix(
				_mix(_noise(0.7, 0.25, 0.5), _sweep(0.7, 110, 30, 0.3)),
				_delay(_patter(0.5, 12, 0.7), 0.1),
			),
		"container_break": func() -> PackedFloat32Array:
			return _mix(
				_mix(_noise(0.45, 0.12, 0.7), _sweep(0.4, 180, 60, 0.12)),
				_delay(_patter(0.35, 8, 0.8), 0.05),
			),
		"spitter_windup": func() -> PackedFloat32Array:
			return _mix(_squelch(0.45, 0.4, 0.3, 9.0), _sweep(0.45, 200, 520, 0.4)),
		"spitter_shot": func() -> PackedFloat32Array:
			return _mix(_squelch(0.18, 0.06, 0.6, 30.0), _sweep(0.18, 500, 180, 0.06)),
		"enemy_shot_wall": func() -> PackedFloat32Array:
			return _mix(_squelch(0.12, 0.04, 0.5, 40.0), _patter(0.12, 3, 0.6)),
		"brute_footfall": func() -> PackedFloat32Array:
			return _mix(_sweep(0.3, 55, 35, 0.1), _noise(0.08, 0.03, 0.15)),
		"horde_angered": func() -> PackedFloat32Array:
			return _mix(
				_mix(_sweep(1.6, 70, 140, 0.9), _sweep(1.6, 105, 200, 0.9)),
				_squelch(1.6, 0.8, 0.3, 6.0),
			),
		"threat_lock": func() -> PackedFloat32Array:
			return _concat(
				[
					_mix(_noise(0.05, 0.015, 0.8), _sweep(0.12, 220, 70, 0.06)),
					_mix(_noise(0.3, 0.05, 0.5), _sweep(0.45, 90, 38, 0.2)),
				]
			),
		"hunters_called": func() -> PackedFloat32Array:
			return _mix(_sweep(0.9, 380, 900, 0.5), _squelch(0.9, 0.5, 0.4, 14.0)),
		"wave_warning": func() -> PackedFloat32Array:
			return _mix(
				_mix(_squelch(0.95, 0.6, 0.25, 9.0), _sweep(0.95, 62, 118, 0.6)),
				_delay(_patter(0.6, 26, 0.6), 0.3),
			),
		"shot_cut": func() -> PackedFloat32Array:
			return _mix(
				_mix(_sweep(0.22, 2100, 3100, 0.05), _sweep(0.22, 1400, 1380, 0.08)),
				_noise(0.05, 0.01, 0.95),
			),
		"pattern_tell": func() -> PackedFloat32Array:
			return _mix(_sweep(0.5, 220, 660, 0.6), _squelch(0.5, 0.5, 0.35, 12.0)),
		"pattern_volley": func() -> PackedFloat32Array:
			return _mix(_squelch(0.26, 0.08, 0.7, 26.0), _sweep(0.26, 420, 130, 0.09)),
		"ring_burst": func() -> PackedFloat32Array:
			return _mix(
				_mix(_noise(0.3, 0.07, 0.4), _sweep(0.3, 240, 60, 0.1)),
				_sweep(0.3, 700, 1200, 0.08),
			),
		"blast_mark": func() -> PackedFloat32Array:
			return _concat([_square(0.05, 520, 0.04), _silence(0.03), _square(0.07, 780, 0.05)]),
		"blast_land": func() -> PackedFloat32Array:
			return _mix(
				_mix(_noise(0.4, 0.1, 0.45), _sweep(0.4, 150, 36, 0.14)),
				_noise(0.04, 0.01, 0.95),
			),
		"pick_offer": func() -> PackedFloat32Array:
			return _concat(
				[_square(0.09, 520, 0.08), _square(0.09, 660, 0.08), _square(0.22, 880, 0.14)]
			),
		"pick_take": func() -> PackedFloat32Array:
			return _mix(
				_concat(
					[_square(0.07, 660, 0.06), _square(0.07, 990, 0.06), _square(0.26, 1320, 0.16)]
				),
				_sweep(0.4, 120, 60, 0.12),
			),
		"pick_fire": func() -> PackedFloat32Array:
			return _mix(_whoosh(0.4, 0.25, 0.35), _noise(0.4, 0.14, 0.25)),
		"pick_ram": func() -> PackedFloat32Array:
			return _mix(_sweep(0.2, 170, 50, 0.07), _noise(0.06, 0.015, 0.8)),
		"pick_arc": func() -> PackedFloat32Array:
			return _mix(_noise(0.16, 0.05, 0.98), _square(0.16, 1900, 0.04)),
		"shot_return": func() -> PackedFloat32Array:
			return _mix(_sweep(0.24, 700, 2200, 0.12), _whoosh(0.24, 0.12, 0.8)),
		"pick_rage": func() -> PackedFloat32Array:
			return _mix(_sweep(0.7, 90, 220, 0.5), _squelch(0.7, 0.4, 0.5, 9.0)),
		"fire_catch": func() -> PackedFloat32Array:
			return _mix(_noise(0.22, 0.07, 0.55), _whoosh(0.22, 0.05, 0.6)),
		"fire_jump": func() -> PackedFloat32Array:
			return _mix(_whoosh(0.2, 0.08, 0.5), _sweep(0.2, 500, 900, 0.05)),
		"fire_pop": func() -> PackedFloat32Array:
			return _mix(_noise(0.24, 0.05, 0.5), _sweep(0.24, 210, 60, 0.07)),
		"dash_land": func() -> PackedFloat32Array:
			return _mix(_sweep(0.34, 130, 38, 0.12), _whoosh(0.34, 0.1, 0.5)),
		"dash_ready": func() -> PackedFloat32Array:
			return _concat([_square(0.05, 700, 0.04), _square(0.11, 1050, 0.06)]),
		"slash_quick": func() -> PackedFloat32Array:
			return _mix(_sweep(0.14, 900, 1800, 0.05), _whoosh(0.14, 0.05, 0.9)),
		"slash_drink": func() -> PackedFloat32Array:
			return _mix(_squelch(0.26, 0.1, 0.5, 14.0), _sweep(0.26, 180, 320, 0.1)),
		"guard_up": func() -> PackedFloat32Array:
			return _mix(_square(0.2, 330, 0.06), _noise(0.2, 0.03, 0.9)),
		"prize_core": func() -> PackedFloat32Array:
			return _mix(
				_sweep(1.3, 420, 34, 0.7),
				_mix(_noise(0.25, 0.06, 0.7), _delay(_whoosh(0.9, 0.5, 0.2), 0.3)),
			),
		"prize_cell": func() -> PackedFloat32Array:
			return _mix(
				_noise(0.3, 0.05, 0.98),
				_mix(_patter(0.6, 12, 0.95), _delay(_squelch(0.5, 0.2, 0.5, 14.0), 0.1)),
			),
		"prize_heart": func() -> PackedFloat32Array:
			return _mix(
				_squelch(0.9, 0.35, 0.4, 7.0),
				_concat([_sweep(0.22, 90, 36, 0.3), _silence(0.1), _sweep(0.4, 80, 30, 0.5)]),
			),
		"prize_heart_dead": func() -> PackedFloat32Array:
			return _mix(_squelch(1.0, 0.3, 0.6, 18.0), _sweep(0.9, 150, 30, 0.4)),
		"prize_gates_open": func() -> PackedFloat32Array:
			return _mix(_squelch(0.5, 0.2, 0.6, 20.0), _whoosh(0.5, 0.2, 0.6)),
		"hauler_horn": func() -> PackedFloat32Array:
			return _mix(
				_mix(_square(1.1, 185, 0.9), _square(1.1, 233, 0.9)),
				_mix(_square(1.1, 277, 0.7), _noise(1.1, 0.6, 0.08)),
			),
		"hauler_pass": func() -> PackedFloat32Array:
			return _mix(
				_mix(_whoosh(1.5, 0.05, 0.35), _patter(1.5, 26, 0.5)),
				_sweep(1.5, 70, 38, 0.9),
			),
		"fire_tell": func() -> PackedFloat32Array:
			return _concat(
				[
					_square(0.05, 620, 0.02),
					_silence(0.12),
					_square(0.05, 620, 0.02),
					_silence(0.12),
					_whoosh(0.34, 0.6, 0.9),
				]
			),
		"fire_vent": func() -> PackedFloat32Array:
			return _mix(
				_whoosh(1.5, 0.35, 0.12),
				_mix(_noise(0.2, 0.05, 0.4), _sweep(1.5, 95, 55, 0.8)),
			),
		"coil_charge": func() -> PackedFloat32Array:
			return _concat([_coil_tick(), _coil_tick(), _coil_tick(), _coil_tick()]),
		"coil_zap": func() -> PackedFloat32Array:
			return _mix(
				_mix(_noise(0.5, 0.05, 1.0), _patter(0.5, 18, 1.0)),
				_sweep(0.5, 1400, 60, 0.12),
			),
		"maw_tell": func() -> PackedFloat32Array:
			return _mix(_squelch(0.7, 0.4, 0.35, 16.0), _sweep(0.7, 55, 120, 0.6)),
		"maw_bite": func() -> PackedFloat32Array:
			return _mix(
				_mix(_noise(0.06, 0.015, 0.8), _sweep(0.45, 150, 34, 0.12)),
				_delay(_squelch(0.4, 0.15, 0.4, 10.0), 0.05),
			),
		"infested": func() -> PackedFloat32Array:
			return _mix(_patter(1.2, 40, 0.8), _squelch(1.2, 0.6, 0.35, 11.0)),
		"her_comes": func() -> PackedFloat32Array:
			return _mix(_growl(2.2, 41, 1.4), _squelch(2.2, 1.2, 0.3, 6.0)),
		"her_step": func() -> PackedFloat32Array:
			return _mix(_sweep(0.16, 62, 34, 0.08), _noise(0.05, 0.02, 0.2)),
		"her_crouch": func() -> PackedFloat32Array:
			return _mix(_growl(0.8, 52, 0.9), _squelch(0.8, 0.5, 0.35, 9.0)),
		"her_lock": func() -> PackedFloat32Array:
			return _mix(_noise(0.05, 0.015, 0.9), _square(0.09, 1300, 0.02)),
		"her_leap": func() -> PackedFloat32Array:
			return _whoosh(0.3, 0.3, 0.9),
		"her_land": func() -> PackedFloat32Array:
			return _mix(_sweep(0.45, 95, 26, 0.18), _noise(0.3, 0.08, 0.3)),
		"her_dodged": func() -> PackedFloat32Array:
			return _mix(_whoosh(0.2, 0.9, 0.3), _sweep(0.25, 500, 1100, 0.1)),
		"her_grab": func() -> PackedFloat32Array:
			return _mix(_squelch(0.5, 0.25, 0.5, 14.0), _sweep(0.5, 120, 45, 0.2)),
		"her_spit": func() -> PackedFloat32Array:
			return _mix(_squelch(0.5, 0.15, 0.7, 24.0), _whoosh(0.4, 0.3, 0.8)),
		"her_bite": func() -> PackedFloat32Array:
			return _mix(_noise(0.3, 0.05, 0.9), _sweep(0.5, 150, 30, 0.2)),
		"her_shriek": func() -> PackedFloat32Array:
			return _mix(_sweep(1.0, 1500, 900, 0.6), _growl(1.0, 90, 0.6)),
		"her_fed": func() -> PackedFloat32Array:
			return _mix(_sweep(0.4, 170, 60, 0.15), _squelch(0.5, 0.2, 0.4, 10.0)),
		"her_dies": func() -> PackedFloat32Array:
			return _mix(_sweep(1.8, 140, 22, 0.9), _delay(_patter(1.4, 30, 0.5), 0.2)),
		"her_scream": func() -> PackedFloat32Array:
			return _mix(
				_mix(_sweep(2.0, 1250, 420, 1.3), _sweep(2.0, 1330, 390, 1.3)),
				_mix(_growl(2.0, 62, 1.3), _noise(1.6, 0.7, 0.4)),
			),
		"her_eats": func() -> PackedFloat32Array:
			return _mix(_squelch(0.35, 0.14, 0.5, 15.0), _noise(0.05, 0.015, 0.7)),
		"her_leaves": func() -> PackedFloat32Array:
			return _mix(_growl(1.4, 70, 0.9), _sweep(1.4, 420, 130, 0.8)),
		"shoal_feast": func() -> PackedFloat32Array:
			return _mix(_growl(2.4, 48, 1.6), _squelch(2.4, 1.4, 0.3, 3.0)),
		"tug_throw": func() -> PackedFloat32Array:
			return _mix(_whoosh(0.2, 0.3, 0.9), _sweep(0.2, 240, 420, 0.08)),
		"tug_grab": func() -> PackedFloat32Array:
			return _mix(_sweep(0.2, 130, 80, 0.08), _squelch(0.22, 0.08, 0.5, 20.0)),
		"tug_shove": func() -> PackedFloat32Array:
			return _mix(_sweep(0.16, 160, 70, 0.06), _noise(0.08, 0.02, 0.5)),
		"gaffer_hook": func() -> PackedFloat32Array:
			return _mix(_whoosh(0.12, 0.5, 0.95), _delay(_square(0.12, 900, 0.04), 0.1)),
		"gaffer_snap": func() -> PackedFloat32Array:
			return _mix(_noise(0.12, 0.03, 0.95), _sweep(0.12, 1800, 500, 0.05)),
		"lantern_burst": func() -> PackedFloat32Array:
			return _mix(_noise(0.5, 0.15, 0.95), _sweep(0.5, 2400, 600, 0.2)),
		"scorpion_club": func() -> PackedFloat32Array:
			return _mix(_sweep(0.7, 70, 190, 0.6), _whoosh(0.7, 0.2, 0.5)),
		"scorpion_blade": func() -> PackedFloat32Array:
			return _mix(_sweep(0.55, 700, 1700, 0.5), _noise(0.3, 0.12, 0.3)),
		"scorpion_gland": func() -> PackedFloat32Array:
			return _mix(_squelch(0.65, 0.5, 0.6, 26.0), _sweep(0.65, 180, 420, 0.5)),
		"scorpion_snatch": func() -> PackedFloat32Array:
			return _mix(_squelch(0.4, 0.15, 0.7, 18.0), _sweep(0.4, 520, 950, 0.25)),
		"scorpion_ram": func() -> PackedFloat32Array:
			return _mix(_growl(0.8, 58, 0.8), _patter(0.8, 24, 0.5)),
		"scorpion_swing": func() -> PackedFloat32Array:
			return _mix(_whoosh(0.3, 0.2, 0.9), _sweep(0.35, 120, 35, 0.14)),
		"scorpion_slice": func() -> PackedFloat32Array:
			return _mix(_whoosh(0.2, 0.7, 0.95), _square(0.05, 1900, 0.015)),
		"scorpion_stab": func() -> PackedFloat32Array:
			return _mix(_noise(0.08, 0.02, 0.9), _sweep(0.35, 260, 50, 0.1)),
		"scorpion_spray": func() -> PackedFloat32Array:
			return _mix(_squelch(0.35, 0.1, 0.8, 40.0), _whoosh(0.3, 0.5, 0.8)),
		"scorpion_splat": func() -> PackedFloat32Array:
			return _mix(_squelch(0.4, 0.12, 0.6, 12.0), _sweep(0.3, 110, 40, 0.1)),
		"scorpion_torn": func() -> PackedFloat32Array:
			return _mix(_noise(0.25, 0.07, 0.9), _squelch(0.9, 0.4, 0.5, 9.0)),
		"captain_comes": func() -> PackedFloat32Array:
			return _mix(
				_concat([_square(0.28, 147, 0.2), _square(0.28, 147, 0.2), _square(0.7, 98, 0.5)]),
				_sweep(1.26, 60, 40, 0.8),
			),
		"captain_dies": func() -> PackedFloat32Array:
			return _mix(
				_mix(_noise(0.3, 0.06, 0.9), _sweep(0.9, 180, 30, 0.4)),
				_delay(_mix(_sweep(0.8, 500, 1900, 0.4), _patter(0.8, 30, 0.7)), 0.12),
			),
		"wave_breath": func() -> PackedFloat32Array:
			return _whoosh(1.1, 0.25, 0.12),
		"low_health_heartbeat": func() -> PackedFloat32Array:
			return _concat(
				[
					_sweep(0.09, 70, 45, 0.9),
					_silence(0.11),
					_sweep(0.12, 60, 38, 0.7),
					_silence(0.08),
				]
			),
		"oxygen_low": func() -> PackedFloat32Array:
			return _concat(
				[
					_square(0.1, 880, 0.08),
					_silence(0.08),
					_square(0.1, 880, 0.08),
					_silence(0.08),
					_square(0.1, 660, 0.08),
				]
			),
		"oxygen_callout": func() -> PackedFloat32Array:
			return _concat([_square(0.08, 660, 0.06), _silence(0.06), _square(0.12, 880, 0.1)]),
		"oxygen_count": func() -> PackedFloat32Array:
			return _mix(_sweep(0.12, 990, 990, 0.05), _sweep(0.12, 110, 70, 0.05)),
		"oxygen_gain": func() -> PackedFloat32Array:
			return _mix(_whoosh(0.5, 0.2, 0.6), _sweep(0.5, 400, 900, 0.25)),
		"style_b": func() -> PackedFloat32Array:
			return _growl(0.45, 88, 0.2),
		"style_a": func() -> PackedFloat32Array:
			return _growl(0.7, 112, 0.35),
		"style_s": func() -> PackedFloat32Array:
			return _mix(_growl(1.1, 150, 0.6), _delay(_growl(0.9, 225, 0.4), 0.08)),
		"oxygen_damage": func() -> PackedFloat32Array:
			return _mix(_whoosh(0.4, 0.1, 0.3), _sweep(0.4, 160, 110, 0.2)),
		"pod_alarm_start": func() -> PackedFloat32Array:
			return _concat([_sweep(0.3, 600, 900, 0.3), _sweep(0.3, 600, 900, 0.3)]),
		"pod_alarm_tick": func() -> PackedFloat32Array:
			return _mix(_square(0.06, 1000, 0.03), _sweep(0.06, 2000, 2000, 0.02)),
		"pod_ready": func() -> PackedFloat32Array:
			return _concat(
				[
					_sweep(0.14, 523, 523, 0.12),
					_sweep(0.14, 784, 784, 0.12),
					_mix(_sweep(0.5, 1046, 1046, 0.3), _sweep(0.5, 784, 784, 0.3)),
				]
			),
		"bloater_burst": func() -> PackedFloat32Array:
			return _mix(
				_mix(_noise(0.8, 0.25, 0.35), _sweep(0.8, 90, 25, 0.35)),
				_delay(_patter(0.6, 16, 0.5), 0.05),
			),
		"lasso_throw": func() -> PackedFloat32Array:
			return _mix(_whoosh(0.16, 0.5, 0.95), _sweep(0.16, 900, 1500, 0.1)),
		"lasso_grab": func() -> PackedFloat32Array:
			return _mix(_squelch(0.3, 0.12, 0.6, 30.0), _sweep(0.3, 240, 120, 0.12)),
		"lasso_break": func() -> PackedFloat32Array:
			return _mix(_noise(0.12, 0.03, 0.9), _sweep(0.12, 1200, 400, 0.05)),
		"howler_charge": func() -> PackedFloat32Array:
			return _mix(_sweep(1.6, 110, 330, 1.2), _squelch(1.6, 1.0, 0.25, 7.0)),
		"howler_scream": func() -> PackedFloat32Array:
			return _mix(
				_mix(_sweep(1.1, 520, 380, 0.6), _sweep(1.1, 780, 560, 0.6)),
				_noise(1.1, 0.5, 0.6),
			),
		"nest_wake": func() -> PackedFloat32Array:
			return _mix(_squelch(0.7, 0.35, 0.3, 4.0), _sweep(0.7, 60, 90, 0.4)),
		"nest_spawn": func() -> PackedFloat32Array:
			return _mix(_squelch(0.25, 0.08, 0.5, 18.0), _sweep(0.25, 140, 80, 0.08)),
		"nest_destroyed": func() -> PackedFloat32Array:
			return _mix(
				_mix(_noise(1.0, 0.35, 0.3), _sweep(1.0, 70, 20, 0.5)),
				_delay(_patter(0.8, 20, 0.5), 0.1),
			),
		"pack_alert": func() -> PackedFloat32Array:
			return _concat(
				[
					_squelch(0.15, 0.08, 0.5, 26.0),
					_mix(_squelch(0.3, 0.15, 0.5, 20.0), _sweep(0.3, 200, 380, 0.15)),
				]
			),
		"extraction": func() -> PackedFloat32Array:
			return _concat(
				[_whoosh(0.3, 0.1, 0.6), _mix(_sweep(1.2, 80, 600, 0.6), _noise(1.2, 0.5, 0.3))]
			),
	}


func _save(samples: PackedFloat32Array, cue: String) -> void:
	var peak: float = 0.0001
	for s: float in samples:
		peak = maxf(peak, absf(s))
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i: int in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i] / peak * PEAK, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	wav.save_to_wav(OUT + cue + ".wav")


## Decaying white noise through a one-pole low-pass (brightness 0..1).
func _noise(length: float, decay: float, brightness: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(length * RATE))
	var low: float = 0.0
	for i: int in out.size():
		low += (_rng.randf_range(-1.0, 1.0) - low) * brightness
		out[i] = low * exp(-float(i) / RATE / decay)
	return out


## Sine whose pitch slides from f0 to f1, with exponential decay.
func _sweep(length: float, f0: float, f1: float, decay: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(length * RATE))
	var phase: float = 0.0
	for i: int in out.size():
		var t: float = float(i) / out.size()
		phase += TAU * lerpf(f0, f1, t) / RATE
		out[i] = sin(phase) * exp(-float(i) / RATE / decay)
	return out


func _square(length: float, freq: float, decay: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(length * RATE))
	for i: int in out.size():
		var level: float = 1.0 if fmod(float(i) * freq / RATE, 1.0) < 0.5 else -1.0
		out[i] = level * 0.6 * exp(-float(i) / RATE / decay)
	return out


## Noise that swells and fades, brightening as it goes.
func _whoosh(length: float, start_brightness: float, end_brightness: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(length * RATE))
	var low: float = 0.0
	for i: int in out.size():
		var t: float = float(i) / out.size()
		low += (_rng.randf_range(-1.0, 1.0) - low) * lerpf(start_brightness, end_brightness, t)
		out[i] = low * sin(PI * t)
	return out


## Wet squelch: decaying noise whose low-pass opens and closes at wobble_hz.
func _squelch(
	length: float,
	decay: float,
	brightness: float,
	wobble_hz: float,
) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(length * RATE))
	var low: float = 0.0
	for i: int in out.size():
		var time: float = float(i) / RATE
		var open: float = brightness * (
			0.15 + 0.85 * absf(sin(TAU * wobble_hz * time * (1.0 - time)))
		)
		low += (_rng.randf_range(-1.0, 1.0) - low) * open
		out[i] = low * 2.5 * exp(-time / decay)
	return out


## Scattered droplet ticks: `drops` short noise blips at random times, fading out.
func _patter(length: float, drops: int, brightness: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = _silence(length)
	for k: int in drops:
		var start: int = int(_rng.randf_range(0.0, length * 0.8) * RATE)
		var blip: PackedFloat32Array = _noise(0.012, 0.003, brightness)
		var gain: float = _rng.randf_range(0.3, 1.0) * (1.0 - float(start) / out.size())
		for j: int in blip.size():
			if start + j < out.size():
				out[start + j] += blip[j] * gain
	return out


## The horde's voice: rough low tones that swell and fall. Higher and longer is
## angrier.
func _growl(length: float, pitch: float, decay: float) -> PackedFloat32Array:
	return _mix(
		_mix(_sweep(length, pitch, pitch * 0.6, decay), _sweep(length, pitch * 2.1, pitch, decay)),
		_squelch(length, decay, 0.35, 18.0),
	)


## One corner of an arc coil lighting: a dry crackle over a low mains hum.
func _coil_tick() -> PackedFloat32Array:
	return _mix(_mix(_noise(0.5, 0.012, 0.8), _patter(0.5, 5, 0.7)), _sweep(0.5, 100, 100, 0.2))


func _delay(samples: PackedFloat32Array, seconds: float) -> PackedFloat32Array:
	return _concat([_silence(seconds), samples])


func _silence(length: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(length * RATE))
	return out


func _mix(a: PackedFloat32Array, b: PackedFloat32Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(maxi(a.size(), b.size()))
	for i: int in out.size():
		out[i] = (a[i] if i < a.size() else 0.0) + (b[i] if i < b.size() else 0.0)
	return out


func _concat(parts: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for part: PackedFloat32Array in parts:
		out.append_array(part)
	return out
