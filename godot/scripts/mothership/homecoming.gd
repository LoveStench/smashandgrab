class_name Homecoming
extends RefCounted
## The pod screen's two lines after an extraction (Stage 5 step 3 mockup):
## where the guns go, and what the unused bought supplies refund. Plain
## text from the same rules ResultRules applies at S3.


## "RIFLE and SMG return to your loadout", "SMG becomes yours (stash)", or "".
static func gun_line(kit: RunKit, profile: Profile, catalog: ItemCatalog) -> String:
	if kit == null:
		return ""
	var gun: String = gun_names(kit, catalog)
	if not kit.freebie:
		if Wardrobe.worn_count(kit.gear) > 0:
			return "%s and your gear return to your loadout" % gun
		var verb: String = "returns" if kit.taken().size() == 1 else "return"
		return "%s %s to your loadout" % [gun, verb]
	var places: PackedStringArray = ResultRules.freebie_destinations(profile, kit.taken().size())
	var wheres := PackedStringArray()
	for place: String in places:
		var words: String = "claim queue" if place == "claims" else place
		if not wheres.has(words):
			wheres.append(words)
	return "%s %s yours (%s)" % [
		gun,
		"becomes" if places.size() == 1 else "become",
		", ".join(wheres),
	]


## "RIFLE and SMG": the guns a kit took in.
static func gun_names(kit: RunKit, catalog: ItemCatalog) -> String:
	var names := PackedStringArray()
	for id: String in kit.taken():
		var item: ItemDef = catalog.item(id)
		names.append((item.name if item != null else id).to_upper())
	return " and ".join(names)


## "Unused supplies: 1 stim, 2 grenades  +120 bits refund", or "" with nothing
## to refund.
static func refund_line(kit: RunKit, left: PackedInt32Array, mothership: MothershipDef) -> String:
	if kit == null:
		return ""
	var refund: int = ResultRules.refund_of(kit, left, mothership)
	if refund <= 0:
		return ""
	var parts := PackedStringArray()
	var units: Array[int] = [mini(kit.stims_bought, left[0]), mini(kit.grenades_bought, left[1])]
	var names: Array[String] = ["stim", "grenade"]
	for k: int in 2:
		if units[k] > 0:
			var plural: String = "" if units[k] == 1 else "s"
			parts.append("%d %s%s" % [units[k], names[k], plural])
	return "Unused supplies: %s  +%d bits refund" % [", ".join(parts), refund]
