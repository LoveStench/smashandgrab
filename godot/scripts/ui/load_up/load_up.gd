class_name LoadUp
extends Control
## LOAD UP (Draft 67): where to go, what to take, what you own, and LAUNCH, on
## one screen with nothing to scroll. The parts are HulkList, KitPanel,
## SupplyStrip, StashSide, FitPanel and TicketStrip; this holds what they share:
## what is pointed at, which column is open on the right, and the last news.

enum Column {
	STASH,
	FITS,
	BUFFS,
	TOTALS,
}

const MESSAGE_SECONDS := 4.0
const LOUD := 52
const NO_GUN := "Pick a gun, or take the freebie kit"

var screen: MothershipScreen
var side: Column = Column.STASH
var _pointed: PodSlot
var _news: String = ""
var _news_lines := PackedStringArray()
var _news_left: float = 0.0
var _buffs: Dictionary[String, BuffDef] = { }
var _short_part: String = ""

@onready var hulks: HulkList = $Hulks
@onready var kit: KitPanel = $Kit
@onready var supplies: SupplyStrip = $Supplies
@onready var stash: StashSide = $Stash
@onready var fits: FitPanel = $Fits
@onready var strip: TicketStrip = $Strip
@onready var _launch: ActionButton = $Launch
@onready var _sale: SaleBox = $Sale


func setup(owner_screen: MothershipScreen) -> void:
	screen = owner_screen
	for def: BuffDef in GameData.buffs():
		_buffs[def.id] = def
	hulks.setup(self)
	kit.setup(self)
	supplies.setup(self)
	stash.setup(self)
	fits.setup(self)
	strip.put_on.connect(_put_on_picked)
	strip.sell.connect(_sell_picked)
	strip.act.connect(_finish_tracked)
	_launch.pressed.connect(launch)
	_sale.confirmed.connect(sell_spares)
	_sale.refused.connect(close_sale)


func _process(delta: float) -> void:
	if _news_left > 0.0:
		_news_left -= delta
		if _news_left <= 0.0 and screen != null:
			_refresh_strip()


func buff(id: String) -> BuffDef:
	return _buffs[id]


func launch_button() -> ActionButton:
	return _launch


func is_modal_open() -> bool:
	return _sale.visible


## The stash changed under us: its grid is laid out again.
func rebuild() -> void:
	stash.rebuild()


func refresh() -> void:
	if side == Column.FITS and kit.selected == null:
		side = Column.STASH
	hulks.refresh()
	kit.refresh()
	supplies.refresh()
	stash.visible = side == Column.STASH
	fits.visible = side != Column.STASH
	match side:
		Column.STASH:
			stash.refresh()
		Column.FITS:
			fits.show_place(kit.selected)
		Column.BUFFS:
			fits.show_buffs()
		Column.TOTALS:
			fits.show_totals()
	_refresh_strip()
	_refresh_launch()

# --- The right-hand column ---


func open_fits() -> void:
	side = Column.FITS
	stash.clear_pick()
	refresh()


func close_side() -> void:
	screen.play(&"ui_select")
	side = Column.STASH
	kit.selected = null
	refresh()


func toggle_totals() -> void:
	_toggle(Column.TOTALS)


func toggle_buffs() -> void:
	_toggle(Column.BUFFS)


func _toggle(to: Column) -> void:
	screen.play(&"ui_select")
	side = Column.STASH if side == to else to
	kit.selected = null
	refresh()


func is_showing_totals() -> bool:
	return side == Column.TOTALS


func is_showing_buffs() -> bool:
	return side == Column.BUFFS


