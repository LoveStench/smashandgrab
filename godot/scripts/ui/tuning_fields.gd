class_name TuningFields
extends RefCounted
## Pure helpers for the tuning panel: which fields of a data schema can be
## tuned, the slider range and step for each, setting a value on a live def,
## and writing the tuned values back to the def's JSON file.


## Numeric fields of a schema, in schema order.
static func numeric_fields(schema: Dictionary) -> PackedStringArray:
	var fields := PackedStringArray()
	for field: String in schema:
		var wanted: int = schema[field]["type"]
		if wanted == TYPE_FLOAT or wanted == TYPE_INT:
			fields.append(field)
	return fields


## Slider range for a field: the schema's min and max, or up to three times
## the current value (at least min + 10) when the schema has no max.
static func range_for(rule: Dictionary, value: float) -> Vector2:
	var low: float = float(rule.get("min", minf(0.0, value)))
	var high: float = float(rule["max"]) if rule.has("max") else maxf(value * 3.0, low + 10.0)
	return Vector2(low, high)


## Slider step: 1 for whole numbers, otherwise finer the smaller the range.
static func step_for(rule: Dictionary, value_range: Vector2) -> float:
	if rule["type"] == TYPE_INT:
		return 1.0
	var span: float = value_range.y - value_range.x
	if span <= 0.5:
		return 0.001
	if span <= 2.0:
		return 0.01
	if span <= 40.0:
		return 0.1
	return 1.0


## Sets a field on a live def, clamped to the schema's limits, as an int for
## whole-number fields.
static func apply(def: Object, field: String, rule: Dictionary, value: float) -> void:
	if rule.has("min"):
		value = maxf(value, float(rule["min"]))
	if rule.has("max"):
		value = minf(value, float(rule["max"]))
	if rule["type"] == TYPE_INT:
		def.set(field, roundi(value))
	else:
		def.set(field, value)


## The original JSON with the numeric fields whose value changed replaced by
## the def's values (whole numbers written as ints). Untouched fields keep
## exactly what the file had, so an untouched file compares equal and is not
## rewritten (a 1.0 read from JSON is not the int 1).
static func save_dict(original: Dictionary, def: Object, schema: Dictionary) -> Dictionary:
	var out: Dictionary = original.duplicate()
	for field: String in numeric_fields(schema):
		if not out.has(field):
			continue
		var value: float = snappedf(float(def.get(field)), 0.0001)
		if _same_number(out[field], value):
			continue
		out[field] = int(value) if value == floorf(value) else value
	return out


static func _same_number(written: Variant, value: float) -> bool:
	var numeric: bool = typeof(written) == TYPE_FLOAT or typeof(written) == TYPE_INT
	return numeric and is_equal_approx(snappedf(float(written), 0.0001), value)


## Validates and writes `data` to a JSON file. Returns "" or the problem.
static func write(path: String, data: Dictionary, schema: Dictionary) -> String:
	var problems: PackedStringArray = DataSchema.validate(data, schema)
	if not problems.is_empty():
		return "%s: %s" % [path.get_file(), problems[0]]
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return "%s: cannot write (%s)" % [
			path.get_file(),
			error_string(FileAccess.get_open_error()),
		]
	file.store_string(JSON.stringify(data, "\t", false) + "\n")
	file.close()
	return ""
