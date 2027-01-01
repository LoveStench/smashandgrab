class_name ItemStats
extends RefCounted
## An item in short bars (Draft 70): what a gun or a piece of gear does, each
## number against the most there is, and what it would replace as a mark on the
## same bar. A mod or anything else has one line of words instead. Pure.


class Row:
	extends RefCounted
	var name: String = ""
	var words: String = ""
	## 0 to 1.
	var share: float = 0.0
	## Where the thing it would replace stands, or below 0 for none.
	var was: float = -1.0


## The top of each gun bar.
const DAMAGE := 100.0
const RATE := 20.0
const REACH := 900.0
const CHARGE := 2.0
## Gear stat -> [short name, how it reads, the top of its bar]. Shares are read
## as percent.
const GEAR := {
	"oxygen": ["Oxygen", "+%d s", 40.0],
	"armour": ["Armour", "%d%%", 0.16],
	"fire_rate": ["Fire rate", "+%d%%", 0.12],
	"dash": ["Dash", "+%d%%", 0.3],
	"adrenal": ["Dash rush", "+%d%%", 0.2],
	"clot": ["Heal every", "%d kills", 12.0],
	"heart": ["Revive at", "%d health", 50.0],
	"magnet": ["Magnet", "+%d%%", 0.5],
	"stim": ["Stims", "+%d%%", 0.5],
	"nerve": ["Shock", "%d", 50.0],
	"damage": ["Damage", "+%d%%", 0.06],
	"max_health": ["Health", "+%d", 10.0],
	"grenade": ["Blast size", "+%d%%", 0.2],
	"bits": ["Bits found", "+%d%%", 0.2],
	"reach": ["Reach", "+%d%%", 0.3],
	"cut": ["Slash hit", "+%d%%", 1.0],
	"again": ["Slash wait", "-%d%%", 0.4],
	"riposte": ["Riposte", "%d", 40.0],
	"drink": ["Slash heal", "+%.1f", 0.6],
	"guard": ["Block", "%d%%", 0.16],
	"light": ["Set alight", "+%d%%", 0.3],
	"hot": ["Burn hit", "+%d%%", 0.8],
	"long": ["Burn time", "+%d%%", 0.8],
	"spread": ["Fire jump", "%d%%", 0.5],
	"pop": ["Fire blast", "%d", 12.0],
	"fuel": ["To burning", "+%d%%", 0.16],
	"ram": ["Dash hit", "%d", 80.0],
	"wind": ["Dash wait", "-%d%%", 0.5],
	"slip": ["Dash rush", "+%d%%", 0.5],
	"trail": ["Dash fire", "%d/s", 48.0],
	"slick": ["Evade", "%d%%", 0.24],
	"thump": ["Dash blast", "%d", 36.0],
	"barrel": ["Barrel", "%d", 60.0],
	"charge": ["Charge", "%.1f s", 2.0],
}


## The bars of `thing`; `worn` is what it would replace, or null. None for a part.
static func rows(thing: PodSlot, worn: PodSlot, catalog: ItemCatalog) -> Array[Row]:
	var item: ItemDef = catalog.item(thing.item_id)
	if item.kind == "weapon":
		return _gun(thing, worn, catalog)
	if item.kind == "gear":
		return _gear(thing, worn, catalog)
	return []


static func _gun(gun: PodSlot, worn: PodSlot, catalog: ItemCatalog) -> Array[Row]:
	var new: WeaponDef = ModRules.built(gun, catalog)
	var old: WeaponDef = ModRules.built(worn, catalog)
	var hit: float = FitText.damage(new)
	var words: String = _number(hit)
	if new.pellets > 1:
		words = "%s x %d" % [_number(new.damage), new.pellets]
	var made: Array[Row] = [
		_row("Damage", words, hit / DAMAGE),
		_row("Fire rate", _number(FitText.rate(new)), FitText.rate(new) / RATE),
		_row("Range", _number(new.max_range), new.max_range / REACH),
	]
	if new.charge_seconds > 0.0:
		var wait: String = "%s s" % String.num(new.charge_seconds, 2)
		made.append(_row("Charge", wait, new.charge_seconds / CHARGE))
	if old != null:
		made[0].was = clampf(FitText.damage(old) / DAMAGE, 0.0, 1.0)
		made[1].was = clampf(FitText.rate(old) / RATE, 0.0, 1.0)
		made[2].was = clampf(old.max_range / REACH, 0.0, 1.0)
	return made


static func _gear(piece: PodSlot, worn: PodSlot, catalog: ItemCatalog) -> Array[Row]:
	var new: GearStats = GearStats.of_piece(piece, catalog)
	var old: GearStats = GearStats.of_piece(worn, catalog)
	var made: Array[Row] = []
	for stat: String in GearRules.STATS:
		var now: float = new.total(stat)
		if now <= 0.0:
			continue
		var about: Array = GEAR[stat]
		var row: Row = _row(
			about[0],
			str(about[1]) % GearRules.shown(stat, now),
			now / float(about[2]),
		)
		if worn != null:
			row.was = clampf(old.total(stat) / float(about[2]), 0.0, 1.0)
		made.append(row)
	return made


static func _row(name: String, words: String, share: float) -> Row:
	var row := Row.new()
	row.name = name
	row.words = words
	row.share = clampf(share, 0.0, 1.0)
	return row


static func _number(value: float) -> String:
	return String.num(value, 0 if value >= 10.0 else 2).trim_suffix(".0")


## One line for a thing with no bars: what a mod does, or "".
static func line(thing: PodSlot, catalog: ItemCatalog) -> String:
	var mod: ModDef = catalog.mod(thing.item_id)
	return mod.text if mod != null else ""


## "Rare gun", "Epic helmet", "Uncommon part".
static func type_line(item: ItemDef) -> String:
	var words := {
		"weapon": "gun",
		"component": "part",
		"mod": "mod",
		"quest_story": "bounty item",
	}
	var word: String = words.get(ItemLook.category(item), ItemLook.word(item))
	return (
		word.capitalize()
		if item.kind == "quest_story"
		else "%s %s" % [item.rarity.capitalize(), word]
	)


## What `profile` has on where `item` would go, to compare it with, or null.
static func worn_for(profile: Profile, item: ItemDef, catalog: ItemCatalog) -> PodSlot:
	if item.kind == "weapon":
		return profile.guns[0]
	if item.kind != "gear":
		return null
	for index: int in profile.gear.size():
		var piece: PodSlot = profile.gear[index]
		if piece != null and catalog.item(piece.item_id).gear_slot == item.gear_slot:
			return piece
	return null
