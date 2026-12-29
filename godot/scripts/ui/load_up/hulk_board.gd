class_name HulkBoard
extends Control
## What is out there now, on the LAUNCH BAY (Drafts 69, 70 and 84): a picture of
## each hulk, the one the cannon shows, with its name and difficulty in five pips, a red mark if one creature has the run of it and a
## teal one if a quest is there. Only to read: the cannon is where you pick. When
## the offer changes while you look, the board changes.

const PIPS := 5
const PIP := 5.0
const MARK := 7.0
const PAD := 5.0
const LINE := 16.0
## Two by two. A name too long for its tile takes two lines.
const TILES: Array[Rect2] = [
	Rect2(0, 0, 132, 70),
	Rect2(134, 0, 120, 70),
	Rect2(0, 72, 132, 70),
	Rect2(134, 72, 120, 70),
]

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


## Which small picture is this hulk's: they lie in the order of the looks' ids.
func frame_of(hulk: HulkDef) -> int:
	var looks: Array[HulkLook] = desk.screen.content.looks
	var ids := PackedStringArray()
	for look: HulkLook in looks:
		ids.append(look.id)
	ids.sort()
	var look: HulkLook = HulkLook.of(hulk, looks)
	return ids.find(look.id) if look != null else 0


func _draw() -> void:
	if desk == null:
		return
	var hulks: Array[HulkDef] = desk.screen.hulks()
	for k: int in mini(hulks.size(), TILES.size()):
		_draw_hulk(hulks[k], TILES[k])


func _draw_hulk(hulk: HulkDef, box: Rect2) -> void:
	draw_rect(box, UiStyle.WELL)
	var from: Rect2 = TitleBackdrop.hulk_region(frame_of(hulk))
	# The middle of the picture, as wide as the tile.
	var wide: float = minf(box.size.x, from.size.x)
	from = Rect2(from.position.x + floorf((from.size.x - wide) * 0.5), 0, wide, from.size.y)
	var at: Vector2 = box.position + Vector2(floorf((box.size.x - wide) * 0.5), -4)
	draw_texture_rect_region(TitleBackdrop.HULKS, Rect2(at, from.size), from)
	var x: float = box.end.x - PAD - PIPS * (PIP + 2.0) + 2.0
	var on: int = pips(hulk)
	for k: int in PIPS:
		var pip := Rect2(x + k * (PIP + 2.0), box.position.y + PAD, PIP, PIP)
		draw_rect(pip.grow(1.0), UiStyle.SHADOW)
		draw_rect(pip, hulk.difficulty.tint() if k < on else UiStyle.SEAM)
	x = box.position.x + PAD
	for mark: Color in _marks(hulk):
		draw_rect(Rect2(x, box.position.y + PAD, MARK, MARK), mark)
		x += MARK + 4.0
	var lines: PackedStringArray = name_lines(hulk.name, box.size.x - 5.0)
	for k: int in lines.size():
		var y: float = box.size.y - 2.0 - LINE * (lines.size() - k)
		var line := Rect2(box.position + Vector2(4, y), Vector2(box.size.x - 5, LINE))
		Ink.say(
			self,
			lines[k],
			Rect2(line.position + Vector2.ONE, line.size),
			&"Label",
			UiStyle.INK,
		)
		Ink.say(self, lines[k], line)


## The name on one line, or broken at the last space that fits `wide`.
static func name_lines(words: String, wide: float) -> PackedStringArray:
	var font: Font = UiStyle.font(&"Label")
	var tall: int = Ink.size_of(&"Label")
	var at: int = words.length()
	while at > 0 and font.get_string_size(words.left(at), 0, -1, tall).x > wide:
		at = words.rfind(" ", at - 1)
	if at <= 0 or at == words.length():
		return PackedStringArray([words])
	return PackedStringArray([words.left(at), words.substr(at + 1)])


func _marks(hulk: HulkDef) -> Array[Color]:
	var found: Array[Color] = []
	if is_full(hulk):
		found.append(UiStyle.DANGER)
	if has_quest(hulk):
		found.append(UiStyle.QUEST)
	return found
