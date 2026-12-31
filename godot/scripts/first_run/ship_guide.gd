class_name ShipGuide
extends Control
## The first run's lessons on the mothership (Draft 94). It looks where you are and
## what is true, asks FirstRun for the next lesson, and lights the real button the
## lesson names; pressing it does what the button does. With no lesson to show, a hint
## on the deck says what to do next and lets you do anything else.


## A part of the screen left lit: where it is, and what a press on it does.
class Light:
	extends RefCounted
	var box := Rect2()
	var does: Callable
	## It takes a double-click, as the real thing does.
	var is_double: bool = false


	static func make(at: Rect2, on_press: Callable) -> Light:
		var made := Light.new()
		made.box = at
		made.does = on_press
		return made


## A LessonDef.WHEN -> who it is about: they are aboard and their bounty waits.
const PEOPLE := {
	"doctor": "the_good_doctor",
	"lee": "chief_engineer_lee",
	"mabel": DeckNews.SMITH,
}
## The same people, and the other two, for "board:", "paper:" and "done:".
const GIVERS := {
	"gideon": DeckNews.STORY_GIVER,
	"doctor": "the_good_doctor",
	"lee": "chief_engineer_lee",
	"umbra": RitualDef.KEEPER,
	"mabel": DeckNews.SMITH,
}
const LOOK_EVERY := 0.1
## After a bounty is taken: long enough to see it stamped.
const TAKEN_PAUSE := 0.8

var screen: MothershipScreen
var def: FirstRunDef
var _mask: LessonMask
## The hint on the screen, or null; and whether one has been heard this time home.
var _hint_up: LessonMask
var _was_heard: bool = false
## The place the hint on the screen is about, until you leave the deck.
var _reminding: String = ""
var _ask: ConfirmBox
var _wait: float = 0.0
var _was_in: String = "deck"


func setup(owner_screen: MothershipScreen, first_run: FirstRunDef) -> void:
	screen = owner_screen
	def = first_run
	name = "Guide"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func mask() -> LessonMask:
	return _mask


## The hint that stands there now, or null.
func hint_mask() -> LessonMask:
	return _hint_up


func skip_box() -> ConfirmBox:
	return _ask


func _process(delta: float) -> void:
	# A place just opened has not laid its buttons out yet.
	if _where() != _was_in:
		_was_in = _where()
		_wait = LOOK_EVERY
	_wait -= delta
	if _wait <= 0.0:
		_wait = LOOK_EVERY
		look()


## Shows the next lesson, if there is one for here and now, else a hint.
func look() -> void:
	if _mask != null:
		return
	if _where() != "deck":
		_reminding = ""
	if not screen.profile.lessons_on or _is_busy():
		_show_hint(null)
		return
	var next: LessonDef = FirstRun.next(screen.profile, def, _where(), _holds)
	if next == null:
		_show_hint(FirstRun.hint(screen.profile, def, _where(), _holds))
		return
	_show_hint(null)
	if next.where == "cannon":
		if not _is_told():
			_hint(next)
		return
	if next.id == "upgrade":
		screen.upgrade_room().pick(def.upgrade)
	var light: Light = Light.new() if next.light.is_empty() else _light(next.light)
	if light == null:
		return
	_mask = LessonMask.make(next, light.box)
	_mask.press_anywhere = _mask.is_talk()
	_mask.needs_double = light.is_double
	_mask.pressed.connect(_on_pressed.bind(light.does))
	_mask.skip_asked.connect(ask_skip)
	add_child(_mask)


## Puts `next` there in place of the hint that is up; null for none.
func _show_hint(next: LessonDef) -> void:
	if _hint_up != null:
		if next != null and next.id == _hint_up.lesson_def().id:
			return
		remove_child(_hint_up)
		_hint_up.queue_free()
		_hint_up = null
	if next == null:
		return
	if next.when.begins_with("remind:"):
		_reminding = next.light.get_slice(":", 1)
		Reminders.tend(screen.profile, _reminding)
	_hint_up = LessonMask.make(next, _light(next.light).box)
	_hint_up.is_hint = true
	_hint_up.is_quiet = _was_heard
	_was_heard = true
	add_child(_hint_up)


func _where() -> String:
	if screen.cannon() != null:
		return "cannon"
	if screen.altar() != null:
		return "altar"
	return "deck" if screen.room == MothershipScreen.DECK else screen.room


## Something is moving or open that a lesson should wait for.
func _is_busy() -> bool:
	if screen.how_to().visible:
		return true
	for each: Node in screen.get_parent().get_children():
		if each is TitleFlight:
			return true
	if screen.cannon() != null or screen.altar() != null:
		return false
	return screen.is_modal_open()


