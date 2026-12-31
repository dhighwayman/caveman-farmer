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
## There are seven rows, six of them teachers and the seventh a cook, and that is on purpose:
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
## What they say is not here: everybody's words are a Yarn script
## (`Dialogue`, `data/dialogos/`), a node for each moment - meeting you, telling
## you about their trade, thanking you, showing you their bench and their heap.
##
## `teaches` is the one column that makes a villager more than scenery: a tool
## from `Toolkit.KINDS` that this person knows how to make and you do not. Such a
## person is not about until they come to you (`Village.lessons`, which is
## also where you can read when), and when you talk to them they draw what the
## tool is made of. Talk to them again with that in your bag and you hand it
## over; they make the tool in front of you, and after that you know how.
##
## `comes` and `after` say when a teacher sets off to find you: `&"casa"` a
## little while after your house is finished, `&"cosecha"` after your first
## harvest, or `after` another teacher has taught you their tool, a little
## while after.
##
## `errand` is what they send you out for once they are settled (`Errand.KINDS`):
## something new for their trade, somewhere out in the world.
##
## `cooks` is the cook's instead of `teaches`: what he does at his bench is
## turn crops into dishes (`Dish.KINDS`).

## `invents` is the inventor's, besides his tool: at his bench he also makes
## the things you set down yourself (`Work.KINDS`).
##
## `builds` is what they ask of you after that: help putting up a building of
## theirs, a `House` kind, on the cells centred on `site`. `home` is its
## doorstep, which is where they have been living rough all along.
##
## `works` is their trade, plied once that building is up (or, for one who
## builds nothing, once they have taught you): what their routine's `trabajar`
## goes out to do. `props` is what they work at - `Harvestable` kinds, the
## nearest few to the routine's place - or `water` for somewhere to fish, and
## neither for a hunter, who works the open ground; `chips` is what flies off
## each blow (a `Puff` row), `carries` the material they take home (hugged on
## the way, `laden_of`, and its HUD icon flying in at the door), and `rod` and
## `spear` what they are seen to work with.
## What they bring home goes into the stores a load at a time, `GATHERS`
## loads a day (`Village.gathered`), out of sight as well as in it; after that
## the working part of the day is their own (`Village._pastime`); hungry, they
## bring fewer and slower (`Village.LOADS`, `SLOW`): a village going about its
## life, and what keeps it fed. They say so when they thank you (`main.gd`'s
## `_housed`).
##
## `upkeep` is what the village eats once they are housed, and they say so
## (`says`) when they thank you: `takes` of a store a day, `per` house standing
## (`PER_HOUSE`) or person living in the village (`PER_HEAD`). It is paid at
## dawn out of the stores alone, never the bag; a dawn with anything short
## leaves the village unhappy, a second one angry (`main.gd`'s `_feed_village`,
## warned of the evening before by `_warn_short`), and angry nobody sends you
## on errands or helps you build until a dawn is paid in full.
const KINDS := {
	FISHER: {"name": "Ameka", "errand": Errand.SHELL, "home": World.VILLAGE[&"pesquero"] + DOORSTEP,
		"focus": &"pesca", "roam": 4, "teaches": Toolkit.ROD,
		"builds": House.FISHERY, "site": World.VILLAGE[&"pesquero"], "after": MASON,
		"works": {"water": true, "chips": Puff.SPLASH, "carries": &"fish", "rod": true},
		"upkeep": {"takes": &"fish", "per": PER_HEAD,
			"says": "Cada uno en el pueblo se come un pescado al día. Que no falten en el almacén del pesquero, o nos enfadaremos."}},
	FARMER: {"name": "Bruk", "errand": Errand.FLAX, "home": World.VILLAGE[&"granero"] + DOORSTEP,
		"focus": &"campo", "roam": 5, "teaches": Toolkit.HOE, "sacks": true,
		"builds": House.GRANARY, "site": World.VILLAGE[&"granero"], "after": FISHER,
		"works": {"props": [Harvestable.BUSH, Harvestable.PICKED_BUSH],
			"chips": Puff.LEAVES, "carries": &"herb"},
		"upkeep": {"takes": Bag.HARVEST, "per": PER_HEAD,
			"says": "Y cada uno se come algo del campo al día: guarda la cosecha en la cantina, o el grano en el granero."}},
	ELDER: {"name": "Urko", "errand": Errand.YEW, "home": World.VILLAGE[&"carpintería"] + DOORSTEP,
		"focus": &"herramientas", "roam": 3,
		"teaches": Toolkit.AXE, "builds": House.WORKSHOP,
		"site": World.VILLAGE[&"carpintería"], "comes": &"casa",
		"works": {"props": [Harvestable.TREE], "chips": Puff.WOOD, "carries": &"wood"},
		"upkeep": {"takes": &"wood", "per": PER_HOUSE,
			"says": "Una casa se cae si no se remienda: una de madera al día por cada casa. Tenla siempre en el almacén de la carpintería."}},
	MASON: {"name": "Tarsa", "errand": Errand.OBSIDIAN, "home": World.VILLAGE[&"cantería"] + DOORSTEP,
		"focus": &"piedra", "roam": 3,
		"teaches": Toolkit.PICK, "builds": House.STONEYARD,
		"site": World.VILLAGE[&"cantería"], "after": ELDER,
		"works": {"props": [Harvestable.ORE], "chips": Puff.STONE, "carries": &"stone"},
		"upkeep": {"takes": &"stone", "per": PER_HOUSE,
			"says": "Y los muros piden piedra: una al día por cada casa. Que no falte en el almacén de la cantería."}},
	FIREKEEPER: {"name": "Ruma", "errand": Errand.RESIN, "home": World.VILLAGE[&"taller"] + DOORSTEP,
		"focus": &"fuego", "roam": 3, "teaches": Toolkit.FIRE, "after": FARMER,
		"builds": House.INVENTOR, "site": World.VILLAGE[&"taller"], "invents": true,
		"works": {"props": [Harvestable.TREE, Harvestable.STUMP, Harvestable.WOOD],
			"chips": Puff.WOOD, "carries": &"wood"}},
	HUNTER: {"name": "Dako", "errand": Errand.ANTLERS, "home": World.VILLAGE[&"ahumadero"] + DOORSTEP,
		"focus": &"caza", "roam": 4, "teaches": Toolkit.SPEAR,
		"builds": House.SMOKEHOUSE, "site": World.VILLAGE[&"ahumadero"],
		"after": FIREKEEPER,
		"works": {"chips": Puff.NONE, "carries": &"meat", "spear": true},
		"upkeep": {"takes": &"meat", "per": PER_HEAD,
			"says": "Cada uno en el pueblo se come una pieza de carne al día. Que no falte en el ahumadero."}},
	COOK: {"name": "Brak", "errand": Errand.HONEY, "home": World.VILLAGE[&"cantina"] + DOORSTEP,
		"focus": &"cocina", "roam": 2,
		"cooks": true, "comes": &"cosecha",
		"builds": House.CANTINA, "site": World.VILLAGE[&"cantina"]},
}

