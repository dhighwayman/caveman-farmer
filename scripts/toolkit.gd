class_name Toolkit
extends RefCounted

## The five things you can make, what they cost and how they are drawn.
##
## Same shape as `Harvestable.KINDS`: the tools differ only in what they take out
## of the bag, how many jobs they survive and which job they make cheaper, so one
## table covers all five and there is nothing to keep in sync. A kind's number is
## also its place in the quick bar, which is what makes `1`-`5` work without a
## lookup table of its own - a fifth tool is a row here and one more line in the
## input map, and nothing else anywhere.

## No tool: an empty pair of hands.
const NONE := -1

const FIRE := 0
const AXE := 1
const PICK := 2
const ROD := 3
const HOE := 4

## What the right tool takes off the price of a job. Half, because energy is the
## only real currency in the game: halving it is reason enough to carry an axe,
## and still leaves bare hands as a way to work.
const DISCOUNT := 0.5

## Everything the five differ in. `costs` is what making one takes out of your
## bag, `uses` how many jobs it survives before it breaks, `helps` which
## harvestable it halves the energy of — `Harvestable.GONE` for the two that help
## with no harvestable at all — and `acts` how the caveman moves while using it.
##
## The hoguera is the odd one and says something about the shape: it survives one
## "job", because its job is being put down. Carrying it and pressing the gather
## key plants it in the ground and it is gone from your hands, which is the same
## trick the rod pulled - what is in your hands decides what that key means - and
## it is why lighting a fire needed no key of its own either.
##
## `acts` is the whole reason a tool is visible at all. The axe still does not know
## how to chop: it knows that a `TREE` costs half and that it is swung *like this*,
## and `Player` owns what that looks like. `Player.NONE` is the same "matches
## nothing" value `helps` uses, for the one tool with no job of its own yet.
##
## `sign` is its pictogram (`Bubble.GLYPHS`), for when somebody draws it.
##
## Nobody knows how to make any of them to begin with. Each is learnt from a
## person: a villager with a `teaches` column in `Folk.KINDS` shows him how, and
## after that it is made at their side (`main.gd`'s `_bench`). Which tools he
## knows is read off how far those lessons have got (`Village.taught`), so it is
## not kept twice.
const KINDS := {
	FIRE: {"name": "Hoguera", "costs": {&"wood": 3, &"herb": 1},
		"uses": 1, "helps": Harvestable.GONE, "acts": Player.PLANT,
		"icon": preload("res://assets/ui/icon_fire.png"),
		"sign": &"fire"},
	AXE: {"name": "Hacha", "costs": {&"wood": 1, &"stone": 2},
		"uses": 30, "helps": Harvestable.TREE, "acts": Player.CHOP,
		"icon": preload("res://assets/ui/icon_axe.png"),
		"sign": &"axe"},
	PICK: {"name": "Pico", "costs": {&"wood": 1, &"stone": 2},
		"uses": 30, "helps": Harvestable.ORE, "acts": Player.MINE,
		"icon": preload("res://assets/ui/icon_pick.png"),
		"sign": &"pick"},
	ROD: {"name": "Caña", "costs": {&"wood": 1, &"herb": 1},
		"uses": 25, "helps": Harvestable.GONE, "acts": Player.CAST,
		"icon": preload("res://assets/ui/icon_rod.png"),
		"sign": &"rod"},
	HOE: {"name": "Azada", "costs": {&"wood": 2, &"stone": 2},
		"uses": 40, "helps": Harvestable.GONE, "acts": Player.TILL,
		"icon": preload("res://assets/ui/icon_hoe.png"),
		"sign": &"hoe"},
}

## What to call each resource when a recipe is read out.
const RESOURCES := {&"wood": "madera", &"stone": "piedra", &"herb": "hierba"}


## A bill of materials as one line of text: "1 madera + 2 piedra". Takes the costs
## rather than a kind, because the house's building stages are priced in the same
## materials and there is no reason for them to be read out differently.
static func bill(costs: Dictionary) -> String:
	var parts := PackedStringArray()
	for resource in costs:
		parts.append("%d %s" % [costs[resource], RESOURCES[resource]])
	return " + ".join(parts)


## Whether a bag holds enough. Lives here rather than in each of the places that
## ask, so a greyed-out button and the refusal behind it can never disagree.
static func can_pay(carried: Dictionary, costs: Dictionary) -> bool:
	for resource in costs:
		if carried.get(resource, 0) < costs[resource]:
			return false
	return true


## What a bag is short of a bill: resource -> how many more, only the ones that
## are short. Empty is "you can pay", which is `can_pay` said the other way round,
## and the two are written next to each other so they cannot come apart.
static func shortfall(carried: Dictionary, costs: Dictionary) -> Dictionary:
	var missing := {}
	for resource in costs:
		var short: int = costs[resource] - carried.get(resource, 0)
		if short > 0:
			missing[resource] = short
	return missing


## A shortfall as one line of Spanish: "Falta 1 madera", "Faltan 2 madera y 1
## piedra". Plural on the verb when more than one thing is missing in all, which
## is how anybody would say it.
static func lacking(missing: Dictionary) -> String:
	var total := 0
	for resource in missing:
		total += missing[resource]
	return ("Faltan " if total > 1 else "Falta ") + listed(missing)


## Amounts as they would be said: "1 madera", "1 madera y 2 piedra", "2 madera,
## 1 piedra y 1 hierba".
static func listed(amounts: Dictionary) -> String:
	var parts := PackedStringArray()
	for resource in amounts:
		parts.append("%d %s" % [amounts[resource], RESOURCES[resource]])
	if parts.size() == 1:
		return parts[0]
	return ", ".join(parts.slice(0, parts.size() - 1)) + " y " + parts[-1]


static func cost_text(kind: int) -> String:
	return bill(KINDS[kind]["costs"])


static func affordable(carried: Dictionary, kind: int) -> bool:
	return can_pay(carried, KINDS[kind]["costs"])


## Draws a tool inside `box`, faded by `alpha`.
##
## These four used to be drawn here out of lines and triangles, on the grounds that
## a shape built from the table cannot fall out of step with it. What changed is
## that the tools stopped being icons: the caveman now holds them, drawn, in
## his walk (`player_walk.png`), and a line-drawn axe with a blade next to a sprite swinging a
## blunt stone mallet is exactly the falling out of step that reasoning was meant
## to prevent. So the picture comes from the same generated art as the sprite, and
## the table holds it in a column like everything else.
##
## Centred rather than stretched, because the icons are imported at the size the
## slot shows them: 22x20 after padding, the same in the quick bar and in the
## workshop. `alpha` is what lets an empty slot show a ghost of the tool it is
## waiting for.
static func draw_icon(canvas: CanvasItem, kind: int, box: Rect2,
		alpha := 1.0) -> void:
	var icon: Texture2D = KINDS[kind]["icon"]
	canvas.draw_texture(icon,
		(box.position + (box.size - icon.get_size()) * 0.5).round(),
		Color(1.0, 1.0, 1.0, alpha))
