class_name UiIcons
extends RefCounted
## The small interface icons (assets/art/ui/ui_icons.png, 12px frames left to
## right, made by tools/gen_ui_icons.gd): one for each place on the deck, and what
## the upgrades have no item for.

const ATLAS := "res://assets/art/ui/ui_icons.png"
const FRAME := 12
const NAMES: Array[String] = [
	"shop",
	"quest",
	"bench",
	"up",
	"altar",
	"launch",
	"pod",
	"read",
	"buff",
	"air",
	"sock",
	"dual",
	"lock",
	"tick",
	"mess",
]


static func has(icon: String) -> bool:
	return NAMES.has(icon)


static func texture(icon: String) -> Texture2D:
	var found := AtlasTexture.new()
	found.atlas = load(ATLAS)
	found.region = Rect2(maxi(NAMES.find(icon), 0) * FRAME, 0, FRAME, FRAME)
	return found


## The picture for an icon id: an interface icon, or the loot icon of that name.
static func any(icon: String) -> Texture2D:
	return texture(icon) if has(icon) else LootIcons.texture(LootIcons.frame(icon))
