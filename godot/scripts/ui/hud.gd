extends CanvasLayer
## Raid HUD (look: docs/ui-style.md §7): health, oxygen and supplies on a plate
## top left, bits and haul top right, the two guns bottom left, the horde's anger
## down the right edge, a centre message and a debug line; and at the screen's
## edges the ways to a life pod, the prize and a bounty's item, the life pod's plate and vignette, and the run end receipt. Damage feedback (Draft 29): a health bar whose lost
## chunk lingers, a red hit flash and a low-health heartbeat and grey pulse
## (HurtFeedback). Everything is a plate, a bar or an arrow (HudParts).

const RUN_END_FONT := "res://assets/fonts/bungee.res"
const SCREEN_HEIGHT := 540.0
const OXYGEN_BLINK_HZ := 2.0
const BUFFS_AT := Vector2(12, 80)
## Round the words and the skull of the horde's meter.
const METER_ROOM := 4.0
## Between the plates of the two guns.
const GUN_GAP := 6.0
## A weapon just taken in hand is lit this long.
const SWAP_FLASH_SECONDS := 0.3
const SWAP_FLASH_COLOUR := Color(1.6, 1.4, 0.6)

## A low-health heartbeat is due (the level plays the cue at the player).
signal heartbeat

@onready var _health: HealthBar = $Health
@onready var _hit_flash: ColorRect = $HitFlash
@onready var _low_health: ColorRect = $LowHealth
@onready var _weapon: GunSlot = $Weapon
@onready var _second_weapon: GunSlot = $SecondWeapon
@onready var _message: Label = $Message
@onready var _debug: Label = $Debug
@onready var _gauge: ThreatGauge = $ThreatGauge
@onready var _threat_label: Label = $ThreatLabel
@onready var _oxygen: Label = $Oxygen
@onready var _pod: PodPlate = $PodPlate
@onready var _vignette: AngeredVignette = $Vignette
@onready var _run_end: PanelContainer = $RunEnd
@onready var _run_end_text: RichTextLabel = $RunEnd/Box/Text
@onready var _loot_plate: Panel = $LootPlate
@onready var _bits: Label = $LootPlate/Bits
@onready var _haul: Label = $LootPlate/Haul
@onready var _kit: HBoxContainer = $Kit
@onready var _oxygen_bar: OxygenBar = $OxygenBar
@onready var _oxygen_count: Label = $OxygenCount
@onready var _rank: RankBadge = $Rank
@onready var _pod_arrow: PodArrow = $PodArrow
@onready var _prize_arrow: PodArrow = _make_arrow("PrizeArrow", UiStyle.BRAND)
@onready var _quest_arrow: PodArrow = _make_arrow("QuestArrow", UiStyle.QUEST)
@onready var _wave_arrows: WaveArrows = $WaveArrows

var _message_time: float = 0.0
var _oxygen_low: bool = false
var _time: float = 0.0
var _toast: String = ""
## Where rank ups and rare loot are shouted; null in the sandbox.
var _callouts: RaidCallouts
var _last_rank: int = -1
var _kit_text: String = ""
var _hurt := HurtFeedback.new(GameData.feel())
## Buffs found and bought, and power-ups picked, under the status plate.
var _rows := BuffRows.new()
## Under every plate, over the fight.
var _minimap := Minimap.new()
var _in_hand: int = 0
var _swap_flash: float = 0.0


func _ready() -> void:
	_health.feedback = _hurt
	_run_end_text.minimum_size_changed.connect(_fit_run_end)
	add_child(_minimap)
	move_child(_minimap, ($StatusPlate as Panel).get_index())
	_rows.name = "Buffs"
	_rows.position = BUFFS_AT
	add_child(_rows)
	move_child(_rows, _pod_arrow.get_index())
	var catalog: ItemCatalog = GameData.catalog()
	($Kit/StimsIcon as TextureRect).texture = GunLooks.picture(catalog.item("stim"))
	($Kit/GrenadesIcon as TextureRect).texture = GunLooks.picture(catalog.item("grenade"))


## The level's callouts (RaidCallouts).
func set_callouts(callouts: RaidCallouts) -> void:
	_callouts = callouts


## Shares the level's FeelDef so F3 edits reach the damage feedback.
func set_feel(feel: FeelDef) -> void:
	_hurt.feel = feel


func set_health(health: float, max_health: float) -> void:
	_health.health = ceili(health)
	_health.max_health = roundi(max_health)
	_hurt.set_health(health, max_health)


