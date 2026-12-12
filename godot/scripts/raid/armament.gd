class_name Armament
extends RefCounted
## The player's ranged weapons: a primary that draws from an ammo pool and a
## sidearm (the revolver) used automatically when the pool cannot pay for a
## shot. No reloading: holding fire shoots at the current weapon's rate.

const MAX_CATCH_UP := 1.0 / 60.0

var primary: WeaponDef
var sidearm: WeaponDef
var ammo: int = 0
## Most rounds the pool holds (DESIGN §3, kit playtest); 0 or less = no cap.
var max_ammo: int = 0
## Test scenes: the primary never runs dry (until ammo drops exist).
var infinite: bool = false
## True only after the try_fire() call that spent the last primary shot.
var just_emptied: bool = false
## Rounds fired and rounds picked up this raid (dev run log, A1).
var ammo_spent: int = 0
var ammo_found: int = 0
## The weapon of the last shot, until the raid reads it for gunfire noise.
var last_fired: WeaponDef
## Raid buff (Stage 6): every weapon fires this much faster.
var fire_rate_scale: float = 1.0

var _cooldown: float = 0.0
## Shots still to come in the volley under way (the RPG).
var _volley_left: int = 0


func _init(
	primary_def: WeaponDef,
	sidearm_def: WeaponDef,
	starting_ammo: int,
	ammo_cap: int = 0,
) -> void:
	primary = primary_def
	sidearm = sidearm_def
	max_ammo = ammo_cap
	ammo = _capped(starting_ammo)


func current() -> WeaponDef:
	return primary if ammo >= primary.ammo_per_shot else sidearm


func is_on_sidearm() -> bool:
	return current() == sidearm


func tick(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, -MAX_CATCH_UP)


## Fires if the cooldown allows; returns the weapon fired, or null.
func try_fire() -> WeaponDef:
	just_emptied = false
	if _cooldown > 0.0:
		return null
	var weapon: WeaponDef = current()
	if not infinite:
		ammo -= weapon.ammo_per_shot
		ammo_spent += weapon.ammo_per_shot
	_cooldown += _wait_after(weapon) / maxf(fire_rate_scale, 0.01)
	just_emptied = weapon == primary and is_on_sidearm()
	if just_emptied:
		_volley_left = 0
	last_fired = weapon
	return weapon


## True while a volley is under way: it finishes even if fire is let go.
func is_mid_volley() -> bool:
	return _volley_left > 0


## Swaps the primary weapon (dev cycling until loadouts exist); keeps the pool.
func set_primary(weapon: WeaponDef) -> void:
	if weapon != null:
		primary = weapon
		_volley_left = 0
		_cooldown = minf(_cooldown, 0.0)


## Adds rounds up to the cap; rounds that do not fit are lost (and not
## counted as found).
func add_ammo(amount: int) -> void:
	var before: int = ammo
	ammo = _capped(ammo + maxi(amount, 0))
	ammo_found += maxi(ammo - before, 0)


## True when the pool is at its cap (ammo pickups wait on the ground).
func is_full() -> bool:
	return max_ammo > 0 and ammo >= max_ammo


## Back to the starting pool with the counters cleared (respawn).
func reset(starting_ammo: int) -> void:
	ammo = _capped(starting_ammo)
	ammo_spent = 0
	ammo_found = 0
	just_emptied = false
	_volley_left = 0


## Counts `weapon`'s shot off its volley; returns the seconds until the next
## shot (longer after a volley's last).
func _wait_after(weapon: WeaponDef) -> float:
	_volley_left = (_volley_left if _volley_left > 0 else weapon.volley) - 1
	var wait: float = 1.0 / weapon.fire_rate
	return wait if _volley_left > 0 else wait + weapon.volley_pause


func _capped(rounds: int) -> int:
	var at_least: int = maxi(rounds, 0)
	return mini(at_least, max_ammo) if max_ammo > 0 else at_least
