class_name Armament
extends RefCounted
## The two weapons the player carries (DESIGN §3, Draft 40), picked with 1 and
## 2 or the wheel. There is no ammo: holding fire shoots at the weapon's rate, and each slot
## keeps its own cooldown, so swapping while one recovers is worth doing. The
## second slot may be empty. A few guns wind up or charge first (Draft 53):
## hold() tells them each tick whether the trigger is down. A slot can hold a
## matching pair (Draft 58): the two fire in turn, `pair_rate` times as fast as
## one, each with its own mods.

const SLOTS := 2
const MAX_CATCH_UP := 1.0 / 60.0
## A gun winds down this much faster than it winds up.
const WIND_DOWN := 2.0

## The slot in hand.
var active: int = 0
## The weapon of the last shot, until the raid reads it for gunfire noise.
var last_fired: WeaponDef
## Raid buff (Stage 6): every weapon fires this much faster.
var fire_rate_scale: float = 1.0
## The feeding stage (1-3) flesh guns are at (FedMeter).
var stage: int = 1
## How far the gun in hand has wound up (0-1), and how far it has charged (0-1).
var spin: float = 0.0
var charge: float = 0.0
## The gun in hand began to wind up or charge (the caller clears it).
var just_started: bool = false

## A pair fires this many times as fast as one gun (player.json).
var pair_rate: float = 1.0
## The hand that fired last: 0 right, 1 left.
var last_hand: int = 0

var _slots: Array[WeaponDef] = [null, null]
## The gun in each slot's off hand, null for none, and the hand next to fire.
var _off: Array[WeaponDef] = [null, null]
var _next_hand: Array[int] = [0, 0]
## Shots fired by each hand of each slot, for the ones that hit harder.
var _shots := PackedInt32Array([0, 0, 0, 0])
## Speed each slot has gained from kills, and how long it lasts.
var _rush: Array[float] = [0.0, 0.0]
var _rush_left: Array[float] = [0.0, 0.0]
var _spin_kept: float = 0.0
var _cooldowns: Array[float] = [0.0, 0.0]
## Shots still to come in the volley under way (the RPG).
var _volley_left: int = 0


func _init(first: WeaponDef, second: WeaponDef = null) -> void:
	_slots = [first, second]


## The gun in hand, as it is at the current feeding stage.
func current() -> WeaponDef:
	return _in_hand(_next_hand[active]).at_stage(stage)


func weapon_in(slot: int) -> WeaponDef:
	return _slots[slot]


## The gun in the off hand of `slot`, or null.
func off_hand_in(slot: int) -> WeaponDef:
	return _off[slot]


## The guns in hand: one, or a pair.
func in_hands() -> Array[WeaponDef]:
	var held: Array[WeaponDef] = [_slots[active]]
	if _off[active] != null:
		held.append(_off[active])
	return held


func _in_hand(hand: int) -> WeaponDef:
	return _off[active] if hand == 1 and _off[active] != null else _slots[active]


## A kill by `gun`: the slot holding it speeds up if a mod says so.
func on_kill(gun: WeaponDef) -> void:
	if gun.rush_bonus <= 0.0:
		return
	for slot: int in SLOTS:
		for held: WeaponDef in [_slots[slot], _off[slot]]:
			if held != null and held.source() == gun.source():
				_rush[slot] = minf(_rush[slot] + gun.rush_bonus, gun.rush_max)
				_rush_left[slot] = gun.rush_seconds


func tick(delta: float) -> void:
	for k: int in SLOTS:
		_cooldowns[k] = maxf(_cooldowns[k] - delta, -MAX_CATCH_UP)
		_rush_left[k] = maxf(_rush_left[k] - delta, 0.0)
		if _rush_left[k] <= 0.0:
			_rush[k] = 0.0