func _on_pressed(does: Callable) -> void:
	var was_talk: bool = _mask.is_talk()
	if _mask.lesson_def().light.begins_with("paper:"):
		_wait = TAKEN_PAUSE
	FirstRun.see(screen.profile, _mask.lesson_def().id)
	_drop()
	if was_talk:
		_talk_on()
		return
	does.call()
	screen.profile_changed.emit()


## The next line at once, with no blink between them.
func _talk_on() -> void:
	screen.profile_changed.emit()
	look()
	if _mask != null:
		_mask.skip_fade()


func _drop() -> void:
	if _mask != null:
		remove_child(_mask)
		_mask.queue_free()
		_mask = null


## Somebody has spoken since the cannon opened: one voice at a time.
func _is_told() -> bool:
	for each: Node in screen.cannon().get_children():
		if each is LessonMask:
			return true
	return false


## In the cannon the mouse is caught, so the words only stand there.
func _hint(next: LessonDef) -> void:
	FirstRun.see(screen.profile, next.id)
	var words: LessonMask = LessonMask.make(next, Rect2())
	words.is_hint = true
	screen.cannon().add_child(words)

# --- Skip ---


func ask_skip() -> void:
	if _ask == null:
		_ask = ConfirmBox.new()
		add_child(_ask)
		_ask.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_ask.z_index = 70
		_ask.confirmed.connect(skip)
		_ask.refused.connect(_keep_on)
	if _ask.visible:
		_keep_on()
		return
	screen.play(&"ui_select")
	_mask.is_asking = true
	_ask.ask("SKIP THE FIRST RUN?", "No more lessons in this save.", "SKIP")


func _keep_on() -> void:
	if _mask != null:
		_mask.is_asking = false
	screen.play(&"ui_select")
	_ask.hide()


func skip() -> void:
	if _ask != null:
		_ask.hide()
	FirstRun.skip(screen.profile)
	_drop()
	screen.play(&"ui_select")
	screen.changed(true)

# --- What is true now ---


func _node() -> UpgradeNode:
	for tree: TreeDef in screen.progression.trees:
		for node: UpgradeNode in tree.nodes:
			if node.id == def.upgrade:
				return node
	return null


func _holds(when: String) -> bool:
	var profile: Profile = screen.profile
	match when:
		"new":
			return profile.extracted == 0 and profile.died == 0
		"died":
			return profile.extracted == 0 and profile.died > 0
		"undressed":
			return _is_undressed()
		"has_better":
			return FirstRun.holds_easy(profile) and _has_better()
		"dressed":
			return FirstRun.holds_easy(profile) and profile.guns[0] != null
		"first_hulk":
			return FirstRun.holds_easy(profile)
		"back":
			return profile.extracted > 0
	return _holds_later(when)


func _holds_later(when: String) -> bool:
	var profile: Profile = screen.profile
	match when:
		"can_sell", "on_sell_tab":
			var on_tab: bool = screen.shop().side == ShopRoom.Tab.SELL
			var right: bool = on_tab or when == "can_sell"
			return right and FirstRun.to_sell(profile, _node(), screen.catalog) != null
		"picked":
			return not screen.shop().selling().picked().is_empty()
		"can_upgrade":
			return profile.extracted > 0 and _can_upgrade()
		"umbra":
			return profile.umbra_here and not screen.altar_is_open()
		"altar":
			return screen.altar_is_open()
		"altar_parts":
			return screen.altar_is_open() and screen.altar().can_fill()
	if when.begins_with("rite:"):
		return RitualSteps.holds(when.get_slice(":", 1), screen)
	if when.begins_with("remind:"):
		return screen.profile.crew_round and _holds_reminder(when.get_slice(":", 1))
	if when.contains(":"):
		return _holds_with(when.get_slice(":", 0), GIVERS[when.get_slice(":", 1)])
	if PEOPLE.has(when):
		return profile.crew_round and screen.deeds.news_of_deck().can_take(PEOPLE[when])
	return _holds_in_round(when)


## The way through the mess hall with `npc`: their paper waits and the board is
## shut, the board is open, you had what they want already, you have to go and get it,
## or what they asked for is done.
func _holds_with(step: String, npc: String) -> bool:
	if not screen.profile.crew_round or not Arrivals.is_here(screen.profile, npc):
		return false
	var news: DeckNews = screen.deeds.news_of_deck()
	var on_board: bool = screen.quests().board().visible
	match step:
		"board":
			return news.can_take(npc) and not on_board
		"paper":
			return news.can_take(npc) and on_board
		"have":
			return news.can_hand_in(npc) and on_board
		"taken":
			var is_more: bool = news.has_offer("quests") or not _is_all_tended()
			return news.is_under_way(npc) and not is_more
		"done":
			return news.can_hand_in(npc) and not on_board
	return false


