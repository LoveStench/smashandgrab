class_name Homecoming
extends RefCounted
## The pod screen's two lines after an extraction (Stage 5 step 3 mockup):
## where the gun goes, and what the unused bought supplies refund. Plain
## text from the same rules ResultRules applies at S3.


## "RIFLE returns to your loadout", "SMG becomes yours (stash)", or "".
static func gun_line(kit: RunKit, profile: Profile, catalog: ItemCatalog) -> String:
	if kit == null:
		return ""
	var item: ItemDef = catalog.item(kit.weapon_id)
	var gun: String = (item.name if item != null else kit.weapon_id).to_upper()
	if not kit.freebie:
		return "%s returns to your loadout" % gun
	var where: String = ResultRules.freebie_destination(profile)
	return "%s becomes yours (%s)" % [gun, "claim queue" if where == "claims" else where]


## "Unused supplies: 150 ammo, 1 stim  +85 bits refund", or "" with nothing
## to refund.
static func refund_line(kit: RunKit, left: PackedInt32Array, mothership: MothershipDef) -> String:
	if kit == null:
		return ""
	var refund: int = ResultRules.refund_of(kit, left, mothership)
	if refund <= 0:
		return ""
	var parts := PackedStringArray()
	var units: Array[int] = [
		mini(kit.ammo_bought, left[0]),
		mini(kit.stims_bought, left[1]),
		mini(kit.grenades_bought, left[2]),
	]
	var names: Array[String] = ["ammo", "stim", "grenade"]
	for k: int in 3:
		if units[k] > 0:
			var plural: String = "" if k == 0 or units[k] == 1 else "s"
			parts.append("%d %s%s" % [units[k], names[k], plural])
	return "Unused supplies: %s  +%d bits refund" % [", ".join(parts), refund]
