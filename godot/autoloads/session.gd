extends Node
## What the player owns between raids, for this session only (Stage 3b plan
## D1): the stash (items) and the bit pool (currency), kept apart. Nothing is
## saved yet; save slots arrive with the mothership (Stage 5).

var stash := Stash.new()
var bit_pool := BitPool.new()


## Empties both (dev key F7 empties the stash only; tests reset everything).
func reset() -> void:
	stash = Stash.new()
	bit_pool = BitPool.new()
