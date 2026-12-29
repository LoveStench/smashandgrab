class_name GearText
extends RefCounted
## Gear in words: hover lines, chooser lines and the run log.


## " +8 s oxygen, +5% melee damage" as BBCode under an item's name; "" for
## anything but gear.
static func hover_line(slot: PodSlot, catalog: ItemCatalog) -> String:
	var item: ItemDef = catalog.item(slot.item_id)
	if item == null or item.kind != "gear":
		return ""
	var lines: PackedStringArray = catalog.gear.lines_of(slot, item)
	lines[0] = "[color=#ffffff]%s[/color]" % lines[0]
	return "\n" + "  ·  ".join(lines)


static func plain(slot: PodSlot, catalog: ItemCatalog) -> String:
	return "  ·  ".join(catalog.gear.lines_of(slot, catalog.item(slot.item_id)))


static func short_list(gear: Array[PodSlot], catalog: ItemCatalog) -> String:
	var parts := PackedStringArray()
	for piece: PodSlot in gear:
		if piece != null:
			var lines := PackedStringArray()
			for k: int in piece.buffs.size():
				lines.append("%s%d" % [piece.buffs[k], piece.grade_of(k) + 1])
			parts.append(piece.item_id + ("(%s)" % " ".join(lines)))
	return " ".join(parts)
