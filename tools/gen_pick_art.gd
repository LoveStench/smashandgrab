extends SceneTree
## Generates the icons of the raid's pick-one power-ups (Draft 68; status:
## placeholder in the manifest): a strip of 16x16 frames, in the "icon" order
## of data/picks.json. Ink on a paper price card, which PickView draws. Made
## in-house because they must be told apart at a glance. Deterministic.
## Run from the project root:
##   & $env:GODOT_BIN --headless --path godot -s ..\tools\gen_pick_art.gd

const OUT := "res://assets/art/raid/picks.png"
const SIZE := 16
const COLOURS := {
	"#": Color("14120f"),
	"r": Color("c8202b"),
	"o": Color("ff8a3c"),
	"y": Color("e0a800"),
	"b": Color("1f7fa8"),
	"g": Color("8a8478"),
}
const FRAMES: Array = [
	[
		# hot heels: a boot with flames behind it
		"................",
		".......####.....",
		".......#gg#.....",
		".......#gg#.....",
		".......#gg#.....",
		"..r....#gg#.....",
		"..rr...#gg#.....",
		"r.ror..#gg###...",
		"rrroorr#gggg##..",
		"rrooyor#ggggg##.",
		"rooyyoo#gggggg#.",
		".royyyo########.",
		"..rooor##.####..",
		"...rrr..........",
		"................",
		"................",
	],
	[
		# live wire: a bolt
		"................",
		".........####...",
		"........#bb#....",
		".......#bb#.....",
		"......#bb#......",
		".....#bb#.......",
		"....#bbb####....",
		"...#bbbbbb#.....",
		"....####bb#.....",
		".......#b#......",
		"......#b#.......",
		".....#b#........",
		"....#b#.........",
		"....##..........",
		"....#...........",
		"................",
	],
	[
		# return to sender: a bullet turned round
		"................",
		"......####......",
		"....########....",
		"...###....###...",
		"..###......###..",
		"..##........##..",
		"............##..",
		"...r........##..",
		"..rrr.......##..",
		".rrrrr.....###..",
		"rrrrrrr...###...",
		"..rrr..#####....",
		"..rrr.####......",
		"................",
		"................",
		"................",
	],
	[
		# chain reaction: three bursts, each bigger
		"................",
		"...........#....",
		"........#.###.#.",
		".........#ooo#..",
		"........#oyyo#..",
		".......##oyyyo##",
		"........#oyyo#..",
		".....#...#ooo#..",
		"...#.#.#..###.#.",
		"....ooo....#....",
		"...#oyo##.......",
		"....ooo.........",
		".#.#.#.#........",
		"##o..#..........",
		".##.............",
		"................",
	],
	[
		# bone splinters: shards flying out
		"................",
		".#...........#..",
		".##.........##..",
		"..##...#...##...",
		"..###..#..###...",
		"...##..#..##....",
		"....#.###.#.....",
		"......rrr.......",
		".####rrrrr####..",
		"......rrr.......",
		"....#.###.#.....",
		"...##..#..##....",
		"..###..#..###...",
		"..##...#...##...",
		".##.........##..",
		".#...........#..",
	],
	[
		# nothing to lose: a cracked heart
		"................",
		"..####...####...",
		".#rrrr#.#rrrr#..",
		"#rrrrrr#.#rrrr#.",
		"#rrrrr#.#rrrrr#.",
		"#rrrrrr#.#rrrr#.",
		"#rrrrr#.#rrrrr#.",
		".#rrrrr#.#rrr#..",
		".#rrrr#.#rrrr#..",
		"..#rrrr#.#rr#...",
		"...#rr#.#rr#....",
		"....#rr#.##.....",
		".....##.##......",
		"......#.#.......",
		"................",
		"................",
	],
	[
		# cash back: a coin with a plus
		"................",
		".....######.....",
		"...##yyyyyy##...",
		"..#yyyyyyyyyy#..",
		"..#yyyy##yyyy#..",
		".#yyyyy##yyyyy#.",
		".#yyyyy##yyyyy#.",
		".#yy########yy#.",
		".#yy########yy#.",
		".#yyyyy##yyyyy#.",
		".#yyyyy##yyyyy#.",
		"..#yyyy##yyyy#..",
		"..#yyyyyyyyyy#..",
		"...##yyyyyy##...",
		".....######.....",
		"................",
	],
	[
		# shoulder charge: a ram and its lines
		"................",
		"........##......",
		"........###.....",
		"####....####....",
		"........#####...",
		"..############..",
		"..#############.",
		"######rrrr######",
		"######rrrr######",
		"..#############.",
		"..############..",
		"........#####...",
		"####....####....",
		"........###.....",
		"........##......",
		"................",
	],
]


func _initialize() -> void:
	var strip := Image.create(SIZE * FRAMES.size(), SIZE, false, Image.FORMAT_RGBA8)
	for k: int in FRAMES.size():
		_draw_frame(strip, k)
	var error: Error = strip.save_png(ProjectSettings.globalize_path(OUT))
	print("Wrote %s (%s)" % [OUT, error_string(error)])
	quit(0 if error == OK else 1)


func _draw_frame(strip: Image, k: int) -> void:
	for y: int in SIZE:
		var row: String = FRAMES[k][y]
		for x: int in mini(row.length(), SIZE):
			if COLOURS.has(row[x]):
				strip.set_pixel(k * SIZE + x, y, COLOURS[row[x]])
