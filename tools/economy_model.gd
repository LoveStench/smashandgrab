extends SceneTree
## Loads economy_career.gd once the autoloads exist and runs it (dev balance
## tool, Stage 12). Headless; run from the project root:
##   & $env:GODOT_BIN --headless --path godot -s ../tools/economy_model.gd


func _initialize() -> void:
	await process_frame
	var path: String = ProjectSettings.globalize_path("res://").path_join(
		"../tools/economy_career.gd"
	)
	var career: GDScript = load(path)
	career.new().report()
	quit()
