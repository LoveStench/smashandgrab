class_name SectionProfiler
extends RefCounted
## Dev-only lap timer for the raid frame. Off by default (begin and lap return
## at once); the perf probes switch it on and print report_lines(), so every
## probe run shows where the time went. Call begin() at the top of a function,
## then lap("name") after each section: a lap records the time since the last
## begin or lap.

var enabled: bool = false
## Samples in ms, one per lap call, by section name.
var samples: Dictionary[String, PackedFloat32Array] = { }

var _last: int = 0


func begin() -> void:
	if enabled:
		_last = Time.get_ticks_usec()


func lap(section: String) -> void:
	if not enabled:
		return
	var now: int = Time.get_ticks_usec()
	if not samples.has(section):
		samples[section] = PackedFloat32Array()
	samples[section].append((now - _last) / 1000.0)
	_last = now


func clear() -> void:
	samples.clear()


## One "PROF" line per section, sorted by name: count, average, p95 and max ms.
func report_lines() -> PackedStringArray:
	var lines := PackedStringArray()
	var names: Array[String] = samples.keys()
	names.sort()
	for section: String in names:
		var values: PackedFloat32Array = samples[section]
		lines.append(
			"PROF %-14s n=%d avg=%.3f p95=%.3f max=%.3f"
			% [
				section,
				values.size(),
				mean(values),
				percentile(values, 0.95),
				percentile(values, 1.0),
			]
		)
	return lines


## The machine a probe ran on, for PERF lines (results differ between PCs).
static func machine() -> String:
	return "%s (%d threads)" % [OS.get_processor_name(), OS.get_processor_count()]


static func mean(values: PackedFloat32Array) -> float:
	if values.is_empty():
		return 0.0
	var total: float = 0.0
	for v: float in values:
		total += v
	return total / values.size()


## Nearest-rank percentile (p in 0-1); 0 for no values.
static func percentile(values: PackedFloat32Array, p: float) -> float:
	if values.is_empty():
		return 0.0
	var sorted: PackedFloat32Array = values.duplicate()
	sorted.sort()
	var index: int = clampi(ceili(p * sorted.size()) - 1, 0, sorted.size() - 1)
	return sorted[index]
