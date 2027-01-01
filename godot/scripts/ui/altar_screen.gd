class_name AltarScreen
extends Control
## The altar (Drafts 59 and 70), over the mothership and under its header. MINOR
## replaces one small hulk; MAJOR (DEEPEN after the fourth) replaces all three
## and changes the save for good. Once hearts drop, a MINOR can also be HUNTED: it
## takes hearts and calls a hulk with the Scorpion on it. Both show their exact odds first. Parts come
## from the stash: click one to lay it, click it in the pentagram to lift it.
## A Minor with a rare part in it asks for a second press; a Major is held.
## Nothing of the company is in here but the header: stone, wax and blood.
## Rules: AltarState and RitualRules. Esc closes.

signal closed
## The hulk Umbra asked for has come, and there has been time to read its name.
signal called

const HOLD_SECONDS := 1.6
## From the ritual to the cannon.
const GO_SECONDS := 1.6
const LEANS := {
	"CALMER": RitualRules.CALMER,
	"ANY": RitualRules.ANY,
	"NASTIER": RitualRules.NASTIER,
	"HUNTED": RitualRules.HUNTED,
}
const LEFT := 448.0
const WIDE := 488.0
const GAP := 8.0
const HULKS_Y := 136.0
const HULK := Vector2(157, 96)
const LEANS_Y := 252.0
const LEAN_TALL := 48.0
const ODDS := Rect2(LEFT, 330, WIDE, 42)
const ODDS_BEFORE := Rect2(LEFT, 214, WIDE, 34)
const ODDS_AFTER := Rect2(LEFT, 272, WIDE, 42)
const TRAY := Vector2(LEFT, 436)
const CELL := 48.0
const CELL_STEP := 54.0
## With more kinds than fit one row, the cells shrink to make two.
const SMALL_CELL := 40.0
const SMALL_STEP := 44.0
const ONE_ROW := 9
const PIPS := 5

var screen: MothershipScreen
var state := AltarState.new()
var _asked: bool = false
var _holding: bool = false
var _charge: float = 0.0
var _go_in: float = 0.0
var _news: String = ""
var _hulks: Array[FaceButton] = []
var _leans: Array[FaceButton] = []
var _cells: Array[FaceButton] = []
var _held: Array[ItemDef] = []
var _odds := OddsBar.new()
var _before := OddsBar.new()
## What a MAJOR says, drawn over the stone.
var _page := Control.new()
var _fill: Button
var _clear: Button

@onready var _view: AltarView = $View
@onready var _do: Button = $Do
@onready var _message: Label = $Message
@onready var _minor: Button = $Modes/Minor
@onready var _major: Button = $Modes/Major


func open(owner_screen: MothershipScreen) -> void:
	screen = owner_screen
	state.profile = screen.profile
	state.def = screen.ritual_def
	state.catalog = screen.catalog
	state.progression = screen.progression
	state.biomes = screen.content.implemented_biomes()
	state.discount = screen.upgrades.count("minor_discount")


func _ready() -> void:
	_view.catalog = state.catalog
	_view.slot_clicked.connect(lift)
	_minor.pressed.connect(show_mode.bind(AltarState.Mode.MINOR))
	_major.pressed.connect(show_mode.bind(AltarState.Mode.MAJOR))
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_build()
	_do.button_down.connect(_on_do_down)
	_do.button_up.connect(_let_go)
	for button: Node in find_children("*", "Button", true, false):
		(button as Button).focus_mode = Control.FOCUS_NONE
	refresh()


func _build() -> void:
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.draw.connect(_draw_major)
	add_child(_page)
	for k: int in small_hulks().size():
		var box := Rect2(Vector2(LEFT + (HULK.x + GAP) * k, HULKS_Y), HULK)
		_hulks.append(FaceButton.make(self, box, pick_hulk.bind(k), _draw_hulk.bind(k)))
	for k: int in LEANS.size():
		var lean: int = LEANS.values()[k]
		_leans.append(FaceButton.make(self, Rect2(), pick_lean.bind(lean), _draw_lean.bind(k)))
	for bar: OddsBar in [_before, _odds]:
		add_child(bar)
	_before.position = ODDS_BEFORE.position
	_before.size = ODDS_BEFORE.size
	_before.modulate.a = 0.6
	_fill = ScreenParts.button(self, "FILL", fill, &"StoneTab")
	_clear = ScreenParts.button(self, "CLEAR", clear_slots, &"StoneTab")
	_fill.position = Vector2(LEFT + WIDE - 168, 396)
	_clear.position = Vector2(LEFT + WIDE - 80, 396)
	for button: Button in [_fill, _clear]:
		button.size = Vector2(80, 30)


