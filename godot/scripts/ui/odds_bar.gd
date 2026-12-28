class_name OddsBar
extends Control
## A row of difficulty odds as one bar in the difficulties' own colours, each
## block's name and exact percentage under it (Drafts 59 and 70; art bible
## ui_odds_bar).

const GAP := 2.0
const WORDS := 20.0
## A block narrower than its words shows only the number.
const LEAST := 24.0

var _odds: Dictionary = { }
var _difficulties: Array[DifficultyDef] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_odds(odds: Dictionary, difficulties: Array[DifficultyDef]) -> void:
	_odds = odds
	_difficulties = difficulties
	queue_redraw()


func text() -> String:
	var out := PackedStringArray()
	var percents: Dictionary = RitualRules.percents(_odds)
	for id: String in _odds:
		var def: DifficultyDef = DifficultyDef.find(_difficulties, id)
		out.append("%s %d%%" % [def.name, percents[id]])
	return " ".join(out)


func _draw() -> void:
	var percents: Dictionary = RitualRules.percents(_odds)
	var spare: float = size.x - LEAST * _odds.size() - GAP * maxi(_odds.size() - 1, 0)
	var x: float = 0.0
	for id: String in _odds:
		var def: DifficultyDef = DifficultyDef.find(_difficulties, id)
		# Every block has room for its number; the rest is shared by the odds.
		var wide: float = roundf(LEAST + spare * float(percents[id]) / 100.0)
		var tint := Color(def.color)
		draw_rect(Rect2(x, 0, wide, size.y - WORDS), tint)
		var words: String = "%s %d%%" % [def.name, percents[id]]
		if Ink.wide(words) > wide:
			words = "%d%%" % percents[id]
		Ink.say(self, words, Rect2(x, size.y - WORDS + 2.0, maxf(wide, 40.0), 18), &"Label", tint)
		x += wide + GAP
