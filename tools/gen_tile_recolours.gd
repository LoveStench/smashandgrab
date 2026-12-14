extends SceneTree
## Writes each biome's recolour of the CC0 tile and prop sheets
## (data/tile_recolour.json, TileRecolour) to assets/art/tiles/<biome>/.
## Fails if a source sheet has a colour with no role, so none of the packs'
## own colours leak through. Deterministic; a unit test fails while the
## written sheets are out of date. Run from the project root:
##   & $env:GODOT_BIN --headless --path godot -s ..\tools\gen_tile_recolours.gd


func _init() -> void:
	var errors := PackedStringArray()
	var data: Dictionary = GameData.read_json("res://data/tile_recolour.json", errors)
	if data.is_empty():
		push_error("could not read data/tile_recolour.json: %s" % ", ".join(errors))
		quit(1)
		return
	quit(_write_all(data))


func _write_all(data: Dictionary) -> int:
	var written: int = 0
	for sheet_id: String in data["sheets"]:
		var sheet: Dictionary = data["sheets"][sheet_id]
		var source: Image = Image.load_from_file(ProjectSettings.globalize_path(sheet["source"]))
		var unmapped: PackedStringArray = TileRecolour.unmapped_colours(source, sheet)
		if not unmapped.is_empty():
			push_error("%s: colours with no role: %s" % [sheet_id, ", ".join(unmapped)])
			return 1
		for biome: String in data["biomes"]:
			var path: String = TileRecolour.output_path(biome, sheet_id)
			DirAccess.make_dir_recursive_absolute(
				ProjectSettings.globalize_path(path.get_base_dir())
			)
			TileRecolour.make_sheet(source, sheet, data["biomes"][biome]).save_png(
				ProjectSettings.globalize_path(path)
			)
			written += 1
	print("tile recolours written: %d sheets" % written)
	return 0
