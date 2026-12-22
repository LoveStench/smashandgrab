class_name Armament
extends RefCounted
## The two weapons the player carries (DESIGN §3, Draft 40), picked with 1 and
## 2 or the wheel. There is no ammo: holding fire shoots at the weapon's rate, and each slot
## keeps its own cooldown, so swapping while one recovers is worth doing. The
## second slot may be empty.

const SLOTS := 2
const MAX_CATCH_UP := 1.0 / 60.0

## The slot in hand.
var active: int = 0
## The weapon of the last shot, until the raid reads it for gunfire noise.
var last_fired: WeaponDef
## Raid buff (Stage 6): every weapon fires this much faster.
var fire_rate_scale: float = 1.0

var _slots: Array[WeaponDef] = [null, null]
var _cooldowns: Array[float] = [0.0, 0.0]
## Shots still to come in the volley under way (the RPG).
var _volley_left: int = 0


func _init(first: WeaponDef, second: WeaponDef = null) -> void:
	_slots = [first, second]


func current() -> WeaponDef:
	return _slots[active]


func weapon_in(slot: int) -> WeaponDef:
	return _slots[slot]


func tick(delta: float) -> void:
	for k: int in SLOTS:
		_cooldowns[k] = maxf(_cooldowns[k] - delta, -MAX_CATCH_UP)


## Fires if the cooldown allows; returns the weapon fired, or null.
func try_fire() -> WeaponDef:
	if _cooldowns[active] > 0.0:
		return null
	var weapon: WeaponDef = current()
	_cooldowns[active] += _wait_after(weapon) / _speed()
	last_fired = weapon
	return weapon


## Takes the weapon in `slot` in hand. False if it is empty or already there.
## Swapping in the middle of a volley ends it, and its pause starts now.
func select(slot: int) -> bool:
	if slot == active or _slots[slot] == null:
		return false
	_end_volley()
	active = slot
	return true


## The slot `step` along from the one in hand, going round and skipping empty
## ones; the active slot if there is no other weapon.
func slot_along(step: int) -> int:
	for k: int in range(1, SLOTS):
		var slot: int = posmod(active + step * k, SLOTS)
		if _slots[slot] != null:
			return slot
	return active


## True while a volley is under way: it finishes even if fire is let go.
func is_mid_volley() -> bool:
	return _volley_left > 0


## Puts `weapon` (null for none; the first slot always holds one) in `slot`,
## ready to fire.
func set_weapon(slot: int, weapon: WeaponDef) -> void:
	if weapon == null and slot == 0:
		return
	if slot == active:
		_volley_left = 0
	_slots[slot] = weapon
	_cooldowns[slot] = minf(_cooldowns[slot], 0.0)
	if _slots[active] == null:
		active = 0


## Back to the first weapon with nothing to wait for (respawn).
func reset() -> void:
	active = 0
	_volley_left = 0
	_cooldowns = [0.0, 0.0]


func _end_volley() -> void:
	if _volley_left > 0:
		_volley_left = 0
		_cooldowns[active] += current().volley_pause / _speed()


func _speed() -> float:
	return maxf(fire_rate_scale, 0.01)


## Counts `weapon`'s shot off its volley; returns the seconds until the next
## shot (longer after a volley's last).
func _wait_after(weapon: WeaponDef) -> float:
	_volley_left = (_volley_left if _volley_left > 0 else weapon.volley) - 1
	var wait: float = 1.0 / weapon.fire_rate
	return wait if _volley_left > 0 else wait + weapon.volley_pause
