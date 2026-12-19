extends SceneTree
## Writes the in-house bulkhead sheet (BulkheadArt, art bible art_bulkheads):
## front-facing shutters for horizontal walls and floor blades for vertical
## walls, open to shut, battered and broken. Deterministic; a unit test fails
## while the file is out of date. Run from the project root:
##   & $env:GODOT_BIN --headless --path godot -s ..\tools\gen_bulkhead_art.gd


func _init() -> void:
	var path: String = ProjectSettings.globalize_path(BulkheadArt.PATH)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var error: Error = BulkheadArt.build_sheet().save_png(path)
	if error != OK:
		push_error("could not write %s: %s" % [BulkheadArt.PATH, error_string(error)])
		quit(1)
		return
	print("bulkhead sheet written to ", BulkheadArt.PATH)
	quit()
