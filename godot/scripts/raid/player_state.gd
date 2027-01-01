class_name PlayerState
extends RefCounted
## Player health and dash rules. The dash is a short burst of speed with a
## cooldown (an upgrade adds a second charge); it does not make the player invincible. A swarm contact hit
## starts a short guard during which further contact hits do nothing, so a
## crowd cannot stack bites faster than the player can read them. A stim
## heals over time: damage does not cancel it, death and reset do. With the Scorpion
## set on, a dash goes on for as long as it is held, up to `charge_seconds`.

## Contact hits do nothing for this long after getting up again.
const REVIVE_GUARD_SECONDS := 1.5
## How fast a charge can be turned (radians a second), and how long a wall stops you.
const CHARGE_TURN := 3.5
const STAGGER_SECONDS := 0.5
const CHARGE_KEEP := 0.02

var def: PlayerDef
var health: float = 0.0
var dash_direction := Vector2.ZERO
## Raid buffs (Stage 6): move speed multiplier and extra max health.
var speed_scale: float = 1.0
var bonus_health: float = 0.0
## The share of walking speed the gun in hand leaves (the Minigun), and how
## much longer a dash is (boots).
var gun_scale: float = 1.0
var dash_scale: float = 1.0
## The longest a held dash goes on for (0 = it cannot be held).
var charge_seconds: float = 0.0
## Permanent upgrades (Draft 51), set once by set_upgrades: extra max health,
## seconds off the dash cooldown, and the dashes held at most. Charges come
## back one at a time.
var upgrade_health: float = 0.0
var dash_cut: float = 0.0
var max_dashes: int = 1
var dashes: int = 1

var _dash_time: float = 0.0
var _dashed: float = 0.0
var _stagger: float = 0.0
var _dash_cooldown: float = 0.0
var _contact_guard: float = 0.0
var _heal_left: float = 0.0
var _heal_rate: float = 0.0


func _init(player_def: PlayerDef) -> void:
	def = player_def
	reset()


func reset() -> void:
	health = max_health()
	_dash_time = 0.0
	_dashed = 0.0
	_stagger = 0.0
	_dash_cooldown = 0.0
	dashes = max_dashes
	_contact_guard = 0.0
	_heal_left = 0.0
	_heal_rate = 0.0
	dash_direction = Vector2.ZERO


## The run's upgrades; starts the player again at full health and dashes.
func set_upgrades(upgrades: Upgrades) -> void:
	upgrade_health = upgrades.total("max_health")
	dash_cut = upgrades.total("dash_cooldown")
	max_dashes = 1 + upgrades.count("dash_charges")
	reset()


func is_dead() -> bool:
	return health <= 0.0


## Applies damage; returns the amount actually taken.
func take_damage(amount: float) -> float:
	if is_dead() or amount <= 0.0:
		return 0.0
	var taken: float = minf(amount, health)
	health -= taken
	return taken


## Applies a swarm contact hit unless the guard from the last one is still
## up; a hit that lands starts the guard. Returns the amount actually taken.
func take_contact(amount: float) -> float:
	if _contact_guard > 0.0:
		return 0.0
	var taken: float = take_damage(amount)
	if taken > 0.0:
		_contact_guard = def.contact_guard_seconds
	return taken


## Max health with the upgrades and the buff bonus.
func max_health() -> float:
	return def.max_health + upgrade_health + bonus_health


func is_full_health() -> bool:
	return health >= max_health()


func is_healing() -> bool:
	return _heal_left > 0.0


## Starts healing `amount` spread evenly over `seconds`. False if dead or
## the amount is not positive.
func start_heal(amount: float, seconds: float) -> bool:
	if is_dead() or amount <= 0.0:
		return false
	_heal_left = amount
	_heal_rate = amount / maxf(seconds, 0.001)
	return true


## Heals at once (the Maw, implants). Does nothing to the dead.
func heal(amount: float) -> void:
	if not is_dead() and amount > 0.0:
		health = minf(health + amount, max_health())


