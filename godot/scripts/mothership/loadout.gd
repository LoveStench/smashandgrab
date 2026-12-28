class_name Loadout
extends RefCounted
## What the next launch takes (DESIGN §6): your two guns or the freebie
## kit, and the supply cart. Taking the freebie locks the cart and empties it.

var freebie: bool = false
var cart: Quartermaster
## Picked at the cannon; allowed with either kit (Draft 51).
var start_buffs := StartBuffs.new()


func _init(mothership: MothershipDef, player: PlayerDef, bit_pool: int, use_freebie: bool) -> void:
	cart = Quartermaster.new(mothership, player, bit_pool)
	set_freebie(use_freebie)


## How the LOADOUT tab opens (Draft 32): your gear if you have a gun, else
## the freebie. The screen then refills the cart from the last kit (Draft 64).
static func default_for(profile: Profile, mothership: MothershipDef, player: PlayerDef) -> Loadout:
	return Loadout.new(mothership, player, profile.bit_pool.bits, profile.guns[0] == null)


## Bits the launch takes: supplies and run-start buffs.
func cost() -> int:
	return cart.cost() + start_buffs.cost()


## What the pool can still pay for after what is already picked. Drops buffs
## the pool no longer covers.
func set_pool(bits: int) -> void:
	start_buffs.trim(maxi(bits - cart.cost(), 0))
	cart.bits = maxi(bits - start_buffs.cost(), 0)


## Switches to or from the freebie. Without a gun of your own it stays on.
func set_freebie(on: bool) -> void:
	freebie = on
	cart.locked = on
	if on:
		cart.clear()