## Winds the gun in hand up or down, and charges it, for a tick of the trigger
## being down or not. A charge is lost by letting go.
func hold(delta: float, held: bool) -> void:
	var gun: WeaponDef = current()
	var before: float = spin + charge
	if gun.spin_seconds > 0.0:
		_spin_kept = gun.spin_keep if held else maxf(_spin_kept - delta, 0.0)
		var way: float = 1.0 if held else (0.0 if _spin_kept > 0.0 else -WIND_DOWN)
		spin = clampf(spin + way * delta / gun.spin_seconds, 0.0, 1.0)
	if gun.charge_seconds > 0.0:
		var ready: bool = held and _cooldowns[active] <= 0.0
		charge = minf(charge + delta * _speed() / gun.charge_seconds, 1.0) if ready else 0.0
	if held and before <= 0.0 and spin + charge > 0.0:
		just_started = true


## The share of their speed the player keeps with the gun in hand like this.
func move_scale(firing: bool) -> float:
	var gun: WeaponDef = current()
	if gun.spin_seconds > 0.0:
		return lerpf(1.0, gun.move_scale, spin)
	return gun.move_scale if firing else 1.0


## Fires if the cooldown allows; returns the weapon fired, or null.
func try_fire() -> WeaponDef:
	if _cooldowns[active] > 0.0:
		return null
	var weapon: WeaponDef = current()
	if weapon.charge_seconds > 0.0 and charge < 1.0:
		return null
	charge = 0.0
	_cooldowns[active] += _wait_after(weapon) / _speed()
	last_hand = _next_hand[active]
	if _off[active] != null:
		_next_hand[active] = 1 - last_hand
	last_fired = weapon
	return weapon.crit() if _is_crit(weapon) else weapon


## Counts the shot; true for the one in every `crit_every`.
func _is_crit(weapon: WeaponDef) -> bool:
	if weapon.crit_every <= 0:
		return false
	var k: int = active * SLOTS + last_hand
	_shots[k] = (_shots[k] + 1) % weapon.crit_every
	return _shots[k] == 0


## Takes the weapon in `slot` in hand. False if it is empty or already there.
## Swapping in the middle of a volley ends it, and its pause starts now.
func select(slot: int) -> bool:
	if slot == active or _slots[slot] == null:
		return false
	_end_volley()
	_rest()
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
## ready to fire, with `off` in the off hand.
func set_weapon(slot: int, weapon: WeaponDef, off: WeaponDef = null) -> void:
	if weapon == null and slot == 0:
		return
	if slot == active:
		_volley_left = 0
		_rest()
	_slots[slot] = weapon
	_off[slot] = off
	_next_hand[slot] = 0
	_rush[slot] = 0.0
	_cooldowns[slot] = minf(_cooldowns[slot], 0.0)
	if _slots[active] == null:
		active = 0


## Back to the first weapon with nothing to wait for (respawn).
func reset() -> void:
	active = 0
	_volley_left = 0
	_cooldowns = [0.0, 0.0]
	_rush = [0.0, 0.0]
	_next_hand = [0, 0]
	_rest()


func _rest() -> void:
	spin = 0.0
	charge = 0.0
	_spin_kept = 0.0
	just_started = false


func _end_volley() -> void:
	if _volley_left > 0:
		_volley_left = 0
		_cooldowns[active] += current().volley_pause / _speed()


func _speed() -> float:
	var pair: float = pair_rate if _off[active] != null else 1.0
	return maxf((fire_rate_scale + _rush[active]) * pair, 0.01)


## Counts `weapon`'s shot off its volley; returns the seconds until the next
## shot (longer after a volley's last).
func _wait_after(weapon: WeaponDef) -> float:
	_volley_left = (_volley_left if _volley_left > 0 else weapon.volley) - 1
	var rate: float = weapon.fire_rate
	if weapon.spin_seconds > 0.0:
		rate = lerpf(weapon.spin_rate, weapon.fire_rate, spin)
	var wait: float = 1.0 / rate
	return wait if _volley_left > 0 else wait + weapon.volley_pause
