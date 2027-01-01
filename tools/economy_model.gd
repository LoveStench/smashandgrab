extends SceneTree
## Loads economy_career.gd (or, with `-- fit <date>`, economy_fit.gd, or with
## `-- sweep`, economy_sweep.gd) once the
## autoloads exist and runs it (dev balance tool, Stage 12). Headless; run from the project root:
##   & $env:GODOT_BIN --headless --path godot -s ../tools/economy_model.gd


func _initialize() -> void:
	await process_frame
	var tools: String = ProjectSettings.globalize_path("res://").path_join("../tools")
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not args.is_empty() and args[0] == "fit":
		var fit: GDScript = load(tools.path_join("economy_fit.gd"))
		fit.new().report(args[1] if args.size() > 1 else "")
	elif not args.is_empty() and args[0] == "sweep":
		var sweep: GDScript = load(tools.path_join("economy_sweep.gd"))
		sweep.new().sweep(args.slice(1))
	else:
		var career: GDScript = load(tools.path_join("economy_career.gd"))
		career.new().report()
	quit()
