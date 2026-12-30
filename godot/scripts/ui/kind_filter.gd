class_name KindFilter
extends HBoxContainer
## The strip that narrows a grid to one kind of item: ALL, then each kind by
## the same shape that frames it in the grid. The name of a shape is in its
## tooltip, and the screen shows the name of the one picked.

signal picked(kind: String)

const KINDS := {
	"All": "",
	"Components": "component",
	"Weapons": "weapon",
	"Gear": "gear",
	"Mods": "mod",
	"Implants": "implant",
	"Blueprints": "blueprint",
	"Quest": "quest_story",
	"Ritual": "monster_part",
}
const NAMES := { "Components": "Parts", "Ritual": "Monster parts", "Quest": "Bounty" }
const SHAPE := 20


func _init() -> void:
	add_theme_constant_override("separation", 2)
	for label: String in KINDS:
		var kind: String = KINDS[label]
		var button: Button = ScreenParts.button(self, "", picked.emit.bind(kind), &"TabButton")
		button.name = label
		button.toggle_mode = true
		if kind.is_empty():
			button.text = "ALL"
			continue
		button.icon = ItemLook.badge(kind)
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.add_theme_constant_override("icon_max_width", SHAPE)
		button.custom_minimum_size = Vector2(30, 28)
		for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
			button.add_theme_stylebox_override(state, _tight(state))
		button.tooltip_text = name_of(kind)


## The tab face without its side margins, so a shape fits a 30 px button.
func _tight(state: String) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = UiStyle.PLATE_HOVER if state == "hover" else UiStyle.WELL
	if state.contains("pressed"):
		box.bg_color = UiStyle.BRAND
	box.anti_aliasing = false
	return box


func show_kind(kind: String) -> void:
	for label: String in KINDS:
		(get_node(label) as Button).set_pressed_no_signal(KINDS[label] == kind)


## "weapon" -> "Weapons"; "" -> "".
static func name_of(kind: String) -> String:
	var label: String = KINDS.find_key(kind) if not kind.is_empty() else ""
	return NAMES.get(label, label)
