class_name AltarScreen
extends Control
## The altar (Draft 59), opened from LOAD UP and from Mother Umbra over the mothership. MINOR
## replaces one small hulk; MAJOR (DEEPEN after the fourth) replaces all three
## and changes the save for good. Both show their exact odds first. Parts come
## from the stash: click one to lay it, click it in the pentagram to lift it.
## A Minor with a rare part in it asks for a second press; a Major is held.
## Nothing of the company is in here: no yellow, no sign, no joke.
## Rules: AltarState and RitualRules. Esc closes.

signal closed

const HOLD_SECONDS := 1.6
const LEANS := {
	"Calmer": RitualRules.CALMER,
	"Any": RitualRules.ANY,
	"Nastier": RitualRules.NASTIER,
}

var screen: MothershipScreen
var state := AltarState.new()
var _asked: bool = false
var _holding: bool = false
var _charge: float = 0.0
var _news: String = ""
## The title as the rules write it; it is shown in small letters, because
## blackletter capitals can't be read.
var _title_words: String = ""

@onready var _title: Label = $Title
@onready var _view: AltarView = $View
@onready var _do: Button = $Do
@onready var _message: Label = $Message
@onready var _minor: Button = $Modes/Minor
@onready var _major: Button = $Modes/Major
@onready var _body: VBoxContainer = $Body
@onready var _parts: HFlowContainer = $Parts
@onready var _parts_head: Label = $PartsHead/Label
@onready var _fill: Button = $PartsHead/Fill
@onready var _clear: Button = $PartsHead/Clear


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
	_fill.pressed.connect(fill)
	_clear.pressed.connect(clear_slots)
	_do.button_down.connect(_on_do_down)
	_do.button_up.connect(_let_go)
	$Back.pressed.connect(close)
	for button: Node in find_children("*", "Button", true, false):
		(button as Button).focus_mode = Control.FOCUS_NONE
	refresh()


func _process(delta: float) -> void:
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
	state.lean = lean
	_quiet()
	screen.play(&"ui_select")
	refresh()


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
		_news = "That burns a rare part a Major ritual could use. Press again to do it."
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
	refresh()


func _result(minor: bool, reward: String) -> String:
	var hulks: Array[HulkDef] = small_hulks()
	if minor:
		var came: HulkDef = hulks[state.hulk]
		return "It called %s: %s." % [came.name, came.difficulty.name]
	var names := PackedStringArray()
	for hulk: HulkDef in hulks:
		names.append("%s (%s)" % [hulk.name, hulk.difficulty.name])
	var out: String = "They came: %s." % ", ".join(names)
	if not reward.is_empty():
		out += " It left you the %s, and showed you how to make another." % (
			screen.catalog.item(reward).name
		)
	return out + " The shops have new stock."


func small_hulks() -> Array[HulkDef]:
	var hulks: Array[HulkDef] = screen.offer_source.call()
	return hulks.slice(1)


func message_text() -> String:
	return _message.text


func body_text() -> String:
	var out := PackedStringArray()
	for label: Node in _body.find_children("*", "Label", true, false):
		out.append((label as Label).text)
	for button: Node in _body.find_children("*", "Button", true, false):
		out.append((button as Button).text)
	return "\n".join(out)


func title_text() -> String:
	return _title_words


func do_button() -> Button:
	return _do


func mode_button(mode: AltarState.Mode) -> Button:
	return _minor if mode == AltarState.Mode.MINOR else _major


func refresh() -> void:
	var deep: bool = state.is_deep()
	var minor: bool = state.mode == AltarState.Mode.MINOR
	_title_words = state.def.title(state.profile.ritual_level)
	_title.text = _title_words.capitalize()
	_minor.set_pressed_no_signal(minor)
	_major.set_pressed_no_signal(not minor)
	_major.text = "DEEPENING" if deep else "MAJOR"
	var ended: bool = not minor and state.is_finished()
	_view.slots = 0 if ended else state.cost()
	_view.laid = state.laid
	_view.depth = maxi(state.next_level() - state.def.last_major(), 0)
	ScreenParts.clear(_body)
	if minor:
		_minor_body()
	else:
		_major_body()
	_refresh_parts()
	_refresh_do(minor, deep)
	_message.text = _news if not _news.is_empty() else _hint()


func _refresh_do(minor: bool, deep: bool) -> void:
	_do.disabled = not state.is_full()
	_do.text = "HOLD TO DEEPEN" if deep else "HOLD FOR THE MAJOR RITUAL"
	if minor:
		_do.text = "PRESS AGAIN TO BURN IT" if _asked else "DO THE MINOR RITUAL"


func _hint() -> String:
	if state.mode == AltarState.Mode.MAJOR and state.is_finished():
		return ""
	if not state.is_taught(state.mode):
		return "Mother Umbra has not opened this to you yet. Her quests are on CREW."
	var short: int = state.cost() - state.laid.size()
	if short <= 0:
		return "Everything is in its place."
	return "Lay down %d more." % short


