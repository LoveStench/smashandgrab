class_name HulkList
extends Control
## WHERE TO on LOAD UP (Draft 67): the hulks on offer, small ones first, and
## which one LAUNCH goes to. The clocks run here; when a hulk leaves while you
## look, its card goes and you are told. RITUAL opens the altar.

const STEP := 86.0
const TOP := 28.0

var desk: LoadUp
var _cards: Array[HulkCard] = []
var _clock: Label
var _ritual: Button
var _second: int = -1


func setup(owner_desk: LoadUp) -> void:
	desk = owner_desk
	ScreenParts.styled(self, "WHERE TO", &"TitleS")
	_clock = ScreenParts.label(self, "", UiStyle.MUTE)
	_clock.position.x = 82
	_clock.size.x = 150
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_ritual = ScreenParts.button(self, "", desk.screen.open_altar, &"TabButton")
	_ritual.name = "Ritual"
	_ritual.position = Vector2(0, 374)
	_ritual.size = Vector2(232, 24)


func cards() -> Array[HulkCard]:
	return _cards


func ritual_button() -> Button:
	return _ritual


func clock_text() -> String:
	return _clock.text


func refresh() -> void:
	var screen: MothershipScreen = desk.screen
	var hulks: Array[HulkDef] = screen.hulks()
	while _cards.size() < hulks.size():
		_add_card()
	for k: int in _cards.size():
		_cards[k].visible = k < hulks.size()
		if k < hulks.size():
			_refresh_card(_cards[k], hulks[k])
	var open: bool = RitualRules.can_do_minor(screen.profile, screen.ritual_def, screen.progression)
	_ritual.visible = open
	_ritual.text = "RITUAL: CHANGE THESE"
	_tick(true)


func _add_card() -> void:
	var card := HulkCard.new()
	card.position = Vector2(0, TOP + STEP * _cards.size())
	card.pressed.connect(_pick.bind(_cards.size()))
	add_child(card)
	_cards.append(card)


func _pick(index: int) -> void:
	desk.screen.play(&"ui_select")
	var hulk: HulkDef = desk.screen.hulks()[index]
	desk.screen.pick_hulk(hulk)
	desk.refresh()
	var news: PackedStringArray = _about(hulk)
	if not news.is_empty():
		desk.say_lines(hulk.name, news)


## What its prize does, and what it is infested with.
func _about(hulk: HulkDef) -> PackedStringArray:
	var parts := PackedStringArray()
	var prize: PrizeDef = _prize_of(hulk)
	if prize != null:
		parts.append("%s: %s" % [prize.name, prize.tip])
	var kind: InfestationDef = _infestation_of(hulk)
	if kind != null:
		parts.append(
			"Full of %s: %s Loot x%s." % [kind.name.to_lower(), kind.tip, String.num(kind.pay)]
		)
	return parts


func _infestation_of(hulk: HulkDef) -> InfestationDef:
	return desk.screen.content.infestations.kinds.get(hulk.infestation)


func _prize_of(hulk: HulkDef) -> PrizeDef:
	return desk.screen.content.prizes.prizes.get(hulk.prize)


func _refresh_card(card: HulkCard, hulk: HulkDef) -> void:
	var screen: MothershipScreen = desk.screen
	card.set_pressed_no_signal(hulk == screen.hulk())
	card.show_prize(_prize_of(hulk))
	card.show_infestation(_infestation_of(hulk))
	var quest: QuestDef = _quest_here(hulk)
	if quest != null:
		var item: String = screen.catalog.item(quest.item).name
		card.show_hulk(hulk, _where(hulk), "%s here" % item, UiStyle.QUEST)
		return
	var best: int = mini(hulk.difficulty.top_tier(), screen.catalog.best_tier())
	var loot: String = "Loot up to %s" % Rarity.NAMES[best]
	if screen.upgrades.has("readout_loot"):
		loot = "%s, %s" % [
			Rarity.NAMES[best].capitalize(),
			HulkReadout.loot_range(hulk, screen.content, screen.progression.def),
		]
	card.show_hulk(hulk, _where(hulk), loot, UiStyle.MUTE)


## A story quest whose item is still out there, in one of this hulk's biomes.
func _quest_here(hulk: HulkDef) -> QuestDef:
	for quest: QuestDef in desk.screen.content.active_quests():
		var held: bool = desk.screen.profile.stash.count_of(quest.item) > 0
		if hulk.has_biome(quest.biome) and not held:
			return quest
	return null


func _where(hulk: HulkDef) -> String:
	var screen: MothershipScreen = desk.screen
	if hulk.is_event:
		var left: int = OfferRules.event_seconds_left(
			screen.profile,
			screen.offer_def,
			screen.now(),
		)
		return "All biomes, leaves in %s" % HulkReadout.clock(left)
	var biomes: String = ", ".join(HulkReadout.biome_names(hulk, screen.content))
	return "%s, %d x %d" % [biomes, hulk.width_slots, hulk.height_slots]


func _process(_delta: float) -> void:
	if desk != null and is_visible_in_tree():
		_tick(false)


## Once a second: the clocks, and whether the picked hulk is still there.
func _tick(force: bool) -> void:
	var screen: MothershipScreen = desk.screen
	var now: int = screen.now()
	if now == _second and not force:
		return
	_second = now
	if not force and screen.hulks_moved_on():
		screen.play(&"shop_restock")
		desk.say("New hulks are in. Pick where to go.")
		desk.refresh()
		return
	var left: int = OfferRules.small_seconds_left(screen.profile, screen.offer_def, now)
	_clock.text = "new in %s" % HulkReadout.clock(left)
	for card: HulkCard in _cards:
		if card.visible and card.hulk != null and card.hulk.is_event:
			card.set_where(_where(card.hulk))
