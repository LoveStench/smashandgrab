class_name HulkCard
extends Button
## One hulk in WHERE TO: its name, its biomes and size (or when it leaves), how
## hard it is on a chip, the prize it holds (Draft 68), and the one thing worth
## knowing about its loot.

const SIZE := Vector2(232, 82)

var hulk: HulkDef
var _name: Label
var _chip: Label
var _where: Label
var _why: Label
var _prize: Label
var _pest: Label


func _init() -> void:
	toggle_mode = true
	focus_mode = Control.FOCUS_NONE
	size = SIZE
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		add_theme_stylebox_override(state, _face(state))


static func _face(state: String) -> StyleBoxFlat:
	var on: bool = state.contains("pressed")
	var box := StyleBoxFlat.new()
	box.anti_aliasing = false
	box.bg_color = LoadoutCell.FILL_ON if on else UiStyle.PLATE
	if state == "hover":
		box.bg_color = UiStyle.PLATE_HOVER
	if on:
		box.border_color = UiStyle.BRAND
		box.set_border_width_all(3)
	return box


func _ready() -> void:
	_name = ScreenParts.styled(self, "", &"TitleS")
	_name.position = Vector2(12, 4)
	_chip = ScreenParts.chip(self, "", UiStyle.BRAND)
	_chip.position = Vector2(12, 58)
	_where = ScreenParts.label(self, "", UiStyle.MUTE)
	_where.position = Vector2(12, 22)
	_where.size.x = SIZE.x - 20
	_where.clip_text = true
	_where.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_prize = ScreenParts.label(self, "", UiStyle.BRAND)
	_prize.position = Vector2(12, 39)
	_pest = ScreenParts.chip(self, "", UiStyle.DANGER)
	_why = ScreenParts.label(self, "", UiStyle.MUTE)
	_why.clip_text = true
	_why.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS


## `why` is the line at the foot, in `colour`.
func show_hulk(shown: HulkDef, where: String, why: String, colour: Color) -> void:
	hulk = shown
	_name.text = hulk.name.to_upper()
	_chip.text = hulk.difficulty.name
	ScreenParts.paint_chip(_chip, hulk.difficulty.tint())
	_chip.reset_size()
	var left: float = 12.0 + _chip.get_combined_minimum_size().x + 8.0
	_why.position = Vector2(left, 58)
	_why.size = Vector2(SIZE.x - left - 6.0, 20)
	_where.text = where
	_why.text = _fitting(why)
	_why.add_theme_color_override("font_color", colour)


## A quest item's name matters more than the "here" after it.
func _fitting(why: String) -> String:
	var font: Font = _why.get_theme_font(&"font")
	var wide: float = font.get_string_size(why, 0, -1, _why.get_theme_font_size(&"font_size")).x
	return why if wide <= _why.size.x else why.trim_suffix(" here")


## The prize's name, or nothing on a hulk with none.
func show_prize(prize: PrizeDef) -> void:
	_prize.text = "Prize: %s" % prize.name if prize != null else ""


## The creature the hulk is full of, or nothing. Call it after show_prize,
## whose words get shorter if the two would touch.
func show_infestation(kind: InfestationDef) -> void:
	_pest.visible = kind != null
	if kind == null:
		return
	_pest.text = kind.name
	ScreenParts.paint_chip(_pest, UiStyle.DANGER)
	_pest.reset_size()
	_pest.position = Vector2(SIZE.x - 6.0 - _pest.get_combined_minimum_size().x, 40)
	if not words_apart():
		_prize.text = _prize.text.trim_prefix("Prize: ")


## The prize's name ends before the infestation's chip begins (tests).
func words_apart() -> bool:
	return _prize.position.x + _prize.get_combined_minimum_size().x <= _pest.position.x


func set_where(where: String) -> void:
	_where.text = where


func text_shown() -> String:
	var lines: Array = [_name.text, _chip.text, _where.text, _prize.text, _why.text]
	if _pest.visible:
		lines.append(_pest.text)
	return "\n".join(lines)
