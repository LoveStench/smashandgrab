extends CanvasLayer
## Raid HUD: health, current weapon and ammo, a centre message (out of
## ammo, down) and a debug line; in a raid also the threat thermometer,
## oxygen, the pod launch timer, the horde-angered banner and vignette, and
## the run end panel (those stay hidden in the sandbox). Damage feedback
## (Draft 29): a health bar whose lost chunk lingers, a red hit flash and a
## low-health heartbeat and grey pulse (HurtFeedback). Placeholder text;
## final HUD art is made in-house later (see art bible).

const OXYGEN_BLINK_HZ := 2.0
const TOAST_SECONDS := 2.0
const BUFF_COLOUR := Color("c9a7ff")

## A low-health heartbeat is due (the level plays the cue at the player).
signal heartbeat

@onready var _health: HealthBar = $Health
@onready var _hit_flash: ColorRect = $HitFlash
@onready var _low_health: ColorRect = $LowHealth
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
@onready var _oxygen_bar: OxygenBar = $OxygenBar
@onready var _oxygen_count: Label = $OxygenCount
@onready var _style: StyleBadge = $Style

var _message_time: float = 0.0
var _oxygen_low: bool = false
var _time: float = 0.0
var _toast_time: float = 0.0
var _hurt := HurtFeedback.new(GameData.feel())
## Raid buffs from the entry (Stage 6), under the kit line; made in code.
var _buffs: Label


func _ready() -> void:
	_health.feedback = _hurt
	_buffs = Label.new()
	_buffs.name = "Buffs"
	_buffs.position = Vector2(8, 86)
	_buffs.size = Vector2(420, 22)
	_buffs.label_settings = _kit.label_settings.duplicate()
	_buffs.label_settings.font_color = BUFF_COLOUR
	add_child(_buffs)


## Shares the level's FeelDef so F3 edits reach the damage feedback.
func set_feel(feel: FeelDef) -> void:
	_hurt.feel = feel


func set_health(health: float, max_health: float) -> void:
	_health.health = ceili(health)
	_health.max_health = roundi(max_health)
	_hurt.set_health(health, max_health)


func hurt_feedback() -> HurtFeedback:
	return _hurt


func health_text() -> String:
	return _health.text()


func hit_flash_alpha() -> float:
	return _hit_flash.color.a if _hit_flash.visible else 0.0


## The blue stim pulse (Draft 29); the level calls it on the stim cue.
func flash_stim() -> void:
	_hurt.stim()


## The full-screen flash colour now (alpha 0 when none).
func flash_colour() -> Color:
	return _hit_flash.color if _hit_flash.visible else Color(0, 0, 0, 0)


func low_health_visible() -> bool:
	return _low_health.visible


func threat_colour() -> Color:
	return _gauge.fill_colour()


## "SHOTGUN  12 SHELLS", "RIFLE  250", "REVOLVER  INF".
func set_weapon(weapon_name: String, ammo: int, on_sidearm: bool, unit: String = "") -> void:
	var infinite: bool = on_sidearm or ammo < 0
	var count: String = "INF" if infinite else str(ammo)
	if not infinite and not unit.is_empty():
		count += " " + unit
	_weapon.text = "%s  %s" % [weapon_name.to_upper(), count]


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


## The raid buffs line ("BUFFS  DMG +10%  MAGNET +25%"), empty with none.
func set_buffs(labels: PackedStringArray) -> void:
	_buffs.text = "" if labels.is_empty() else "BUFFS  " + "  ".join(labels)


func buffs_text() -> String:
	return _buffs.text


func toast_text() -> String:
	return _toast.text if _toast.visible else ""


func weapon_text() -> String:
	return _weapon.text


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


## The thermometer, and its label: THREAT, HORDE while angered (the fill is the
## horde left), or the cool-off's seconds.
func set_threat(meter: ThreatMeter) -> void:
	_gauge.visible = true
	_threat_label.visible = true
	_gauge.show_threat(meter)
	_threat_label.text = "THREAT"
	if meter.is_angered():
		_threat_label.text = "HORDE"
	elif meter.is_cooling():
		_threat_label.text = "CALM %d" % ceili(meter.cool_left)


func threat_label() -> String:
	return _threat_label.text


## The bar, the time beside it, and a big number for the last ten seconds.
func set_oxygen(seconds_left: float, low: bool, fraction: float) -> void:
	_oxygen.visible = true
	_oxygen_bar.visible = true
	_oxygen_bar.set_oxygen(fraction, low)
	_oxygen_low = low
	var whole: int = ceili(seconds_left)
	_oxygen.text = "O2 %d:%02d" % [whole / 60, whole % 60]
	_oxygen_count.visible = whole > 0 and whole <= OxygenTank.COUNT_FROM and not _run_end.visible
	_oxygen_count.text = str(whole)


## The style rank badge, under the thermometer.
func set_style(meter: StyleMeter) -> void:
	_style.show_style(meter)


func style_text() -> String:
	return _style.text()


## The final oxygen countdown's number ("" when not counting).
func oxygen_count_text() -> String:
	return _oxygen_count.text if _oxygen_count.visible else ""


## Seconds left on the pod being launched, or negative to hide the timer.
func set_pod(seconds_left: float) -> void:
	_pod.visible = seconds_left >= 0.0
	if _pod.visible:
		_pod.text = "LAUNCH %.1f" % seconds_left


## The horde is out: the banner counts down an angered horde's `left` kills,
## or says a pod alarm alerted it (0 left).
func set_angered(on: bool, left: int = 0) -> void:
	_banner.visible = on
	_banner.text = "HORDE ANGERED  %d" % left if left > 0 else "HORDE ALERTED"
	_vignette.set_active(on)


## `text` may carry BBCode (the LOST line is red).
func show_run_end(text: String) -> void:
	_run_end_text.text = text
	_run_end.visible = true


func hide_run_end() -> void:
	_run_end.visible = false


func banner_visible() -> bool:
	return _banner.visible


func banner_text() -> String:
	return _banner.text if _banner.visible else ""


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
	_show_hurt(delta)
	if _toast_time > 0.0:
		_toast_time -= delta
		_toast.visible = _toast_time > 0.0
	if _message_time > 0.0:
		_message_time -= delta
		if _message_time <= 0.0:
			_message.visible = false


func _show_hurt(delta: float) -> void:
	_hurt.tick(delta)
	var alpha: float = _hurt.flash * _hurt.feel.hurt_flash_alpha
	var stim: float = _hurt.stim_flash * _hurt.feel.stim_flash_alpha
	_hit_flash.visible = alpha > 0.0 or stim > 0.0
	if alpha >= stim:
		_hit_flash.color = Color(RaidPalette.HURT_FLASH, alpha)
	else:
		_hit_flash.color = Color(RaidPalette.STIM_FLASH, stim)
	var grey: float = _hurt.feel.low_health_desaturate * (0.6 + 0.4 * _hurt.pulse())
	_low_health.visible = _hurt.is_low() and grey > 0.0
	(_low_health.material as ShaderMaterial).set_shader_parameter("amount", grey)
	while _hurt.beats > 0:
		_hurt.beats -= 1
		heartbeat.emit()


func _blink_oxygen() -> void:
	var dim: bool = _oxygen_low and fmod(_time * OXYGEN_BLINK_HZ, 1.0) < 0.5
	_oxygen.modulate = Color(1, 1, 1, 0.35) if dim else Color.WHITE
	_banner.modulate.a = 0.6 + 0.4 * sin(_time * TAU * AngeredVignette.PULSE_HZ)
