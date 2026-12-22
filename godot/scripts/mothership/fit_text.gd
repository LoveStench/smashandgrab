class_name FitText
extends RefCounted
## The words on the LOADOUT screen (Draft 58): what a thing does, and how it
## compares with what is there now, as BBCode (green better, red worse).

const BETTER := "5ee05e"
const WORSE := "ff6b6b"


## A gun, a piece of gear or a mod in a line or more; `worn` is what it would
## replace (null for none).
static func about(thing: PodSlot, worn: PodSlot, catalog: ItemCatalog) -> String:
	var item: ItemDef = catalog.item(thing.item_id)
	match item.kind:
		"gear":
			return _gear(thing, worn, catalog)
		"mod":
			return catalog.mod(item.id).text
	return _gun(thing, worn, catalog)


static func _gear(piece: PodSlot, worn: PodSlot, catalog: ItemCatalog) -> String:
	var new: GearStats = GearStats.of([piece], catalog)
	var old: GearStats = GearStats.of([worn], catalog)
	var lines := PackedStringArray()
	for stat: String in GearRules.STATS:
		var now: float = new.total(stat)
		var was: float = old.total(stat)
		# A clot weave heals every so many kills, so fewer is better.
		var gain: float = was - now if stat == "clot" and was > 0.0 and now > 0.0 else now - was
		if now > 0.0:
			var line: String = GearRules.stat_text(stat, now)
			lines.append(line if worn == null else _marked(line, gain))
		elif was > 0.0:
			lines.append(_marked("loses: " + GearRules.stat_text(stat, was), -1.0))
	return "\n".join(lines)


static func _gun(gun: PodSlot, worn: PodSlot, catalog: ItemCatalog) -> String:
	var new: WeaponDef = ModRules.built(gun, catalog)
	var old: WeaponDef = ModRules.built(worn, catalog)
	var parts := PackedStringArray()
	parts.append(_number("%s damage", _damage(new), _damage(old) if old != null else -1.0))
	parts.append(_number("%s a second", rate(new), rate(old) if old != null else -1.0))
	parts.append(_number("%s range", new.max_range, old.max_range if old != null else -1.0))
	var text: String = "  ".join(parts)
	if new.one_handed:
		text += "\nOne-handed"
	var on: PackedStringArray = ModText.names(gun, catalog)
	return text if on.is_empty() else "%s\nMods: %s" % [text, ", ".join(on)]


## Shots a second with the trigger held, waits and charging counted.
static func rate(gun: WeaponDef) -> float:
	var volley: float = maxf(gun.volley, 1.0)
	return volley / (volley / gun.fire_rate + gun.volley_pause + gun.charge_seconds)


## What one press does: a mine, a puddle or a turret by what it leaves.
static func _damage(gun: WeaponDef) -> float:
	match gun.payload if gun.mode == "lob" else "":
		"puddle":
			return gun.puddle_dps
		"mine":
			return gun.bomblet_damage
	return gun.damage * gun.pellets


static func _number(words: String, now: float, was: float) -> String:
	var shown: String = words % String.num(now, 1 if now < 10.0 else 0).trim_suffix(".0")
	return shown if was < 0.0 else _marked(shown, now - was)


static func _marked(text: String, gain: float) -> String:
	if absf(gain) < 0.0001:
		return text
	return "[color=#%s]%s[/color]" % [BETTER if gain > 0.0 else WORSE, text]


## The default panel: what everything worn adds up to, then each gun's mods, as
## [name, value] pairs.
static func totals(profile: Profile, catalog: ItemCatalog) -> PackedStringArray:
	var lines: PackedStringArray = GearStats.of(profile.gear, catalog).lines()
	for gun: PodSlot in profile.guns:
		if gun == null:
			continue
		var name: String = catalog.item(gun.item_id).name
		var hands: Array[PodSlot] = [gun]
		if gun.off_hand != null:
			hands.append(gun.off_hand)
			name += " x2"
		var on := PackedStringArray()
		for hand: PodSlot in hands:
			on.append_array(ModText.names(hand, catalog))
		lines.append("%s: %s" % [name, ", ".join(on) if not on.is_empty() else "no mods"])
	return lines


## "RIFLE", "SMG x2".
static func gun_name(gun: PodSlot, catalog: ItemCatalog) -> String:
	return catalog.item(gun.item_id).name.to_upper() + (" x2" if gun.off_hand != null else "")
