class_name TestMess
extends RefCounted
## Hands a bounty in the way a player does: talks to `npc` in the mess hall and
## presses the button until the talk is over.

const MOST := 12


static func hand_in(screen: MothershipScreen, npc: String) -> void:
	var hall: MessHall = screen.quests()
	hall.seat(npc).pressed.emit()
	for k: int in MOST:
		if not hall.talk().is_open():
			return
		hall.talk().go_button().pressed.emit()
