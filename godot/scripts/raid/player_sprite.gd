class_name PlayerSprite
extends Sprite2D
## The player's sheet (art bible art_raid_player): a row per kind of gun in
## hand (WeaponDef.HELD, then a gun in each hand); in it standing, four frames
## of the run and two of the dash, left to right. The boosters burn only in the
## dash frames.

const STAND := 0
const RUN_FROM := 1
const RUN_FRAMES := 4
const DASH_FROM := 5
const DASH_FRAMES := 2
const RUN_FPS := 11.0
const DASH_FPS := 20.0

const FRAMES := DASH_FROM + DASH_FRAMES

var _seconds: float = 0.0
var _row: int = 0


## Shows the frame for how the player moves now.
func show_motion(moving: bool, dashing: bool, delta: float) -> void:
	_seconds = _seconds + delta if moving or dashing else 0.0
	frame = _row * FRAMES + frame_at(moving, dashing, _seconds)


## Shows the guns in hand (Armament.in_hands).
func hold(guns: Array[WeaponDef]) -> void:
	_row = row_of(guns)


static func row_of(guns: Array[WeaponDef]) -> int:
	if guns.size() > 1:
		return WeaponDef.HELD.size()
	if guns.is_empty() or guns[0] == null:
		return WeaponDef.HELD.find("rifle")
	return maxi(WeaponDef.HELD.find(guns[0].held), 0)


static func frame_at(moving: bool, dashing: bool, seconds: float) -> int:
	if dashing:
		return DASH_FROM + int(seconds * DASH_FPS) % DASH_FRAMES
	if moving:
		return RUN_FROM + int(seconds * RUN_FPS) % RUN_FRAMES
	return STAND
