class_name ShoalBody
extends RefCounted
## One member of the pack, or Her: what it is doing, and its place in the plan.
## Its position, health and facing live in the swarm, like any creature's.

enum State {
	FREE,
	GATHER, ## A Tug about to rush in and take hold.
	RUSH,
	LATCH,
	WIND, ## A Tug about to charge.
	RUN,
	AIM, ## A Gaffer about to throw its line.
	HOOK,
	FLY, ## A Tug the player threw.
}

var id: int = 0
## Its swarm index this tick.
var i: int = -1
var kind: String = ""
var state: State = State.FREE
## Time left of what it is doing, or before it may do the next thing.
var left: float = 0.0
var daze: float = 0.0
## Dazed by light: nothing shakes it off.
var blind: bool = false
## The way it charges or flies.
var along: float = 0.0
var phase: float = 0.0
## Time left of the glint off its shell.
var ping: float = 0.0
## How wide a Netter spreads, 0 to 1.
var spread: float = 0.3
## The ids a thrown Tug has hit.
var struck := PackedInt32Array()
var shove_wait: float = 0.0
## How far it is from the player, and how fast it is going to its place.
var at_distance: float = INF
var speed: float = 0.0
## On its way out: it only runs.
var leaving: bool = false
## Its place among its own kind and how many there are; the same in the cup
## round her landing spot (-1 if it has none) and in the whole pack.
var rank: int = 0
var ranks: int = 1
var cup: int = -1
var cups: int = 0
var place: int = 0
var places: int = 1


func tick(delta: float) -> void:
	left -= delta
	ping = maxf(ping - delta, 0.0)
	daze = maxf(daze - delta, 0.0)
	shove_wait = maxf(shove_wait - delta, 0.0)
	if daze <= 0.0:
		blind = false


func set_to(next: State, seconds: float) -> void:
	state = next
	left = seconds


## Knocked out of whatever it was doing.
func stun(seconds: float, rest: float) -> void:
	set_to(State.FREE, rest)
	daze = maxf(daze, seconds)


func is_up() -> bool:
	return daze <= 0.0 and state != State.FLY


## Places spread evenly about 0, `gap` apart.
static func fan(k: int, of: int, gap: float) -> float:
	return (k - (of - 1) * 0.5) * gap