## MINOR: which hulk, which way it leans, and the odds.
func _minor_body() -> void:
	var head: HBoxContainer = ScreenParts.row(_body)
	ScreenParts.label(head, "1. WHICH HULK GOES")
	ScreenParts.label(head, "Its clock does not restart.", UiStyle.WAX)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 2)
	_body.add_child(rows)
	var hulks: Array[HulkDef] = small_hulks()
	for k: int in hulks.size():
		_hulk_button(rows, hulks[k], k)
	ScreenParts.label(_body, "2. WHAT YOU WANT INSTEAD")
	var leans: HBoxContainer = ScreenParts.row(_body)
	for word: String in LEANS:
		var button: Button = ScreenParts.button(
			leans,
			word,
			pick_lean.bind(LEANS[word]),
			&"StoneTab",
		)
		button.toggle_mode = true
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.set_pressed_no_signal(state.lean == LEANS[word])
	_odds("WHAT MAY COME", state.odds())


## One hulk to a line, so the longest names and three biomes fit.
func _hulk_button(rows: VBoxContainer, hulk: HulkDef, index: int) -> void:
	var biomes: PackedStringArray = HulkReadout.biome_names(hulk, screen.content)
	var words: String = "%s, %s: %s" % [hulk.name, hulk.difficulty.name, ", ".join(biomes)]
	var button: Button = ScreenParts.button(rows, words, pick_hulk.bind(index), &"StoneTab")
	button.toggle_mode = true
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.set_pressed_no_signal(state.hulk == index)


## MAJOR and DEEPENING: exactly what changes, for good.
func _major_body() -> void:
	if state.is_finished():
		ScreenParts.label(
			_body,
			"There is nothing under this. It has called everything it can call, and it is still hungry.",
			UiStyle.WAX,
			true,
		)
		return
	var next: int = state.next_level()
	ScreenParts.styled(_body, state.def.title(next).capitalize(), &"StoneLarge")
	if state.is_deep():
		_deepening_body(next)
	else:
		_odds("SMALL HULKS NOW", state.def.odds_at(next - 1))
		_odds("SMALL HULKS FROM NOW ON", state.odds())
	ScreenParts.label(
		_body,
		"Three new small hulks, one of them at %s difficulty. This is for good: it never goes back down."
		% _difficulty_name(state.def.guarantee_at(next)),
		UiStyle.PAPER,
		true,
	)


func _deepening_body(next: int) -> void:
	var deepening: Dictionary = state.def.deepening_at(next)
	var where := PackedStringArray()
	for id: String in deepening["changes"]:
		if (deepening["changes"][id] as Dictionary).size() > 1:
			where.append(_difficulty_name(id))
	ScreenParts.label(_body, str(deepening["text"]), UiStyle.BLOOD_TEXT, true)
	ScreenParts.label(
		_body,
		"On %s hulks. Hard and below stay as they are." % " and ".join(where),
		UiStyle.WAX,
	)
	var loot: float = float(deepening["changes"]["good_luck"].get("loot_amount", 1.0))
	ScreenParts.label(
		_body,
		"Loot on Extreme and Good Luck!: +%d%%" % roundi((loot - 1.0) * 100.0),
		UiStyle.PAPER,
	)
	var reward: ItemDef = screen.catalog.item(str(deepening["reward"]))
	var box: VBoxContainer = ScreenParts.card(_body, Rarity.color(reward.tier), UiStyle.STONE)
	ScreenParts.label(box, reward.name.to_upper())
	ScreenParts.label(box, screen.catalog.mod(reward.id).text, UiStyle.PAPER, true)
	ScreenParts.label(box, "Yours now, with its blueprint. Nothing else gives it.", UiStyle.WAX)


func _odds(title: String, odds: Dictionary) -> void:
	ScreenParts.label(_body, title, UiStyle.WAX)
	var bar := OddsBar.new()
	_body.add_child(bar)
	bar.show_odds(odds, screen.content.difficulties)


func _difficulty_name(id: String) -> String:
	return DifficultyDef.find(screen.content.difficulties, id).name


func _refresh_parts() -> void:
	ScreenParts.clear(_parts)
	_parts_head.text = _price()
	var held: Array[ItemDef] = state.held()
	for item: ItemDef in held:
		_part_button(item)
	if held.is_empty():
		ScreenParts \
				.label(_parts, "No monster parts in your stash. Nests drop them, and now and then something big.", UiStyle.WAX, true) \
				.custom_minimum_size \
				.x = _parts.size.x
	var ended: bool = state.mode == AltarState.Mode.MAJOR and state.is_finished()
	_fill.disabled = ended or state.is_full() or not state.is_taught(state.mode)
	_clear.disabled = state.laid.is_empty()


func _price() -> String:
	if state.mode == AltarState.Mode.MINOR:
		return "3. LAY DOWN %d MONSTER PARTS OF ANY KIND" % state.cost()
	if state.is_finished():
		return "YOUR MONSTER PARTS"
	if state.is_deep():
		return "TAKES %d BLACK HEARTS" % state.cost()
	var rarity: String = str(state.def.major_at(state.next_level())["rarity"])
	return "TAKES %d %s PARTS" % [state.cost(), rarity.to_upper()]


func _part_button(item: ItemDef) -> void:
	var button: Button = ScreenParts.button(
		_parts,
		"%d" % state.left_of(item.id),
		lay.bind(item.id),
		&"StoneTab",
	)
	button.name = item.id
	var picture := AtlasTexture.new()
	picture.atlas = load(LootIcons.ATLAS)
	picture.region = Rect2(LootIcons.frame(item.icon) * LootIcons.FRAME, 0, 16, 16)
	button.icon = picture
	button.tooltip_text = "%s (%s)" % [item.name, item.rarity]
	button.add_theme_color_override("font_color", Rarity.color(item.tier))
	button.disabled = not state.fits(item) or state.left_of(item.id) <= 0


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()
