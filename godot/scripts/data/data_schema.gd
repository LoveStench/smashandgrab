class_name DataSchema
extends RefCounted
## Validates a parsed JSON dictionary against a field schema.
## A schema maps field name -> rule: {"type": TYPE_STRING | TYPE_FLOAT | TYPE_INT
## | TYPE_BOOL | TYPE_DICTIONARY | TYPE_ARRAY, "min": float, "max": float, "optional": bool,
## "values": Array[String] (allowed strings, or allowed array items),
## "min_items": int (arrays)}.
## JSON numbers parse as floats, so TYPE_INT accepts floats with no fraction.
## Unknown fields are errors, to catch typos.


## Returns one readable message per problem; empty means valid.
static func validate(data: Dictionary, schema: Dictionary) -> PackedStringArray:
	var errors := PackedStringArray()
	for field: String in schema:
		var rule: Dictionary = schema[field]
		if not data.has(field):
			if not rule.get("optional", false):
				errors.append("missing field '%s'" % field)
			continue
		var problem: String = _check_value(data[field], rule)
		if problem != "":
			errors.append("field '%s' %s" % [field, problem])
	for field: Variant in data:
		if not schema.has(field):
			errors.append("unknown field '%s'" % field)
	return errors


static func _check_value(value: Variant, rule: Dictionary) -> String:
	var wanted: int = rule["type"]
	match wanted:
		TYPE_STRING:
			if typeof(value) != TYPE_STRING or (value as String).is_empty():
				return "must be a non-empty string"
			if rule.has("values") and not (rule["values"] as Array).has(value):
				return "must be one of %s (got '%s')" % [", ".join(rule["values"]), value]
			return ""
		TYPE_DICTIONARY:
			return "" if typeof(value) == TYPE_DICTIONARY else "must be an object"
		TYPE_ARRAY:
			return _check_array(value, rule)
		TYPE_BOOL:
			return "" if typeof(value) == TYPE_BOOL else "must be true or false"
		TYPE_FLOAT, TYPE_INT:
			return _check_number(value, rule, wanted == TYPE_INT)
	return "has an unsupported schema type"


static func _check_array(value: Variant, rule: Dictionary) -> String:
	if typeof(value) != TYPE_ARRAY:
		return "must be an array"
	var items: Array = value
	if items.size() < int(rule.get("min_items", 0)):
		return "needs at least %d item(s)" % int(rule["min_items"])
	if rule.has("values"):
		for item: Variant in items:
			if not (rule["values"] as Array).has(item):
				return "items must be among %s (got '%s')" % [", ".join(rule["values"]), item]
	return ""


static func _check_number(value: Variant, rule: Dictionary, whole: bool) -> String:
	if typeof(value) != TYPE_FLOAT and typeof(value) != TYPE_INT:
		return "must be a number"
	var number: float = float(value)
	if whole and number != floorf(number):
		return "must be a whole number (got %s)" % number
	if rule.has("min") and number < float(rule["min"]):
		return "must be at least %s (got %s)" % [rule["min"], number]
	if rule.has("max") and number > float(rule["max"]):
		return "must be at most %s (got %s)" % [rule["max"], number]
	return ""


## Copies validated fields onto `target`, converting whole numbers for int
## properties (JSON has no int type).
static func apply(target: Object, data: Dictionary) -> void:
	for field: String in data:
		var value: Variant = data[field]
		if typeof(target.get(field)) == TYPE_INT:
			value = int(value)
		target.set(field, value)
