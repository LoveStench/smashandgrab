class_name SupplyStrip
extends Panel
## Stims, grenades and start buffs for the next raid, along the foot of your kit
## on the LAUNCH BAY: how many of how many you can carry, and the buff slots, with
## a lock on those not bought. Paid at the launch, so all of it can still be put
## back. Rules: Quartermaster, StartBuffs.

const SUPPLIES: Array[Quartermaster.Supply] = [
	Quartermaster.Supply.STIM,
	Quartermaster.Supply.GRENADE,
]
const ICONS: Array[String] = ["stim", "grenade"]
const WIDE := 86.0
const STEP := Vector2(18, 21)
const BUFFS_X := 176.0
const BUFF_WIDE := 21.0

var desk: LoadUp
var _minus: Array[FaceButton] = []
var _plus: Array[FaceButton] = []
var _buff: FaceButton


func setup(owner_desk: LoadUp) -> void:
	desk = owner_desk
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for k: int in SUPPLIES.size():
		var x: float = WIDE * k + 66.0
		var more: Callable = buy.bind(SUPPLIES[k])
		var less: Callable = sell.bind(SUPPLIES[k])
		_plus.append(FaceButton.make(self, Rect2(Vector2(x, 2), STEP), more, _draw_step.bind("+")))
		_plus[k].name = "Plus%d" % k
		_minus.append(
			FaceButton.make(self, Rect2(Vector2(x, 25), STEP), less, _draw_step.bind("-"))
		)
		_minus[k].name = "Minus%d" % k
	var slots: int = desk.screen.progression.def.start_buffs.size()
	var box := Rect2(BUFFS_X, 2, BUFF_WIDE * slots, 44)
	_buff = FaceButton.make(self, box, desk.toggle_buffs, _draw_buffs)
	_buff.name = "Buff"


func _draw_step(it: FaceButton, words: String) -> void:
	var fill: Color = UiStyle.BUTTON_HOVER if it.is_hovered() else UiStyle.BUTTON
	it.draw_rect(it.area(), UiStyle.WELL if it.disabled else fill)
	var ink: Color = UiStyle.BLOCKED_TEXT if it.disabled else UiStyle.PAPER
	Ink.say(it, words, it.area(), &"Label", ink, Ink.CENTRE)


## One mark for each slot: what is in it, an empty one, or a lock.
func _draw_buffs(it: FaceButton) -> void:
	var buffs: StartBuffs = desk.screen.loadout.start_buffs
	var on: bool = desk.is_showing_buffs()
	it.draw_rect(it.area(), UiStyle.PLATE_HOVER if it.is_hovered() or on else UiStyle.WELL)
	for k: int in desk.screen.progression.def.start_buffs.size():
		var at := Vector2(BUFF_WIDE * (k + 0.5), 22)
		if k >= buffs.slots:
			Ink.icon(it, "lock", at, 1.0, Color(1, 1, 1, 0.6))
		else:
			var full: bool = k < buffs.picked.size()
			Ink.icon(it, "buff", at, 1.0, Color(1, 1, 1, 1.0 if full else 0.35))
			if full:
				it.draw_rect(Rect2(at.x - 8, 38, 16, 4), UiStyle.BRAND)


func buff_button() -> Button:
	return _buff


func buy(kind: Quartermaster.Supply) -> void:
	var cart: Quartermaster = desk.screen.loadout.cart
	if cart.buy(kind):
		desk.screen.play(&"vend_buy")
	else:
		desk.say(_refusal(cart, kind))
		desk.screen.play(&"kit_deny")
	desk.refresh()


func sell(kind: Quartermaster.Supply) -> void:
	var done: bool = desk.screen.loadout.cart.sell(kind)
	desk.screen.play(&"ui_select" if done else &"kit_deny")
	desk.refresh()


func _refusal(cart: Quartermaster, kind: Quartermaster.Supply) -> String:
	if cart.cost() + cart.price(kind) > cart.bits:
		return "Not enough bits"
	return "That is as many as you can carry"


## "3/5", the free ones counted.
func count_text(k: int) -> String:
	var def: MothershipDef = desk.screen.mothership_def
	var cart: Quartermaster = desk.screen.loadout.cart
	if desk.screen.loadout.freebie:
		return str([def.freebie_stims, def.freebie_grenades][k])
	return "%d/%d" % [cart.total(SUPPLIES[k]), cart.most(SUPPLIES[k])]


func refresh() -> void:
	var loadout: Loadout = desk.screen.loadout
	for k: int in SUPPLIES.size():
		_minus[k].visible = not loadout.freebie
		_plus[k].visible = not loadout.freebie
		_minus[k].disabled = loadout.cart.count(SUPPLIES[k]) == 0
		_minus[k].queue_redraw()
		_plus[k].queue_redraw()
	_buff.disabled = loadout.start_buffs.slots == 0
	_buff.queue_redraw()
	queue_redraw()


func _draw() -> void:
	if desk == null:
		return
	for k: int in SUPPLIES.size():
		Ink.icon(self, ICONS[k], Vector2(WIDE * k + 14, 24), 2.0)
		var box := Rect2(WIDE * k + 30, 0, 34, 48)
		Ink.say(self, count_text(k), box, &"LargeText", UiStyle.PAPER, Ink.CENTRE)
