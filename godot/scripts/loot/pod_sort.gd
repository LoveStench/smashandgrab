class_name PodSort
extends RefCounted
## The pod screen's state and rules, with no scene (DESIGN §9, Stage 3b
## plan). The haul arrives as slots in the pod; the player picks slots and
## moves them between the pod and the recycler, recycles the recycler into
## bits, and launches once what is left in the pod fits the limit. Quest
## items can never be got rid of while their quest is open: the recycler
## refuses them (Draft 25). Once the quest is done a spare copy is an
## ordinary item (Draft 32, D5): `freed` lists those item ids.
## Carried and recycled bits go to the bit pool; kept slots go to the stash.

const POD := PodSlot.Place.POD
const RECYCLER := PodSlot.Place.RECYCLER

var catalog: ItemCatalog
var def: PodDef
var stash_free: int = 0
var slots: Array[PodSlot] = []
## Selected slot uids.
var selected: Dictionary[int, bool] = { }
## Bits carried out (never a slot) and bits recycled on this screen.
var bits_carried: int = 0
var bits_recycled: int = 0
## Bits paid per bit of an item's value; -1 is the pod recycler's poor rate.
var rate: float = -1.0
## Story items whose quests are done (QuestRules.freed_items).
var freed: Dictionary[String, bool] = { }
## Slots that go onto stacks already at home, so they need no stash slot.
var _joins: Dictionary[int, bool] = { }
## True if the haul is too big for the stash: the joining slots then come first,
## so the red ones are the ones that need room.
var _joins_first: bool = false


func _init(haul: RaidHaul, item_catalog: ItemCatalog, pod_def: PodDef, free_in_stash: int) -> void:
	catalog = item_catalog
	def = pod_def
	stash_free = free_in_stash
	bits_carried = haul.bits
	slots = PodRules.slots_for(haul.items, catalog)


## The stash's sorter (Stage 5 step 6), for the STASH tab and for selling
## (Draft 60: `sell_rate` of an item's value): the stash's slots (same uids) in
## the grid, nothing carried, no pod limit. After recycle(),
## remove_recycled() takes the slots that went out of the stash.
static func of_stash(
	stash: Stash,
	item_catalog: ItemCatalog,
	pod_def: PodDef,
	sell_rate: float = 1.0,
) -> PodSort:
	var sort := PodSort.new(RaidHaul.new(), item_catalog, pod_def, stash.capacity)
	sort.rate = sell_rate
	for kept: PodSlot in stash.slots:
		sort.slots.append(kept.copy())
	return sort


## Works out which slots join stacks in `stash` (the pod screen).
func join_to(stash: Stash) -> void:
	_joins.clear()
	var room: Dictionary[String, int] = { }
	for found: PodSlot in slots:
		if not room.has(found.item_id):
			room[found.item_id] = stash.room_on_stacks(found.item_id, catalog)
		if found.count <= room[found.item_id]:
			room[found.item_id] -= found.count
			_joins[found.uid] = true
	_joins_first = slots.size() > stash_free


func joins(found: PodSlot) -> bool:
	return _joins.has(found.uid)


## Takes the slots recycled here out of `stash`.
func remove_recycled(stash: Stash) -> void:
	var gone: Dictionary[int, bool] = { }
	for found: PodSlot in slots:
		if found.place == PodSlot.Place.GONE:
			gone[found.uid] = true
	var kept: Array[PodSlot] = []
	for found: PodSlot in stash.slots:
		if not gone.has(found.uid):
			kept.append(found)
	stash.slots = kept


## Slots in `place`, in display order: quest items first, then (in a haul too
## big for the stash) what joins a stack at home, then rarity, recycle
## value and count, highest first.
func in_place(place: PodSlot.Place) -> Array[PodSlot]:
	var found: Array[PodSlot] = []
	found.assign(
		slots.filter(
			func(candidate: PodSlot) -> bool:
				return candidate.place == place,
		)
	)
	found.sort_custom(_before)
	return found


