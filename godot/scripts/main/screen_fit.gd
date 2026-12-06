class_name ScreenFit
extends RefCounted
## Pure maths for fitting the fixed internal game resolution into any window.
## The largest scale that fits is used (letterboxed if the aspect differs), so
## 1080p and 4K get exact 2x and 4x, and 1440p gets 2.667x through the
## sharp-bilinear shader. Scales a hair above a whole number snap down to it.

## How far above a whole number a scale may be and still snap down to it.
const INTEGER_SNAP := 0.01


## Returns the scale that fits `source_size` inside `window_size`, or 0.0 if
## either size has no area (minimised window, bad input).
static func scale_for(window_size: Vector2i, source_size: Vector2i) -> float:
	if not _has_area(window_size) or not _has_area(source_size):
		return 0.0
	var fit_x: float = float(window_size.x) / float(source_size.x)
	var fit_y: float = float(window_size.y) / float(source_size.y)
	var scale: float = minf(fit_x, fit_y)
	var whole: float = floorf(scale)
	if whole >= 1.0 and scale - whole < INTEGER_SNAP:
		return whole
	return scale


## Returns where the scaled game sits in the window: centred, on whole pixels.
static func fit_rect(window_size: Vector2i, source_size: Vector2i) -> Rect2:
	var scale: float = scale_for(window_size, source_size)
	var size: Vector2 = Vector2(source_size) * scale
	var offset: Vector2 = ((Vector2(window_size) - size) * 0.5).floor()
	return Rect2(offset.max(Vector2.ZERO), size)


static func _has_area(size: Vector2i) -> bool:
	return size.x > 0 and size.y > 0
