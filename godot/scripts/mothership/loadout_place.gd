class_name LoadoutPlace
extends RefCounted
## One place on the LOADOUT screen something can go (Draft 58): a worn piece of
## gear, a gun, the second gun of a pair, or a mod on either.

enum Kind {
	GEAR,
	GUN,
	OFF_HAND,
	MOD,
}

var kind: Kind = Kind.GEAR
## The worn place (GearRules) or the weapon slot.
var index: int = 0
## Mods: which slot (ModDef.SLOTS), and which gun of a pair (1 = the second).
var slot: int = 0
var hand: int = 0


static func gear(worn_place: int) -> LoadoutPlace:
	return _make(Kind.GEAR, worn_place)


static func gun(weapon_slot: int) -> LoadoutPlace:
	return _make(Kind.GUN, weapon_slot)


static func off_hand(weapon_slot: int) -> LoadoutPlace:
	return _make(Kind.OFF_HAND, weapon_slot)


static func mod(weapon_slot: int, mod_slot: int, of_hand: int = 0) -> LoadoutPlace:
	var place: LoadoutPlace = _make(Kind.MOD, weapon_slot)
	place.slot = mod_slot
	place.hand = of_hand
	return place


static func _make(what: Kind, at: int) -> LoadoutPlace:
	var place := LoadoutPlace.new()
	place.kind = what
	place.index = at
	return place


func copy() -> LoadoutPlace:
	var same: LoadoutPlace = _make(kind, index)
	same.slot = slot
	same.hand = hand
	return same


func same_as(other: LoadoutPlace) -> bool:
	return (
		other != null and kind == other.kind and index == other.index
		and slot == other.slot and hand == other.hand
	)
