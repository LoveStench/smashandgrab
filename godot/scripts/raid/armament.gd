class_name Armament
extends RefCounted
## The player's ranged weapons: a primary that draws from an ammo pool and a
## sidearm (the revolver) used automatically when the pool cannot pay for a
## shot. No reloading: holding fire shoots at the current weapon's rate.

const MAX_CATCH_UP := 1.0 / 60.0

var primary: WeaponDef
var sidearm: WeaponDef
var ammo: int = 0
## Test scenes: the primary never runs dry (until ammo drops exist).
var infinite: bool = false
## True only after the try_fire() call that spent the last primary shot.
var just_emptied: bool = false

var _cooldown: float = 0.0


func _init(primary_def: WeaponDef, sidearm_def: WeaponDef, starting_ammo: int) -> void:
	primary = primary_def
	sidearm = sidearm_def
	ammo = maxi(starting_ammo, 0)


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
	_cooldown += 1.0 / weapon.fire_rate
	just_emptied = weapon == primary and is_on_sidearm()
	return weapon


## Swaps the primary weapon (dev cycling until loadouts exist); keeps the pool.
func set_primary(weapon: WeaponDef) -> void:
	if weapon != null:
		primary = weapon
		_cooldown = minf(_cooldown, 0.0)


func add_ammo(amount: int) -> void:
	ammo += maxi(amount, 0)