## Picks a start buff, or puts it back; "" puts them all back. With every slot
## full the oldest makes room.
func pick_buff(id: String) -> void:
	var buffs: StartBuffs = screen.loadout.start_buffs
	if id.is_empty():
		buffs.picked.clear()
		screen.play(&"start_buff_pick")
		refresh()
		return
	var full: bool = buffs.picked.size() >= buffs.slots and not buffs.picked.has(id)
	var made_room: String = buffs.picked.pop_front() if full and buffs.slots > 0 else ""
	var left: int = screen.profile.bit_pool.bits - screen.loadout.cost()
	var result: StartBuffs.Pick = buffs.toggle(id, left)
	if result == StartBuffs.Pick.SHORT:
		if not made_room.is_empty():
			buffs.picked.push_front(made_room)
		say("Not enough bits.")
		screen.play(&"kit_deny")
	else:
		screen.play(&"start_buff_pick")
	refresh()


## Makes `item_id` and puts it straight on.
func make_for(place: LoadoutPlace, item_id: String) -> void:
	if not screen.deeds.craft(item_id):
		say(screen.deeds.news)
		return
	for thing: PodSlot in LoadoutEdit.choices(screen.profile, place, screen.catalog):
		if thing.item_id == item_id:
			kit.put_on(place, thing)
			say("%s made, and on." % screen.catalog.item(item_id).name)
			refresh()
			return
	say(screen.deeds.news)
	refresh()

# --- Selling and the strip ---


func put_on_uid(uid: int) -> void:
	stash.clear_pick()
	kit.put_on_uid(uid)
	refresh()


func _put_on_picked() -> void:
	var picked: Array[PodSlot] = stash.picked()
	if picked.size() == 1:
		put_on_uid(picked[0].uid)


func _sell_picked() -> void:
	screen.deeds.sell_picked(stash.sort)
	say(screen.deeds.news)
	refresh()


func ask_spares() -> void:
	var rows: Array[PackedStringArray] = screen.deeds.spare_rows()
	if rows.is_empty():
		return
	screen.play(&"ui_select")
	_sale.ask(rows, "+%s" % MothershipScreen.group(screen.deeds.spares_worth()))


func sale() -> SaleBox:
	return _sale


func close_sale() -> void:
	screen.play(&"ui_select")
	_sale.hide()


func sell_spares() -> void:
	_sale.hide()
	screen.deeds.sell_spares()
	say(screen.deeds.news)
	refresh()


## The thing under the mouse, or null.
func point_at(thing: PodSlot) -> void:
	if _pointed == thing:
		return
	_pointed = thing
	_refresh_strip()


func say(text: String) -> void:
	_news = text
	_news_lines.clear()
	_news_left = MESSAGE_SECONDS
	_refresh_strip()


## News of two lines under a title.
func say_lines(title: String, lines: PackedStringArray) -> void:
	say(title)
	_news_lines = lines
	_refresh_strip()


func quiet() -> void:
	_news_left = 0.0


func _refresh_strip() -> void:
	var picked: Array[PodSlot] = stash.picked()
	if _pointed == null and _news_left > 0.0 and not _news_lines.is_empty():
		strip.show_plain(_news, _news_lines, UiStyle.BRAND)
	elif _pointed == null and _news_left > 0.0:
		# Short news shouts; a long line of it is only words.
		var loud: bool = _news.length() <= LOUD
		var words := PackedStringArray() if loud else PackedStringArray([_news])
		strip.show_plain(_news if loud else "", words, UiStyle.BRAND)
	elif _pointed == null and picked.size() > 1:
		_show_picked(picked)
	elif _pointed != null or picked.size() == 1:
		_show_item(_pointed if _pointed != null else picked[0], picked)
	else:
		_show_next_steps()


func _show_picked(picked: Array[PodSlot]) -> void:
	var names := PackedStringArray()
	var worth: int = 0
	for thing: PodSlot in picked:
		names.append(screen.catalog.item(thing.item_id).name)
		worth += stash.sort.value_of(thing)
	strip.show_many(
		"%d things picked" % picked.size(),
		", ".join(names),
		worth if worth > 0 else TicketStrip.TOSS,
	)


