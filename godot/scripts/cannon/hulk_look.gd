class_name HulkLook
extends RefCounted
## One picture of a hulk, from data/hulk_looks (written with its sheet by
## tools/blender/space.py): which biomes its sections show, and where on it the
## drop ship hits and its prize shines, in pixels from the middle. Which one a
## hulk gets follows from its biomes and its own roll, so it never changes.

const SCHEMA := {
	"id": { "type": TYPE_STRING },
	"event": { "type": TYPE_BOOL },
	"biomes": { "type": TYPE_ARRAY, "min_items": 1 },
	"width": { "type": TYPE_INT, "min": 32.0, "max": 512.0 },
	"height": { "type": TYPE_INT, "min": 32.0, "max": 512.0 },
	"hits": { "type": TYPE_DICTIONARY },
	"lights": { "type": TYPE_DICTIONARY },
}

var id: String = ""
var event: bool = false
var biomes: Array = []
## One picture at 1x.
var size := Vector2.ZERO

var _hits: Dictionary = { }
var _lights: Dictionary = { }


static func from_dict(data: Dictionary) -> HulkLook:
	var look := HulkLook.new()
	look.id = data.get("id", "")
	look.event = data.get("event", false)
	look.biomes = data.get("biomes", [])
	look.size = Vector2(float(data.get("width", 0)), float(data.get("height", 0)))
	look._hits = data.get("hits", { })
	look._lights = data.get("lights", { })
	return look


## A section and its two spots for every biome, or the ship would aim at nothing.
static func cross_check(data: Dictionary, known_biomes: Array) -> PackedStringArray:
	var problems := PackedStringArray()
	for biome: Variant in data.get("biomes", []):
		if not known_biomes.has(biome):
			problems.append("biome '%s' has no biome file" % biome)
		for spots: String in ["hits", "lights"]:
			var spot: Variant = (data.get(spots, { }) as Dictionary).get(biome)
			if typeof(spot) != TYPE_ARRAY or (spot as Array).size() != 2:
				problems.append("%s needs [x, y] for biome '%s'" % [spots, biome])
	return problems


## Where the ship hits when it lands in `biome`.
func hit(biome: String) -> Vector2:
	return _spot(_hits, biome)


## Where something in `biome` shines.
func light(biome: String) -> Vector2:
	return _spot(_lights, biome)


## The look of `hulk`: one with just its biomes if there is one, else the
## nearest. Null only when there are none.
static func of(hulk: HulkDef, looks: Array[HulkLook]) -> HulkLook:
	var best: Array[HulkLook] = []
	var best_score: int = -1000
	for look: HulkLook in looks:
		var score: int = look._fit(hulk)
		if score > best_score:
			best.clear()
			best_score = score
		if score == best_score:
			best.append(look)
	if best.is_empty():
		return null
	return best[mini(int(hulk.picture_roll * best.size()), best.size() - 1)]


## Moves on the rolls of hulks that would look like one before them, so no two
## on offer together are alike (as long as there are enough pictures).
static func spread(hulks: Array[HulkDef], looks: Array[HulkLook]) -> void:
	var used: Array[HulkLook] = []
	for hulk: HulkDef in hulks:
		for k: int in looks.size():
			if not used.has(of(hulk, looks)):
				break
			hulk.picture_roll = fposmod(hulk.picture_roll + 1.0 / looks.size(), 1.0)
		used.append(of(hulk, looks))


## Biomes shared, less those only one of them has; the big hulk's size first.
func _fit(hulk: HulkDef) -> int:
	var score: int = 100 if event == hulk.is_event else 0
	for biome: String in hulk.biomes:
		score += 1 if biomes.has(biome) else -1
	for biome: String in biomes:
		score -= 0 if hulk.has_biome(biome) else 1
	return score


static func _spot(spots: Dictionary, biome: String) -> Vector2:
	if spots.is_empty():
		return Vector2.ZERO
	var spot: Array = spots.get(biome, spots.values()[0])
	return Vector2(float(spot[0]), float(spot[1]))
