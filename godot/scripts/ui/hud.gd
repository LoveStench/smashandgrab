extends CanvasLayer
## Stage 1 sandbox HUD: health, current weapon and ammo, a centre message
## (out of ammo, down) and a debug line. Placeholder text; final HUD art is
## made in-house later (see art bible).

@onready var _health: Label = $Health
@onready var _weapon: Label = $Weapon
@onready var _message: Label = $Message
@onready var _debug: Label = $Debug

var _message_time: float = 0.0


func set_health(health: float, max_health: float) -> void:
	_health.text = "HP %d / %d" % [ceili(health), roundi(max_health)]


func set_weapon(weapon_name: String, ammo: int, on_sidearm: bool) -> void:
	_weapon.text = "%s  %s" % [weapon_name.to_upper(), "INF" if on_sidearm else str(ammo)]


func set_debug(text: String) -> void:
	_debug.text = text


func show_message(text: String, seconds: float) -> void:
	_message.text = text
	_message.visible = true
	_message_time = seconds


func message_text() -> String:
	return _message.text if _message.visible else ""


func _process(delta: float) -> void:
	if _message_time > 0.0:
		_message_time -= delta
		if _message_time <= 0.0:
			_message.visible = false