## Gets up again with `amount` health (the spare heart).
func revive(amount: float) -> void:
	health = clampf(amount, 1.0, max_health())
	_contact_guard = REVIVE_GUARD_SECONDS


func is_guarded() -> bool:
	return _contact_guard > 0.0


func is_dashing() -> bool:
	return _dash_time > 0.0


## Starts a dash towards `direction`; false with no dash ready, while one is
## under way, dead or with no direction.
func try_dash(direction: Vector2) -> bool:
	if is_dead() or is_staggered() or dashes <= 0 or is_dashing() or direction == Vector2.ZERO:
		return false
	dash_direction = direction.normalized()
	_dash_time = dash_seconds()
	_dashed = 0.0
	dashes -= 1
	if _dash_cooldown <= 0.0:
		_dash_cooldown = _dash_wait()
	return true


## Past the length of a dash, and still going.
func is_charging() -> bool:
	return is_dashing() and _dashed >= dash_seconds()


func is_staggered() -> bool:
	return _stagger > 0.0


## The dash is held this tick: it goes on, turning towards `steer`, and the next one
## waits until it is over. True on the tick it becomes a charge.
func hold_charge(steer: Vector2, delta: float) -> bool:
	if not is_dashing() or _dashed >= charge_seconds:
		return false
	_dash_time = maxf(_dash_time, delta + CHARGE_KEEP)
	if not is_charging():
		return false
	if _dash_cooldown > 0.0:
		_dash_cooldown += delta
	if steer != Vector2.ZERO:
		var turn: float = dash_direction.angle_to(steer)
		dash_direction = dash_direction.rotated(
			clampf(turn, -CHARGE_TURN * delta, CHARGE_TURN * delta),
		)
	return _dashed - delta < dash_seconds()


## A charge ran into a wall.
func crash() -> void:
	_dash_time = 0.0
	_stagger = STAGGER_SECONDS


## Takes `share` of a dash's wait off the one coming back. True if that readied
## it.
func hasten_dash(share: float) -> bool:
	if _dash_cooldown <= 0.0:
		return false
	_dash_cooldown = maxf(_dash_cooldown - _dash_wait() * share, 0.0)
	return _dash_back()


func tick(delta: float) -> void:
	_dashed += delta if is_dashing() else 0.0
	_stagger = maxf(_stagger - delta, 0.0)
	_dash_time = maxf(_dash_time - delta, 0.0)
	_tick_dashes(delta)
	_contact_guard = maxf(_contact_guard - delta, 0.0)
	_tick_heal(delta)


func dash_seconds() -> float:
	return def.dash_duration * dash_scale


func _dash_wait() -> float:
	return dash_seconds() + maxf(def.dash_cooldown - dash_cut, 0.0)


func _tick_dashes(delta: float) -> void:
	if _dash_cooldown <= 0.0:
		return
	_dash_cooldown = maxf(_dash_cooldown - delta, 0.0)
	_dash_back()


## Hands the dash over once its wait is done, and starts on the next.
func _dash_back() -> bool:
	if _dash_cooldown > 0.0:
		return false
	dashes = mini(dashes + 1, max_dashes)
	if dashes < max_dashes:
		_dash_cooldown = _dash_wait()
	return true


func _tick_heal(delta: float) -> void:
	if _heal_left <= 0.0:
		return
	if is_dead():
		_heal_left = 0.0
		return
	var amount: float = minf(_heal_rate * delta, _heal_left)
	_heal_left -= amount
	health = minf(health + amount, max_health())
	if is_full_health() or _heal_left < 0.0001:
		_heal_left = 0.0


## Velocity for this tick given the move input (length is clamped to 1).
func velocity(move_input: Vector2) -> Vector2:
	if is_dead() or is_staggered():
		return Vector2.ZERO
	if is_dashing():
		return dash_direction * def.dash_speed
	return move_input.limit_length(1.0) * def.move_speed * speed_scale * gun_scale
