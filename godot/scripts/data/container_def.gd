class_name ContainerDef
extends RefCounted
## One breakable container kind from data/containers/<id>.json (crate,
## locker). Solid until broken; breaking it rolls its loot table.

const SCHEMA := {
	"id": { "type": TYPE_STRING },
	"display_name": { "type": TYPE_STRING },
	"hp": { "type": TYPE_FLOAT, "min": 1.0 },
	"width": { "type": TYPE_INT, "min": 1, "max": 2 },
	"height": { "type": TYPE_INT, "min": 1, "max": 2 },
	"loot": { "type": TYPE_STRING },
	"debris": { "type": TYPE_INT, "min": 0, "max": 12 },
	"sprite": { "type": TYPE_STRING },
}

var id: String = ""
var display_name: String = ""
var hp: float = 1.0
var width: int = 1
var height: int = 1
var loot: String = ""
var debris: int = 0
var sprite: String = ""


static func from_dict(data: Dictionary) -> ContainerDef:
	var def := ContainerDef.new()
	DataSchema.apply(def, data)
	return def


## Footprint in cells, from the top-left cell.
func footprint() -> Vector2i:
	return Vector2i(width, height)
