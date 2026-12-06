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
const SPEAR := 5

## What the right tool takes off the price of a job. Half, because energy is the
## only real currency in the game: halving it is reason enough to carry an axe,
## and still leaves bare hands as a way to work.
const DISCOUNT := 0.5

## And what it multiplies the yield of each blow by: a tree gives a log a blow
## to your fists and two to an axe. The tool pays twice - less sweat and more
## wood - so the first one you make is felt at once.
const YIELD := 2

## Everything the six differ in. `costs` is what making one takes out of your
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
## `verb` is the action button's word while it is the tool that decides what the
## key does: a rod in your hands and water near makes the key "Pescar".
##
## Nobody knows how to make any of them to begin with. Each is learnt from a
## person: a villager with a `teaches` column in `Folk.KINDS` shows him how, and
## after that it is made at their side (`main.gd`'s `_bench`). Which tools he
## knows is read off how far those lessons have got (`Village.taught`), so it is
## not kept twice.
const KINDS := {
	FIRE: {"name": "Hoguera", "verb": "Encender", "costs": {&"wood": 3, &"herb": 1},
		"uses": 1, "helps": Harvestable.GONE, "acts": Player.PLANT,
		"icon": preload("res://assets/ui/icon_fire.png"),
		"sign": &"fire"},
	AXE: {"name": "Hacha", "verb": "Talar", "costs": {&"wood": 1, &"stone": 2},
		"uses": 30, "helps": Harvestable.TREE, "acts": Player.CHOP,
		"icon": preload("res://assets/ui/icon_axe.png"),
		"sign": &"axe"},
	PICK: {"name": "Pico", "verb": "Picar", "costs": {&"wood": 1, &"stone": 2},
		"uses": 30, "helps": Harvestable.ORE, "acts": Player.MINE,
		"icon": preload("res://assets/ui/icon_pick.png"),
		"sign": &"pick"},
	ROD: {"name": "Caña", "verb": "Pescar", "costs": {&"wood": 1, &"herb": 1},
		"uses": 25, "helps": Harvestable.GONE, "acts": Player.CAST,
		"icon": preload("res://assets/ui/icon_rod.png"),
		"sign": &"rod"},
	HOE: {"name": "Azada", "verb": "Arar", "costs": {&"wood": 2, &"stone": 2},
		"uses": 40, "helps": Harvestable.GONE, "acts": Player.TILL,
		"icon": preload("res://assets/ui/icon_hoe.png"),
		"sign": &"hoe"},
	SPEAR: {"name": "Lanza", "verb": "Cazar", "costs": {&"wood": 2, &"stone": 1},
		"uses": 15, "helps": Harvestable.GONE, "acts": Player.THROW,
		"icon": preload("res://assets/ui/icon_spear.png"),
		"sign": &"spear"},
}

## The masters' tools: one better version of each teacher's tool, made at their
## bench once they have taught you the plain one. What makes them hard is the
## price: besides materials, `finds` - what the villagers' errands bring back
## from the far ends of the map (`Errand.KINDS`), counted out of what you have
## handed over (`Bag.finds_given`) - so each is several errands' worth of
## walking. A master tool replaces the plain one in its slot and never wears out
## (`Bag.masters`); what it does better is in the code that uses it, a line
## each: `MASTER_YIELD` for the axe and the pick, `MASTER_CATCH` fish for the
## rod, `MASTER_AIM` more to hit for the spear, and a furrow `MASTER_FURROW`
## wide for the plough.
const MASTERS := {
	AXE: {"name": "Hacha de obsidiana", "costs": {&"wood": 4, &"stone": 4},
		"finds": {Errand.OBSIDIAN: 1, Errand.YEW: 1},
		"does": "No se rompe nunca y saca tres troncos por golpe.",
		"icon": preload("res://assets/ui/icon_axe_master.png")},
	PICK: {"name": "Pico de asta", "costs": {&"wood": 3, &"stone": 5},
		"finds": {Errand.ANTLERS: 1, Errand.YEW: 1},
		"does": "No se rompe nunca y saca tres piedras por golpe.",
		"icon": preload("res://assets/ui/icon_pick_master.png")},
	ROD: {"name": "Caña de lino", "costs": {&"wood": 3, &"herb": 3},
		"finds": {Errand.FLAX: 1, Errand.SHELL: 1},
		"does": "No se rompe nunca y saca dos peces de cada vez.",
		"icon": preload("res://assets/ui/icon_rod_master.png")},
	HOE: {"name": "Arado", "costs": {&"wood": 5, &"stone": 4},
		"finds": {Errand.YEW: 1, Errand.FLAX: 1},
		"does": "No se rompe nunca y abre tres surcos de una pasada.",
		"icon": preload("res://assets/ui/icon_hoe_master.png")},
	SPEAR: {"name": "Lanza de obsidiana", "costs": {&"wood": 3, &"stone": 2},
		"finds": {Errand.OBSIDIAN: 1, Errand.ANTLERS: 1},
		"does": "No se rompe nunca y acierta mucho más.",
		"icon": preload("res://assets/ui/icon_spear_master.png")},
}
const MASTER_YIELD := 3
const MASTER_CATCH := 2
const MASTER_AIM := 25
const MASTER_FURROW := 3
## A master tool's row on a bench: past every tool and every work (`Work.ROW`).
const MASTER_ROW := 200


## What a tool is drawn as: the master's picture once you have it.
static func icon_of(kind: int, master: bool) -> Texture2D:
	return MASTERS[kind]["icon"] if master and MASTERS.has(kind) else KINDS[kind]["icon"]


## A master tool's finds as they would be said: "1 obsidiana + 1 madera de tejo".
static func finds_bill(finds: Dictionary) -> String:
	var parts := PackedStringArray()
	for find: int in finds:
		parts.append("%d %s" % [finds[find], Errand.KINDS[find]["name"]])
	return " + ".join(parts)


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
		alpha := 1.0, master := false) -> void:
	var icon := icon_of(kind, master)
	canvas.draw_texture(icon,
		(box.position + (box.size - icon.get_size()) * 0.5).round(),
		Color(1.0, 1.0, 1.0, alpha))
