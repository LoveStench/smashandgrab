class_name RoomList
extends RefCounted
## The places on the deck (Draft 70), in the order they stand and of the number
## keys: what each is called, its icon (UiIcons), and the three pictures behind
## its "i".

const IDS: Array[String] = ["shop", "quests", "bench", "upgrades", "altar", "launch"]
const TITLES := {
	"shop": "SHOP",
	"quests": "MESS HALL",
	"bench": "BENCH",
	"upgrades": "UPGRADES",
	"altar": "ALTAR",
	"launch": "LAUNCH BAY",
	"bench_tune": "TUNE",
	"bench_rack": "FABRICATOR",
}
const ICONS := {
	"shop": "shop",
	"quests": "quest",
	"bench": "bench",
	"upgrades": "up",
	"altar": "altar",
	"launch": "launch",
}
## Room -> [words, icon] for each picture.
const HOW := {
	"shop": [
		["Buy guns, gear and parts with bits", "bits"],
		["New stock when the bar runs out", "rifle"],
		["Sell what you do not need", "scrap_plating"],
	],
	"quests": [
		["Take a bounty, then do it in a raid", "quest"],
		["Hand it in to the one who gave it", "bits"],
		["It opens the next tier of upgrades", "lock"],
	],
	"bench": [
		["Find a blueprint and learn it here", "blueprint"],
		["Bring back the parts it needs", "servo_motor"],
		["Craft it as often as you like", "bench"],
	],
	"bench_tune": [
		["Pay bits to roll a line again", "bits"],
		["Keep the old line or take the new one", "tick"],
		["Use up a piece to carry one of its lines over", "helmet_epic"],
	],
	"bench_rack": [
		["Put your best gear in: it stays safe", "armour_epic"],
		["Pay parts and bits for a copy to wear", "scrap_plating"],
		["Lost the set? Make it all again", "bench"],
	],
	"upgrades": [
		["Bounties open the tiers", "lock"],
		["Pay with bits and parts, in any order", "scrap_plating"],
		["Upgrades are yours for good", "tick"],
	],
	"altar": [
		["Lay down monster parts from your raids", "part_glass"],
		["Minor: swap one hulk for a new one", "launch"],
		["Major: new hulks, and harder ones for good", "black_heart"],
	],
	"launch": [
		["Wear gear from your stash", "helmet_rare"],
		["Die out there and you lose it", "launch"],
		["Freebie: free guns, your gear stays home", "smg"],
	],
}
