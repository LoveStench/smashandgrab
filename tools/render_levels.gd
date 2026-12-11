extends SceneTree
## Dev review tool (Stage 4): draws every chunk in data/chunks to one PNG
## sheet, and generates a hulk offer and draws its three levels, printing
## their stats. Headless; writes to out/levels/. Run from the project root:
##   & $env:GODOT_BIN --headless --path godot -s ../tools/render_levels.gd -- --seed=7
## Colours as LevelMinimap (biome tints, teal bulkheads, violet bit doors,
## grey vents, white dock, cyan pods, red nests, amber quest items).

const PX := 4
const SHEET_COLUMNS := 6


func _init() -> void:
	var out: String = ProjectSettings.globalize_path("res://").path_join("../out/levels")
	DirAccess.make_dir_recursive_absolute(out)
	var content: LevelContent = GameData.level_content()
	_chunk_sheet(content).save_png(out.path_join("chunks.png"))
	var offer_seed: int = _arg_int("seed", 7)
	var hulks: Array[HulkDef] = HulkSet.offer(content, offer_seed)
	for k: int in hulks.size():
		var started: int = Time.get_ticks_usec()
		var level: GeneratedLevel = LevelGenerator.generate(content, hulks[k])
		var ms: float = (Time.get_ticks_usec() - started) / 1000.0
		LevelMinimap.image(content, level, PX).save_png(out.path_join("hulk_%d.png" % k))
		print(_stats(level, ms))
	print("missing biomes: ", HulkSet.missing_biomes(content, hulks))
	print("written to ", out)
	quit()


func _arg_int(name: String, fallback: int) -> int:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--%s=" % name):
			return arg.get_slice("=", 1).to_int()
	return fallback


func _stats(level: GeneratedLevel, ms: float) -> String:
	var h: HulkDef = level.hulk
	return (
		"%s  %s  %dx%d slots  threat %d  seed %d: %d rooms, %d pods, %d nests, vault %s, quests %s, %d vent tiles, attempt %d, %.1f ms, checksum %d, problems %s"
		% [
			h.name,
			"+".join(h.biomes),
			h.width_slots,
			h.height_slots,
			h.base_threat,
			h.level_seed,
			level.room_count(),
			level.pods.size(),
			level.nests.size(),
			level.vault,
			level.quest_rooms.keys(),
			level.vent_cells.size(),
			level.attempt,
			ms,
			level.checksum(),
			level.problems,
		]
	)


## Every chunk at PX per tile, in its first biome's tint, in rows of SHEET_COLUMNS.
func _chunk_sheet(content: LevelContent) -> Image:
	var cell: int = ChunkDef.SLOT * 2 + 4
	var rows: int = ceili(content.chunks.size() / float(SHEET_COLUMNS))
	var sheet := Image.create(
		SHEET_COLUMNS * cell * PX,
		rows * cell * PX,
		false,
		Image.FORMAT_RGBA8,
	)
	sheet.fill(Color("101116"))
	for k: int in content.chunks.size():
		var chunk: ChunkDef = content.chunks[k]
		var origin := Vector2i(k % SHEET_COLUMNS, floori(k / float(SHEET_COLUMNS))) * cell * PX
		var biome: BiomeDef = content.biomes.get(chunk.biomes[0])
		for y: int in chunk.height():
			for x: int in chunk.width():
				LevelMinimap.plot(sheet, origin + Vector2i(x, y) * PX, PX, chunk.rows[y][x], biome)
	return sheet
