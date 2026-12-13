class_name FrameBudget
extends RefCounted
## How the frame probes judge their budgets (performance.md, 2026-12-13).
## The sim budget is per physics tick. The game CPU budget is per rendered
## frame that ran exactly one tick (a normal 60 fps frame). A frame that ran
## two or more ticks is catching up after a late frame: counting it as one
## frame made pass or fail timing luck, so it is counted on its own instead,
## and the probe fails if more than MAX_MULTI_TICK_SHARE of frames do it
## (a game that cannot keep up catches up on most frames).

const MAX_MULTI_TICK_SHARE := 0.1

var tick_ms := PackedFloat32Array()
var one_tick_cpu_ms := PackedFloat32Array()
var frames: int = 0
var multi_tick_frames: int = 0


## One rendered frame: the time of each physics tick it ran, and its view time.
func record(tick_usecs: PackedInt32Array, view_usec: int) -> void:
	frames += 1
	for usec: int in tick_usecs:
		tick_ms.append(usec / 1000.0)
	if tick_usecs.size() == 1:
		one_tick_cpu_ms.append((tick_usecs[0] + view_usec) / 1000.0)
	elif tick_usecs.size() > 1:
		multi_tick_frames += 1


func multi_tick_share() -> float:
	return multi_tick_frames / float(maxi(frames, 1))


## p95 of the sim per tick; INF if no tick ran.
func sim_p95() -> float:
	return percentile(tick_ms, 0.95)


## p95 of game CPU over one-tick frames; INF if there were none.
func cpu_p95() -> float:
	return percentile(one_tick_cpu_ms, 0.95)


## The probe's two PERF lines.
func report(probe: String, sim_budget: float, cpu_budget: float) -> PackedStringArray:
	return PackedStringArray(
		[
			(
				"PERF %s sim_tick_ms_avg=%.2f sim_tick_ms_p95=%.2f budget=%.1f"
				% [probe, mean(tick_ms), sim_p95(), sim_budget]
			),
			(
				"PERF %s game_cpu_ms_avg=%.2f game_cpu_ms_p95=%.2f budget=%.1f (one-tick frames) multi_tick_frames=%d/%d max=%d%%"
				% [
					probe,
					mean(one_tick_cpu_ms),
					cpu_p95(),
					cpu_budget,
					multi_tick_frames,
					frames,
					roundi(MAX_MULTI_TICK_SHARE * 100.0),
				]
			),
		]
	)


static func mean(values: PackedFloat32Array) -> float:
	var total: float = 0.0
	for v: float in values:
		total += v
	return total / maxf(values.size(), 1)


static func percentile(values: PackedFloat32Array, p: float) -> float:
	if values.is_empty():
		return INF
	var sorted: PackedFloat32Array = values.duplicate()
	sorted.sort()
	return sorted[clampi(int(p * sorted.size()), 0, sorted.size() - 1)]