func _process(delta: float) -> void:
	if _go_in > 0.0:
		_go_in -= delta
		if _go_in <= 0.0:
			called.emit()
			return
	if _holding:
		advance_hold(delta)


func close() -> void:
	_let_go()
	closed.emit()


func show_mode(mode: AltarState.Mode) -> void:
	state.set_mode(mode)
	_quiet()
	screen.play(&"ui_select")
	refresh()


func pick_hulk(index: int) -> void:
	state.hulk = index
	_quiet()
	screen.play(&"ui_select")
	refresh()


func pick_lean(lean: int) -> void:
	state.set_lean(lean)
	_quiet()
	screen.play(&"ui_select")
	refresh()


## Whether FILL would lay anything.
func can_fill() -> bool:
	return not _fill.disabled and not state.held().is_empty()


## The stone with the pentagram on it, on the screen.
func slab() -> Rect2:
	return _view.get_global_rect()


func lay(item_id: String) -> void:
	var done: bool = state.lay(item_id)
	screen.play(&"altar_place" if done else &"kit_deny")
	_quiet()
	refresh()


func lift(slot: int) -> void:
	if state.lift(slot):
		screen.play(&"ui_select")
	_quiet()
	refresh()


func fill() -> void:
	screen.play(&"altar_place" if state.fill() > 0 else &"kit_deny")
	_quiet()
	refresh()


func clear_slots() -> void:
	state.laid.clear()
	screen.play(&"ui_select")
	_quiet()
	refresh()


## Any change takes back a warning and the last result.
func _quiet() -> void:
	_asked = false
	_news = ""


func _on_do_down() -> void:
	if state.mode == AltarState.Mode.MINOR:
		press_minor()
	elif state.is_full():
		_holding = true
		screen.play(&"altar_charge")


## Once, or twice if a rare part is about to burn.
func press_minor() -> void:
	if state.is_full() and state.burns_rare() and not _asked:
		_asked = true
		_news = "The next Major needs that" if state.burns_next() else "That burns a rare part"
		screen.play(&"kit_deny")
		refresh()
		return
	_perform(&"ritual_minor")


func advance_hold(delta: float) -> void:
	_charge = minf(_charge + delta / HOLD_SECONDS, 1.0)
	_view.charge = _charge
	if _charge >= 1.0:
		_holding = false
		_charge = 0.0
		_view.charge = 0.0
		_perform(&"ritual_deepen" if state.is_deep() else &"ritual_major")


func _let_go() -> void:
	if _holding:
		screen.play(&"altar_release")
	_holding = false
	_charge = 0.0
	_view.charge = 0.0


func _perform(cue: StringName) -> void:
	OfferRules.advance(screen.profile, screen.offer_def, screen.now())
	var reward: String = str(state.def.deepening_at(state.next_level()).get("reward", ""))
	var minor: bool = state.mode == AltarState.Mode.MINOR
	if not state.perform():
		screen.play(&"kit_deny")
		return
	_asked = false
	_view.flash = 1.0
	screen.play(cue)
	screen.changed(true)
	_news = _result(minor, reward)
	if RitualMission.held(screen.profile) >= 0:
		_go_in = GO_SECONDS
	refresh()


func _result(minor: bool, reward: String) -> String:
	var hulks: Array[HulkDef] = small_hulks()
	if minor:
		var came: HulkDef = hulks[state.hulk]
		var hunted: String = ", hunted" if state.is_hunt() else ""
		return "It called %s: %s%s" % [came.name, came.difficulty.name, hunted]
	var names := PackedStringArray()
	for hulk: HulkDef in hulks:
		names.append("%s (%s)" % [hulk.name, hulk.difficulty.name])
	var out: String = "They came: %s" % ", ".join(names)
	if not reward.is_empty():
		out = "It left you the %s. %s" % [screen.catalog.item(reward).name, out]
	return out


func small_hulks() -> Array[HulkDef]:
	var hulks: Array[HulkDef] = screen.offer_source.call()
	return hulks.slice(1, 1 + HulkSet.COUNT)


func message_text() -> String:
	return _message.text


## What the right side says, for tests.
func body_text() -> String:
	var out := PackedStringArray()
	if state.mode == AltarState.Mode.MINOR:
		for hulk: HulkDef in small_hulks():
			out.append(hulk.name)
	elif not state.is_finished():
		out.append("%d > %d" % [state.profile.ritual_level, state.next_level()])
		if state.is_deep():
			out.append(_deepening_words())
		else:
			out.append(_before.text())
	out.append(_odds.text())
	return "\n".join(out)


