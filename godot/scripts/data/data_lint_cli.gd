extends SceneTree
## Command-line entry for the data lint. Run through tools/lint.ps1 or:
## godot --headless --path godot -s res://scripts/data/data_lint_cli.gd
## Exits 0 when clean, 1 with one line per problem otherwise.


func _init() -> void:
	var errors: PackedStringArray = DataLint.lint(GameData.ROOT.trim_suffix("/"))
	for line: String in errors:
		printerr("DATA LINT: " + line)
	print("DATA LINT: %s" % ("clean" if errors.is_empty() else "%d problem(s)" % errors.size()))
	quit(0 if errors.is_empty() else 1)
