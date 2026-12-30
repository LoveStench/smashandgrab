class_name UpgradeRoom
extends Room
## The upgrades (Draft 70): a console that takes a cartridge for each, a shelf for
## each tier, in three tabs. Anything on an open shelf can be bought in any order;
## quests open the next shelf. Clicking a cartridge picks it: a yellow line, and it is
## on the panel, where BUY pushes it in. Pointing at one only gives it a white line. The console and the cartridges
## are pictures (tools/blender). Rules: UpgradeRules, UpgradeLook.

const TABS: Array[Rect2] = [Rect2(656, 56, 93, 44), Rect2(749, 56, 93, 44), Rect2(842, 56, 94, 44)]
const CONSOLE: Texture2D = preload("res://assets/art/ui/upgrades.png")
## A cartridge in or ready to buy, one you cannot buy yet, and one on a shelf
## that is not open.
const CARTS: Texture2D = preload("res://assets/art/ui/carts.png")
const SHUT_SHELF := Color(0.13, 0.15, 0.17, 0.8)
const SHELF_X := 96.0
const SHELF_Y := 96.0
const SHELF := Vector2(488, 80)
const SHELF_STEP := 86.0
const LEDGE_Y := 62.0
const CART := Vector2(60, 58)
const CART_STEP := 78.0
## How far below the others a cartridge that is in sits.
const PUSHED := 9.0
const PUSH_SECONDS := 0.14
const PANEL := Rect2(656, 110, 280, 300)
const GOAL := Rect2(656, 426, 280, 82)

## The trees in the order of the tabs.
var _trees: Array[TreeDef] = []
var _tree: int = 0
var _picked: String = ""
var _tabs: Array[FaceButton] = []
var _carts: Dictionary[String, FaceButton] = { }
var _buy: Button
var _track: FaceButton
## The cartridge going in now, and how far it still stands out.
var _pushing: String = ""
var _out: float = 0.0


func build() -> void:
	_trees = screen.progression.trees.duplicate()
	_trees.sort_custom(
		func(a: TreeDef, b: TreeDef) -> bool:
			return DeckNews.comes_first(a.npc, b.npc),
	)
	for k: int in _trees.size():
		_tabs.append(FaceButton.make(self, TABS[k], show_tree.bind(k), _draw_tab.bind(k)))
	_buy = yellow("BUY", Rect2(674, 350, 118, 44), buy)
	_track = track_button(Rect2(800, 350, 118, 44), _track_picked, _is_tracked)
	_lay_out()


func tree() -> TreeDef:
	return _trees[_tree]


func tab(k: int) -> Button:
	return _tabs[k]


func cart(id: String) -> FaceButton:
	return _carts.get(id)


func buy_button() -> Button:
	return _buy


func track_picked_button() -> Button:
	return _track


## The upgrade that is picked, on the panel; null if none is (open_for).
func shown() -> UpgradeNode:
	return null if _picked.is_empty() else _node(_picked)


func show_tree(k: int) -> void:
	_tree = k
	screen.play(&"ui_select")
	_lay_out()
	refresh()


## Opens the tab `id` is on with nothing picked, for a lesson that has you pick it.
func open_for(id: String) -> void:
	pick(id)
	_picked = ""
	refresh()


## Opens the tab `id` is on, with it on the panel.
func pick(id: String) -> void:
	for k: int in _trees.size():
		for node: UpgradeNode in _trees[k].nodes:
			if node.id == id:
				if k != _tree:
					_tree = k
					_lay_out()
				_picked = id
	refresh()


func _node(id: String) -> UpgradeNode:
	for node: UpgradeNode in tree().nodes:
		if node.id == id:
			return node
	return tree().nodes[0]


func _verdict(node: UpgradeNode) -> UpgradeRules.Verdict:
	return UpgradeRules.verdict(screen.profile, screen.progression, tree(), node)


func _lay_out() -> void:
	for old: FaceButton in _carts.values():
		remove_child(old)
		old.queue_free()
	_carts.clear()
	for tier: int in range(1, UpgradeNode.TIERS + 1):
		var row: Array[UpgradeNode] = tree().nodes.filter(
			func(node: UpgradeNode) -> bool:
				return node.tier == tier,
		)
		var left: float = SHELF_X + (SHELF.x - CART_STEP * row.size() + 18.0) * 0.5
		for k: int in row.size():
			var at := Vector2(roundf(left + CART_STEP * k), _shelf_top(tier) + 2.0)
			_add_cart(row[k], at)
	_picked = _first_wanted()