## Something waits in `what`; "note" is the board with the note still on it.
func _holds_reminder(what: String) -> bool:
	var news: DeckNews = screen.deeds.news_of_deck()
	var place: String = "quests" if what == "note" else what
	if what == "note" and not (news.has_note() and news.can_take(RitualDef.KEEPER)):
		return false
	if _reminding.is_empty():
		return Reminders.next(screen.profile, news) == place
	return _reminding == place


## Nobody sends you off the ship while there is something on it you have not seen.
func _is_all_tended() -> bool:
	return Reminders.next(screen.profile, screen.deeds.news_of_deck()).is_empty()


## The first round of bounties (Arrivals).
func _holds_in_round(when: String) -> bool:
	match when:
		"bounty":
			return _has_wreck()
		"bounty_ready":
			return _has_wreck() and screen.profile.guns[0] != null
		"tier":
			return not _opened_trees().is_empty()
		"everyone":
			return not screen.profile.crew_round
		"jobs_up", "nothing_up", "job_out", "bench_job", "no_jobs", "note_out":
			return screen.profile.crew_round and _holds_between_jobs(when)
	if when.begins_with("new_"):
		return _holds_at_console(when)
	return _holds_at_bench(when)


## Between one job and the next. "jobs_up" and "nothing_up" are the two ways on from
## the console: only one of their lessons is ever shown there.
func _holds_between_jobs(when: String) -> bool:
	var news: DeckNews = screen.deeds.news_of_deck()
	if when == "jobs_up":
		return not news.is_board_done() and not FirstRun.has_seen(screen.profile, "to_work")
	if screen.quests().board().visible or not _is_all_tended():
		return false
	if when in ["nothing_up", "no_jobs"] and not news.is_board_done():
		return false
	var under_way: Array[String] = news.signers().filter(news.is_under_way)
	# Mabel's first one is done at her bench, not in a raid.
	var is_at_bench: bool = under_way.size() == 1 and under_way.has(DeckNews.SMITH)
	match when:
		"nothing_up":
			if is_at_bench:
				return false
			return screen.room != "upgrades" or not FirstRun.has_seen(screen.profile, "to_jobs")
		"bench_job":
			return is_at_bench
		"job_out":
			return not under_way.is_empty()
		"note_out":
			return news.has_note() and under_way == [RitualDef.KEEPER]
	return under_way.is_empty()


func _opened_trees() -> Array[TreeDef]:
	return FirstRun.opened_trees(screen.profile, screen.progression)


## Gideon's bounty is taken and what he wants is still out there.
func _has_wreck() -> bool:
	var story: QuestDef = screen.deeds.news_of_deck().story_of(DeckNews.STORY_GIVER)
	return (
		story != null and QuestRules.is_open(screen.profile, story)
		and screen.profile.stash.count_of(story.item) == 0
	)


## At the console after a job: a shelf that a bounty opened, and whether you can pay
## for what you picked from it. One of the two last steps, not both.
func _holds_at_console(when: String) -> bool:
	if when == "new_shelf":
		return _new_upgrade() != null
	var node: UpgradeNode = screen.upgrade_room().shown()
	if node == null:
		return false
	var tree: TreeDef = screen.upgrade_room().tree()
	var result := UpgradeRules.verdict(screen.profile, screen.progression, tree, node)
	if when == "new_can_buy":
		return (
			result == UpgradeRules.Verdict.OK
			and not FirstRun.has_seen(screen.profile, "better_track")
		)
	return (
		result in [UpgradeRules.Verdict.NO_BITS, UpgradeRules.Verdict.NO_PARTS]
		and not screen.profile.tracked.has(node.id)
		and not FirstRun.has_seen(screen.profile, "better_buy")
	)


func _new_upgrade() -> UpgradeNode:
	return FirstRun.new_upgrade(screen.profile, screen.progression)


func _holds_at_bench(when: String) -> bool:
	var bench: BenchRoom = screen.bench()
	if not bench.is_open() or not Arrivals.is_here(screen.profile, DeckNews.SMITH):
		return false
	var item: ItemDef = bench.picked()
	var is_plan: bool = item != null and item.kind == "blueprint"
	match when:
		"bench":
			return not screen.deeds.news_of_deck().can_take(DeckNews.SMITH)
		"plan":
			return is_plan and bench.tab == BenchRoom.CRAFT
		"can_make":
			return not is_plan and bench.tab == BenchRoom.CRAFT and _can_make(bench)
		"made":
			return screen.deeds.news_of_deck().can_hand_in(DeckNews.SMITH)
		"craft":
			return screen.deeds.news_of_deck().at_bench() > 0
		"tune":
			return bench.has_lines()
		"rack":
			return bench.is_rack_open()
	return false


