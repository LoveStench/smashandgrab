class_name HulkBoard
extends Control
## AVAILABLE HULKS in the LAUNCH BAY (Draft 69): what is out there now, small ones
## first, by name and difficulty, with a mark for a quest and for a hulk full of
## one creature. Only to read: the cannon is where you pick. The clock runs here,
## and when the offer changes while you look, the board changes and says so.

const TOP := 23.0
const STEP := 24.0
const CHIP_WIDE := 86.0
const MARKS_LEFT := 176.0


## One hulk: its name, its marks and its difficulty.
class Line:
	extends Control
	var title: Label
	var quest: Label
	var pest: Label
	var chip: Label


	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE


	func _ready() -> void:
		title = ScreenParts.label(self, "")
		title.position = Vector2(0, 2)
		quest = ScreenParts.chip(self, "Quest", UiStyle.QUEST)
		pest = ScreenParts.chip(self, "", UiStyle.DANGER)
		chip = ScreenParts.chip(self, "", UiStyle.BRAND)
		chip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


	## `pest_name` is the creature it is full of, or "".
	func show_hulk(hulk: HulkDef, has_quest: bool, pest_name: String) -> void:
		title.text = hulk.name
		quest.visible = has_quest
		pest.visible = not pest_name.is_empty()
		pest.text = pest_name
		chip.text = hulk.difficulty.name
		ScreenParts.paint_chip(chip, hulk.difficulty.tint())
		var left: float = MARKS_LEFT
		for mark: Label in [quest, pest]:
			mark.reset_size()
			mark.position = Vector2(left, 2)
			if mark.visible:
				left += mark.get_combined_minimum_size().x + 6.0
		chip.size = Vector2(CHIP_WIDE, 18)
		chip.position = Vector2(size.x - CHIP_WIDE, 2)


	## Nothing on the line touches the next thing (tests).
	func words_apart() -> bool:
		var end: float = title.position.x + title.get_combined_minimum_size().x
		for mark: Label in [quest, pest, chip]:
			if not mark.visible:
				continue
			if mark.position.x < end:
				return false
			end = mark.position.x + mark.get_combined_minimum_size().x
		return end <= size.x


	func text_shown() -> String:
		var words := PackedStringArray()
		for label: Label in [title, quest, pest, chip]:
			if label.visible:
				words.append(label.text)
		return "\n".join(words)


	func _draw() -> void:
		draw_rect(Rect2(0, size.y - 1.0, size.x, 1.0), UiStyle.SEAM)


var desk: LoadUp
var _lines: Array[Line] = []
var _clock: Label
var _second: int = -1


func setup(owner_desk: LoadUp) -> void:
	desk = owner_desk
	ScreenParts.styled(self, "AVAILABLE HULKS", &"TitleS")
	_clock = ScreenParts.label(self, "", UiStyle.MUTE)
	_clock.position.x = size.x - 150.0
	_clock.size.x = 150
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func lines() -> Array[Line]:
	return _lines


func clock_text() -> String:
	return _clock.text


func refresh() -> void:
	var hulks: Array[HulkDef] = desk.screen.hulks()
	while _lines.size() < hulks.size():
		var made := Line.new()
		made.position = Vector2(0, TOP + STEP * _lines.size())
		made.size = Vector2(size.x, STEP)
		add_child(made)
		_lines.append(made)
	for k: int in _lines.size():
		_lines[k].visible = k < hulks.size()
		if k < hulks.size():
			var kinds: Dictionary = desk.screen.content.infestations.kinds
			var pest: InfestationDef = kinds.get(hulks[k].infestation)
			_lines[k].show_hulk(hulks[k], _has_quest(hulks[k]), pest.name if pest != null else "")
	_tick(true)


## A story quest whose item is still out there, in one of this hulk's biomes.
func _has_quest(hulk: HulkDef) -> bool:
	for quest: QuestDef in desk.screen.content.active_quests():
		var held: bool = desk.screen.profile.stash.count_of(quest.item) > 0
		if hulk.has_biome(quest.biome) and not held:
			return true
	return false


func _process(_delta: float) -> void:
	if desk != null and is_visible_in_tree():
		_tick(false)


## Once a second: the clock, and whether the offer is still the same.
func _tick(force: bool) -> void:
	var screen: MothershipScreen = desk.screen
	var now: int = screen.now()
	if now == _second and not force:
		return
	_second = now
	if not force and screen.hulks_moved_on():
		screen.play(&"shop_restock")
		desk.say("New hulks are in.")
		desk.refresh()
		return
	var left: int = OfferRules.small_seconds_left(screen.profile, screen.offer_def, now)
	_clock.text = "new in %s" % HulkReadout.clock(left)
