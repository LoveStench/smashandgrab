class_name WeaponMods
extends RefCounted
## A gun with its mods worked in (Draft 58): one changed copy made at launch,
## so a mod costs nothing per frame beyond what it makes the gun do. What each
## mod sets goes in first, then what they add, then the scales, so the order
## they were fitted in never matters.

## Splinters never do more than this before scaling, or a slow, heavy gun would
## gain far more from them than a fast one.
const SPLINTER_MOST := 6.0


## `gun` with `mods` on it; `gun` itself with none that fit.
static func apply(gun: WeaponDef, mods: Array[ModDef]) -> WeaponDef:
	var on: Array[ModDef] = mods.filter(
		func(mod: ModDef) -> bool:
			return mod != null and mod.fits_gun(gun),
	)
	if on.is_empty():
		return gun
	var made: WeaponDef = gun.modded_copy()
	var ids := PackedStringArray()
	for mod: ModDef in on:
		ids.append(mod.id)
		for field: String in mod.set_to:
			_put(made, field, mod.set_to[field])
			made.fed.erase(field)
	for mod: ModDef in on:
		if mod.splinter_share > 0.0:
			made.splinter_damage = minf(made.damage * mod.splinter_share, SPLINTER_MOST)
		for field: String in mod.add:
			_change(made, field, 1.0, float(mod.add[field]))
	for mod: ModDef in on:
		for group: String in mod.scale:
			_scale(made, group, float(mod.scale[group]))
	made.source_key = "%s:%s" % [gun.id, "+".join(ids)]
	return made


static func _scale(gun: WeaponDef, group: String, factor: float) -> void:
	for field: String in ModDef.GROUPS[group]:
		_change(gun, field, factor, 0.0)
	if group == "rate":
		for field: String in ModDef.WAITS:
			_change(gun, field, 1.0 / factor, 0.0)


## Multiplies then adds, at every feeding stage the field has.
static func _change(gun: WeaponDef, field: String, factor: float, more: float) -> void:
	_put(gun, field, float(gun.get(field)) * factor + more)
	if gun.fed.has(field):
		gun.fed[field] = (
			gun.fed[field] as Array
		).map(
			func(value: Variant) -> float:
				return float(value) * factor + more,
		)


static func _put(gun: WeaponDef, field: String, value: Variant) -> void:
	if typeof(gun.get(field)) == TYPE_INT:
		gun.set(field, roundi(float(value)))
	else:
		gun.set(field, value)
