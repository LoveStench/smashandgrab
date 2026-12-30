class_name HulkBoard
extends Control
## What is out there now, on the LAUNCH BAY: a line for each hulk with its name,
## a quest icon if a quest is there, and how hard it is, in that difficulty's
## colour. Only to read: the cannon is where you pick, and says the rest. When
## the offer changes while you look, the board changes.

const PAD := 6.0
## The width the quest icon takes; its frame is wider, but empty at the sides.
const ICON := 18.0
const APART := 2.0
## A line is as tall as the board allows, and no taller than this.
const TALLEST := 34.0

var desk: LoadUp
var _second: int = -1


func setup(owner_desk: LoadUp) -> void:
	desk = owner_desk


## Each hulk as "Long Vigil Medium bounty" (tests).
func text() -> String:
	var lines := PackedStringArray()
	for hulk: HulkDef in desk.screen.hulks():
		var words: String = "%s %s" % [hulk.name, hulk.difficulty.name]
		lines.append(words + (" bounty" if has_quest(hulk) else ""))
	return "\n".join(lines)


func refresh() -> void:
	queue_redraw()


## A story quest whose item is still out there, in one of this hulk's biomes.
func has_quest(hulk: HulkDef) -> bool:
	for quest: QuestDef in desk.screen.content.active_quests():
		var held: bool = desk.screen.profile.stash.count_of(quest.item) > 0
		if hulk.holds_quest(quest.biome) and not held:
			return true
	return false


func _process(_delta: float) -> void:
	if desk == null or not is_visible_in_tree():
		return
	var screen: MothershipScreen = desk.screen
	if screen.now() == _second:
		return
	_second = screen.now()
	if screen.hulks_moved_on():
		screen.play(&"shop_restock")
		desk.say("New hulks are in")
		desk.refresh()


## Where line `k` of `count` goes on a board of `board` size.
static func row(k: int, count: int, board: Vector2) -> Rect2:
	var step: float = minf(floorf((board.y + APART) / maxi(count, 1)), TALLEST + APART)
	return Rect2(0, k * step, board.x, step - APART)


func _draw() -> void:
	if desk == null:
		return
	var hulks: Array[HulkDef] = desk.screen.hulks()
	for k: int in hulks.size():
		_draw_hulk(hulks[k], row(k, hulks.size(), size))


func _draw_hulk(hulk: HulkDef, box: Rect2) -> void:
	draw_rect(box, UiStyle.WELL)
	var line: Rect2 = box.grow_individual(-PAD, 0, -PAD, 0)
	Ink.say(self, hulk.name, line)
	Ink.say(self, hulk.difficulty.name, line, &"Label", hulk.difficulty.tint(), Ink.RIGHT)
	if has_quest(hulk):
		var x: float = line.position.x + Ink.wide(hulk.name) + ICON * 0.5 + 2.0
		Ink.icon(self, "quest", Vector2(x, line.get_center().y), 2.0)
