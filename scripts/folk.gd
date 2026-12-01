class_name Folk
extends RefCounted

## The people who live here, one row each.
##
## The tenth table, and it follows the same rule as the other nine: a person is
## a row, not a branch. A villager's *number* is also its sheet - villager 7 is
## `assets/villager_07.png` - which is the same correspondence a tool's number
## has with its place in the quick bar, so there is nothing to keep in sync
## between this table and a directory listing.
##
## There are six rows, every one of them a teacher, and that is on purpose:
## the sheets are commissioned one at a time, from PixelLab at the player's own
## 48-pixel canvas so that a grown villager stands as tall as he does, and a
## villager joins the table when the art for that villager exists. Eighteen more
## are written out below, waiting, because the one column that had to be
## *measured* is already right in them.
##
## `home` is that column. A cell picked off the map by eye is a cell that turns
## out to be in the river, or inside a tree, or on top of a neighbour: each of
## the cells below was searched outwards from where the person was wanted until
## `World` agreed it was somewhere a person can stand, nothing is growing on it,
## and no one else is already there. They are written down rather than searched
## for at load because the answer cannot change while the world's numbers do not
## - which is the same bargain `World.FORDS` makes.
##
## `roam` is how far from home they will wander, and it is a column because it
## is genuinely different per person rather than a constant somebody would have
## to remember to special-case: a child does not leave the village, a hunter
## covers ground.
##
## `focus` is what they are for, and it is the one column nothing reads yet
## beyond the colour of the band they wear. The roles come later; this is where
## they will hang, and it is already what decided who lives where.
##
## Waiting on their art, with the cells already measured. Ten of them live
## within half a minute's walk of where you wake up and ten are out where their
## trade is - the quarry, the deep forest, the marsh - which is the split to
## keep as they come back: a village you can see all of at once is a village
## with nothing behind it.
##
##	2: {"name": "Cira", "home": Vector2i(199, 139), "focus": &"hierbas", "roam": 6},
##	3: {"name": "Dorn", "home": Vector2i(72, 84), "focus": &"madera", "roam": 4},
##	4: {"name": "Enna", "home": Vector2i(104, 164), "focus": &"campo", "roam": 5},
##	5: {"name": "Fesk", "home": Vector2i(98, 170), "focus": &"", "roam": 3},
##	6: {"name": "Gala", "home": Vector2i(101, 167), "focus": &"fuego", "roam": 2},
##	7: {"name": "Hurn", "home": Vector2i(112, 132), "focus": &"caza", "roam": 8},
##	8: {"name": "Ika", "home": Vector2i(96, 166), "focus": &"cuero", "roam": 4},
##	9: {"name": "Juno", "home": Vector2i(60, 72), "focus": &"madera", "roam": 5},
##	10: {"name": "Kesh", "home": Vector2i(103, 172), "focus": &"", "roam": 3},
##	11: {"name": "Lira", "home": Vector2i(175, 75), "focus": &"piedra", "roam": 5},
##	12: {"name": "Mok", "home": Vector2i(94, 170), "focus": &"cuero", "roam": 2},
##	13: {"name": "Nara", "home": Vector2i(106, 169), "focus": &"campo", "roam": 5},
##	14: {"name": "Odro", "home": Vector2i(99, 163), "focus": &"fuego", "roam": 3},
##	15: {"name": "Pila", "home": Vector2i(212, 159), "focus": &"hierbas", "roam": 6},
##	16: {"name": "Quel", "home": Vector2i(120, 150), "focus": &"caza", "roam": 8},
##	17: {"name": "Rhea", "home": Vector2i(93, 165), "focus": &"hierbas", "roam": 3},
##	18: {"name": "Suna", "home": Vector2i(100, 174), "focus": &"", "roam": 3},
##	19: {"name": "Turok", "home": Vector2i(207, 149), "focus": &"pesca", "roam": 4},
##
## `says` is what they tell you when you go up to them and press the action
## key: a row of pictograms (`Bubble.GLYPHS`), because nobody has words yet -
## what they are about, more or less.
##
## `teaches` is the one column that makes a villager more than scenery: a tool
## from `Toolkit.KINDS` that this person knows how to make and you do not. Such a
## person is not about until they come to you (`Village.lessons`, which is
## also where you can read when), and when you talk to them they draw what the
## tool is made of. Talk to them again with that in your bag and you hand it
## over; they make the tool in front of you, and after that you know how.
##
## `comes` and `after` say when a teacher sets off to find you: `&"cama"` the
## morning after your first night in your own bed, or `after` another teacher
## has taught you their tool, a little while after.
##
## `builds` is what they ask of you after that: help putting up a building of
## theirs, a `House` kind, on the cells centred on `site`. `home` is its
## doorstep, which is where they have been living rough all along.
const KINDS := {
	FISHER: {"name": "Ameka", "home": World.VILLAGE[&"pesquero"] + DOORSTEP,
		"focus": &"pesca", "roam": 4, "says": [&"rod"], "teaches": Toolkit.ROD,
		"builds": House.FISHERY, "site": World.VILLAGE[&"pesquero"], "after": MASON},
	FARMER: {"name": "Bruk", "home": World.VILLAGE[&"granero"] + DOORSTEP,
		"focus": &"campo", "roam": 5, "says": [&"hoe", &"plot"], "teaches": Toolkit.HOE,
		"builds": House.GRANARY, "site": World.VILLAGE[&"granero"], "after": FISHER},
	ELDER: {"name": "Urko", "home": World.VILLAGE[&"carpintería"] + DOORSTEP,
		"focus": &"herramientas", "roam": 3, "says": [&"wood", &"arrow", &"axe"],
		"teaches": Toolkit.AXE, "builds": House.WORKSHOP,
		"site": World.VILLAGE[&"carpintería"], "comes": &"cama"},
	MASON: {"name": "Tarsa", "home": World.VILLAGE[&"cantería"] + DOORSTEP,
		"focus": &"piedra", "roam": 3, "says": [&"stone", &"arrow", &"pick"],
		"teaches": Toolkit.PICK, "builds": House.STONEYARD,
		"site": World.VILLAGE[&"cantería"], "after": ELDER},
	FIREKEEPER: {"name": "Ruma", "home": Vector2i(93, 177), "focus": &"fuego",
		"roam": 3, "says": [&"fire"], "teaches": Toolkit.FIRE, "after": FARMER},
	HUNTER: {"name": "Dako", "home": World.VILLAGE[&"ahumadero"] + DOORSTEP,
		"focus": &"caza", "roam": 4, "says": [&"spear"], "teaches": Toolkit.SPEAR,
		"builds": House.SMOKEHOUSE, "site": World.VILLAGE[&"ahumadero"],
		"after": FIREKEEPER},
}

