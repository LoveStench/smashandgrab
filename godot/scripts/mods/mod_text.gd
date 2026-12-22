class_name ModText
extends RefCounted
## Mods in words: hover lines, and the run log.


## What a loose mod does and fits, or which mods a gun has on it, as a line
## under an item's name; "" for anything else.
static func hover_line(slot: PodSlot, catalog: ItemCatalog) -> String:
	var mod: ModDef = catalog.mod(slot.item_id)
	if mod != null:
		return "\n[color=#ffffff]%s[/color]  ·  %s" % [mod.text, where(mod, catalog)]
	var on: PackedStringArray = names(slot, catalog)
	return "" if on.is_empty() else "\n[color=#ffffff]Mods: %s[/color]" % ", ".join(on)


## "Muzzle, metal guns", "Mouth, flesh guns", "Signature, Shotgun only".
static func where(mod: ModDef, catalog: ItemCatalog) -> String:
	var flesh: bool = mod.fits == ModDef.FLESH
	var slot: String = ModDef.slot_name(mod.slot_index(), flesh).capitalize()
	if mod.slot_index() != ModDef.SIGNATURE:
		return "%s, %s guns" % [slot, mod.fits]
	var gun: ItemDef = catalog.item(mod.fits)
	return "%s, %s only" % [slot, gun.name if gun != null else mod.fits]


static func names(slot: PodSlot, catalog: ItemCatalog) -> PackedStringArray:
	var out := PackedStringArray()
	for id: String in slot.fitted():
		var item: ItemDef = catalog.item(id)
		out.append(item.name if item != null else id)
	return out


## "rifle(scorcher) smg(quick_feed)+smg()" for the dev run log.
static func short_list(guns: Array[PodSlot]) -> String:
	var parts := PackedStringArray()
	for gun: PodSlot in guns:
		if gun == null:
			continue
		var words: String = "%s(%s)" % [gun.item_id, " ".join(gun.fitted())]
		if gun.off_hand != null:
			words += "+(%s)" % " ".join(gun.off_hand.fitted())
		parts.append(words)
	return " ".join(parts)
