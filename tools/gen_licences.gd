extends SceneTree
## Builds godot/data/licences.json (the in-game Licences list) from
## assets/manifest.csv and the texts in assets/licenses/. Run after adding
## or changing an asset row:
##   godot --headless --path godot -s ../tools/gen_licences.gd
## A unit test fails if the file is out of date.


func _init() -> void:
	var data: Dictionary = LicenceList.from_repo(LicenceList.repo_root())
	if data.is_empty():
		push_error("assets/manifest.csv not found")
		quit(1)
		return
	var out: String = ProjectSettings.globalize_path("res://data/licences.json")
	var file: FileAccess = FileAccess.open(out, FileAccess.WRITE)
	file.store_string(JSON.stringify(data, "\t") + "\n")
	file.close()
	print("Wrote %s: %d credits, %d in-house" % [out, data["credits"].size(), data["in_house"]])
	quit()
