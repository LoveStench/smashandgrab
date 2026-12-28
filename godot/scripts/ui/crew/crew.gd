class_name Crew
extends Control
## A room of one of the crew (Drafts 51, 67 and 69), over the whole screen: what
## they say, then WORK (their quest and what they sell for good), Mabel's BENCH and
## their SHOP. Mother Umbra's THE ALTAR opens the ritual. What you track runs along
## the foot. Which room is open is MothershipScreen.open_room's to say.

enum Page {
	WORK,
	BENCH,
	SHOP,
}

const NAMES: Array[String] = ["WORK", "BENCH", "SHOP"]
const PAGE_STEP := 136.0

var screen: MothershipScreen
var npc_id: String = CrewNews.GIDEON
var npc: NpcDef
var page: Page = Page.WORK
var _npcs: Dictionary[String, NpcDef] = { }
var _pages: Array[Button] = []
var _altar: Button
## What the last deed did, until another NPC is picked.
var _news: String = ""
## News from before any room was open, for the first one that is.
var _waiting: String = ""

@onready var _tracking: TrackingBox = $Tracking
@onready var _portrait: NpcPortrait = $Portrait
@onready var _name: Label = $Name
@onready var _line: Label = $Line
@onready var _tabs: Control = $Pages
@onready var _work: Control = $Work
@onready var work: WorkCard = $Work/Card/Box
@onready var upgrades: UpgradePanel = $Work/Upgrades/Box
@onready var _bench: Control = $Bench
@onready var bench: BenchPanel = $Bench/Box
@onready var shop: ShopPanel = $Shop
@onready var _sale: SaleBox = $Sale


func setup(owner_screen: MothershipScreen) -> void:
	screen = owner_screen
	for id: String in screen.deeds.crew_news().npcs():
		_npcs[id] = GameData.npc(id)
	for k: int in NAMES.size():
		_pages.append(_tab(NAMES[k], show_page.bind(k)))
		_pages[k].toggle_mode = true
	_altar = _tab("THE ALTAR", _open_altar)
	npc = _npcs[npc_id]
	_portrait.gui_input.connect(_on_portrait)
	_sale.confirmed.connect(sell_spares)
	_sale.refused.connect(_close_sale)


func _tab(words: String, does: Callable) -> Button:
	var made: Button = ScreenParts.button(_tabs, words, does, &"TabButton")
	made.name = words.to_pascal_case()
	made.size = Vector2(130, 28)
	return made


func is_modal_open() -> bool:
	return _sale.visible


## Shows an NPC, on the same page if they have it.
func show_npc(id: String, cue: bool = true) -> void:
	npc_id = id
	npc = _npcs[id]
	_news = _waiting
	_waiting = ""
	if not has_page(page):
		page = Page.WORK
	if cue:
		screen.play(&"ui_select")
	_to_top()
	refresh()
	if is_visible_in_tree():
		screen.show_sign(npc_id)


func show_page(index: int, cue: bool = true) -> void:
	if not has_page(index as Page):
		return
	page = index as Page
	if cue:
		screen.play(&"ui_select")
	_to_top()
	refresh()


func _to_top() -> void:
	for scroll: ScrollContainer in [$Work/Card, $Work/Upgrades, $Bench]:
		scroll.scroll_vertical = 0


func has_page(index: Page) -> bool:
	match index:
		Page.BENCH:
			return screen.deeds.crew_news().has_bench(npc_id)
		Page.SHOP:
			return screen.shop_def.shop_of(npc_id) != null
	return true


func page_button(index: Page) -> Button:
	return _pages[index]


func altar_button() -> Button:
	return _altar


func line_text() -> String:
	return _line.text


func tracking_text() -> String:
	return _tracking.text()


func say(words: String) -> void:
	_news = words
	_line.text = words
	_line.theme_type_variation = &""


func refresh() -> void:
	_name.text = npc.name.to_upper()
	_portrait.initials = initials_of(npc.name)
	_portrait.accent = UiStyle.WAX if npc_id == RitualDef.KEEPER else UiStyle.department(npc_id)
	_refresh_pages()
	_line.text = _news if not _news.is_empty() else _current_line()
	_line.theme_type_variation = &"" if not _news.is_empty() else &"MuteText"
	_tracking.show_tracked(screen.deeds.tracked(), screen.profile, screen.catalog)
	_work.visible = page == Page.WORK
	_bench.visible = page == Page.BENCH
	shop.visible = page == Page.SHOP
	match page:
		Page.WORK:
			work.show_npc(self)
			upgrades.show_tree(self, screen.progression.tree_of(npc_id))
		Page.BENCH:
			bench.show_bench(self)
		Page.SHOP:
			shop.show_shop(self)