func hurt_feedback() -> HurtFeedback:
	return _hurt


func health_text() -> String:
	return _health.text()


func hit_flash_alpha() -> float:
	return _hit_flash.color.a if _hit_flash.visible else 0.0


## The blue stim pulse (Draft 29); the level calls it on the stim cue.
func flash_stim() -> void:
	_hurt.stim()


## The full-screen flash colour now (alpha 0 when none).
func flash_colour() -> Color:
	return _hit_flash.color if _hit_flash.visible else Color(0, 0, 0, 0)


func low_health_visible() -> bool:
	return _low_health.visible


func threat_colour() -> Color:
	return _gauge.fill_colour()


## "1  SMG" and "2  SHOTGUN" under their pictures, the one in hand bright; an
## empty slot shows nothing. `ids` are the weapons' own ids, for the pictures.
func set_weapon(
	names: PackedStringArray,
	active: int,
	ids: PackedStringArray = PackedStringArray(),
) -> void:
	var slots: Array[GunSlot] = [_weapon, _second_weapon]
	if active != _in_hand:
		_swap_flash = SWAP_FLASH_SECONDS
	for slot: int in names.size():
		slots[slot].visible = not names[slot].is_empty()
		slots[slot].text = "%d  %s" % [slot + 1, names[slot].to_upper()]
		slots[slot].picture = GunLooks.gun(ids[slot], 2) if slot < ids.size() else null
		slots[slot].in_hand = slot == active
		slots[slot].modulate = Color.WHITE
	_second_weapon.position.x = _weapon.position.x + _weapon.wide() + GUN_GAP
	_in_hand = active


## Carried bits (spendable now) and the recycle value of carried items
## (HAUL leaves bits out, kit playtest).
func set_haul(bits: int, value: int) -> void:
	_loot_plate.visible = true
	_bits.text = str(bits)
	_haul.text = str(value)


## Stims and grenades carried (Q and G), and the dashes ready if the player
## has more than one. FULL marks a supply you cannot pick more of up.
func set_kit(
	stims: int,
	grenades: int,
	dashes: int = 1,
	max_dashes: int = 1,
	stims_full: bool = false,
	grenades_full: bool = false,
) -> void:
	_kit.visible = true
	var stim_words: String = "%d%s" % [stims, " FULL" if stims_full else ""]
	var grenade_words: String = "%d%s" % [grenades, " FULL" if grenades_full else ""]
	($Kit/Stims as Label).text = stim_words
	($Kit/Grenades as Label).text = grenade_words
	_kit_text = "STIM %s   GRENADE %s" % [stim_words, grenade_words]
	var dash: Label = $Kit/Dashes
	dash.visible = max_dashes > 1
	if dash.visible:
		dash.text = "DASH %d/%d" % [dashes, max_dashes]
		_kit_text += "   " + dash.text


## Rare or better loot was picked up: a ticket with its name in `colour`'s
## frame, and what it is when `def` is given; or its `purpose`, when it is a part
## of what you track.
func show_toast(
	item_name: String,
	colour: Color,
	def: ItemDef = null,
	catalog: ItemCatalog = null,
	purpose: String = "",
) -> void:
	_toast = "+ %s" % item_name.to_upper()
	if _callouts == null:
		return
	var words: String = ""
	var picture: Texture2D = null
	if def != null:
		words = "%s %s" % [def.rarity.capitalize(), ItemLook.word(def)]
		if not purpose.is_empty():
			words = purpose
		picture = LootIcons.texture(ItemLook.icon_frame(def, catalog), 2)
	_callouts.show_loot(item_name.to_upper(), words, colour, picture)


## The buffs found in the raid, a row each ("DMG +20%" and its pips).
func show_buffs(held: RunBuffs) -> void:
	_rows.show_rows(BuffRows.Group.FOUND, BuffRows.of_buffs(held))


## The same from words alone.
func set_buffs(labels: PackedStringArray) -> void:
	_rows.show_rows(BuffRows.Group.FOUND, BuffRows.of_words(labels, UiStyle.BITS))


## The run-start buffs, under a RUN START of their own.
func set_start_buffs(labels: PackedStringArray) -> void:
	_rows.show_rows(BuffRows.Group.BOUGHT, BuffRows.of_words(labels, UiStyle.PAPER))