func _show_item(thing: PodSlot, picked: Array[PodSlot]) -> void:
	var item: ItemDef = screen.catalog.item(thing.item_id)
	var needs: PartNeeds = screen.deeds.needs()
	var story: bool = item.kind == "quest_story"
	var mine: bool = picked.size() == 1 and picked[0].uid == thing.uid
	var held: int = screen.profile.stash.count_of(item.id)
	var wearable: bool = mine and _place_for(item.id) != null
	strip.show_item(
		item.name + (" x2" if thing.off_hand != null else ""),
		"quest" if story else item.rarity,
		UiStyle.QUEST if story else Rarity.color(item.tier),
		"you have %d" % held if held > 1 else ItemLook.word(item),
		StripWords.about(thing, screen, stash.sort, needs),
		wearable,
		_sells_for(thing) if mine else 0,
	)


## What SELL pays for `thing`: 0 while its quest is open, TOSS once it is worth
## nothing to anyone.
func _sells_for(thing: PodSlot) -> int:
	if stash.sort.is_quest(thing):
		return 0
	var pays: int = stash.sort.value_of(thing)
	return pays if pays > 0 else TicketStrip.TOSS


func _place_for(item_id: String) -> LoadoutPlace:
	return LoadoutEdit.place_for(screen.profile, item_id, screen.catalog, screen.upgrades)


## Nothing picked: what you track and your quest, or a new player's first words.
func _show_next_steps() -> void:
	_short_part = ""
	var news: CrewNews = screen.deeds.crew_news()
	if screen.profile.runs == 0 and news.has_offer(CrewNews.GIDEON):
		var words := PackedStringArray([StripWords.NEW_WORK, StripWords.JUST_GO])
		strip.show_plain("New work", words, UiStyle.QUEST)
		return
	var tracked: Tracking = screen.deeds.tracked()
	var does: String = ""
	if tracked != null:
		for part: String in tracked.missing(screen.profile.stash):
			_short_part = part
			break
		does = _act_words(tracked)
	var lines := PackedStringArray(
		[StripWords.tracking(tracked, _short_part, screen), "Quest: " + StripWords.quest(screen)]
	)
	strip.show_plain("Tracking", lines, UiStyle.BRAND, does)


## The button that gets you nearer: CRAFT or BUY it, or BUY the part that is
## short, if somebody sells it and you can pay.
func _act_words(tracked: Tracking) -> String:
	if tracked.is_ready(screen.profile, screen.catalog, screen.progression):
		return "CRAFT" if tracked.is_recipe() else "BUY IT"
	if _short_part.is_empty() or screen.deeds.seller_of(_short_part).is_empty():
		return ""
	var price: int = screen.deeds.price_of(_short_part)
	return "BUY %d" % price if price <= screen.profile.bit_pool.bits else ""


func _finish_tracked() -> void:
	var tracked: Tracking = screen.deeds.tracked()
	if tracked == null:
		return
	if not _short_part.is_empty():
		screen.deeds.buy_part(_short_part)
	elif tracked.is_recipe():
		screen.deeds.craft(tracked.id)
	else:
		screen.deeds.buy_upgrade(tracked.tree.npc)
	say(screen.deeds.news)
	refresh()

# --- LAUNCH ---


func _refresh_launch() -> void:
	var hulk: HulkDef = screen.hulk()
	var short: int = screen.loadout.cost() - screen.profile.bit_pool.bits
	_launch.note = "to %s" % hulk.name if hulk != null else ""
	if not screen.loadout.freebie and screen.profile.guns[0] == null:
		_launch.block(NO_GUN)
	elif short > 0:
		_launch.block("You need %d more bits" % short)
	else:
		_launch.unblock()


func launch() -> void:
	if _launch.disabled:
		screen.play(&"kit_deny")
		return
	screen.enter_cannon()


## Esc: puts down what is picked, then closes the column. False when there is
## nothing left to put down.
func step_back() -> bool:
	if _sale.visible:
		close_sale()
	elif side != Column.STASH:
		close_side()
	elif not stash.picked().is_empty():
		stash.clear_pick()
		screen.play(&"ui_select")
		refresh()
	else:
		return false
	return true


## Enter: the yellow button.
func confirm() -> void:
	if _sale.visible:
		sell_spares()
	else:
		launch()
