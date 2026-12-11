class_name EntrySpawn
extends RefCounted
## One foe entering the shmup (made by EntryWaves.spawns): when, what, where
## and how it moves. `x` is a lane, 0 (left) to 1 (right).

var at: float = 0.0
var foe: String = ""
var x: float = 0.5
var path: String = "dive"
var amp: float = 70.0
var stop_y: float = 0.25
var hold: float = 2.0
var carrier: bool = false
