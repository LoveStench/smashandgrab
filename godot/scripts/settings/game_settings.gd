class_name GameSettings
extends RefCounted
## What the player set on SETTINGS (Draft 67): sound, picture and keys. One file
## for the whole game, not part of any save slot. A missing or damaged value
## falls back to how the game ships. Pure apart from its file.

const DEFAULT_PATH := "user://settings.cfg"
const STEP := 10
const LEVELS: Array[String] = ["everything", "music", "effects", "shake", "map"]
## What REDUCED leaves of a full-screen flash.
const DIM_FLASH := 0.25

## 0 to 100. 100 is the mix as it was made.
var levels: Dictionary[String, int] = { }
var full_screen: bool = false
var full_flashes: bool = true
## Which Minimap.View a raid starts in.
var map_view: int = 0
var binds := KeyBinds.new()


func _init() -> void:
	reset()


func reset() -> void:
	for name: String in LEVELS:
		levels[name] = 100
	full_screen = false
	full_flashes = true
	map_view = 0
	binds.reset()


func set_level(name: String, value: int) -> void:
	levels[name] = clampi(roundi(float(value) / STEP) * STEP, 0, 100)


## 0 to 1.
func share(name: String) -> float:
	return levels[name] / 100.0


func flash() -> float:
	return 1.0 if full_flashes else DIM_FLASH


func save_to(path: String) -> Error:
	var file := ConfigFile.new()
	for name: String in LEVELS:
		file.set_value("levels", name, levels[name])
	file.set_value("picture", "full_screen", full_screen)
	file.set_value("picture", "full_flashes", full_flashes)
	file.set_value("picture", "map_view", map_view)
	for action: String in binds.codes:
		file.set_value("keys", action, binds.codes[action])
	return file.save(path)


func load_from(path: String) -> void:
	reset()
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return
	for name: String in LEVELS:
		var level: Variant = file.get_value("levels", name, 100)
		if level is int:
			set_level(name, level)
	full_screen = file.get_value("picture", "full_screen", false) == true
	full_flashes = file.get_value("picture", "full_flashes", true) == true
	var shown: Variant = file.get_value("picture", "map_view", 0)
	map_view = clampi(shown, 0, 2) if shown is int else 0
	for action: String in KeyBinds.actions():
		var code: Variant = file.get_value("keys", action, "")
		if code is String and KeyBinds.is_code(code):
			binds.codes[action] = code