func part_button(item_id: String) -> FaceButton:
	for k: int in _held.size():
		if _held[k].id == item_id:
			return _cells[k]
	return null


func hulk_button(k: int) -> Button:
	return _hulks[k]


func lean_button(k: int) -> Button:
	return _leans[k]


func do_button() -> Button:
	return _do


func mode_button(mode: AltarState.Mode) -> Button:
	return _minor if mode == AltarState.Mode.MINOR else _major


func refresh() -> void:
	var minor: bool = state.mode == AltarState.Mode.MINOR
	_minor.set_pressed_no_signal(minor)
	_major.set_pressed_no_signal(not minor)
	var ended: bool = not minor and state.is_finished()
	_view.slots = 0 if ended else state.cost()
	_view.laid = state.laid
	_view.depth = maxi(state.next_level() - state.def.last_major(), 0)
	for button: FaceButton in _hulks:
		button.visible = minor
		button.queue_redraw()
	_refresh_leans(minor)
	_refresh_odds(minor, ended)
	_refresh_parts(ended)
	_do.disabled = not state.is_full()
	_do.visible = not ended
	_do.text = "HOLD"
	if minor:
		_do.text = "PRESS AGAIN" if _asked else "MINOR RITUAL"
	_message.text = _news
	if _news.is_empty() and not state.is_taught(state.mode):
		_message.text = "Mother Umbra has a bounty for you first"
	_page.queue_redraw()


## The hunt is not there until hearts drop; then the four share the row.
func _refresh_leans(minor: bool) -> void:
	var shown: int = LEANS.size() if state.can_hunt() else LEANS.size() - 1
	var wide: float = floorf((WIDE - GAP * (shown - 1)) / shown)
	for k: int in _leans.size():
		_leans[k].visible = minor and k < shown
		_leans[k].position = Vector2(LEFT + (wide + GAP) * k, LEANS_Y)
		_leans[k].size = Vector2(wide, LEAN_TALL)
		_leans[k].queue_redraw()


func _refresh_odds(minor: bool, ended: bool) -> void:
	_odds.visible = minor or not (ended or state.is_deep())
	_before.visible = _odds.visible and not minor
	var box: Rect2 = ODDS if minor else ODDS_AFTER
	_odds.position = box.position
	_odds.size = box.size
	_odds.show_odds(state.odds() if _odds.visible else { }, screen.content.difficulties)
	var now: Dictionary = state.def.odds_at(state.profile.ritual_level)
	_before.show_odds(now if _before.visible else { }, screen.content.difficulties)


func _refresh_parts(ended: bool) -> void:
	_held = state.held()
	while _cells.size() < _held.size():
		var k: int = _cells.size()
		_cells.append(FaceButton.make(self, Rect2(), _lay_cell.bind(k), _draw_part.bind(k)))
	var small: bool = _held.size() > ONE_ROW
	var step: float = SMALL_STEP if small else CELL_STEP
	var columns: int = floori((WIDE + step - SMALL_CELL) / step) if small else ONE_ROW
	for k: int in _cells.size():
		_cells[k].visible = k < _held.size()
		_cells[k].position = TRAY + Vector2(k % columns, k / columns) * step
		_cells[k].size = Vector2.ONE * (SMALL_CELL if small else CELL)
		_cells[k].queue_redraw()
	_fill.disabled = ended or state.is_full() or not state.is_taught(state.mode)
	_clear.disabled = state.laid.is_empty()


func _lay_cell(k: int) -> void:
	lay(_held[k].id)


func _difficulty(id: String) -> DifficultyDef:
	return DifficultyDef.find(screen.content.difficulties, id)

# --- Drawing ---


## A block of stone, blood red while it is the one picked.
func _stone(it: FaceButton, on: bool) -> void:
	var plain: Color = UiStyle.STONE.lightened(0.08) if it.is_hovered() else UiStyle.STONE
	it.draw_rect(it.area(), UiStyle.BLOOD if on else plain)
	Ink.edge(it, it.area(), UiStyle.WAX if on else UiStyle.STONE_EDGE)


func _draw_hulk(it: FaceButton, k: int) -> void:
	var hulk: HulkDef = small_hulks()[k]
	_stone(it, state.hulk == k)
	Ink.wrap(it, hulk.name.to_upper(), Rect2(14, 12, HULK.x - 28, 42), &"TitleS")
	var on: int = _pips(hulk)
	for pip: int in PIPS:
		var tint: Color = UiStyle.DANGER if pip < on else UiStyle.STONE_EDGE
		it.draw_rect(Rect2(14 + 15 * pip, 70, 12, 12), tint)


