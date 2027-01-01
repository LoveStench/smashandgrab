extends SceneTree
## Turns the Shoal's renders (tools/blender/shoal_mockup.py and
## shoal_mouth_mockup.py) into the game's sheets. The pack's four frames go top to
## bottom, in the three columns a creature atlas has (one look, three times); Her
## sheet is kept as it is.
##   & $env:GODOT_BIN --headless --path godot -s ..\tools\pack_shoal_sheets.gd -- <folder of renders>

const OUT := "res://assets/art/raid/"
const LOOKS := 3
const FRAMES := 4


func _init() -> void:
	var from: String = OS.get_cmdline_user_args()[0]
	for id: String in ["tug", "gaffer", "netter", "lantern"]:
		var strip := Image.load_from_file(from.path_join(id + "_b3.png"))
		var side: int = strip.get_height()
		var sheet := Image.create(side * LOOKS, side * FRAMES, false, strip.get_format())
		for look: int in LOOKS:
			for k: int in FRAMES:
				var at := Vector2i(look * side, k * side)
				sheet.blit_rect(strip, Rect2i(k * side, 0, side, side), at)
		sheet.save_png(OUT + id + ".png")
	Image.load_from_file(from.path_join("f_on.png")).save_png(OUT + "her.png")
	quit()
