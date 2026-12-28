class_name ItemText
extends RefCounted
## Shared hover text for items (pod screen and the LAUNCH BAY): the flavour line,
## shown second under the name (owner feedback 2026-12-11; it replaces the
## weapons' old "Equip it on the LAUNCH BAY" line).

## Muted, so the name and the value lines stay the loud ones.
const FLAVOUR_COLOR := Color("9aa3ad")


## The item's flavour as BBCode in the muted colour; "" with no flavour.
static func flavour_line(def: ItemDef) -> String:
	if def.flavour.is_empty():
		return ""
	return "[color=#%s]%s[/color]" % [FLAVOUR_COLOR.to_html(false), def.flavour]
