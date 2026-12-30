class_name ShipGuide
extends Control
## The first run's lessons on the mothership (Draft 94). It looks where you are and
## what is true, asks FirstRun for the next lesson, and lights the real button the
## lesson names; pressing it does what the button does.


## A part of the screen left lit: where it is, and what a press on it does.
class Light:
	extends RefCounted
	var box := Rect2()
	var does: Callable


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
const LOOK_EVERY := 0.1
## The name plate over a machine on the deck.
const PLATE := 36.0

var screen: MothershipScreen
var def: FirstRunDef
var _mask: LessonMask
var _ask: ConfirmBox
var _wait: float = 0.0


func setup(owner_screen: MothershipScreen, first_run: FirstRunDef) -> void:
	screen = owner_screen
	def = first_run
	name = "Guide"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func mask() -> LessonMask:
	return _mask


func skip_box() -> ConfirmBox:
	return _ask


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = LOOK_EVERY
		look()


## Shows the next lesson, if there is one for here and now.
func look() -> void:
	if _mask != null or not screen.profile.lessons_on or _is_busy():
		return
	var next: LessonDef = FirstRun.next(screen.profile, def, _where(), _holds)
	if next == null:
		return
	if next.where == "cannon":
		_hint(next)
		return
	if next.id == "upgrade":
		screen.upgrade_room().pick(def.upgrade)
	var light: Light = _light(next.light)
	if light == null:
		return
	_mask = LessonMask.make(next, light.box)
	_mask.pressed.connect(_on_pressed.bind(light.does))
	_mask.skip_asked.connect(ask_skip)
	add_child(_mask)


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
	FirstRun.see(screen.profile, _mask.lesson_def().id)
	_drop()
	does.call()
	screen.profile_changed.emit()


func _drop() -> void:
	if _mask != null:
		remove_child(_mask)
		_mask.queue_free()
		_mask = null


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
	if PEOPLE.has(when):
		return profile.crew_round and screen.deeds.news_of_deck().can_take(PEOPLE[when])
	return _holds_in_round(when)


## The first round of bounties (Arrivals).
func _holds_in_round(when: String) -> bool:
	match when:
		"bounty":
			return _has_wreck()
		"tier":
			return (
				not screen.quests().board().visible
				and screen
				.progression
				.trees
				.any(
					func(tree: TreeDef) -> bool:
						return (
							tree.npc != DeckNews.SMITH
							and SideQuestRules.done_in_line(
								screen.profile,
								screen.progression,
								tree.npc,
							)
							> 0
						),
				)
			)
		"everyone":
			return not screen.profile.crew_round
	return _holds_at_bench(when)


## Gideon's bounty is taken and what he wants is still out there.
func _has_wreck() -> bool:
	var story: QuestDef = screen.deeds.news_of_deck().story_of(DeckNews.STORY_GIVER)
	return (
		story != null and QuestRules.is_open(screen.profile, story)
		and screen.profile.stash.count_of(story.item) == 0
	)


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
			return is_plan and bench.page == BenchRoom.CRAFT
		"can_make":
			return not is_plan and bench.page == BenchRoom.CRAFT and _can_make(bench)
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
			var spot: Button = screen.deck().spot(parts[1])
			var box: Rect2 = spot.get_global_rect()
			if parts[1] != "launch":
				box = box.grow_side(SIDE_TOP, PLATE)
			return Light.make(box, spot.pressed.emit)
		"header":
			return _on_button(screen.header().room_button(parts[1]))
		"bench":
			return _on_button(screen.bench().tab_button(parts[1]))
		"kit":
			return _kit_light()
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
		"buy":
			return _on_button(screen.upgrade_room().buy_button())
		"bench_go":
			return _on_button(screen.bench().act_button())
		"board":
			return _on_button(screen.quests().board_button())
		"altar":
			return Light.make(screen.altar().slab(), screen.altar().fill)
	return null


static func _on_button(button: Button) -> Light:
	return Light.make(button.get_global_rect(), button.pressed.emit)


## The grey gear in the stash; a press puts all of it on.
func _kit_light() -> Light:
	var uids: Array[int] = []
	for piece: PodSlot in FirstRun.loose_kit(screen.profile, def):
		uids.append(piece.uid)
	return Light.make(_cells(screen.load_up().stash.grid(), uids), _dress)


func _dress() -> void:
	FirstRun.dress(screen.profile, def, screen.catalog)
	screen.load_up().kit.use_own()
	screen.play(&"equip")
	screen.changed(true)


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
