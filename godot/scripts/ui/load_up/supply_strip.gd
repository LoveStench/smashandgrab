class_name SupplyStrip
extends Panel
## The quartermaster's shelf on LOAD UP: stims, grenades and start buffs for the
## next raid, and what they cost. Paid at the launch, so all of it can still be
## put back. Rules: Quartermaster, StartBuffs.

const SUPPLIES: Array[Quartermaster.Supply] = [
	Quartermaster.Supply.STIM,
	Quartermaster.Supply.GRENADE,
]
const NAMES: Array[String] = ["STIMS", "GRENADES"]
## Where each supply's words, count and two buttons start.
const LEFT: Array[float] = [10.0, 126.0]
const MINUS: Array[float] = [50.0, 194.0]
const STEP := Vector2(22, 22)

var desk: LoadUp
var _counts: Array[Label] = []
var _minus: Array[Button] = []
var _plus: Array[Button] = []
var _buff: Button
var _total: Label


func setup(owner_desk: LoadUp) -> void:
	desk = owner_desk
	for k: int in SUPPLIES.size():
		ScreenParts.label(self, NAMES[k]).position = Vector2(LEFT[k], 12)
		var less: Button = _small("-", sell.bind(SUPPLIES[k]), MINUS[k])
		less.name = "Minus%d" % k
		_minus.append(less)
		var shown: Label = ScreenParts.label(self, "0")
		shown.position = Vector2(MINUS[k] + 22, 12)
		shown.size.x = 22
		shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_counts.append(shown)
		var more: Button = _small("+", buy.bind(SUPPLIES[k]), MINUS[k] + 44)
		more.name = "Plus%d" % k
		_plus.append(more)
	_buff = ScreenParts.button(self, "", desk.toggle_buffs, &"TabButton")
	_buff.name = "Buff"
	_buff.toggle_mode = true
	_buff.position = Vector2(268, 5)
	_buff.size = Vector2(66, 34)
	_buff.add_theme_font_override("font", UiStyle.font())
	_buff.add_theme_font_size_override("font_size", UiStyle.SMALL)
	_total = ScreenParts.label(self, "", UiStyle.BITS)
	_total.position = Vector2(286, 12)
	_total.size.x = 100
	_total.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _small(words: String, pressed: Callable, x: float) -> Button:
	var made: Button = ScreenParts.button(self, words, pressed, &"TabButton")
	made.add_theme_font_override("font", UiStyle.font())
	made.add_theme_font_size_override("font_size", UiStyle.SMALL)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var face: StyleBoxFlat = made.get_theme_stylebox(state, &"TabButton").duplicate()
		face.set_content_margin_all(0.0)
		face.border_width_bottom = 0
		made.add_theme_stylebox_override(state, face)
	made.position = Vector2(x, 11)
	made.size = STEP
	return made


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
		return "Not enough bits."
	return "That is as many as you can carry."


func total_text() -> String:
	return _total.text


func refresh() -> void:
	var loadout: Loadout = desk.screen.loadout
	var cart: Quartermaster = loadout.cart
	var def: MothershipDef = desk.screen.mothership_def
	var counts: Array[int] = [cart.stims, cart.grenades]
	if loadout.freebie:
		counts = [def.freebie_stims, def.freebie_grenades]
	for k: int in SUPPLIES.size():
		_counts[k].text = str(counts[k])
		_minus[k].visible = not loadout.freebie
		_plus[k].visible = not loadout.freebie
		_minus[k].disabled = cart.count(SUPPLIES[k]) == 0
	var cost: int = loadout.cost()
	var free: bool = cost == 0 and loadout.freebie
	_total.text = "FREE" if free else "%s bits" % MothershipScreen.group(cost)
	_refresh_buff(loadout.start_buffs)


## One slot shows its buff; more show how many are filled.
func _refresh_buff(buffs: StartBuffs) -> void:
	_buff.visible = buffs.slots > 0
	_buff.set_pressed_no_signal(desk.is_showing_buffs())
	if buffs.picked.is_empty():
		_buff.text = "BUFF"
	elif buffs.slots == 1:
		_buff.text = desk.buff(buffs.picked[0]).label(1)
	else:
		_buff.text = "BUFFS %d/%d" % [buffs.picked.size(), buffs.slots]
