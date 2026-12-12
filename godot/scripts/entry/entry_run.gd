class_name EntryRun
extends RefCounted
## The shmup's rules for one entry (DESIGN §3, Draft 34), with no scene:
## the clock, the wave timeline, the ship, the foes and their bullets, the
## ship's spread shots and laser, power-ups and the buffs they give. The
## scene feeds input to step() and draws the result. Positions are in field
## space (0,0 = the field's top left). Each step's `events` (cue ids, with
## positions in `event_at`) drive the cues and effects.
## Kills drop power-ups only (D10): a wave's carriers always, others by
## chance. Base threat sets `density` (foe count, fire rate, power-up chance)
## and `boost` (bullet speed); some waves only come at high threat.

const SHOT_RADIUS := 3.0
const SEED_STEP := 104729

var def: EntryDef
var ship: EntryShip
var foes: EntryFoes
## Enemy fire.
var bullets: BulletField
## The ship's spread shots.
var shots: BulletField
var power_ups: PowerUps
var buffs: RunBuffs
var clock: float = 0.0
var boost: float = 0.0
var density: float = 1.0
var fire_scale: float = 1.0
var finished: bool = false
## The shmup ran its full length (not skipped or quit).
var completed: bool = false
var kills: int = 0
## Foes still on screen when the shmup ran out, burst by the closing blast
## (owner playtest, Draft 35); they drop nothing.
var cleared: int = 0
## Where the laser stops this step (a foe or the top), or -1 when it is off.
var laser_end_y: float = -1.0
var events: Array[StringName] = []
var event_at := PackedVector2Array()

var _spawns: Array[EntrySpawn] = []
var _next_spawn: int = 0
var _rng := RandomNumberGenerator.new()
var _buff_ids: Array[String] = []


func _init(
	entry_def: EntryDef,
	foe_defs: Array[EntryFoeDef],
	waves: EntryWaves,
	buff_defs: Array[BuffDef],
	base_threat: int,
	seed_value: int,
) -> void:
	def = entry_def
	var size := Vector2(def.field_width, def.field_height)
	ship = EntryShip.new(def)
	foes = EntryFoes.new(foe_defs, def.foe_cap, size)
	bullets = BulletField.new(def.bullet_cap, size)
	shots = BulletField.new(def.shot_cap, size)
	power_ups = PowerUps.new()
	buffs = RunBuffs.new(buff_defs, def.buff_slots, def.buff_max_stacks)
	for buff: BuffDef in buff_defs:
		_buff_ids.append(buff.id)
	boost = def.threat_boost(base_threat)
	density = def.density(base_threat)
	fire_scale = def.fire_scale(base_threat)
	_spawns = waves.spawns(density - 1.0, seed_value, base_threat)
	_rng.seed = seed_value + SEED_STEP


## One tick: `move` (WASD), `spread` (left mouse held), `laser` (right
## mouse held; it wins over the spread).
func step(delta: float, move: Vector2, spread: bool, laser: bool) -> void:
	events.clear()
	event_at.clear()
	if finished:
		return
	clock += delta
	ship.tick(delta)
	ship.move(move, laser, delta)
	_spawn_due()
	if foes.step(delta, bullets, ship.position, 1.0 + boost, fire_scale) > 0:
		_event(&"entry_foe_shot", Vector2(def.field_width / 2.0, 0.0))
	bullets.step(delta)
	_fire(delta, spread, laser)
	shots.step(delta)
	_shots_hit_foes()
	_check_ship()
	_collect(delta)
	if clock >= def.shmup_seconds:
		completed = true
		_clear_field()
		_finish()


## Ends the shmup now with no buffs (the skip, D7).
func skip() -> void:
	buffs.clear()
	_finish()


## Ends the shmup now keeping the buffs (quit from the pause menu, D9).
func stop() -> void:
	_finish()


## Spawns still to come.
func spawns_left() -> int:
	return _spawns.size() - _next_spawn


func _finish() -> void:
	finished = true
	bullets.clear()
	shots.clear()
	power_ups.clear()
	laser_end_y = -1.0


## The closing blast: a pulse from the ship bursts every foe left, with no
## power-ups (they are not kills).
func _clear_field() -> void:
	if foes.count == 0:
		return
	_event(&"defence_pulse", ship.position)
	for i: int in range(foes.count - 1, -1, -1):
		_event(&"entry_foe_pop", foes.positions[i])
		foes.remove(i)
		cleared += 1


func _spawn_due() -> void:
	while _next_spawn < _spawns.size() and _spawns[_next_spawn].at <= clock:
		foes.add(_spawns[_next_spawn])
		_next_spawn += 1


func _fire(delta: float, spread: bool, laser: bool) -> void:
	laser_end_y = -1.0
	if laser:
		_laser(delta)
	elif spread and ship.spread_due():
		for dir: Vector2 in ship.spread_directions():
			shots.spawn(ship.position, dir * def.shot_speed)
		_event(&"entry_spread", ship.position)


## The laser hits the nearest foe straight above the ship.
func _laser(delta: float) -> void:
	var target: int = foes.laser_target(ship.position.x, def.laser_width / 2.0, ship.position.y)
	laser_end_y = 0.0 if target < 0 else foes.positions[target].y
	_event(&"entry_laser", ship.position)
	if target >= 0:
		_damage_foe(target, def.laser_dps * delta)


func _shots_hit_foes() -> void:
	var i: int = 0
	while i < shots.count:
		var hit: int = foes.first_touching(shots.positions[i], SHOT_RADIUS)
		if hit < 0:
			i += 1
			continue
		shots.remove(i)
		_damage_foe(hit, def.spread_damage)


func _damage_foe(i: int, amount: float) -> void:
	var at: Vector2 = foes.positions[i]
	if foes.damage(i, amount):
		_kill(i)
	else:
		_event(&"entry_foe_hit", at)


func _kill(i: int) -> void:
	var at: Vector2 = foes.positions[i]
	var chance: float = minf(foes.defs[foes.kinds[i]].power_up_chance * density, 1.0)
	var drops: bool = foes.carriers[i] == 1 or _rng.randf() < chance
	foes.remove(i)
	kills += 1
	_event(&"entry_foe_pop", at)
	if drops and not _buff_ids.is_empty():
		power_ups.add(at, _buff_ids[_rng.randi() % _buff_ids.size()])


## A bullet on the core, or a foe's body on it, hits the ship.
func _check_ship() -> void:
	var at: Vector2 = ship.position
	var bullet: int = bullets.first_within(at, def.core_radius + def.bullet_radius)
	if bullet < 0 and foes.first_touching(at, def.core_radius) < 0:
		return
	match ship.hit():
		EntryShip.Hit.PULSE:
			bullets.clear()
			_event(&"defence_pulse", at)
		EntryShip.Hit.EXPOSED:
			if bullet >= 0:
				bullets.remove(bullet)
			var lost: String = buffs.lose_newest()
			_event(&"buff_lost" if not lost.is_empty() else &"ship_hit", at)


func _collect(delta: float) -> void:
	for id: String in power_ups.step(delta, ship.position, def):
		var added: RunBuffs.Added = buffs.add(id)
		_event(&"buff_replaced" if added == RunBuffs.Added.REPLACED else &"power_up", ship.position)


func _event(id: StringName, at: Vector2) -> void:
	events.append(id)
	event_at.append(at)