## Where somebody who builds lives before their building is up: on the doorstep
## of its plot, three cells in front of its middle.
const DOORSTEP := Vector2i(0, 3)

## The fisherwoman, who teaches the rod once Tarsa has taught the pick and wants
## a fishing hut by the pond; the farmer, who teaches the hoe after her and
## wants a granary; and the fire-keeper, who teaches the fire you can carry and
## builds nothing - she makes it wherever you find her.
const FISHER := 0
const FARMER := 1
const FIREKEEPER := 22
## The hunter, who comes last of all and teaches the spear.
const HUNTER := 23

## The old man who lives at the edge of the clearing. Twenty, past the numbers
## kept for those waiting on their art, so his sheet (`villager_20.png`) takes
## nobody's.
const ELDER := 20
## The stonemason, who comes once Urko has taught you the axe, teaches the pick
## and wants a stoneyard: a workshop and a store for cut stone.
const MASON := 21

## How far a lesson has got, per teacher. Nothing at all is "not yet": they have
## not come. `COMING` is on the way to you, `ASKING` has told you what they want,
## `TAUGHT` is done. After it, for one who `builds`: `BUILDING` while their house
## is going up, `HOUSED` once it is. Ordered, so "has taught" is `>= TAUGHT`.
const COMING := 0
const ASKING := 1
const TAUGHT := 2
const BUILDING := 3
const HOUSED := 4


## What a teacher draws when you first talk to them: the tool, and then what it
## is made of making it. The bill is the tool's own row, so the pictures and the
## price cannot disagree.
static func asking(kind: int) -> Array:
	var tool: StringName = Toolkit.KINDS[kind]["sign"]
	return [[tool], Speech.signs(Toolkit.KINDS[kind]["costs"]) + [&"arrow", tool]]


## The sheet a villager is drawn from. Built from the number rather than stored,
## for the same reason a crop's kind is its row in `crop.png`: a column
## holding a path that is always the number with a prefix on it is a column that
## can disagree with the number.
static func sheet_of(who: int) -> Texture2D:
	return load("res://assets/villager_%02d.png" % who)
