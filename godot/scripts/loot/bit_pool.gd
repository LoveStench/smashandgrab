class_name BitPool
extends RefCounted
## Bits taken home (carried out and recycled on the pod screen). Currency
## only, kept apart from the stash's items. Spent at the mothership later
## (Stage 5); session-only for now, like the stash.

var bits: int = 0


## Adds `amount` (negative amounts are ignored).
func add(amount: int) -> void:
	bits += maxi(amount, 0)
