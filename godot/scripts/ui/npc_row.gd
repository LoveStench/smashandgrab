class_name NpcRow
extends Button
## One NPC in the COMMS list: portrait, name and role, and a gold badge while
## they have something for you, with a mark while their shop has an epic.

const HEIGHT := 48.0
const PORTRAIT := 36.0

var _badge: Label
var _epic: Label


func setup(npc: NpcDef) -> void:
	toggle_mode = true
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(0, HEIGHT)
	_style()
	var portrait := NpcPortrait.new()
	portrait.initials = CommsTab.initials_of(npc.name)
	portrait.position = Vector2(6, (HEIGHT - PORTRAIT) * 0.5)
	portrait.size = Vector2(PORTRAIT, PORTRAIT)
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(portrait)
	_line(npc.name.to_upper(), MothershipScreen.INK, 11, 6.0)
	_line(npc.title.get_slice(" · ", 0), MothershipScreen.MUTE, 10, 24.0)
	_badge = ScreenParts.label(self, "■", MothershipScreen.GOLD, 12)
	_badge.position = Vector2(180, 4)
	_badge.hide()
	_epic = ScreenParts.label(self, "◆ EPIC", Rarity.color(Rarity.EPIC), 10)
	_epic.position = Vector2(150, 30)
	_epic.hide()


## Dark with a grey edge; the one picked has a teal edge, so its small text
## stays readable (the theme fills a pressed button solid teal).
func _style() -> void:
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		var picked: bool = state.contains("pressed")
		var box := StyleBoxFlat.new()
		box.bg_color = Color("1b212b") if picked or state == "hover" else ScreenParts.CARD
		box.border_color = MothershipScreen.TEAL if picked else Color("30333c")
		box.set_border_width_all(2)
		add_theme_stylebox_override(state, box)


func set_badge(on: bool) -> void:
	_badge.visible = on


## Marks an NPC whose shop has an epic in it (Draft 60).
func set_epic(on: bool) -> void:
	_epic.visible = on


func has_epic() -> bool:
	return _epic.visible


func has_badge() -> bool:
	return _badge.visible


func _line(text_shown: String, colour: Color, font_size: int, top: float) -> void:
	var label: Label = ScreenParts.label(self, text_shown, colour, font_size)
	label.position = Vector2(PORTRAIT + 14.0, top)
