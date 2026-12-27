class_name DocsAudit
extends RefCounted
## Checks that assets/manifest.csv, docs/art-bible.md, docs/audio-bible.md and
## the README credits agree (CLAUDE.md "Art and audio"). Pure functions over
## text so they can be tested on fixtures; read_repo_file() loads the real
## files from the repo root (one folder above the Godot project). Test-only.

## Bible rows with these prefixes are code-drawn and have no file or manifest row.
const CODE_DRAWN_PREFIXES: Array[String] = ["fx_", "ui_"]
## Bible rows with these prefixes are file assets and need a manifest row.
const FILE_PREFIXES: Array[String] = ["art_", "sfx_", "mus_", "amb_", "font_"]
## Licences CLAUDE.md allows (by name as written in the manifest).
const ALLOWED_LICENCES: Array[String] = [
	"project",
	"CC0",
	"public domain",
	"CC-BY 4.0",
	"CC-BY 3.0",
	"MIT",
	"OFL",
	"Apache-2.0",
]
const IN_HOUSE := "in-house"


static func read_repo_file(relative: String) -> String:
	var root: String = ProjectSettings.globalize_path("res://").path_join("..").simplify_path()
	return FileAccess.get_file_as_string(root.path_join(relative))


## Manifest rows as dictionaries keyed by the header. Quoted cells may hold commas.
static func parse_manifest(csv: String) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var lines: PackedStringArray = csv.strip_edges().split("\n")
	if lines.is_empty():
		return rows
	var header: PackedStringArray = _cells(lines[0])
	for k: int in range(1, lines.size()):
		if lines[k].strip_edges() == "":
			continue
		var cells: PackedStringArray = _cells(lines[k])
		var row: Dictionary = { }
		for c: int in header.size():
			row[header[c]] = cells[c] if c < cells.size() else ""
		rows.append(row)
	return rows


## Ids in the first cell of bible table rows (backticks allowed).
static func bible_ids(markdown: String) -> PackedStringArray:
	var ids := PackedStringArray()
	var regex := RegEx.create_from_string("(?m)^\\|\\s*`?([a-z]+_[a-z0-9_]+)`?\\s*\\|")
	for found: RegExMatch in regex.search_all(markdown):
		ids.append(found.get_string(1))
	return ids


## Manifest ids with no row in either bible.
static func missing_bible_rows(
	rows: Array[Dictionary],
	bibles: PackedStringArray,
) -> PackedStringArray:
	var missing := PackedStringArray()
	for row: Dictionary in rows:
		if not bibles.has(row["id"]):
			missing.append(row["id"])
	return missing


## Bible ids of file assets with no manifest row.
static func missing_manifest_rows(
	rows: Array[Dictionary],
	bibles: PackedStringArray,
) -> PackedStringArray:
	var ids: Array = rows.map(
		func(row: Dictionary) -> String:
			return row["id"],
	)
	var missing := PackedStringArray()
	for id: String in bibles:
		if _has_prefix(id, FILE_PREFIXES) and not ids.has(id):
			missing.append(id)
	return missing


## Third-party rows whose author and licence are not both in the README credits.
static func uncredited(rows: Array[Dictionary], readme: String) -> PackedStringArray:
	var at: int = readme.find("## Credits")
	var credits: String = readme.substr(at) if at >= 0 else ""
	var missing := PackedStringArray()
	for row: Dictionary in rows:
		if str(row["author"]).begins_with(IN_HOUSE):
			continue
		if not (credits.contains(row["author"]) and credits.contains(row["licence"])):
			missing.append(row["id"])
	return missing


## Rows whose licence is not on the allowed list.
static func disallowed_licences(rows: Array[Dictionary]) -> PackedStringArray:
	var bad := PackedStringArray()
	for row: Dictionary in rows:
		if not ALLOWED_LICENCES.has(row["licence"]):
			bad.append("%s (%s)" % [row["id"], row["licence"]])
	return bad


static func _has_prefix(id: String, prefixes: Array[String]) -> bool:
	for prefix: String in prefixes:
		if id.begins_with(prefix):
			return true
	return false


static func _cells(line: String) -> PackedStringArray:
	var cells := PackedStringArray()
	var cell: String = ""
	var quoted: bool = false
	for ch: String in line.strip_edges(false, true):
		if ch == "\"":
			quoted = not quoted
		elif ch == "," and not quoted:
			cells.append(cell)
			cell = ""
		else:
			cell += ch
	cells.append(cell)
	return cells
