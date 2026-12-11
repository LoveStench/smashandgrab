class_name HulkPicker
extends Control
## The plain three-card hulk picker (Stage 4 plan D6; a placeholder for the
## Stage 7 map screen): each card shows a hulk's name, biomes, size, base
## threat, any quest room it holds and a map of its level. 1, 2 or 3 (or a
## click) chooses; hovering highlights. Code-drawn inside the 960x540 HUD.
## Call open() before adding it to the tree.

signal chosen(index: int)
## Esc: back to the title (Stage 5 step 4).
signal back_requested

const INK := Color("e8e2c8")
const MUTE := Color("a29e95")
const QUEST := Rarity.QUEST_COLOR
const CARD := Color("15171c")
const CARD_EDGE := Color("2c2f38")
const PICK := Color("35d6a9")
const DIM := Color(0.02, 0.02, 0.03, 0.92)
const CARD_SIZE := Vector2(290, 400)
const CARD_GAP := 18.0
const CARD_TOP := 92.0
const MAP_BOX := Vector2(266, 200)
const ACTIONS: Array[StringName] = [&"pick_hulk_1", &"pick_hulk_2", &"pick_hulk_3"]

## Where the choose cue plays (the HUD has no world position).
var cue_at := Vector2.ZERO
var hulks: Array[HulkDef] = []
var _maps: Array[ImageTexture] = []
var _quests: Array[String] = []
var _content: LevelContent
var _hover: int = -1
var _picked: int = -1


func open(offer: Array[HulkDef], content: LevelContent) -> void:
	hulks = offer
	_content = content
	for hulk: HulkDef in hulks:
		var level: GeneratedLevel = LevelGenerator.generate(content, hulk)
		var px: int = maxi(
			1,
			mini(floori(MAP_BOX.x / level.width), floori(MAP_BOX.y / level.height)),
		)
		_maps.append(ImageTexture.create_from_image(LevelMinimap.image(content, level, px)))
		_quests.append(_quest_names(level))


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _quest_names(level: GeneratedLevel) -> String:
	var names := PackedStringArray()
	for quest_id: String in level.quest_rooms:
		names.append(_content.quests[quest_id].name)
	return ", ".join(names)


## Card i's rectangle, centred across the screen.
func card_rect(i: int) -> Rect2:
	var total: float = CARD_SIZE.x * hulks.size() + CARD_GAP * (hulks.size() - 1)
	var left: float = (size.x - total) * 0.5
	return Rect2(Vector2(left + i * (CARD_SIZE.x + CARD_GAP), CARD_TOP), CARD_SIZE)


func card_at(point: Vector2) -> int:
	for i: int in hulks.size():
		if card_rect(i).has_point(point):
			return i
	return -1


func picked() -> int:
	return _picked


## Chooses hulk i (once): plays the cue and emits chosen.
func choose(i: int) -> void:
	if _picked >= 0 or i < 0 or i >= hulks.size():
		return
	_picked = i
	CueBus.play(&"hulk_select", cue_at)
	queue_redraw()
	chosen.emit(i)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var over: int = card_at((event as InputEventMouseMotion).position)
		if over != _hover:
			_hover = over
			queue_redraw()
	elif event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
			choose(card_at(button.position))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		back_requested.emit()
		get_viewport().set_input_as_handled()
		return
	for k: int in ACTIONS.size():
		if event.is_action_pressed(ACTIONS[k]):
			choose(k)
			get_viewport().set_input_as_handled()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), DIM)
	_text(Vector2(size.x * 0.5, 44), "CHOOSE A HULK", 24, INK, true)
	_text(
		Vector2(size.x * 0.5, 68),
		"1, 2 or 3 (or click). Procgen hulks reset every raid.",
		12,
		MUTE,
		true,
	)
	for i: int in hulks.size():
		_draw_card(i)


func _draw_card(i: int) -> void:
	var rect: Rect2 = card_rect(i)
	var lit: bool = i == _hover or i == _picked
	draw_rect(rect, PICK if lit else CARD_EDGE)
	draw_rect(rect.grow(-2), CARD)
	var hulk: HulkDef = hulks[i]
	var x: float = rect.position.x + 12
	var y: float = rect.position.y
	_text(Vector2(x, y + 28), "%d  %s" % [i + 1, hulk.name.to_upper()], 16, INK)
	_text(Vector2(x, y + 50), " + ".join(_biome_names(hulk)), 12, INK)
	_text(
		Vector2(x, y + 68),
		"%d x %d slots   base threat %d" % [hulk.width_slots, hulk.height_slots, hulk.base_threat],
		12,
		MUTE,
	)
	if not _quests[i].is_empty():
		_text(Vector2(x, y + 86), "Quest: " + _quests[i], 12, QUEST)
	_draw_biome_chips(hulk, Vector2(x, y + 98))
	var map: ImageTexture = _maps[i]
	var box := Rect2(Vector2(x, y + 120), MAP_BOX)
	draw_rect(box, LevelMinimap.SPACE)
	draw_texture(map, box.position + (MAP_BOX - map.get_size()) * 0.5)
	_text(
		Vector2(rect.get_center().x, rect.end.y - 40),
		"PRESS %d" % (i + 1),
		14,
		PICK if lit else MUTE,
		true,
	)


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


func _text(at: Vector2, text: String, font_size: int, color: Color, centred: bool = false) -> void:
	var font: Font = ThemeDB.fallback_font
	var pos: Vector2 = at
	if centred:
		pos.x -= font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x * 0.5
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
