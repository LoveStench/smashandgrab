class_name OddsBar
extends VBoxContainer
## A row of difficulty odds as one bar in the difficulties' own colours, with
## the exact percentages written under it (Draft 59; art bible ui_odds_bar).

const HEIGHT := 16.0

var _bar: HBoxContainer
var _words: HBoxContainer


func show_odds(odds: Dictionary, difficulties: Array[DifficultyDef]) -> void:
	if _bar == null:
		add_theme_constant_override("separation", 3)
		_bar = ScreenParts.row(self, 1)
		_words = ScreenParts.row(self, 12)
	ScreenParts.clear(_bar)
	ScreenParts.clear(_words)
	var percents: Dictionary = RitualRules.percents(odds)
	for id: String in odds:
		var def: DifficultyDef = DifficultyDef.find(difficulties, id)
		var part := ColorRect.new()
		part.color = Color(def.color)
		part.custom_minimum_size = Vector2(3, HEIGHT)
		part.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		part.size_flags_stretch_ratio = float(odds[id])
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_bar.add_child(part)
		ScreenParts.label(_words, "%s %d%%" % [def.name, percents[id]], Color(def.color), 12)


func text() -> String:
	if _words == null:
		return ""
	var out := PackedStringArray()
	for word: Node in _words.get_children():
		out.append((word as Label).text)
	return " ".join(out)