func _refresh_pages() -> void:
	var at: int = 0
	for k: int in _pages.size():
		_pages[k].visible = has_page(k as Page)
		_pages[k].set_pressed_no_signal(k == page)
		if k == Page.SHOP:
			_altar.visible = npc_id == RitualDef.KEEPER
			if _altar.visible:
				_altar.position.x = PAGE_STEP * at
				at += 1
		if _pages[k].visible:
			_pages[k].position.x = PAGE_STEP * at
			at += 1
	_pages[Page.SHOP].text = "SHOP: EPIC" if has_epic(npc_id) else "SHOP"


## The NPC's shop is open with an epic still in it (Draft 60).
func has_epic(id: String) -> bool:
	var keeper: ShopKeeper = screen.shop_def.shop_of(id)
	return (
		keeper != null and ShopRules.is_open(screen.profile, keeper, screen.progression)
		and ShopRules.has_epic(screen.profile, id, screen.catalog)
	)


## What the NPC says about the page shown.
func _current_line() -> String:
	if page == Page.SHOP:
		return npc.shop()
	if page == Page.BENCH:
		return npc.talk()
	var news: CrewNews = screen.deeds.crew_news()
	var story: QuestDef = news.story_of(npc_id)
	if story != null:
		return _story_line(story)
	var side: SideQuestDef = news.side_of(npc_id)
	if side == null:
		return npc.line_idle
	return side.line_ready if SideQuestRules.is_ready(screen.profile, side) else side.line_open


func _story_line(quest: QuestDef) -> String:
	if QuestRules.is_available(screen.profile, quest):
		return quest.line_available if not quest.line_available.is_empty() else quest.line_open
	if QuestRules.can_hand_in(screen.profile, quest):
		return quest.line_ready
	if QuestRules.is_open(screen.profile, quest):
		return quest.line_open
	if not screen.profile.claims.is_empty():
		return npc.line_claims
	return quest.line_done if not quest.line_done.is_empty() else npc.line_idle


## Click the portrait and they talk.
func _on_portrait(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		screen.play(&"ui_select")
		say(npc.talk())


## Things from the claim queue that just moved into the stash.
func note_claims(moved: Array[PodSlot]) -> void:
	var names := PackedStringArray()
	for thing: PodSlot in moved:
		names.append(screen.catalog.item(thing.item_id).name)
	var words: String = "There was room for what was waiting: %s." % ", ".join(names)
	if is_visible_in_tree():
		_news = words
	else:
		_waiting = words


## The altar refuses by itself until Umbra trusts you; here she says why.
func _open_altar() -> void:
	if not RitualRules.can_do_minor(screen.profile, screen.ritual_def, screen.progression):
		say("Not yet, child. Do a job for me first.")
	screen.open_altar()

# --- Deeds, with their news in the NPC's line ---


func hand_in() -> void:
	_after(screen.deeds.hand_in(npc_id))


func take_work() -> void:
	_after(screen.deeds.take_work(npc_id))


func buy_upgrade() -> void:
	_after(screen.deeds.buy_upgrade(npc_id))


func learn(id: String) -> void:
	_after(screen.deeds.learn(id))


func craft(id: String) -> void:
	_after(screen.deeds.craft(id))


func buy_part(id: String) -> void:
	_after(screen.deeds.buy_part(id))


func buy_basic(id: String) -> bool:
	return _after(screen.deeds.buy_basic(npc_id, id))


func buy_lot(index: int) -> bool:
	return _after(screen.deeds.buy_lot(npc_id, index))


func _after(done: bool) -> bool:
	say(screen.deeds.news)
	return done


func ask_spares() -> void:
	screen.play(&"ui_select")
	var worth: String = "+%s" % MothershipScreen.group(screen.deeds.spares_worth())
	_sale.ask(screen.deeds.spare_rows(), worth)


func sale() -> SaleBox:
	return _sale


func _close_sale() -> void:
	screen.play(&"ui_select")
	_sale.hide()


func sell_spares() -> void:
	_sale.hide()
	_after(screen.deeds.sell_spares())


func step_back() -> bool:
	if not _sale.visible:
		return false
	_close_sale()
	return true


## Enter: the bright button of the page, if it has one. Never TAKE IT: Enter on
## the ship means "to the LAUNCH BAY", so a slip here would take the work.
func confirm() -> void:
	if _sale.visible:
		sell_spares()
	elif page == Page.WORK and work.action() != null:
		if screen.deeds.crew_news().can_hand_in(npc_id):
			hand_in()
	elif page == Page.WORK and upgrades.buy_button() != null:
		upgrades.buy_button().pressed.emit()


static func initials_of(full: String) -> String:
	var letters: String = ""
	for word: String in full.split(" ", false):
		if word[0] == word[0].to_upper():
			letters += word[0]
	return letters.right(2)
