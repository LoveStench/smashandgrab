class_name ShipRoom
extends Button
## One of the crew's rooms on the MOTHERSHIP (Draft 69): the department's name in
## its colour, who is in it, what they have for you, the key that opens it, and a
## teal count of what can be finished there now.

const LEFT := 12.0

var _status: Label
var _count: Label
var _accent: Color


## `key` is the number key that opens it.
func setup(npc: NpcDef, npc_id: String, key: int, box: Rect2) -> void:
	focus_mode = Control.FOCUS_NONE
	position = box.position
	size = box.size
	var altar: bool = npc_id == RitualDef.KEEPER
	_accent = UiStyle.WAX if altar else UiStyle.department(npc_id)
	_paint(_accent, 0)
	var about: Array = UiStyle.SIGNS.get(npc_id, [0, "THE ALTAR", ""])
	var sign_name: Label = ScreenParts.styled(self, about[1], &"TitleS")
	sign_name.position = Vector2(LEFT, 9)
	sign_name.add_theme_color_override("font_color", _accent)
	var title: String = npc.name.to_upper().trim_prefix("CHIEF ")
	ScreenParts.styled(self, title, &"TitleS").position = Vector2(LEFT, 29)
	_status = ScreenParts.label(self, "", UiStyle.MUTE)
	_status.position = Vector2(LEFT, 50)
	ScreenParts.label(self, "[%d]" % key, UiStyle.MUTE).position = Vector2(LEFT, 68)
	_count = count_chip(self)
	_count.position = Vector2(size.x - 28, 10)


## The teal number: how many things can be finished now.
static func count_chip(parent: Node) -> Label:
	var made: Label = ScreenParts.chip(parent, "", UiStyle.QUEST)
	made.custom_minimum_size = Vector2(20, 20)
	made.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	made.hide()
	return made


## A plate with the accent along its top, or all round it.
func _paint(edge: Color, round_width: int) -> void:
	for state: String in ["normal", "hover", "pressed"]:
		var box := StyleBoxFlat.new()
		box.anti_aliasing = false
		box.bg_color = UiStyle.PLATE if state == "normal" else UiStyle.PLATE_HOVER
		box.border_color = edge
		box.set_border_width_all(round_width)
		box.border_width_top = 4
		add_theme_stylebox_override(state, box)


## What the room says. `first_stop` marks where a new player should go.
func show_news(news: CrewNews, npc_id: String, epic: bool, first_stop: bool) -> void:
	var words: String = news.progress_words(npc_id)
	var colour: Color = UiStyle.MUTE
	if epic:
		words = "Epic in stock"
		colour = Rarity.color(Rarity.EPIC)
	if news.has_offer(npc_id):
		words = "Has work for you"
		colour = UiStyle.PAPER
	if news.to_learn(npc_id) > 0:
		words = "Blueprint to learn"
		colour = UiStyle.BRAND
	if news.can_buy(npc_id):
		words = "Upgrade ready"
		colour = UiStyle.BRAND
	if news.can_hand_in(npc_id) or first_stop:
		words = "Has a job for you" if first_stop else "Hand in ready"
		colour = UiStyle.QUEST
	_paint(UiStyle.QUEST if first_stop else _accent, 3 if first_stop else 0)
	show_status(words, colour, news.count(npc_id))


func show_status(words: String, colour: Color, count: int) -> void:
	_status.text = words
	_status.add_theme_color_override("font_color", colour)
	_count.visible = count > 0
	_count.text = str(count)


func status() -> String:
	return _status.text


func count() -> int:
	return int(_count.text) if _count.visible else 0
