class_name Quartermaster
extends RefCounted
## The supply cart for one launch (DESIGN §6, Drafts 29 and 30): the free
## ammo ration plus ammo lots, stims and grenades bought from the bit pool,
## up to the player's caps and the bits there are. Selling back (before the
## launch) refunds in full. Locked while the freebie kit is taken: it can't
## be added to. Bits are paid at launch (LaunchRules), not here. Also the
## refund rule on extraction: only what was bought comes back, at its price.

enum Supply {
	AMMO,
	STIM,
	GRENADE,
}

var def: MothershipDef
var bits: int = 0
var locked: bool = false
## Bought: ammo in lots, stims and grenades one each.
var ammo_lots: int = 0
var stims: int = 0
var grenades: int = 0

var _ammo_cap: int
var _stim_cap: int
var _grenade_cap: int


func _init(mothership: MothershipDef, player: PlayerDef, bit_pool: int) -> void:
	def = mothership
	bits = maxi(bit_pool, 0)
	_ammo_cap = player.ammo_cap
	_stim_cap = player.stim_cap
	_grenade_cap = player.grenade_cap


## Rounds the raid starts with: the free ration plus the lots, at the cap.
func ammo() -> int:
	return mini(def.free_ammo + ammo_lots * def.ammo_lot, _ammo_cap)


## Rounds bought (the part a refund can return).
func ammo_bought() -> int:
	return ammo() - mini(def.free_ammo, _ammo_cap)


func cost() -> int:
	return ammo_lots * def.ammo_lot_price + stims * def.stim_price + grenades * def.grenade_price


func price(kind: Supply) -> int:
	match kind:
		Supply.AMMO:
			return def.ammo_lot_price
		Supply.STIM:
			return def.stim_price
	return def.grenade_price


func can_buy(kind: Supply) -> bool:
	return not locked and not _at_cap(kind) and cost() + price(kind) <= bits


func buy(kind: Supply) -> bool:
	if not can_buy(kind):
		return false
	_change(kind, 1)
	return true


## Puts one back (full refund: nothing is paid until launch).
func sell(kind: Supply) -> bool:
	if locked or count(kind) <= 0:
		return false
	_change(kind, -1)
	return true


func count(kind: Supply) -> int:
	match kind:
		Supply.AMMO:
			return ammo_lots
		Supply.STIM:
			return stims
	return grenades


func clear() -> void:
	ammo_lots = 0
	stims = 0
	grenades = 0


## Bits back on extraction for `left` of a supply when `bought` of it was
## bought (Draft 30): the smaller of the two, at the buy price, rounded down.
static func refund(mothership: MothershipDef, kind: Supply, bought: int, left: int) -> int:
	var units: int = clampi(mini(bought, left), 0, bought)
	match kind:
		Supply.AMMO:
			return floori(float(units * mothership.ammo_lot_price) / mothership.ammo_lot)
		Supply.STIM:
			return units * mothership.stim_price
	return units * mothership.grenade_price


func _at_cap(kind: Supply) -> bool:
	match kind:
		Supply.AMMO:
			return ammo() >= _ammo_cap
		Supply.STIM:
			return stims >= _stim_cap
	return grenades >= _grenade_cap


func _change(kind: Supply, step: int) -> void:
	match kind:
		Supply.AMMO:
			ammo_lots += step
		Supply.STIM:
			stims += step
		Supply.GRENADE:
			grenades += step