func _add_cart(node: UpgradeNode, at: Vector2) -> void:
	var box := Rect2(at, CART)
	_carts[node.id] = FaceButton.make(self, box, _on_cart.bind(node.id), _draw_cart.bind(node))


## What to show first: something you can buy, else the first not owned.
func _first_wanted() -> String:
	var first: String = ""
	for node: UpgradeNode in tree().nodes:
		if _verdict(node) == UpgradeRules.Verdict.OK:
			return node.id
		if first.is_empty() and not screen.profile.unlocks.has(node.id):
			first = node.id
	return first if not first.is_empty() else tree().nodes[0].id


static func _shelf_top(tier: int) -> float:
	return SHELF_Y + SHELF_STEP * (UpgradeNode.TIERS - tier)


func _on_cart(id: String) -> void:
	_picked = id
	screen.play(&"ui_select")
	refresh()


func _is_tracked() -> bool:
	return screen.profile.tracked.has(_picked)


func _track_picked() -> void:
	screen.deeds.track(_picked)


func buy() -> void:
	var id: String = _picked
	if id.is_empty() or not screen.deeds.buy_upgrade(id):
		return
	_pushing = id
	_out = PUSHED
	var tween: Tween = create_tween()
	tween.tween_method(_push_to, PUSHED, 0.0, PUSH_SECONDS).set_trans(Tween.TRANS_QUART)
	tween.tween_callback(
		func() -> void:
			_pushing = "",
	)


func _push_to(out: float) -> void:
	_out = out
	if _carts.has(_pushing):
		_carts[_pushing].queue_redraw()


func confirm() -> void:
	if not _buy.disabled and _buy.visible:
		buy()


func refresh() -> void:
	var node: UpgradeNode = shown()
	var can_have: bool = node != null and _verdict(node) != UpgradeRules.Verdict.OWNED
	_buy.visible = can_have
	_track.visible = can_have
	_buy.disabled = can_have and _verdict(node) != UpgradeRules.Verdict.OK
	redraw_faces()

# --- Drawing ---


func _draw() -> void:
	_draw_case()
	for tier: int in range(1, UpgradeNode.TIERS + 1):
		_draw_shelf(tier)
	_draw_panel()
	_draw_goal()


func _open_tier() -> int:
	return SideQuestRules.open_tier(screen.profile, screen.progression, tree().npc)


func _draw_case() -> void:
	draw_texture(CONSOLE, Vector2.ZERO)
	# The bar is how much of this tab you own.
	var share: float = float(UpgradeRules.owned_in(screen.profile, tree())) / tree().nodes.size()
	draw_rect(Rect2(104, 78, roundf(424.0 * share), 4), UiStyle.QUEST)


func _draw_shelf(tier: int) -> void:
	var top: float = _shelf_top(tier)
	var open: bool = tier <= _open_tier()
	if not open:
		draw_rect(Rect2(SHELF_X, top, SHELF.x, LEDGE_Y), SHUT_SHELF)
		Ink.icon(self, "lock", Vector2(SHELF_X + 26, top + 35))
	for node: UpgradeNode in tree().nodes:
		if node.tier == tier and screen.profile.unlocks.has(node.id):
			var x: float = _carts[node.id].position.x + 22.0
			draw_rect(Rect2(x, top + 70, 16, 6), UiStyle.QUEST)


func _draw_cart(it: FaceButton, node: UpgradeNode) -> void:
	var result: UpgradeRules.Verdict = _verdict(node)
	var owned: bool = result == UpgradeRules.Verdict.OWNED
	var shut: bool = result == UpgradeRules.Verdict.TIER_LOCKED
	var colour: Color = UiStyle.department(tree().npc)
	var down: float = 0.0
	if owned:
		down = PUSHED - (_out if node.id == _pushing else 0.0)
	# A cartridge that is in goes behind the front of its shelf.
	var seen: float = minf(CART.y, LEDGE_Y - 2.0 - down)
	var frame: float = 0.0 if owned or result == UpgradeRules.Verdict.OK else 1.0
	var from := Rect2(CART.x * (2.0 if shut else frame), 0, CART.x, seen)
	it.draw_texture_rect_region(CARTS, Rect2(0, down, CART.x, seen), from)
	if owned:
		it.draw_rect(Rect2(6, down + 12, CART.x - 12, minf(42.0, seen - 12.0)), colour)
	var icon: String = UpgradeLook.icon_of(node)
	var zoom: float = 3.0 if UiIcons.has(icon) else 2.0
	var middle := Vector2(CART.x * 0.5, down + 33)
	Ink.icon(it, icon, middle, zoom, Color(1, 1, 1, 0.5 if shut else 1.0))
	if screen.profile.tracked.has(node.id):
		Ink.corner(it, Vector2(0, down))
	var edge := Rect2(0, down, CART.x, seen)
	if node.id == _picked:
		Ink.edge(it, edge.grow(4.0), UiStyle.BRAND, 4.0)
	elif it.is_hovered():
		Ink.edge(it, edge.grow(2.0), Color.WHITE, 2.0)