## The picked power-ups: two pips for one held twice.
func show_picks(held: RunPicks) -> void:
	_rows.show_rows(BuffRows.Group.PICKED, BuffRows.of_picks(held))


func minimap() -> Minimap:
	return _minimap


func buff_rows() -> BuffRows:
	return _rows


func picks_text() -> String:
	return _words_of(BuffRows.Group.PICKED)


func start_buffs_text() -> String:
	var words: String = _words_of(BuffRows.Group.BOUGHT)
	return "" if words.is_empty() else BuffRows.BOUGHT_HEAD + "  " + words


func buffs_text() -> String:
	return _words_of(BuffRows.Group.FOUND)


func _words_of(group: BuffRows.Group) -> String:
	var lines := PackedStringArray()
	for row: BuffRows.Row in _rows.rows(group):
		lines.append(row.words)
	return "   ".join(lines)


## The last pickup shouted about.
func toast_text() -> String:
	return _toast


## The weapon in hand, as shown.
func weapon_text() -> String:
	return _weapon.text if _in_hand == 0 else _second_weapon.text


func kit_text() -> String:
	return _kit_text if _kit.visible else ""


func haul_text() -> String:
	return "BITS %s  HAUL %s" % [_bits.text, _haul.text] if _loot_plate.visible else ""


func set_debug(text: String) -> void:
	_debug.text = text


func show_message(text: String, seconds: float) -> void:
	_message.text = text
	_message.visible = true
	_message_time = seconds


## The horde's anger, and what it is worth.
func set_threat(meter: ThreatMeter) -> void:
	_gauge.visible = true
	_threat_label.visible = true
	_gauge.show_threat(meter)
	_rank.show_rank(meter)
	if _callouts != null and _last_rank >= 0 and meter.rank() > _last_rank:
		_callouts.shout(
			"THE HORDE IS %s" % ThreatMeter.MOODS[meter.rank()],
			"ALL LOOT X%s" % _rank.amount_text(),
			meter.rank(),
		)
	_last_rank = meter.rank()


## All of the horde's meter: the skull, the bar and its letters, LOOT and what it is
## worth, and HORDE under it.
func meter_box() -> Rect2:
	var all: Rect2 = _gauge.area().merge(_rank.area()).merge(_threat_label.get_global_rect())
	var screen := Rect2(Vector2.ZERO, Vector2(GameScreen.SOURCE_SIZE))
	return all.grow(METER_ROOM).intersection(screen.grow(-1.0))


## "S x3", with LOCKED once a life pod is set off.
func rank_text() -> String:
	return _rank.text() if _rank.visible else ""


## The way from the screen's centre to the life pod, in pixels.
func point_to_pod(offset: Vector2, urgent: bool, way: RouteGuide.Way = null) -> void:
	_pod_arrow.point(offset, urgent, way)


func colour_pod_arrow(colour: Color) -> void:
	_pod_arrow.colour = colour


func hide_pod_arrow() -> void:
	_pod_arrow.visible = false


## The same to the hulk's prize (Draft 68).
func point_to_prize(offset: Vector2, title: String, way: RouteGuide.Way = null) -> void:
	_prize_arrow.title = title.to_upper()
	_prize_arrow.point(offset, false, way)


func hide_prize_arrow() -> void:
	_prize_arrow.visible = false


func prize_arrow() -> PodArrow:
	return _prize_arrow


## And to a bounty's item on the floor.
func point_to_quest(offset: Vector2, title: String, way: RouteGuide.Way = null) -> void:
	_quest_arrow.title = title.to_upper()
	_quest_arrow.point(offset, false, way)


func hide_quest_arrow() -> void:
	_quest_arrow.visible = false


func quest_arrow() -> PodArrow:
	return _quest_arrow


## Once all three have looked: two that take one exit stand one above the other.
func stack_arrows() -> void:
	PodArrow.stack([_pod_arrow, _prize_arrow, _quest_arrow])


func _make_arrow(arrow_name: String, colour: Color) -> PodArrow:
	var arrow := PodArrow.new()
	arrow.name = arrow_name
	arrow.colour = colour
	arrow.visible = false
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(arrow)
	move_child(arrow, _pod_arrow.get_index())
	return arrow


## A wave is about to come from these places (world) for `seconds`.
func warn_of_wave(places: PackedVector2Array, seconds: float) -> void:
	_wave_arrows.warn(places, seconds)


func wave_arrows() -> WaveArrows:
	return _wave_arrows


