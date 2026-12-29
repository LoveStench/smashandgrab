class_name ContainerDef
extends RefCounted
## One breakable container kind from data/containers/<id>.json (crate,
## locker, and the biome props, Draft 47). Solid until broken; breaking it
## rolls its loot table. A prop draws a region of its biome's recoloured
## sheet ("{biome}" in the sprite path), stays solid once broken and then
## shows one of its broken regions. A picture may stand taller than the
## footprint: it is drawn with its bottom edge on the footprint's (draw_rect).

const SCHEMA := {
	"id": { "type": TYPE_STRING },
	"display_name": { "type": TYPE_STRING },
	"hp": { "type": TYPE_FLOAT, "min": 1.0 },
	"width": { "type": TYPE_INT, "min": 1, "max": 2 },
	"height": { "type": TYPE_INT, "min": 1, "max": 2 },
	"loot": { "type": TYPE_STRING },
	"debris": { "type": TYPE_INT, "min": 0, "max": 12 },
	"sprite": { "type": TYPE_STRING },
	"biome_sprite": { "type": TYPE_BOOL, "optional": true },
	"sprite_region": { "type": TYPE_ARRAY, "optional": true },
	"broken_regions": { "type": TYPE_ARRAY, "optional": true },
	"solid_when_broken": { "type": TYPE_BOOL, "optional": true },
	"looks": { "type": TYPE_INT, "min": 1, "max": 4, "optional": true },
	"pieces": { "type": TYPE_ARRAY, "optional": true },
}
const BIOME_TOKEN := "{biome}"

var id: String = ""
var display_name: String = ""
var hp: float = 1.0
var width: int = 1
var height: int = 1
var loot: String = ""
var debris: int = 0
var sprite: String = ""
## The sprite path holds BIOME_TOKEN, filled with the biome it stands in.
var biome_sprite: bool = false
## [x, y, w, h] of the sprite to draw; empty draws the whole texture.
var sprite_region: Array = []
## Regions drawn once broken (one picked per container); empty: it vanishes.
var broken_regions: Array = []
## Broken, it keeps blocking (a prop), so the flow fields never change.
var solid_when_broken: bool = false
## Looks side by side on the sheet, each whole then broken (one picked per
## container); the regions give the first.
var looks: int = 1
## [x, y, w, h] of the row of pieces it throws; empty: bits of its picture.
var pieces: Array = []


static func from_dict(data: Dictionary) -> ContainerDef:
	var def := ContainerDef.new()
	DataSchema.apply(def, data)
	return def


## The sprite path for a container standing in `biome`.
func sprite_for(biome: String) -> String:
	return sprite.replace(BIOME_TOKEN, biome) if biome_sprite else sprite


## The region to draw (the whole texture if none), intact or broken; `pick`
## chooses among the broken regions.
func region(broken: bool, pick: int, texture_size: Vector2) -> Rect2:
	var list: Array = broken_regions if broken else [sprite_region]
	if list.is_empty() or (list[0] as Array).size() != 4:
		return Rect2(Vector2.ZERO, texture_size)
	var r: Array = list[posmod(pick, list.size())]
	var look: int = posmod(pick, looks)
	return Rect2(r[0] + look * 2 * r[2], r[1], r[2], r[3])


## Where a picture of `size` goes for a footprint of `bounds`: centred on it,
## bottom edge on bottom edge.
static func draw_rect(bounds: Rect2, size: Vector2) -> Rect2:
	return Rect2(bounds.get_center().x - size.x * 0.5, bounds.end.y - size.y, size.x, size.y)


## True if a broken one is still drawn.
func shows_broken() -> bool:
	return not broken_regions.is_empty()


## Lint: regions are [x, y, w, h], no smaller than the footprint; a biome sprite
## carries the token.
func check() -> PackedStringArray:
	var problems := PackedStringArray()
	var size := Vector2(footprint() * RoomGrid.TILE)
	for r: Variant in [sprite_region] + broken_regions:
		if r is Array and (r as Array).is_empty():
			continue
		if not r is Array or (r as Array).size() != 4:
			problems.append("regions must be [x, y, w, h] (got %s)" % [r])
		elif r[2] < size.x or r[3] < size.y:
			problems.append("region %s is not the footprint's size %s or more" % [r, size])
	if biome_sprite and not sprite.contains(BIOME_TOKEN):
		problems.append("a biome sprite needs %s in its path" % BIOME_TOKEN)
	return problems


## Footprint in cells, from the top-left cell.
func footprint() -> Vector2i:
	return Vector2i(width, height)
