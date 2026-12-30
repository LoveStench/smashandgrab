extends Node
## The player's settings, in force (Draft 67): loads them when the game starts,
## puts them on the sound buses, the window and the input map, and saves every
## change. Rules: GameSettings, KeyBinds. Screen: SettingsScreen.

const MUSIC := &"Music"
const EFFECTS := &"Effects"
const BUSES := { "everything": &"Master", "music": MUSIC, "effects": EFFECTS }

var values := GameSettings.new()
## Tests point it at a scratch file.
var path: String = GameSettings.DEFAULT_PATH


func _ready() -> void:
	for bus: StringName in [MUSIC, EFFECTS]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, &"Master")
	GunBus.build(GameData.gun_bus(), EFFECTS)
	GunBus.cap_master()
	values.load_from(path)
	apply()


## Something changed: in force at once, and kept.
func changed() -> void:
	apply()
	if values.save_to(path) != OK:
		push_warning("Settings could not be saved to %s" % path)


func apply() -> void:
	for level: String in BUSES:
		var bus: int = AudioServer.get_bus_index(BUSES[level])
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(values.share(level), 0.0001)))
		AudioServer.set_bus_mute(bus, values.levels[level] == 0)
	values.binds.apply()
	_apply_window()


func _apply_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var is_full: bool = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	if values.full_screen != is_full:
		DisplayServer.window_set_mode(
			(
				DisplayServer.WINDOW_MODE_FULLSCREEN
				if values.full_screen
				else DisplayServer.WINDOW_MODE_WINDOWED
			),
		)


## How much of a camera shake to show, 0 to 1.
func shake() -> float:
	return values.share("shake")


## How strong a full-screen flash may be, 0 to 1.
func flash() -> float:
	return values.flash()


## The key an action is on, as the player reads it: "F".
func key(action: String) -> String:
	return KeyBinds.name_of(values.binds.codes.get(action, ""))
