class_name ConfirmBox
extends Control
## "Are you sure?" over a menu: what happens, what is lost, and two buttons.
## The one that destroys something has the hazard stripes. The screen that opens
## it owns the keys.

signal confirmed
signal refused

const BOX := Vector2(420, 150)

var _title: Label
var _text: Label
var _yes: Button


func _ready() -> void:
	z_index = 10
	# The offsets too: made in code it has no size yet, and would stay in the corner.
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(UiStyle.SHADOW, 0.75)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"DialogPanel"
	panel.custom_minimum_size = BOX
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	_title = ScreenParts.styled(box, "RECYCLE?", &"TitleM")
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text = ScreenParts.label(box, "", UiStyle.PAPER, true)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var line: HBoxContainer = ScreenParts.row(box, UiStyle.GAP_L)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	_yes = ScreenParts.button(line, "RECYCLE  [R]", confirmed.emit, &"DangerButton")
	_yes.name = "Yes"
	ScreenParts.button(line, "CANCEL  [ESC]", refused.emit).name = "No"
	hide()


func ask(title: String, text: String, yes: String = "RECYCLE  [R]") -> void:
	_yes.text = yes
	_title.text = title
	_text.text = text
	show()


func text() -> String:
	return _text.text
