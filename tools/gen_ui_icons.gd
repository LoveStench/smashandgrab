extends SceneTree
## Generates the small interface icons (12px frames, UiIcons.NAMES order; status:
## placeholder in the manifest). Made in-house so the interface stays consistent.
## The deck they used to come with is modelled in tools/blender now. Deterministic.
##   & $env:GODOT_BIN --headless --path godot -s ..\tools\gen_ui_icons.gd

const OUT := "res://assets/art/ui/"
const COLOURS := {
	"k": "14120f",
	"w": "f1e8d2",
	"g": "8d949c",
	"d": "4a5258",
	"y": "ffd60a",
	"o": "e08a2b",
	"r": "e01e2b",
	"b": "6fd3ff",
	"t": "35d6a9",
	"v": "c9a7ff",
	"n": "8a5a34",
	"p": "e2a59b",
}
const ICONS := {
	"shop": [
		"..........",
		"kkk.......",
		"kwwkkkkkkk",
		".kwkggggdk",
		"..kgwgwgdk",
		"..kggggggk",
		"..kgwgwgk.",
		"..kkkkkkk.",
		"..kwk.kwk.",
		"...k...k..",
	],
	"quest": [
		"....rr....",
		".kkkrrkkk.",
		".kwwwwwwk.",
		".kwkkkkwk.",
		".kwwwwwwk.",
		".kwkkkwwk.",
		".kwwwwwwk.",
		".kwttwwwk.",
		".kwwwwwwk.",
		".kkkkkkkk.",
	],
	"bench": [
		".kkkkkkk..",
		"kgggggwgk.",
		"kgdddddgkk",
		".kkknnkkgk",
		"...knnk.k.",
		"...knnk...",
		"...knnk...",
		"...knnk...",
		"...knnk...",
		"...kkkk...",
	],
	"up": [
		"kkkkkkkkkk",
		"kggggggggk",
		"kgkkyykkgk",
		"kgkyyyykgk",
		"kgyyyyyygk",
		"kgkkyykkgk",
		"kgkkyykkgk",
		"kggggggggk",
		"kkkkkkkkkk",
		".ky.kk.yk.",
	],
	"altar": [
		"....y.....",
		"...yoy....",
		"...yoy....",
		"....y.....",
		"...kwk....",
		"...kwk....",
		"...kwwk...",
		"...kwk....",
		".kkkwkkkk.",
		".kgggggdk.",
	],
	"launch": [
		"....kk....",
		"...kwwk...",
		"...kbbk...",
		"..kgwwgk..",
		"..kgwwgk..",
		".kggwwggk.",
		"kgdgwwgdgk",
		"kkkkggkkkk",
		"...yooy...",
		"....yy....",
	],
	"pod": [
		"kkkkkkkkkk",
		"kggkggkggk",
		"kggkggkggk",
		"kkkkkkkkkk",
		"kggkyykyyk",
		"kggkyykyyk",
		"kkkkkkkkkk",
		"kyykyykyyk",
		"kyykyykyyk",
		"kkkkkkkkkk",
	],
	"read": [
		"kkkkkkkkkk",
		"kggggggggk",
		"kgkkkkkkgk",
		"kgktkkkkgk",
		"kgkktktkgk",
		"kgkkktkkgk",
		"kggggggggk",
		"kkkkkkkkkk",
		"...kggk...",
		"..kkkkkk..",
	],
	"buff": [
		"....kk....",
		"...kyyk...",
		"..kyyyyk..",
		".kyyyyyyk.",
		".kkkyykkk.",
		"..kkyykk..",
		".kkyyyykk.",
		".kyykkyyk.",
		".kkk..kkk.",
		"..........",
	],
	"air": [
		"...kkkk...",
		"...kggk...",
		"..kkkkkk..",
		"..kbbwbk..",
		"..kbbwbk..",
		"..kbbbbk..",
		"..kwwwwk..",
		"..kbbbbk..",
		"..kbbbbk..",
		"..kkkkkk..",
	],
	"sock": [
		"..kkkkkk..",
		".kppppppk.",
		"kppkkkkppk",
		"kpkddddkpk",
		"kpkdyydkpk",
		"kpkdyydkpk",
		"kpkddddkpk",
		"kppkkkkppk",
		".kppppppk.",
		"..kkkkkk..",
	],
	"dual": [
		"kkkkkkkk..",
		"kgggggwk..",
		"kkkkggkk..",
		"...knnk...",
		"...kkkk...",
		"..kkkkkkkk",
		"..kwgggggk",
		"..kkggkkkk",
		"...knnk...",
		"...kkkk...",
	],
	"lock": [
		"...kkkk...",
		"..kggggk..",
		"..kgkkgk..",
		"..kgkkgk..",
		".kkkkkkkk.",
		".kyyyyyyk.",
		".kyykkyyk.",
		".kyykkyyk.",
		".kyyyyyyk.",
		".kkkkkkkk.",
	],
	"tick": [
		"..........",
		"........kk",
		".......ktk",
		"......kttk",
		"kk...kttk.",
		"ktk.kttk..",
		"kttkttk...",
		".kttttk...",
		"..kttk....",
		"...kk.....",
	],
	"mess": [
		"...w..w...",
		"..w..w....",
		"...w..w...",
		"..........",
		"kkkkkkkkkk",
		"kyoyyyoyyk",
		"krrrrrrrrk",
		".kwwwwwwk.",
		"..krrrrk..",
		"...kkkk...",
	],
}


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_save(_icons(), "ui_icons.png")
	print("interface icons written to ", OUT)
	quit()


static func _save(image: Image, file: String) -> void:
	image.save_png(ProjectSettings.globalize_path(OUT + file))


func _icons() -> Image:
	var side: int = UiIcons.FRAME
	var sheet := Image.create_empty(side * UiIcons.NAMES.size(), side, false, Image.FORMAT_RGBA8)
	for k: int in UiIcons.NAMES.size():
		_stamp(sheet, UiIcons.NAMES[k], Vector2i(k * side + 1, 1))
	return sheet


static func _stamp(on: Image, icon: String, at: Vector2i) -> void:
	var rows: Array = ICONS[icon]
	for y: int in rows.size():
		for x: int in (rows[y] as String).length():
			var letter: String = rows[y][x]
			if letter != ".":
				on.set_pixel(at.x + x, at.y + y, Color(COLOURS[letter]))

# --- Brushes ---
