class_name Quartermaster
extends RefCounted
## The supply cart for one launch (DESIGN §6, Drafts 29, 30 and 40): stims
## and grenades bought from the bit pool,
## up to the player's caps and the bits there are. Selling back (before the
## launch) refunds in full. Locked while the freebie kit is taken: it can't
## be added to. Bits are paid at launch (LaunchRules), not here. Also the
## refund rule on extraction: only what was bought comes back, at its price.
## Your own kit also gets a free stim and grenade (`issued`, Draft 85), which
## count towards the caps and are never sold or refunded.

enum Supply {
	STIM,
	GRENADE,
}

var def: MothershipDef
var bits: int = 0
var locked: bool = false
## Bought, one each.
var stims: int = 0
var grenades: int = 0

var _stim_cap: int
var _grenade_cap: int


func _init(mothership: MothershipDef, player: PlayerDef, bit_pool: int) -> void:
	def = mothership
	bits = maxi(bit_pool, 0)
	_stim_cap = player.stim_cap
	_grenade_cap = player.grenade_cap


## New caps (the Doctor sold a bigger stim cap).
func set_caps(player: PlayerDef) -> void:
	_stim_cap = player.stim_cap
	_grenade_cap = player.grenade_cap


func cost() -> int:
	return stims * def.stim_price + grenades * def.grenade_price


func price(kind: Supply) -> int:
	match kind:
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


## Fills the cart again with what `kit` had, up to the caps and the bits.
func refill(kit: LastKit) -> void:
	if locked or kit == null:
		return
	while stims < kit.stims and buy(Supply.STIM):
		pass
	while grenades < kit.grenades and buy(Supply.GRENADE):
		pass


func count(kind: Supply) -> int:
	match kind:
		Supply.STIM:
			return stims
	return grenades


## What comes free with your own kit; none in a freebie's cart, which has its own.
func issued(kind: Supply) -> int:
	if locked:
		return 0
	return mini(def.own_stims if kind == Supply.STIM else def.own_grenades, most(kind))


## What the launch takes: the free ones and the bought ones.
func total(kind: Supply) -> int:
	return issued(kind) + count(kind)


## The most you can carry.
func most(kind: Supply) -> int:
	return _stim_cap if kind == Supply.STIM else _grenade_cap


func clear() -> void:
	stims = 0
	grenades = 0


## Bits back on extraction for `left` of a supply when `bought` of it was
## bought (Draft 30): the smaller of the two, at the buy price.
static func refund(mothership: MothershipDef, kind: Supply, bought: int, left: int) -> int:
	var units: int = clampi(mini(bought, left), 0, bought)
	match kind:
		Supply.STIM:
			return units * mothership.stim_price
	return units * mothership.grenade_price


func _at_cap(kind: Supply) -> bool:
	return total(kind) >= most(kind)


func _change(kind: Supply, step: int) -> void:
	match kind:
		Supply.STIM:
			stims += step
		Supply.GRENADE:
			grenades += step
