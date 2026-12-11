class_name Loadout
extends RefCounted
## What the next launch takes (DESIGN §6): your loadout gun or the freebie
## kit, and the supply cart. Taking the freebie locks the cart and empties it.

var freebie: bool = false
var cart: Quartermaster


func _init(mothership: MothershipDef, player: PlayerDef, bit_pool: int, use_freebie: bool) -> void:
	cart = Quartermaster.new(mothership, player, bit_pool)
	set_freebie(use_freebie)


## How the LOADOUT tab opens (Draft 32; the cart starts empty every time):
## your gear if you have a gun, else the freebie; the free ration only.
static func default_for(profile: Profile, mothership: MothershipDef, player: PlayerDef) -> Loadout:
	return Loadout.new(mothership, player, profile.bit_pool.bits, profile.loadout_primary == null)


## Switches to or from the freebie. Without a gun of your own it stays on.
func set_freebie(on: bool) -> void:
	freebie = on
	cart.locked = on
	if on:
		cart.clear()
