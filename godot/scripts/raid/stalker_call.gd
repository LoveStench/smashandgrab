class_name StalkerCall
extends RefCounted
## When the hulk's stalker comes (Draft 59, the Sixth Deepening): once a raid,
## after `after` seconds. It stays due until the raid finds it a place. Pure.

var creature: String = ""
var after: float = 0.0
var came: bool = false


func _init(creature_id: String, after_seconds: float) -> void:
	creature = creature_id
	after = after_seconds


func is_due(seconds: float) -> bool:
	return not came and not creature.is_empty() and seconds >= after
