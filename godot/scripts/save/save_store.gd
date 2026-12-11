class_name SaveStore
extends RefCounted
## The only code that touches save files (Stage 5 plan D1, DESIGN §10).
## Three slots, `slot_N.json` in `root`. A write is atomic: the new save goes
## to `slot_N.json.tmp` and is closed, the current good file is copied to
## `slot_N.bak`, then the temp file is renamed over the main file. A load
## takes the main file if it is good (never the backup over a good main),
## else the backup, else a good leftover temp file; if none is good the slot
## is DAMAGED and nothing overwrites it without `force`.

enum State {
	EMPTY,
	OK,
	DAMAGED,
	TOO_NEW,
}

## The three steps of a write, for tests that stop a write part way.
enum Step {
	TEMP,
	BACKUP,
	RENAME,
}

const SLOTS := 3
const DEFAULT_ROOT := "user://saves"

var root: String
## Test hook: a write stops after this step, as if the game died there.
## -1 = never.
var stop_after: int = -1
## Where the last load came from ("main", "backup", "temp" or "").
var loaded_from: String = ""
## Why the last load or write failed ("" when it worked).
var error: String = ""

var _codec: SaveCodec


func _init(save_root: String = DEFAULT_ROOT, catalog: ItemCatalog = null) -> void:
	root = save_root
	_codec = SaveCodec.new(catalog)


func path(slot: int) -> String:
	return root.path_join("slot_%d.json" % slot)


static func is_slot(slot: int) -> bool:
	return slot >= 1 and slot <= SLOTS


## What a slot holds, without keeping the profile.
func state(slot: int) -> State:
	var result: Array = _load_any(slot)
	return result[0]


## The profile in `slot`, or null (see `state`, `error`).
func load_profile(slot: int) -> Profile:
	var result: Array = _load_any(slot)
	return result[1]


## Writes `profile` to its slot atomically. Refuses a DAMAGED or TOO_NEW slot
## unless `force` (a new game there, after the player confirms).
func write(profile: Profile, force: bool = false) -> bool:
	error = ""
	var slot: int = profile.slot
	if not is_slot(slot):
		return _fail("no save slot %d" % slot)
	var current: State = state(slot)
	var main_good: bool = current == State.OK and loaded_from == "main"
	if not force and (current == State.DAMAGED or current == State.TOO_NEW):
		return _fail("slot %d is damaged; a new game there must be confirmed" % slot)
	DirAccess.make_dir_recursive_absolute(root)
	profile.saved_at = Time.get_datetime_string_from_system()
	var text: String = JSON.stringify(SaveCodec.encode(profile), "\t")
	if not _write_text(path(slot) + ".tmp", text):
		return false
	if stop_after == Step.TEMP:
		return true
	if main_good:
		if DirAccess.copy_absolute(path(slot), _bak(slot)) != OK:
			return _fail("could not back up slot %d" % slot)
	if stop_after == Step.BACKUP:
		return true
	if DirAccess.rename_absolute(path(slot) + ".tmp", path(slot)) != OK:
		return _fail("could not move the new save into slot %d" % slot)
	return true


## Deletes every file of `slot` (main, backup and temp) and no other slot's.
func delete(slot: int) -> void:
	for file: String in [path(slot), _bak(slot), path(slot) + ".tmp"]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)


## [State, Profile or null]: main, then backup, then temp.
func _load_any(slot: int) -> Array:
	error = ""
	loaded_from = ""
	var files: Array[String] = [path(slot), _bak(slot), path(slot) + ".tmp"]
	var names: Array[String] = ["main", "backup", "temp"]
	var any: bool = false
	var newer: bool = false
	for k: int in files.size():
		if not FileAccess.file_exists(files[k]):
			continue
		any = true
		var profile: Profile = _read_good(files[k])
		if profile != null:
			loaded_from = names[k]
			profile.slot = slot
			return [State.OK, profile]
		newer = newer or _codec.too_new
	if not any:
		return [State.EMPTY, null]
	return [State.TOO_NEW if newer else State.DAMAGED, null]


func _read_good(file: String) -> Profile:
	var text: String = FileAccess.get_file_as_string(file)
	var json := JSON.new()
	if text.is_empty() or json.parse(text) != OK or not json.data is Dictionary:
		error = "%s is not a save" % file.get_file()
		_codec.too_new = false
		return null
	var profile: Profile = _codec.decode(json.data)
	if profile == null:
		error = "%s: %s" % [file.get_file(), _codec.error]
	return profile


func _write_text(file: String, text: String) -> bool:
	var handle: FileAccess = FileAccess.open(file, FileAccess.WRITE)
	if handle == null:
		return _fail("could not write %s" % file.get_file())
	handle.store_string(text)
	handle.close()
	return true


func _bak(slot: int) -> String:
	return root.path_join("slot_%d.bak" % slot)


func _fail(message: String) -> bool:
	error = message
	return false
