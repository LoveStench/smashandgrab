class_name EntryBlur
extends Node2D
## Speed, as a blur away from where the ship is heading (Draft 91): it comes on
## with the afterburners, is thickest while the hull comes out of the hulk, and
## clears for the hit. Then again as you fly into the hole.

const SHADER := preload("res://resources/shaders/speed_blur.gdshader")
const MOST := 0.34
const AT_HIT := 0.1
const IN_HOLE := 0.3
## The hull's size (EntryHull.zoom) where the blur is thickest.
const THICKEST := 0.5
## Room for the shake.
const MARGIN := 40.0

var level: EntryLevel


func setup(entry_level: EntryLevel) -> void:
	level = entry_level
	var smear := ShaderMaterial.new()
	smear.shader = SHADER
	material = smear


func sync(_delta: float) -> void:
	var now: float = amount()
	# Drawn once as the ship leaves the barrel too, clear, so the shader is ready and does
	# not hold up the flight when it is first needed.
	visible = now > 0.005 or level.sequence.phase == EntrySequence.Phase.CLEAR
	var smear: ShaderMaterial = material
	smear.set_shader_parameter("amount", now)
	smear.set_shader_parameter("centre", level.backdrop().vanish() / EntryLevel.SCREEN)
	queue_redraw()


func amount() -> float:
	var seq: EntrySequence = level.sequence
	if seq.phase >= EntrySequence.Phase.IMPACT:
		return 0.0 if seq.frozen() else IN_HOLE * seq.progress() * seq.progress()
	if seq.boost() <= 0.0:
		return 0.0
	var near: float = level.hull().zoom()
	if near < THICKEST:
		return MOST * smoothstep(0.1, THICKEST, near)
	return lerpf(MOST, AT_HIT, smoothstep(THICKEST, EntryHull.HIT, near))


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, EntryLevel.SCREEN).grow(MARGIN), Color.WHITE)
