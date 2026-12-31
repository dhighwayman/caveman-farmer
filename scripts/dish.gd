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
## and gives the most. And it gives back a part of a day, not a day: a plain
## dish an eighth of `main.gd`'s `MAX_ENERGY`, the stew a third. A furrow costs
## about 5 to till, sow and reap and its crop cooks into some 35, which is worth
## the days it took to grow - more, and a morning in the field would be a week's
## work for free, and sleeping would stop mattering.

const GACHAS := 0
const TORTA := 1
const PURE := 2
const GUISO := 3
## Roasted at any burning fire out of what you caught (`roasts`), not cooked by
## the cook: his bench leaves them out.
const PESCADO_ASADO := 4
const CARNE_ASADA := 5

## `fills` is how much of `main.gd`'s hunger (`FED`) a dish takes away.
const KINDS := {
	GACHAS: {"name": "Gachas de trigo", "costs": {Crop.TRIGO: 2}, "energy": 25, "fills": 45},
	TORTA: {"name": "Torta de cebada", "costs": {Crop.CEBADA: 2}, "energy": 25, "fills": 45},
	PURE: {"name": "Puré de guisantes", "costs": {Crop.GUISANTE: 2}, "energy": 35, "fills": 50},
	GUISO: {"name": "Guiso de lentejas", "costs": {Crop.LENTEJA: 2, Crop.GUISANTE: 1},
		"energy": 70, "fills": 80},
	PESCADO_ASADO: {"name": "Pescado asado", "costs": {}, "energy": 15, "fills": 35,
		"roasts": &"fish"},
	CARNE_ASADA: {"name": "Carne asada", "costs": {}, "energy": 20, "fills": 45,
		"roasts": &"meat"},
}

## What you caught, eaten as it is: a little hunger and a little energy, and
## the dish it roasts into at a fire, for much more of both.
const RAW := {
	&"fish": {"name": "Pescado crudo", "energy": 3, "fills": 12, "roasts": PESCADO_ASADO},
	&"meat": {"name": "Carne cruda", "energy": 4, "fills": 15, "roasts": CARNE_ASADA},
}

## The pictures of what you harvest (not the seed: `Crop.draw_seeds` is that),
## and of each dish, both drawn in `make_icons.py`.
const CROP_ICONS := [preload("res://assets/ui/icon_crop_0.png"),
	preload("res://assets/ui/icon_crop_1.png"), preload("res://assets/ui/icon_crop_2.png"),
	preload("res://assets/ui/icon_crop_3.png")]
const ICONS := [preload("res://assets/ui/icon_dish_0.png"),
	preload("res://assets/ui/icon_dish_1.png"), preload("res://assets/ui/icon_dish_2.png"),
	preload("res://assets/ui/icon_dish_3.png"), preload("res://assets/ui/icon_dish_4.png"),
	preload("res://assets/ui/icon_dish_5.png")]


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
