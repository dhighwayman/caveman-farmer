class_name Dish
extends RefCounted

## What the cook makes out of what you grow: a row per dish, like every other
## table. `costs` is in crops (`Crop` kind -> how many, out of `Bag.crops` and
## the cantina's pots), `energy` what eating it gives back at once, and its
## picture is `icon_dish_<kind>.png` (`tools/make_icons.py`), the number being
## the file the way a villager's is its sheet.
##
## Eating is the one way to get energy back that is not sleeping, so a dish is
## priced in days of growing: the stew wants two crops, one of them the slowest,
## and gives the most.

const GACHAS := 0
const TORTA := 1
const PURE := 2
const GUISO := 3

const KINDS := {
	GACHAS: {"name": "Gachas de trigo", "costs": {Crop.TRIGO: 2}, "energy": 40},
	TORTA: {"name": "Torta de cebada", "costs": {Crop.CEBADA: 2}, "energy": 40},
	PURE: {"name": "Puré de guisantes", "costs": {Crop.GUISANTE: 2}, "energy": 50},
	GUISO: {"name": "Guiso de lentejas", "costs": {Crop.LENTEJA: 2, Crop.GUISANTE: 1},
		"energy": 90},
}

## The pictures of what you harvest (not the seed: `Crop.draw_seeds` is that),
## and of each dish, both drawn in `make_icons.py`.
const CROP_ICONS := [preload("res://assets/ui/icon_crop_0.png"),
	preload("res://assets/ui/icon_crop_1.png"), preload("res://assets/ui/icon_crop_2.png"),
	preload("res://assets/ui/icon_crop_3.png")]
const ICONS := [preload("res://assets/ui/icon_dish_0.png"),
	preload("res://assets/ui/icon_dish_1.png"), preload("res://assets/ui/icon_dish_2.png"),
	preload("res://assets/ui/icon_dish_3.png")]


## A price in crops as one line: "2 trigo + 1 guisantes".
static func bill(costs: Dictionary) -> String:
	var parts := PackedStringArray()
	for crop: int in costs:
		parts.append("%d %s" % [costs[crop], Crop.KINDS[crop]["name"].to_lower()])
	return " + ".join(parts)


## Crops as they would be said: "2 trigo y 1 guisantes".
static func listed(amounts: Dictionary) -> String:
	var parts := PackedStringArray()
	for crop: int in amounts:
		parts.append("%d %s" % [amounts[crop], Crop.KINDS[crop]["name"].to_lower()])
	if parts.size() <= 1:
		return "".join(parts)
	return ", ".join(parts.slice(0, parts.size() - 1)) + " y " + parts[-1]


## What a price in crops is drawn as in a balloon: a count and the crop's
## picture, the way `Speech.signs` draws materials.
static func signs(costs: Dictionary) -> Array:
	var out := []
	for crop: int in costs:
		if not out.is_empty():
			out.append(&"plus")
		if costs[crop] > 1:
			out.append(costs[crop])
		out.append(CROP_ICONS[crop])
	return out