func _can_make(bench: BenchRoom) -> bool:
	return bench.act_button().visible and not bench.act_button().disabled


## On the way in, the grey gear lies in the stash for you.
func _is_undressed() -> bool:
	if FirstRun.outfit(screen.profile, def, screen.catalog):
		screen.changed(true)
	return FirstRun.holds_easy(screen.profile) and screen.profile.guns[0] == null


func _has_better() -> bool:
	return BestGear.next(screen.profile, screen.catalog, screen.upgrades) != null


## Lee gives what the first upgrade still lacks.
func _can_upgrade() -> bool:
	if FirstRun.has_seen(screen.profile, "upgrade"):
		return false
	var before := Vector2i(screen.profile.bit_pool.bits, screen.profile.next_uid)
	if not FirstRun.make_up(screen.profile, _node(), screen.catalog):
		return false
	if before != Vector2i(screen.profile.bit_pool.bits, screen.profile.next_uid):
		screen.changed(true)
	return true

# --- What to light ---


func _light(id: String) -> Light:
	var parts: PackedStringArray = id.split(":")
	match parts[0]:
		"deck":
			var press: Callable = screen.deck().spot(parts[1]).pressed.emit
			return Light.make(screen.deck().lit_box(parts[1]), press)
		"header":
			return _on_button(screen.header().room_button(parts[1]))
		"bench":
			return _on_button(screen.bench().tab_button(parts[1]))
		"kit_gun":
			return _gun_light()
		"best_gear":
			return _on_button(screen.load_up().kit.best_button())
		"launch":
			return Light.make(
				screen.load_up().launch_button().get_global_rect(),
				screen.load_up().launch,
			)
		"sell_tab":
			return _on_button(screen.shop().tab(ShopRoom.Tab.SELL))
		"sell_item":
			return _sale_light()
		"sell_go":
			return _on_button(screen.shop().selling().sell_button())
		"cart":
			return _cart_light(def.upgrade)
		"new_cart":
			return _cart_light(_new_upgrade().id)
		"track":
			return _on_button(screen.upgrade_room().track_picked_button())
		"buy":
			return _on_button(screen.upgrade_room().buy_button())
		"bench_go":
			return _on_button(screen.bench().act_button())
		"board":
			return _on_button(screen.quests().board_button())
		"paper":
			return _paper_light(GIVERS[parts[1]])
		"seat":
			return _on_button(screen.quests().seat(GIVERS[parts[1]]))
		"altar":
			return Light.make(screen.altar().slab(), screen.altar().fill)
		"altar_major":
			return _on_button(screen.altar().mode_button(AltarState.Mode.MAJOR))
		"altar_do":
			return _on_button(screen.altar().do_button())
	return null


## The whole paper of `npc`, so you can read it; a press takes it.
func _paper_light(npc: String) -> Light:
	var board: BountyBoard = screen.quests().board()
	return Light.make(board.paper_box(npc), board.button_of(npc).pressed.emit)


## A cartridge, with nothing picked yet: a press picks it, as it always does.
func _cart_light(id: String) -> Light:
	screen.upgrade_room().open_for(id)
	return _on_button(screen.upgrade_room().cart(id))


static func _on_button(button: Button) -> Light:
	return Light.make(button.get_global_rect(), button.pressed.emit)


## The gun of the kit, in the stash. A double-click puts it on, as it always does.
func _gun_light() -> Light:
	var loose: Array[PodSlot] = FirstRun.loose_kit(screen.profile, def)
	if loose.is_empty():
		return null
	var uid: int = loose[0].uid
	var made := Light.make(
		_cells(screen.load_up().stash.grid(), [uid]),
		screen.load_up().put_on_uid.bind(uid),
	)
	made.is_double = true
	return made


func _sale_light() -> Light:
	var uid: int = FirstRun.to_sell(screen.profile, _node(), screen.catalog).uid
	var selling: SellSide = screen.shop().selling()
	return Light.make(_cells(selling.grid(), [uid]), selling.pick.bind(uid))


## The box round the cells of `uids` in `grid`, on the screen.
static func _cells(grid: PodGridView, uids: Array[int]) -> Rect2:
	var box := Rect2()
	for index: int in grid.slots.size():
		if not uids.has(grid.uid_at(index)):
			continue
		var half: Vector2 = Vector2.ONE * PodGridView.CELL * 0.5
		var cell := Rect2(grid.cell_center(index) - half, half * 2.0)
		cell.position += grid.global_position
		box = cell if box.size == Vector2.ZERO else box.merge(cell)
	return box
