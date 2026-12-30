class_name HordeSkull
extends RefCounted
## The sheet of the burning skull on the horde's bar (art_horde_skull, made by
## tools/gen_horde_art.gd): eight frames across, a row for each mood of each rank.

enum Mood {
	BURNING,
	## The breath between waves: the fire is low and the eyes are nearly shut.
	HELD,
	## A kill just now: the fire jumps.
	FLARE,
}

const SHEET := "res://assets/art/ui/horde_skull.png"
const CELL := 96
const FRAMES := 8
## The middle of the head in a cell.
const HEAD := Vector2i(48, 62)
## Frames a second for C, B, A and S: it burns faster as it gets angrier.
const FPS: Array[float] = [3.0, 5.0, 8.0, 12.0]


## The part of the sheet to show `seconds` into the fire.
static func region(rank: int, mood: Mood, seconds: float) -> Rect2:
	var frame: int = posmod(floori(seconds * FPS[rank]), FRAMES)
	return Rect2(frame * CELL, (rank * Mood.size() + mood) * CELL, CELL, CELL)
