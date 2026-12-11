class_name LicenceList
extends RefCounted
## The in-game Licences list (CLAUDE.md, DESIGN §10, Draft 31), built from
## `assets/manifest.csv` and the texts in `assets/licenses/` by
## tools/gen_licences.gd into data/licences.json, so exports carry it. A
## test rebuilds it from the manifest and fails on any difference: the list
## can't drift. In-house assets are counted, not listed one by one.

const IN_HOUSE := "in-house (generated)"
const COLUMNS: Array[String] = [
	"id",
	"file",
	"kind",
	"source_url",
	"author",
	"licence",
	"date_added",
	"status",
	"where_used",
]
const CREDIT_FIELDS: Array[String] = [
	"id",
	"file",
	"kind",
	"source_url",
	"author",
	"licence",
	"status",
]


## The list from the manifest's text and {file name: licence text}.
static func build(manifest_csv: String, texts: Dictionary) -> Dictionary:
	var credits: Array = []
	var in_house: int = 0
	var rows: Array[PackedStringArray] = parse_csv(manifest_csv)
	for k: int in range(1, rows.size()):
		var row: PackedStringArray = rows[k]
		if row.size() < COLUMNS.size():
			continue
		if row[COLUMNS.find("author")] == IN_HOUSE:
			in_house += 1
			continue
		var credit: Dictionary = { }
		for field: String in CREDIT_FIELDS:
			credit[field] = row[COLUMNS.find(field)]
		credits.append(credit)
	var names: Array = texts.keys()
	names.sort()
	var sorted_texts: Dictionary = { }
	for name: String in names:
		sorted_texts[name] = texts[name]
	return { "credits": credits, "in_house": in_house, "texts": sorted_texts }


## The list from a repo checkout (dev only: exports don't carry the
## manifest), or {} if the manifest isn't there.
static func from_repo(repo: String) -> Dictionary:
	var manifest: String = repo.path_join("assets/manifest.csv")
	if not FileAccess.file_exists(manifest):
		return { }
	var texts: Dictionary = { }
	var dir: String = repo.path_join("assets/licenses")
	if DirAccess.dir_exists_absolute(dir):
		for name: String in DirAccess.get_files_at(dir):
			if not name.begins_with("."):
				texts[name] = FileAccess.get_file_as_string(dir.path_join(name))
	return build(FileAccess.get_file_as_string(manifest), texts)


## The repo folder holding the Godot project (dev checkouts).
static func repo_root() -> String:
	return ProjectSettings.globalize_path("res://").path_join("..").simplify_path()


## Rows of a CSV text; quoted fields may hold commas, quotes ("") and newlines.
static func parse_csv(text: String) -> Array[PackedStringArray]:
	var rows: Array[PackedStringArray] = []
	var row := PackedStringArray()
	var field: String = ""
	var quoted: bool = false
	var k: int = 0
	while k < text.length():
		var c: String = text[k]
		if quoted:
			if c == "\"" and k + 1 < text.length() and text[k + 1] == "\"":
				field += "\""
				k += 1
			elif c == "\"":
				quoted = false
			else:
				field += c
		elif c == "\"":
			quoted = true
		elif c == ",":
			row.append(field)
			field = ""
		elif c == "\n" or c == "\r":
			if c == "\r" and k + 1 < text.length() and text[k + 1] == "\n":
				k += 1
			row.append(field)
			field = ""
			if not (row.size() == 1 and row[0].is_empty()):
				rows.append(row)
			row = PackedStringArray()
		else:
			field += c
		k += 1
	if not field.is_empty() or not row.is_empty():
		row.append(field)
		rows.append(row)
	return rows


## True if `loaded` (from data/licences.json) says the same as `built` (from
## the manifest), or there is no manifest to compare with ({}).
static func matches(loaded: Dictionary, built: Dictionary) -> bool:
	if built.is_empty():
		return true
	return (
		loaded.get("credits", []) == built["credits"]
		and int(loaded.get("in_house", -1)) == int(built["in_house"])
		and loaded.get("texts", { }) == built["texts"]
	)


## Problems with a loaded list's shape (the lint runs this).
static func check(data: Dictionary) -> PackedStringArray:
	var problems := PackedStringArray()
	if not data.get("credits") is Array:
		problems.append("'credits' must be a list")
	else:
		for credit: Variant in data["credits"]:
			if not credit is Dictionary:
				problems.append("each credit must be an object")
				continue
			for field: String in CREDIT_FIELDS:
				if not (credit as Dictionary).has(field):
					problems.append(
						"credit '%s' has no '%s'" % [(credit as Dictionary).get("id", "?"), field]
					)
	if not (data.get("in_house") is float or data.get("in_house") is int):
		problems.append("'in_house' must be a number")
	if not data.get("texts") is Dictionary:
		problems.append("'texts' must be an object")
	return problems


## The text the Licences screen shows: third-party assets, the in-house
## count, the Godot engine and its components, then the licence texts.
static func display_text(data: Dictionary, engine_licence: String, components: Array) -> String:
	var out := PackedStringArray(["THIRD-PARTY ASSETS"])
	var credits: Array = data.get("credits", [])
	if credits.is_empty():
		out.append("None yet: every asset in this build is made in-house.")
	for credit: Dictionary in credits:
		out.append(
			"%s (%s)  by %s  %s  %s"
			% [
				credit["id"],
				credit["kind"],
				credit["author"],
				credit["licence"],
				credit["source_url"],
			]
		)
	out.append("")
	out.append("MADE IN-HOUSE")
	out.append(
		"%d assets generated by the project's own tools (placeholders until the art and audio pass)."
		% int(data.get("in_house", 0))
	)
	out.append("")
	out.append("GODOT ENGINE")
	out.append("This game uses the Godot Engine, available under the following licence:")
	out.append(engine_licence.strip_edges())
	if not components.is_empty():
		out.append("")
		out.append("Godot includes these third-party components:")
		for component: Dictionary in components:
			var licences := PackedStringArray()
			for part: Dictionary in component.get("parts", []):
				if not licences.has(str(part.get("license", ""))):
					licences.append(str(part.get("license", "")))
			out.append("%s: %s" % [component.get("name", ""), ", ".join(licences)])
	var texts: Dictionary = data.get("texts", { })
	for name: String in texts:
		out.append("")
		out.append(name.to_upper())
		out.append(str(texts[name]).strip_edges())
	return "\n".join(out)