func _draw_tab(it: FaceButton, k: int) -> void:
	var npc: String = _trees[k].npc
	var on: bool = k == _tree
	var plain: Color = UiStyle.PLATE_HOVER if it.is_hovered() else UiStyle.PLATE
	it.draw_rect(it.area(), UiStyle.department(npc) if on else plain)
	var ink: Color = UiStyle.INK if on else UiStyle.PAPER
	Ink.say(it, QuestNotice.category(npc), it.area(), &"TitleS", ink, Ink.CENTRE)
	if UpgradeRules.buyable(screen.profile, screen.progression, _trees[k]) > 0:
		it.draw_rect(Rect2(it.size.x - 13, 5, 8, 8), UiStyle.INK if on else UiStyle.QUEST)


func _draw_panel() -> void:
	var node: UpgradeNode = shown()
	if node == null:
		return
	var result: UpgradeRules.Verdict = _verdict(node)
	var owned: bool = result == UpgradeRules.Verdict.OWNED
	if owned or result == UpgradeRules.Verdict.OK:
		Ink.edge(self, PANEL, UiStyle.QUEST if owned else UiStyle.BRAND)
	var left: float = PANEL.position.x + 18.0
	draw_rect(Rect2(left, 128, 244, 76), UiStyle.PLATE)
	var icon: String = UpgradeLook.icon_of(node)
	Ink.icon(self, icon, Vector2(left + 122, 166), 5.0 if UiIcons.has(icon) else 4.0)
	Ink.say(self, UpgradeLook.name_of(node).to_upper(), Rect2(left, 212, 244, 28), &"TitleM")
	var words: String = UpgradeLook.value_of(node, owned, screen.upgrade_base())
	var large: bool = Ink.wide(words, &"LargeText") <= 244.0
	Ink.say(self, words, Rect2(left, 240, 250, 28), &"LargeText" if large else &"Label")
	if owned:
		Ink.icon(self, "tick", Vector2(left + 122, 340), 5.0)
	else:
		_draw_cost(node, Rect2(left, 284, 244, 48))


func _draw_cost(node: UpgradeNode, box: Rect2) -> void:
	var bits: String = MothershipScreen.group(node.bits)
	var poor: bool = node.bits > screen.profile.bit_pool.bits
	var colour: Color = UiStyle.WARN_TEXT if poor else UiStyle.BITS
	Ink.bits(self, bits, box, true, colour)
	var x: float = maxf(box.position.x + Ink.bits_wide(bits, true) + 10.0, box.position.x + 68.0)
	var step: float = minf((box.end.x - x) / node.parts.size(), 58.0)
	for part: String in node.parts:
		var have: int = screen.profile.stash.count_of(part)
		var need: int = int(node.parts[part])
		Ink.icon(self, screen.catalog.item(part).icon, Vector2(x + step * 0.5, box.position.y + 12))
		var under := Rect2(x, box.position.y + 28, step, 18)
		var ink: Color = UiStyle.PAPER if have >= need else UiStyle.WARN_TEXT
		Ink.say(self, "%d/%d" % [have, need], under, &"Label", ink, Ink.CENTRE)
		x += step


## The shelf that opens next, and the quest that opens it.
func _draw_goal() -> void:
	var next: int = _open_tier() + 1
	if next > UpgradeNode.TIERS:
		return
	var quest: SideQuestDef = screen.deeds.news_of_deck().side_of(tree().npc)
	var at: Vector2 = GOAL.position
	Ink.icon(self, "lock", at + Vector2(26, 27))
	Ink.say(self, str(next), Rect2(at + Vector2(48, 12), Vector2(40, 30)), &"LargeText")
	if quest == null:
		return
	var done: int = SideQuestRules.progress(screen.profile, quest)
	var far: String = "%d/%d" % [done, quest.objective.count]
	var right := Rect2(at + Vector2(90, 12), Vector2(176, 30))
	Ink.say(self, far, right, &"LargeText", UiStyle.QUEST, Ink.RIGHT)
	var words := Rect2(at + Vector2(14, 46), Vector2(254, 34))
	Ink.wrap(self, quest.text, words)
