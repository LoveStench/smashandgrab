class_name HulkBoard
extends Control
## What is out there now, on the LAUNCH BAY (Drafts 69 and 70): each hulk's name
## and difficulty in five pips, a red mark if one creature has the run of it and a
## teal one if a quest is there. Only to read: the cannon is where you pick. When
## the offer changes while you look, the board changes.

const PAD := 14.0
const PIPS := 5
const PIP := 8.0

var desk: LoadUp
var _second: int = -1


func setup(owner_desk: LoadUp) -> void:
	desk = owner_desk


## Each hulk as "Long Vigil 2 quest full" (tests).
func text() -> String:
	var lines := PackedStringArray()
	for hulk: HulkDef in desk.screen.hulks():
		var words: String = "%s %d" % [hulk.name, pips(hulk)]
		words += " quest" if has_quest(hulk) else ""
		lines.append(words + (" full" if is_full(hulk) else ""))
	return "\n".join(lines)


func refresh() -> void:
	queue_redraw()


## How hard it is out of five: its place among the difficulties.
func pips(hulk: HulkDef) -> int:
	var harder: int = 0
	for each: DifficultyDef in desk.screen.content.difficulties:
		harder += 1 if each.danger <= hulk.difficulty.danger else 0
	return clampi(harder, 1, PIPS)


func is_full(hulk: HulkDef) -> bool:
	return desk.screen.content.infestations.kinds.has(hulk.infestation)


## A story quest whose item is still out there, in one of this hulk's biomes.
func has_quest(hulk: HulkDef) -> bool:
	for quest: QuestDef in desk.screen.content.active_quests():
		var held: bool = desk.screen.profile.stash.count_of(quest.item) > 0
		if hulk.has_biome(quest.biome) and not held:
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


func _draw() -> void:
	if desk == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), UiStyle.PLATE)
	var hulks: Array[HulkDef] = desk.screen.hulks()
	var step: float = (size.y - 16.0) / maxi(hulks.size(), 1)
	for k: int in hulks.size():
		_draw_line(hulks[k], Rect2(PAD, 8.0 + step * k, size.x - PAD * 2.0, step))


func _draw_line(hulk: HulkDef, box: Rect2) -> void:
	var y: float = roundf(box.get_center().y - PIP * 0.5)
	var x: float = box.end.x - PIPS * (PIP + 2.0) + 2.0
	var tint: Color = hulk.difficulty.tint()
	var on: int = pips(hulk)
	for k: int in PIPS:
		draw_rect(Rect2(x + k * (PIP + 2.0), y, PIP, PIP), tint if k < on else UiStyle.SEAM)
	x -= 6.0
	if is_full(hulk):
		x -= PIP + 4.0
		draw_rect(Rect2(x, y, PIP, PIP), UiStyle.DANGER)
	if has_quest(hulk):
		x -= PIP + 4.0
		draw_rect(Rect2(x, y, PIP, PIP), UiStyle.QUEST)
	var room := Rect2(box.position, Vector2(x - box.position.x - 4.0, box.size.y))
	Ink.say(self, hulk.name, room)
