class_name LastKit
extends RefCounted
## The supplies you bought for your last launch with your own gear, so the cart
## starts filled as it was (Quartermaster.refill, Draft 64). Pure.

var stims: int = 0
var grenades: int = 0


static func of(cart: Quartermaster) -> LastKit:
	var kit := LastKit.new()
	kit.stims = cart.stims
	kit.grenades = cart.grenades
	return kit


func to_dict() -> Dictionary:
	return { "stims": stims, "grenades": grenades }


## Null if `data` is not a kit. It is only a memory, so the save is never
## refused for it.
static func from_dict(data: Variant) -> LastKit:
	if not data is Dictionary:
		return null
	var kit := LastKit.new()
	kit.stims = maxi(int(data.get("stims", 0)), 0)
	kit.grenades = maxi(int(data.get("grenades", 0)), 0)
	return kit
