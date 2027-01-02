class_name HulkTilesDef
extends RefCounted
## How the raid lays its tiles (data/hulk_tiles.json, Draft 47): the floor
## and face variant weights (HulkTiles atlas order), how far a biome's
## colours fade into its neighbour's (blend_radius tiles each side, ragged by
## blend_jitter), and how thickly the growth biome's flesh covers its floors
## and wall faces (a share per cell, thinning out across a blend).

const SCHEMA := {
	"blend_radius": { "type": TYPE_INT, "min": 0, "max": 64 },
	"blend_jitter": { "type": TYPE_FLOAT, "min": 0.0, "max": 0.5 },
	"floor_weights": { "type": TYPE_ARRAY, "min_items": HulkTiles.FLOOR_VARIANTS },
	"face_weights": { "type": TYPE_ARRAY, "min_items": HulkTiles.FACE_VARIANTS },
	"growth_biome": { "type": TYPE_STRING },
	"more_growth": { "type": TYPE_ARRAY, "optional": true },
	"growth_floor": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"growth_face": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
}

var blend_radius: int = 16
var blend_jitter: float = 0.12
var floor_weights := PackedFloat32Array([72.0, 7.0, 5.0, 12.0, 2.0, 2.0])
var face_weights := PackedFloat32Array([40.0, 14.0, 12.0, 11.0, 14.0, 9.0])
var growth_biome: String = "flesh"
## Other biomes with a growth sheet of their own.
var more_growth := PackedStringArray()
var growth_floor: float = 0.4
var growth_face: float = 0.5


static func from_dict(data: Dictionary) -> HulkTilesDef:
	var def := HulkTilesDef.new()
	def.blend_radius = int(data.get("blend_radius", def.blend_radius))
	def.blend_jitter = float(data.get("blend_jitter", def.blend_jitter))
	def.floor_weights = PackedFloat32Array(data.get("floor_weights", def.floor_weights))
	def.face_weights = PackedFloat32Array(data.get("face_weights", def.face_weights))
	def.growth_biome = str(data.get("growth_biome", def.growth_biome))
	for id: Variant in data.get("more_growth", []):
		def.more_growth.append(str(id))
	def.growth_floor = float(data.get("growth_floor", def.growth_floor))
	def.growth_face = float(data.get("growth_face", def.growth_face))
	return def


## Every biome that grows over its floors and walls, in growth source order.
func growing() -> PackedStringArray:
	return PackedStringArray([growth_biome]) + more_growth


## Lint: exactly one weight per atlas variant, none negative, and a known
## growth biome.
static func cross_check(data: Dictionary, biome_ids: PackedStringArray) -> PackedStringArray:
	var errors := PackedStringArray()
	for field: String in ["floor_weights", "face_weights"]:
		var wanted: int = HulkTiles.FLOOR_VARIANTS if field == "floor_weights" else HulkTiles.FACE_VARIANTS
		var list: Variant = data.get(field, [])
		if typeof(list) != TYPE_ARRAY or (list as Array).size() != wanted:
			errors.append("%s needs exactly %d weights" % [field, wanted])
			continue
		for w: Variant in list:
			if typeof(w) not in [TYPE_INT, TYPE_FLOAT] or float(w) < 0.0:
				errors.append("%s: '%s' is not a weight of 0 or more" % [field, w])
	if not biome_ids.has(str(data.get("growth_biome", ""))):
		errors.append("growth_biome '%s' is not in data/biomes" % data.get("growth_biome", ""))
	for id: Variant in data.get("more_growth", []):
		if not biome_ids.has(str(id)):
			errors.append("more_growth '%s' is not in data/biomes" % id)
	return errors
