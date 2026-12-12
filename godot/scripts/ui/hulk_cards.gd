class_name HulkCards
extends Control
## The three hulk cards on the LAUNCH tab (Stage 5 step 5; the hulk picker's
## drawing, moved into the tab and fitted to its pane). Each card shows a
## hulk's name, biomes, size, difficulty, any quest room it holds and a map
## of its level. A click (or Left/Right on the tab) only selects a card
## (Draft 32, D3); the tab's LAUNCH sends you. Code-drawn; a placeholder for
## the Stage 7 map screen. Call open() before it is drawn.

signal selected_changed(index: int)

const INK := Color("e8e2c8")
const MUTE := Color("a29e95")
const QUEST := Rarity.QUEST_COLOR
const CARD := Color("0e1016")
const CARD_EDGE := Color("262a33")
const PICK := Color("35d6a9")
const HOVER := Color("3a5a55")
const CARD_GAP := 12.0
const MAP_HEIGHT := 176.0

var hulks: Array[HulkDef] = []
var selected: int = 0
var _maps: Array[ImageTexture] = []
var _quests: Array[String] = []
var _content: LevelContent
var _hover: int = -1


## Builds each card's map (generates the three levels; call again after a
## quest is handed in, so its room leaves the maps).
func open(offer: Array[HulkDef], content: LevelContent) -> void:
	hulks = offer
	_content = content
	_maps.clear()
	_quests.clear()
	var box: Vector2 = _map_box()
	for hulk: HulkDef in hulks:
		var level: GeneratedLevel = LevelGenerator.generate(content, hulk)
		var px: int = maxi(1, mini(floori(box.x / level.width), floori(box.y / level.height)))
		_maps.append(ImageTexture.create_from_image(LevelMinimap.image(content, level, px)))
		_quests.append(_quest_names(level))
	selected = clampi(selected, 0, maxi(hulks.size() - 1, 0))
	queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(queue_redraw)


## Selects card `index` (clamped); plays nothing (the tab plays the cue).
func select(index: int) -> void:
	if hulks.is_empty():
		return
	var clamped: int = clampi(index, 0, hulks.size() - 1)
	if clamped == selected:
		return
	selected = clamped
	queue_redraw()
	selected_changed.emit(selected)


func card_rect(i: int) -> Rect2:
	var count: int = maxi(hulks.size(), 1)
	var width: float = (size.x - CARD_GAP * (count - 1)) / count
	return Rect2(Vector2(i * (width + CARD_GAP), 0), Vector2(width, size.y))


func card_at(point: Vector2) -> int:
	for i: int in hulks.size():
		if card_rect(i).has_point(point):
			return i
	return -1


func _map_box() -> Vector2:
	var count: int = maxi(hulks.size(), 1)
	var width: float = (maxf(size.x, 600.0) - CARD_GAP * (count - 1)) / count
	return Vector2(width - 20.0, MAP_HEIGHT)


func _quest_names(level: GeneratedLevel) -> String:
	var names := PackedStringArray()
	for quest_id: String in level.quest_rooms:
		names.append(_content.quests[quest_id].name)
	return ", ".join(names)


func _gui_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null:
		var over: int = card_at(motion.position)
		if over != _hover:
			_hover = over
			queue_redraw()
		return
	var button := event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		var at: int = card_at(button.position)
		if at >= 0:
			select(at)
		accept_event()


func _draw() -> void:
	for i: int in hulks.size():
		_draw_card(i)


func _draw_card(i: int) -> void:
	var rect: Rect2 = card_rect(i)
	var edge: Color = PICK if i == selected else (HOVER if i == _hover else CARD_EDGE)
	draw_rect(rect, edge)
	draw_rect(rect.grow(-2), CARD)
	var hulk: HulkDef = hulks[i]
	var x: float = rect.position.x + 10
	var y: float = rect.position.y
	var head: String = ("> " if i == selected else "") + hulk.name.to_upper()
	_text(Vector2(x, y + 24), head, 15, PICK if i == selected else INK)
	_text(Vector2(x, y + 44), " + ".join(_biome_names(hulk)), 12, INK)
	_text(Vector2(x, y + 61), "%d x %d slots" % [hulk.width_slots, hulk.height_slots], 12, MUTE)
	_text(Vector2(x + 90, y + 62), hulk.difficulty.name.to_upper(), 15, hulk.difficulty.tint())
	if not _quests[i].is_empty():
		_text(Vector2(x, y + 78), "Quest: " + _quests[i], 12, QUEST)
	_draw_biome_chips(hulk, Vector2(x, y + 88))
	_text(Vector2(x + 90, y + 98), best_loot(hulk), 12, Rarity.color(hulk.difficulty.top_tier()))
	var map: ImageTexture = _maps[i]
	var box := Rect2(Vector2(x, y + 106), Vector2(rect.size.x - 20, MAP_HEIGHT))
	draw_rect(box, LevelMinimap.SPACE)
	draw_texture(map, (box.position + (box.size - map.get_size()) * 0.5).floor())


## What the card says about this hulk's loot (Draft 41).
static func best_loot(hulk: HulkDef) -> String:
	return "Loot up to " + hulk.difficulty.top_rarity.to_upper()


func _biome_names(hulk: HulkDef) -> PackedStringArray:
	var names := PackedStringArray()
	for id: String in hulk.biomes:
		var biome: BiomeDef = _content.biomes.get(id)
		names.append(biome.name if biome != null else id)
	return names


func _draw_biome_chips(hulk: HulkDef, at: Vector2) -> void:
	for k: int in hulk.biomes.size():
		var biome: BiomeDef = _content.biomes.get(hulk.biomes[k])
		var tint: Color = LevelMinimap.FLOOR * biome.floor_tint if biome != null else MUTE
		draw_rect(Rect2(at + Vector2(k * 22, 0), Vector2(16, 10)), tint)


func _text(at: Vector2, text: String, font_size: int, color: Color) -> void:
	draw_string(ThemeDB.fallback_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