## A story item that must go home (its quest is still open).
func is_quest(slot: PodSlot) -> bool:
	return catalog.item(slot.item_id).kind == "quest_story" and not freed.has(slot.item_id)


func quest_slots() -> int:
	return in_place(POD).filter(is_quest).size()


func limit() -> int:
	var joining: int = in_place(POD).filter(joins).size()
	return PodRules.limit(def.pod_capacity, stash_free + joining, quest_slots())


## What the take-home grid shows at `index`.
func state_at(index: int) -> PodRules.SlotState:
	return PodRules.state_at(index, def.pod_capacity, limit())


## Slots still to remove before launch.
func over_by() -> int:
	return maxi(in_place(POD).size() - limit(), 0)


func can_launch() -> bool:
	return over_by() == 0


func toggle(uid: int) -> void:
	if selected.has(uid):
		selected.erase(uid)
	elif slot(uid) != null:
		selected[uid] = true


func clear_selection() -> void:
	selected.clear()


func select_all(place: PodSlot.Place) -> void:
	for found: PodSlot in in_place(place):
		selected[found.uid] = true


func selected_in(place: PodSlot.Place) -> Array[PodSlot]:
	var picked: Array[PodSlot] = []
	picked.assign(
		in_place(place).filter(
			func(found: PodSlot) -> bool:
				return selected.has(found.uid),
		)
	)
	return picked


## Moves `moving` to `place` and drops them from the selection. Returns how
## many were refused (quest items never enter the recycler).
func move(moving: Array[PodSlot], place: PodSlot.Place) -> int:
	var refused: int = 0
	for found: PodSlot in moving:
		selected.erase(found.uid)
		if place == RECYCLER and is_quest(found):
			refused += 1
			continue
		found.place = place
	return refused


## Moves the selected slots of `from` across to the other side.
func move_selected(from: PodSlot.Place) -> int:
	return move(selected_in(from), RECYCLER if from == POD else POD)


## Shift+click: one slot straight across. Returns 1 if refused.
func send(uid: int) -> int:
	var found: PodSlot = slot(uid)
	if found == null or found.place == PodSlot.Place.GONE:
		return 0
	var one: Array[PodSlot] = [found]
	return move(one, RECYCLER if found.place == POD else POD)


## Bits the recycler's contents would pay now.
func recycle_value() -> int:
	var total: int = 0
	for found: PodSlot in in_place(RECYCLER):
		total += value_of(found)
	return total


func value_of(found: PodSlot) -> int:
	var share: float = rate if rate >= 0.0 else def.recycle_rate
	return roundi(catalog.item(found.item_id).recycle_bits * found.count * share)


## Recycles everything in the recycler. Returns the bits gained.
func recycle() -> int:
	var gained: int = recycle_value()
	for found: PodSlot in in_place(RECYCLER):
		found.place = PodSlot.Place.GONE
	bits_recycled += gained
	return gained


## Bits that go to the bit pool on launch.
func bits_home() -> int:
	return bits_carried + bits_recycled


## Stores what is in the pod and adds the bits. False (and nothing changes)
## while over the limit or with anything left in the recycler.
func launch(stash: Stash, pool: BitPool) -> bool:
	if not can_launch() or not in_place(RECYCLER).is_empty():
		return false
	stash.store_joined(in_place(POD), catalog)
	pool.add(bits_home())
	return true


func slot(uid: int) -> PodSlot:
	for found: PodSlot in slots:
		if found.uid == uid:
			return found
	return null


func _before(a: PodSlot, b: PodSlot) -> bool:
	var quest_a: bool = is_quest(a)
	if quest_a != is_quest(b):
		return quest_a
	if _joins_first and joins(a) != joins(b):
		return joins(a)
	var item_a: ItemDef = catalog.item(a.item_id)
	var item_b: ItemDef = catalog.item(b.item_id)
	if item_a.tier != item_b.tier:
		return item_a.tier > item_b.tier
	if item_a.recycle_bits != item_b.recycle_bits:
		return item_a.recycle_bits > item_b.recycle_bits
	if a.count != b.count:
		return a.count > b.count
	return a.uid < b.uid