## How hard a hulk is, out of PIPS: its place among the difficulties.
func _pips(hulk: HulkDef) -> int:
	var on: int = 0
	for each: DifficultyDef in screen.content.difficulties:
		on += 1 if each.danger <= hulk.difficulty.danger else 0
	return clampi(on, 1, PIPS)


func _draw_lean(it: FaceButton, k: int) -> void:
	_stone(it, state.lean == int(LEANS.values()[k]))
	var hunt: bool = LEANS.values()[k] == RitualRules.HUNTED
	var ink: Color = UiStyle.BLOOD_TEXT if hunt and state.lean != RitualRules.HUNTED else UiStyle.PAPER
	Ink.say(it, LEANS.keys()[k], it.area(), &"TitleS", ink, Ink.CENTRE)


func _draw_part(it: FaceButton, k: int) -> void:
	if k >= _held.size():
		return
	var item: ItemDef = _held[k]
	var left: int = state.left_of(item.id)
	var alpha: float = 1.0 if state.fits(item) and left > 0 else 0.35
	it.draw_rect(it.area(), UiStyle.STONE)
	Ink.item(it, item, state.catalog, it.size * 0.5, 2.0, alpha)
	var words: String = str(left)
	var tab := Rect2(it.size.x - Ink.wide(words) - 6, it.size.y - 14, Ink.wide(words) + 6, 14)
	it.draw_rect(tab, UiStyle.VAULT)
	Ink.say(it, words, tab, &"Label", UiStyle.PAPER, Ink.CENTRE)
	if it.is_hovered():
		Ink.edge(it, it.area(), Rarity.color(item.tier))


## The level it takes you to, that it is for good, and what changes.
func _draw_major() -> void:
	if state.mode == AltarState.Mode.MINOR:
		return
	if state.is_finished():
		var words := Rect2(LEFT, HULKS_Y, WIDE, 60)
		Ink.say(_page, "There is nothing left to call", words, &"LargeText", UiStyle.WAX)
		return
	var x: float = LEFT
	var steps := {
		str(state.profile.ritual_level): UiStyle.WAX,
		">": UiStyle.DANGER,
		str(state.next_level()): UiStyle.PAPER,
	}
	for words: String in steps:
		Ink.say(_page, words, Rect2(x, HULKS_Y, 60, 60), &"LargeText", steps[words], Ink.LEFT, 54)
		x += Ink.wide(words, &"LargeText", 54) + 18.0
	var tag := Rect2(LEFT + WIDE - 160, HULKS_Y + 12, 160, 36)
	_page.draw_rect(tag, UiStyle.DANGER)
	Ink.say(_page, "PERMANENT", tag, &"TitleM", Color.WHITE, Ink.CENTRE)
	if state.is_deep():
		_draw_deepening()
	var sure: DifficultyDef = _difficulty(state.def.guarantee_at(state.next_level()))
	_page.draw_rect(Rect2(LEFT, 345, 12, 12), sure.tint())
	Ink.say(_page, "1 x %s for sure" % sure.name, Rect2(LEFT + 20, 340, 300, 22))


func _deepening_words() -> String:
	var deepening: Dictionary = state.def.deepening_at(state.next_level())
	var loot: float = float(deepening["changes"]["good_luck"].get("loot_amount", 1.0))
	return "%s\nLoot +%d%%" % [deepening["text"], roundi((loot - 1.0) * 100.0)]


func _draw_deepening() -> void:
	var words: PackedStringArray = _deepening_words().split("\n")
	Ink.wrap(_page, words[0], Rect2(LEFT, 208, WIDE, 20), &"Label", UiStyle.BLOOD_TEXT)
	Ink.say(_page, words[1], Rect2(LEFT, 228, WIDE, 20))
	var deepening: Dictionary = state.def.deepening_at(state.next_level())
	var reward: ItemDef = screen.catalog.item(str(deepening["reward"]))
	_page.draw_rect(Rect2(LEFT, 254, WIDE, 76), UiStyle.STONE)
	Ink.item(_page, reward, screen.catalog, Vector2(LEFT + 40, 292), 3.0)
	Ink.say(_page, reward.name, Rect2(LEFT + 82, 260, 390, 28), &"LargeText")
	var about: String = screen.catalog.mod(reward.id).text
	Ink.wrap(_page, about, Rect2(LEFT + 82, 288, 390, 36), &"Label", UiStyle.WAX)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()
