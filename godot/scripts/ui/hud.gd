extends CanvasLayer
## Raid HUD: health, current weapon and ammo, a centre message (out of
## ammo, down) and a debug line; in a raid also the threat thermometer,
## oxygen, the pod launch timer, the horde-angered banner and vignette, and
## the run end panel (those stay hidden in the sandbox). Placeholder text;
## final HUD art is made in-house later (see art bible).

const OXYGEN_BLINK_HZ := 2.0
const TOAST_SECONDS := 2.0

@onready var _health: Label = $Health
@onready var _weapon: Label = $Weapon
@onready var _message: Label = $Message
@onready var _debug: Label = $Debug
@onready var _gauge: ThreatGauge = $ThreatGauge
@onready var _threat_label: Label = $ThreatLabel
@onready var _oxygen: Label = $Oxygen
@onready var _pod: Label = $Pod
@onready var _banner: Label = $Banner
@onready var _vignette: AngeredVignette = $Vignette
@onready var _run_end: PanelContainer = $RunEnd
@onready var _run_end_text: RichTextLabel = $RunEnd/Text
@onready var _bits: Label = $Bits
@onready var _haul: Label = $Haul
@onready var _toast: Label = $Toast
@onready var _kit: Label = $Kit

var _message_time: float = 0.0
var _oxygen_low: bool = false
var _time: float = 0.0
var _toast_time: float = 0.0


func set_health(health: float, max_health: float) -> void:
	_health.text = "HP %d / %d" % [ceili(health), roundi(max_health)]


func set_weapon(weapon_name: String, ammo: int, on_sidearm: bool) -> void:
	var infinite: bool = on_sidearm or ammo < 0
	_weapon.text = "%s  %s" % [weapon_name.to_upper(), "INF" if infinite else str(ammo)]


## Carried bits (spendable now) and the recycle value of carried items
## (HAUL leaves bits out, kit playtest).
func set_haul(bits: int, value: int) -> void:
	_bits.visible = true
	_haul.visible = true
	_bits.text = "BITS %d" % bits
	_haul.text = "HAUL %d" % value


## Stims and grenades carried (Q and G).
func set_kit(stims: int, grenades: int) -> void:
	_kit.visible = true
	_kit.text = "STIM %d   GRENADE %d" % [stims, grenades]


## A short pickup notice ("+ GYRO CORE") in the item's rarity colour.
func show_toast(item_name: String, colour: Color) -> void:
	_toast.text = "+ %s" % item_name.to_upper()
	_toast.modulate = colour
	_toast.visible = true
	_toast_time = TOAST_SECONDS


func toast_text() -> String:
	return _toast.text if _toast.visible else ""


func kit_text() -> String:
	return _kit.text if _kit.visible else ""


func haul_text() -> String:
	return "%s  %s" % [_bits.text, _haul.text] if _haul.visible else ""


func set_debug(text: String) -> void:
	_debug.text = text


func show_message(text: String, seconds: float) -> void:
	_message.text = text
	_message.visible = true
	_message_time = seconds


func set_threat(value: float, warning: float, angered: float) -> void:
	_gauge.visible = true
	_threat_label.visible = true
	_gauge.set_threat(
		value / ThreatMeter.FULL,
		warning / ThreatMeter.FULL,
		angered / ThreatMeter.FULL,
	)


func set_oxygen(seconds_left: float, low: bool) -> void:
	_oxygen.visible = true
	_oxygen_low = low
	var whole: int = ceili(seconds_left)
	_oxygen.text = "O2 %d:%02d" % [whole / 60, whole % 60]


## Seconds left on the pod being launched, or negative to hide the timer.
func set_pod(seconds_left: float) -> void:
	_pod.visible = seconds_left >= 0.0
	if _pod.visible:
		_pod.text = "LAUNCH %.1f" % seconds_left


func set_angered(on: bool) -> void:
	_banner.visible = on
	_vignette.set_active(on)


## `text` may carry BBCode (the LOST line is red).
func show_run_end(text: String) -> void:
	_run_end_text.text = text
	_run_end.visible = true


func hide_run_end() -> void:
	_run_end.visible = false


func banner_visible() -> bool:
	return _banner.visible


func vignette_active() -> bool:
	return _vignette.active


func oxygen_text() -> String:
	return _oxygen.text if _oxygen.visible else ""


func pod_text() -> String:
	return _pod.text if _pod.visible else ""


func run_end_text() -> String:
	return _run_end_text.get_parsed_text() if _run_end.visible else ""


func message_text() -> String:
	return _message.text if _message.visible else ""


func _process(delta: float) -> void:
	_time += delta
	_blink_oxygen()
	if _toast_time > 0.0:
		_toast_time -= delta
		_toast.visible = _toast_time > 0.0
	if _message_time > 0.0:
		_message_time -= delta
		if _message_time <= 0.0:
			_message.visible = false


func _blink_oxygen() -> void:
	var dim: bool = _oxygen_low and fmod(_time * OXYGEN_BLINK_HZ, 1.0) < 0.5
	_oxygen.modulate = Color(1, 1, 1, 0.35) if dim else Color.WHITE
	_banner.modulate.a = 0.6 + 0.4 * sin(_time * TAU * AngeredVignette.PULSE_HZ)