## How many loads of their trade a settled villager brings home a day.
const GATHERS := 5
## What an `upkeep` is counted by: the buildings standing finished, yours too,
## or the people living in the village, you not among them.
const PER_HOUSE := 0
const PER_HEAD := 1

## Where somebody who builds lives before their building is up: on the doorstep
## of its plot, three cells in front of its middle.
const DOORSTEP := Vector2i(0, 3)

## The fisherwoman, who teaches the rod once Tarsa has taught the pick and wants
## a fishing hut by the pond; the farmer, who teaches the hoe after her and
## wants a granary; and the fire-keeper, who teaches the fire you can carry,
## invents things and wants a workshop to make them in.
const FISHER := 0
const FARMER := 1
const FIREKEEPER := 22
## The hunter, who comes last of all and teaches the spear.
const HUNTER := 23
## The cook, who comes after your first harvest, teaches nothing and wants a
## cantina, where he cooks what you grow (`cooks`, `Dish.KINDS`).
const COOK := 24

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


## What a teacher says when you first talk to them: who they are (`meets`, its
## pages) over the tool, and then what it is made of making it. The bill is the
## tool's own row, so the words, the pictures and the price cannot disagree.
static func asking(who: int, meets: Array) -> Array:
	var kind: int = KINDS[who]["teaches"]
	var tool: StringName = Toolkit.KINDS[kind]["sign"]
	var costs: Dictionary = Toolkit.KINDS[kind]["costs"]
	var pages := meets.duplicate()
	pages[-1] = pages[-1] + [tool]
	return pages + [[KeyPad.keyed("Tráeme %s, dámelo {gather} y te enseño.") % Bag.listed(costs)]
		+ Speech.signs(costs) + [&"arrow", tool]]


## The sheet a villager is drawn from. Built from the number rather than stored,
## for the same reason a crop's kind is its row in `crop.png`: a column
## holding a path that is always the number with a prefix on it is a column that
## can disagree with the number.
static func sheet_of(who: int) -> Texture2D:
	return load("res://assets/villager_%02d.png" % who)


## The same walk with what they take home from work in their arms, for the way
## back (`Villager._carry`): a PixelLab state of the same person, walked with the
## same template, in the same rows.
static func laden_of(who: int) -> Texture2D:
	return load("res://assets/villager_%02d_carry.png" % who)


## At work at their bench indoors (`Villager.bench`): one row, the way their
## room's bench is, `WORK_FRAMES` frames - standing, then eight of their trade
## (PixelLab `work`, v3, one direction each).
const WORK_FRAMES := 9


static func work_of(who: int) -> Texture2D:
	return load("res://assets/villager_%02d_work.png" % who)


## Their sleep: one row of `SLEEP_FRAMES`, the last of a PixelLab "lies down
## and sleeps" clip, played there and back as breathing (`Villager.lie_down`).
const SLEEP_FRAMES := 3


static func sleep_of(who: int) -> Texture2D:
	return load("res://assets/villager_%02d_sleep.png" % who)