func pod_arrow() -> PodArrow:
	return _pod_arrow


## The bar, the time beside it, and a big number for the last ten seconds.
func set_oxygen(seconds_left: float, low: bool, fraction: float) -> void:
	_oxygen.visible = true
	_oxygen_bar.visible = true
	_oxygen_bar.set_oxygen(fraction, low)
	_oxygen_low = low
	var whole: int = ceili(seconds_left)
	_oxygen.text = "%d:%02d" % [whole / 60, whole % 60]
	_oxygen_count.visible = whole > 0 and whole <= OxygenTank.COUNT_FROM and not _run_end.visible
	_oxygen_count.text = str(whole)


## The final oxygen countdown's number ("" when not counting).
func oxygen_count_text() -> String:
	return _oxygen_count.text if _oxygen_count.visible else ""


## The plate, countdown and vignette of the life pod set off; nothing while
## none is (or with null, once the raid is over).
func set_life_pod(pods: PodSet) -> void:
	var on: bool = pods != null and pods.alarm_active()
	_vignette.set_active(on)
	if on:
		_pod.show_pod(pods)
	else:
		_pod.visible = false


## `text` may carry BBCode (the LOST line is red); its first line is the title.
func show_run_end(text: String) -> void:
	var end: int = text.find("\n")
	var title: String = text if end < 0 else text.left(end)
	var rest: String = "" if end < 0 else text.substr(end)
	_run_end_text.text = "[font=%s][font_size=%d]%s[/font_size][/font]%s" % [
		RUN_END_FONT,
		UiStyle.TITLE_M,
		title,
		rest,
	]
	_run_end.visible = true
	if _callouts != null:
		_callouts.clear()
	_fit_run_end()


## The receipt is as long as its words, in the middle of the screen.
func _fit_run_end() -> void:
	_run_end.size.y = 0.0
	_run_end.position.y = roundf((SCREEN_HEIGHT - _run_end.size.y) * 0.5)


func hide_run_end() -> void:
	_run_end.visible = false


func vignette_active() -> bool:
	return _vignette.active


func oxygen_text() -> String:
	return "O2 " + _oxygen.text if _oxygen.visible else ""


func pod_text() -> String:
	return _pod.text if _pod.visible else ""


func run_end_text() -> String:
	return _run_end_text.get_parsed_text() if _run_end.visible else ""


func message_text() -> String:
	return _message.text if _message.visible else ""


func _process(delta: float) -> void:
	_time += delta
	_blink_oxygen()
	_show_hurt(delta)
	_show_swap(delta)
	if _callouts != null:
		_wave_arrows.keep_clear = _callouts.burst_area()
	if _message_time > 0.0:
		_message_time -= delta
		if _message_time <= 0.0:
			_message.visible = false


## The weapon just taken in hand glows, then settles.
func _show_swap(delta: float) -> void:
	if _swap_flash <= 0.0:
		return
	_swap_flash = maxf(_swap_flash - delta, 0.0)
	var slot: GunSlot = _weapon if _in_hand == 0 else _second_weapon
	slot.modulate = Color.WHITE.lerp(SWAP_FLASH_COLOUR, _swap_flash / SWAP_FLASH_SECONDS)


func _show_hurt(delta: float) -> void:
	_hurt.tick(delta)
	var alpha: float = _hurt.flash * _hurt.feel.hurt_flash_alpha * Settings.flash()
	var stim: float = _hurt.stim_flash * _hurt.feel.stim_flash_alpha * Settings.flash()
	_hit_flash.visible = alpha > 0.0 or stim > 0.0
	if alpha >= stim:
		_hit_flash.color = Color(RaidPalette.HURT_FLASH, alpha)
	else:
		_hit_flash.color = Color(RaidPalette.STIM_FLASH, stim)
	var grey: float = _hurt.feel.low_health_desaturate * (0.6 + 0.4 * _hurt.pulse())
	_low_health.visible = _hurt.is_low() and grey > 0.0
	(_low_health.material as ShaderMaterial).set_shader_parameter("amount", grey)
	while _hurt.beats > 0:
		_hurt.beats -= 1
		heartbeat.emit()


func _blink_oxygen() -> void:
	var dim: bool = _oxygen_low and fmod(_time * OXYGEN_BLINK_HZ, 1.0) < 0.5
	_oxygen.modulate = Color(1, 1, 1, 0.35) if dim else Color.WHITE
