class_name TestDefs
extends RefCounted
## Definitions with fixed, round numbers so unit tests do not change when the
## balance data in res://data/ is tuned.


static func enemy(overrides: Dictionary = { }) -> EnemyDef:
	var data := {
		"id": "test_enemy",
		"max_health": 20.0,
		"radius": 8.0,
		"move_speed": 60.0,
		"contact_damage": 5.0,
		"attack_cooldown": 1.0,
		"knockback_resist": 0.0,
		"field": "ground",
		"behaviour": "chase",
		"variants": 1,
		"threat": 1.0,
		"gibs": 0,
		"bulkhead_bash": 1.0,
	}
	data.merge(overrides, true)
	return EnemyDef.from_dict(data)


static func weapon(overrides: Dictionary = { }) -> WeaponDef:
	var data := {
		"id": "test_gun",
		"display_name": "Test Gun",
		"damage": 10.0,
		"fire_rate": 10.0,
		"projectile_speed": 600.0,
		"spread_degrees": 0.0,
		"max_range": 300.0,
		"knockback": 0.0,
		"pierce": 0,
		"shot_radius": 2.0,
		"punch": 1.0,
		"ammo_per_shot": 1,
		"fire_cue": "rifle_shot",
	}
	data.merge(overrides, true)
	return WeaponDef.from_dict(data)


static func melee(overrides: Dictionary = { }) -> MeleeDef:
	var data := {
		"id": "test_punch",
		"display_name": "Test Punch",
		"damage": 8.0,
		"container_damage": 8.0,
		"knockback": 200.0,
		"reach": 40.0,
		"arc_degrees": 90.0,
		"cooldown": 0.5,
	}
	data.merge(overrides, true)
	return MeleeDef.from_dict(data)


static func player(overrides: Dictionary = { }) -> PlayerDef:
	var data := {
		"max_health": 100.0,
		"radius": 9.0,
		"move_speed": 100.0,
		"dash_speed": 400.0,
		"dash_duration": 0.2,
		"dash_cooldown": 0.5,
		"contact_guard_seconds": 0.35,
		"primary_weapon": "rifle",
		"sidearm": "revolver",
		"starting_ammo": 10,
		"melee": "punch",
	}
	data.merge(overrides, true)
	return PlayerDef.from_dict(data)


## An open room: walls only on the border.
static func open_grid(width: int, height: int) -> RoomGrid:
	var rows := PackedStringArray()
	for y: int in height:
		var row: String = ""
		for x: int in width:
			row += "#" if x == 0 or y == 0 or x == width - 1 or y == height - 1 else "."
		rows.append(row)
	return RoomGrid.from_rows(rows)


## Steps a swarm n times at 60 ticks per second.
static func run_swarm(
	swarm: SwarmSim,
	grid: RoomGrid,
	field: FlowField,
	player_pos: Vector2,
	ticks: int,
) -> float:
	var dealt: float = 0.0
	for i: int in ticks:
		dealt += swarm.step(1.0 / 60.0, grid, field, player_pos, 9.0)
	return dealt
