# 55. Tarsa y la cantería

Llega la segunda maestra: Tarsa, la cantera. Viene en cuanto Urko te ha enseñado
el hacha, te enseña a hacer el pico y te pide ayuda con su cantería, que es a la
vez taller y almacén de piedra.

## La cantera

Tarsa se dibuja como todos: un personaje v3 de 48 píxeles en PixelLab, con la
plantilla `walking-8-frames`.

```bash
python3 tools/pixellab.py art_src/pixellab/tarsa48 Walking villager_21.png \
    east south-east south south-west west north-west north north-east
```

Es el número 21 (`Folk.MASON`). En su fila de `Folk.KINDS` hay una columna nueva,
`after`: el maestro que tiene que enseñarte antes. En cuanto Urko te enseña el
hacha, ella pasa a `COMING`. Sale a buscarte medio minuto después
(`NEXT_TEACHER`, `_due`), para no llegar pegada a él. Urko tiene `comes: cama`,
que es lo que antes estaba escrito en el código: viene tras tu primera noche en
la cama.

Con ella todo va igual que con Urko. Le hablas con `E` y dibuja un pico y lo que
cuesta. Se lo traes, le vuelves a hablar, te hace el pico y ya sabes hacerlo.

## La cantería

Después te pide su casa, `House.STONEYARD`, al oeste del claro. Se construye en
tres etapas:

1. Muros de piedra seca.
2. Techo de losas de piedra sobre postes.
3. Una mesa de piedra con mazo y cinceles, y un montón de sillares cortados, que
   la convierte también en almacén de piedra.

Casi todo se hace con piedra, como es lógico. Los dibujos vuelven a ser estados
de PixelLab de la cantería terminada:

```bash
python3 tools/pixellab.py objects art_src/pixellab/objects stoneyard.png \
    "home_00&cant_1&cant_2&cant_3&cant_4&cant_5&cant_6"
```

## Dos maestros

Con dos maestros, el nombre de Urko tiene que salir del código:

- `main.gd` guarda los edificios en `_sites` (maestro -> `House`), y se graban
  en la partida como `sites`.
- La primera noche en la cama llama a quien tenga `comes: cama`.
- `_buildings`, `_covered` y `_blocked` preguntan por todos los edificios.

Un tercer maestro será una fila en `Folk.KINDS`, otra en `House.KINDS` y un
fichero de rutina.

## Compruébalo

Aprende el hacha con Urko y espera fuera: al rato llega Tarsa. Háblale, tráele lo
que dibuja, aprende el pico y levanta su cantería con `B`.

## Los ficheros

**`scripts/folk.gd`**

```gdscript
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
## There are two rows for now, and that is on purpose. Twenty placeholders drawn
## by a script are twenty people who all move like the same person; the real
## sheets are commissioned one at a time, from PixelLab at the player's own
## 48-pixel canvas so that a grown villager stands as tall as he does, and a
## villager joins the table when the art for that villager exists. The other nineteen are written out below
## rather than deleted, because the one column that had to be *measured* is
## already right in them.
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
## person is not about until they come to you (`main.gd`'s `_lessons`, which is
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
	0: {"name": "Ameka", "home": Vector2i(96, 126), "focus": &"pesca", "roam": 4,
		"says": [&"rod"]},
	1: {"name": "Bruk", "home": Vector2i(168, 91), "focus": &"piedra", "roam": 5,
		"says": [&"pick", &"stone"]},
	ELDER: {"name": "Urko", "home": Vector2i(102, 187), "focus": &"herramientas",
		"roam": 3, "says": [&"wood", &"arrow", &"axe"], "teaches": Toolkit.AXE,
		"builds": House.WORKSHOP, "site": Vector2i(102, 184), "comes": &"cama"},
	MASON: {"name": "Tarsa", "home": Vector2i(79, 181), "focus": &"piedra",
		"roam": 3, "says": [&"stone", &"arrow", &"pick"], "teaches": Toolkit.PICK,
		"builds": House.STONEYARD, "site": Vector2i(79, 178), "after": ELDER},
}

## The old man who lives at the edge of the clearing. Twenty, past the nineteen
## waiting for their art, so his sheet (`villager_20.png`) takes nobody's number.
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

## Each tool's pictogram.
const TOOL_SIGNS := {Toolkit.FIRE: &"fire", Toolkit.AXE: &"axe", Toolkit.PICK: &"pick",
	Toolkit.ROD: &"rod", Toolkit.HOE: &"hoe"}


## Materials as pictures: one picture per piece, so two stones are two stones and
## nobody has to have invented numbers. `plus` between kinds.
static func signs(amounts: Dictionary) -> Array:
	var row := []
	for resource: StringName in amounts:
		if not row.is_empty():
			row.append(&"plus")
		for i in amounts[resource]:
			row.append(resource)
	return row


## What a teacher draws when you first talk to them: the tool, and then what it
## is made of making it. The bill is the tool's own row, so the pictures and the
## price cannot disagree.
static func asking(kind: int) -> Array:
	var tool: StringName = TOOL_SIGNS[kind]
	return [[tool], signs(Toolkit.KINDS[kind]["costs"]) + [&"arrow", tool]]


## The sheet a villager is drawn from. Built from the number rather than stored,
## for the same reason a crop's kind is its row in `crop.png`: a column
## holding a path that is always the number with a prefix on it is a column that
## can disagree with the number.
static func sheet_of(who: int) -> Texture2D:
	return load("res://assets/villager_%02d.png" % who)
```

**`scripts/house.gd`**

```gdscript
class_name House
extends Node2D

## The shelter, put up in three goes: a stone floor, log walls, a thatch roof.
##
## Same shape as the props and the tools — the three stages are one behaviour with
## three sets of numbers, so `STAGES` is the whole design and how far down it you
## are is a single integer. Only a finished house is worth sleeping in, which is
## what makes the last stage feel like arriving somewhere.
##
## It used to be drawn - log walls rising up the screen from their ground lines, a
## thatch roof in courses, a ridge pole - because a hut is a box and a pitched
## roof and drawing it meant it would fit whatever `SIZE` was. PixelLab drew all
## three stages of it in the same three-quarter view the rest of the game is seen
## in, with more in them than the drawing ever had, and `SIZE` had been three since
## the day it was written. So the stages are pictures now, one per row of
## `house.png`, and the finished house has smoke coming out of it, which is the
## one thing that says somebody lives there. The house grew to five cells, and
## PixelLab drew it again, bigger - but at an angle, a diagonal house in a game
## seen from the front, so it filled the bottom of its square and left the back
## two rows empty. It is drawn a third time now, square on, as wide as its five
## cells and as tall as them, and its smoke is drawn here: PixelLab's came out
## as white sticks, so it is a few puffs that rise, drift and thin out, the way
## the fire's glow is.
##
## Its roof was a long ridge with tall plank gables at either end, which looked
## like one house cut out of a terrace. From the walls up it is drawn a fourth
## time, with a hipped roof - thatch down all four sides - and four walls of the
## same low height, so it stands on its own. Its door was then made big enough
## for him - in the finished picture by PixelLab, with the thatch lifted in an
## arch over it, and in the others by copying that door into them, because asked
## for separately each stage drew a door of its own width.
##
## And it goes up a picture at a time. It used to be the finished drawing cut
## off at a height, which put the top half of a door frame on bare earth; now
## every blow of the building puts up the next of `PICTURES`, each a PixelLab
## *state* of the finished house - asked for backwards, a piece taken away at a
## time, so they are all the same house on the same canvas.

## And there is more than one now. Urko's workshop goes up the same way, on the
## same five cells, a picture a blow - but it is a different building: an open
## shed on posts, then its thatch, then a bench, a sawhorse and a woodpile
## inside. So what differs between them is a row of `KINDS`, like everything
## else here, and the constants below are the house's row, kept by name because
## the house is what most of the game means by a house.

## How many cells on a side. Odd, so it can be centred on the cell you are
## standing on when you found it — you build the house around yourself. Five,
## where it was three: a house for a family in the middle of a clearing for a
## village, and big enough that walking round it to build it is a walk.
const SIZE := 5

const FLOOR := 0
const WALLS := 1
const ROOF := 2
## Nothing left to build.
const DONE := 3

## What each stage takes out of your bag and out of you. The materials are the
## obvious ones — stones underfoot, logs standing up, straw overhead — which is
## what lets you read the costs without a legend, and the energy is priced so that
## no stage fits in a single tired afternoon.
##
## `acts` is the gesture he works it with and `chips` what flies off each time -
## stones are set down crouching, logs are knocked in with both fists, and thatch
## is bent over and tucked - so that walking round the plot raising a stage looks
## like the stage it is.
const STAGES := [
	{"name": "Suelo", "costs": {&"stone": 8, &"wood": 2}, "energy": 10,
		"acts": Player.PLANT, "chips": Puff.STONE},
	{"name": "Paredes", "costs": {&"wood": 14}, "energy": 14,
		"acts": Player.SWING, "chips": Puff.WOOD},
	{"name": "Tejado", "costs": {&"herb": 10, &"wood": 4}, "energy": 12,
		"acts": Player.PICK, "chips": Puff.LEAVES},
]

## Where the house actually stands, in pixels from its node: the floor and its
## stone footing, read off the pictures. Not the five-cell square. The house is
## drawn square on and seen from above at an angle, so its floor is the front
## three rows of the square and the roof rises over the two behind - the square
## is what it covers, this is what it stands on, and the walk round it and its
## walls are this.
const PLAN := Rect2(-77.0, -14.0, 155.0, 95.0)

## The room inside the walls, where a night counts as a night under a roof.
const INSIDE := Rect2(-60.0, 2.0, 120.0, 62.0)

## The bottoms of the walls, which is what stops you: the back, the two sides,
## and the front either side of the doorway. Only once the walls are up.
const WALLED_IN := [
	Rect2(-77.0, -14.0, 155.0, 16.0), Rect2(-77.0, -14.0, 17.0, 95.0),
	Rect2(60.0, -14.0, 18.0, 95.0), Rect2(-77.0, 64.0, 58.0, 17.0),
	Rect2(19.0, 64.0, 59.0, 17.0),
]

## The doorway, between those two front walls: once the house is finished,
## stepping into it takes you indoors (`Interior`). As wide as the door drawn in
## it, which was made big enough for him - it used to be a hatch he could not
## have got his head through.
const DOOR := Rect2(-17.0, 66.0, 34.0, 15.0)
## Where he comes out: in front of the door, facing away from it.
const OUTSIDE := Vector2(0.0, 98.0)

## Where he goes to work on it, in pixels from the node, in the order he goes:
## round `PLAN` clockwise from the front, half a step outside it, stopping to
## work at the middle of each side (`true`) and only passing the corners
## (`false`), so he walks round the house rather than through it. It used to be
## the five-cell square, a step outside, which had him working the back of the
## floor from two cells behind it.
const ROUND := [
	[Vector2(0, 99), true], [Vector2(-95, 99), false], [Vector2(-95, 33), true],
	[Vector2(-95, -32), false], [Vector2(0, -32), true], [Vector2(96, -32), false],
	[Vector2(96, 33), true], [Vector2(96, 99), false], [Vector2(0, 99), false],
]

## Every picture of it, left to right on one row of `house.png`, from PixelLab
## through `pixellab.py objects`, standing on their base `BASE` pixels down the
## cell. The base goes on the near edge of the plot, which is where the front of
## the house meets the ground.
##
## The first is the plot as it is before anything is paid for: earth marked out
## with a stake at each corner. Then four per stage, one for each blow of the
## walk round it (`ROUND`), the fourth being the stage done: the footing, a
## third of the floor, two thirds, the floor; posts, the walls a third up, two
## thirds, full height; the bare rafters, the eaves thatched, two thirds, the
## finished house.
const SHEET := preload("res://assets/house.png")
const PICTURES := 13
const BLOWS := 4
const BASE := 167.0
## The first picture with walls high enough to hide him behind them, and so the
## first that fades while he is inside.
const WALLED := 6

## Where the smoke comes out, from the top left of the picture: the middle of
## the ridge, read off the sheet by eye.
const CHIMNEY := Vector2(104.0, 5.0)
## How many puffs are in the air at once, how long each one lasts, how high it
## gets and how far the wind takes it.
const PUFFS := 4
const PUFF_LIFE := 3.2
const PUFF_RISE := 30.0
const PUFF_DRIFT := 9.0
const SMOKE := Color(0.86, 0.85, 0.82)

## The workshop: three stages, two pictures each, so seven pictures with its plot
## (`workshop.png`). The frame first - posts, beams and the low back and side
## walls, which is when it starts to stop you - then the roof, then what makes
## it a carpenter's. No door and no inside: the front is open, it is somewhere to
## work, not to sleep. It stands on the same floor and is walked round the same
## way as the house, because PixelLab drew it on the house's own canvas.
const WORKSHOP_STAGES := [
	{"name": "Armazón", "costs": {&"wood": 12}, "energy": 12,
		"acts": Player.SWING, "chips": Puff.WOOD},
	{"name": "Techo", "costs": {&"herb": 8, &"wood": 4}, "energy": 10,
		"acts": Player.PICK, "chips": Puff.LEAVES},
	{"name": "Taller", "costs": {&"wood": 8, &"stone": 4}, "energy": 8,
		"acts": Player.PLANT, "chips": Puff.WOOD},
]

## Tarsa's stoneyard: dry-stone walls first, then a roof of stone slabs on
## posts, then the stone worktable, the mallet and chisels, and a stack of cut
## blocks - a store as much as a workshop. Mostly stone, as it should be.
const STONEYARD_STAGES := [
	{"name": "Muros", "costs": {&"stone": 12, &"wood": 2}, "energy": 12,
		"acts": Player.PLANT, "chips": Puff.STONE},
	{"name": "Techo", "costs": {&"stone": 6, &"wood": 6}, "energy": 10,
		"acts": Player.SWING, "chips": Puff.WOOD},
	{"name": "Taller", "costs": {&"stone": 10, &"wood": 2}, "energy": 10,
		"acts": Player.SWING, "chips": Puff.STONE},
]

const HOME := 0
const WORKSHOP := 1
const STONEYARD := 2

## Everything the buildings differ in. `stages` what each go costs, `sheet` the
## row of pictures (`pictures` of them, `blows` per stage, standing `base`
## pixels down the cell); `walled` the first picture he can hide behind, and
## `solid_after` the stage after which its walls stop you; `walls` those walls,
## `door` the way in (an empty rect for none) and `inside` the room;
## `chimney` where smoke comes out, or nowhere.
const KINDS := {
	HOME: {"name": "casa", "stages": STAGES, "sheet": SHEET, "pictures": PICTURES,
		"blows": BLOWS, "base": BASE, "walled": WALLED, "solid_after": WALLS,
		"walls": WALLED_IN, "door": DOOR, "inside": INSIDE, "chimney": CHIMNEY},
	WORKSHOP: {"name": "carpintería", "stages": WORKSHOP_STAGES,
		"sheet": preload("res://assets/workshop.png"), "pictures": 7, "blows": 2,
		"base": BASE, "walled": 2, "solid_after": 0,
		"walls": [Rect2(-77.0, -14.0, 155.0, 16.0), Rect2(-77.0, -14.0, 17.0, 95.0),
			Rect2(60.0, -14.0, 18.0, 95.0)],
		"door": Rect2(), "inside": Rect2(), "chimney": null},
	STONEYARD: {"name": "cantería", "stages": STONEYARD_STAGES,
		"sheet": preload("res://assets/stoneyard.png"), "pictures": 7, "blows": 2,
		"base": 174.0, "walled": 2, "solid_after": 0,
		"walls": [Rect2(-77.0, -14.0, 155.0, 16.0), Rect2(-77.0, -14.0, 17.0, 95.0),
			Rect2(60.0, -14.0, 18.0, 95.0)],
		"door": Rect2(), "inside": Rect2(), "chimney": null},
}

## How much of the hut is left standing while you are inside it, so you can see
## yourself indoors, and how long it takes to get out of the way.
const ROOF_INSIDE := 0.25
const FADE := 0.18

## Which cell the house is centred on, and which of `KINDS` it is. Set both
## before adding the node to the tree.
var origin := Vector2i.ZERO
var kind := HOME

var _built := 0
## How much of the next stage is up, while he is building it: 0 is none of it,
## and a quarter more with every blow.
var _rising := 0.0
## Whether the plot is asking to be built on: it pulses, the way a prop does
## when `E` is aimed at it, once you are carrying a floor's worth.
var _beckon: Tween
var _glow := Color.WHITE
## The walls' body, and whether it is held open while he builds: the walk round
## the house starts wherever he pressed the key, which may well be indoors.
var _body: StaticBody2D
var _open := false
var _time := 0.0
var _roof := 1.0
var _roof_wanted := 1.0
var _fade: Tween


## Every cell a house centred here would cover. Static because the check for
## whether there is room has to happen *before* there is a house to ask.
static func footprint(centre: Vector2i) -> Array:
	var cells := []
	var reach := SIZE / 2
	for y in range(-reach, reach + 1):
		for x in range(-reach, reach + 1):
			cells.append(centre + Vector2i(x, y))
	return cells


func _ready() -> void:
	# A plot with nothing on it but its stakes: the floor is the first thing
	# that is built, and it is built the way the other two are.
	set_process(false)
	_body = StaticBody2D.new()
	for wall: Rect2 in row()["walls"]:
		var shape := RectangleShape2D.new()
		shape.size = wall.size
		var hold := CollisionShape2D.new()
		hold.shape = shape
		hold.position = wall.get_center()
		_body.add_child(hold)
	add_child(_body)
	_solidify()


## Its row of `KINDS`.
func row() -> Dictionary:
	return KINDS[kind]


## What each stage costs and how it is built.
func stages() -> Array:
	return row()["stages"]


## Whether the walls stop you: once they are up, and not while he is building.
func solid() -> bool:
	return _built > row()["solid_after"] and not _open


## Holds the walls open while he walks round building, or shuts them again.
func hold_open(open: bool) -> void:
	_open = open
	_solidify()


func _solidify() -> void:
	if not _body:
		return
	for hold: CollisionShape2D in _body.get_children():
		hold.set_deferred("disabled", not solid())


## Whether his feet are in the doorway of a finished house, which is going in.
func at_door(at: Vector2) -> bool:
	return finished() and row()["door"].has_point(at - position)


## Whether a point of the world is indoors.
func inside(at: Vector2) -> bool:
	return row()["inside"].has_point(at - position)


## Whether he is at the house, for building it: on its square, or within a step
## of where it stands - which is where every walk round it ends.
func at_hand(cell: Vector2i, at: Vector2) -> bool:
	return covers(cell) or PLAN.grow(Grid.TILE_SIZE.x).has_point(at - position)


## Whether a cell is taken up by the house for someone walking round it: the
## cells whose middle is on its floor, once the walls are up.
func blocks(cell: Vector2i) -> bool:
	return solid() and PLAN.has_point(Grid.cell_to_world(cell) - position)


## Only for the smoke, so only once there is a roof for it to come out of.
func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


## Which stage comes next, or `DONE`.
func next_stage() -> int:
	return _built if _built < stages().size() else DONE


func finished() -> bool:
	return _built >= stages().size()


## How many stages are up, for a saved game.
func built() -> int:
	return _built


func advance() -> void:
	_built += 1
	_rising = 0.0
	_solidify()
	set_process(finished() and row()["chimney"] != null)
	queue_redraw()


## Raises the stage being built to `part` of the way up, while he works on it.
func rise(part: float) -> void:
	_rising = part
	queue_redraw()


## Which picture is up: the plot, or how far the building has got, a picture a
## blow.
func picture() -> int:
	var blows: int = row()["blows"]
	return mini(_built * blows + roundi(_rising * blows), row()["pictures"] - 1)


## Makes the empty plot pulse, or stops it. Only ever the plot: once the floor
## is going in there is no doubt left about where the house is.
func beckon(on: bool) -> void:
	on = on and _built == 0 and _rising == 0.0
	if (_beckon != null) == on:
		return
	if _beckon:
		_beckon.kill()
		_beckon = null
		_set_glow(Color.WHITE)
		return
	_beckon = create_tween().set_loops()
	_beckon.tween_method(_set_glow, Color.WHITE, Harvestable.LIT, Harvestable.PULSE)
	_beckon.tween_method(_set_glow, Harvestable.LIT, Color.WHITE, Harvestable.PULSE)


func _set_glow(value: Color) -> void:
	_glow = value
	queue_redraw()


func covers(cell: Vector2i) -> bool:
	var away := cell - origin
	var reach := SIZE / 2
	return absi(away.x) <= reach and absi(away.y) <= reach


## Fades the roof while you are under it. Without this the house would be a place
## you can only be told you are inside of.
func show_inside(inside: bool) -> void:
	var wanted := ROOF_INSIDE if inside else 1.0
	if is_equal_approx(_roof_wanted, wanted):
		return
	_roof_wanted = wanted
	if _fade:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_method(_set_roof, _roof, wanted, FADE)


func _set_roof(value: float) -> void:
	_roof = value
	queue_redraw()


## The picture it is up to, faded while you are inside it once it has walls to
## hide you - a floor has nothing to see through.
func _draw() -> void:
	var sheet: Texture2D = row()["sheet"]
	var size := sheet.get_size() / Vector2(row()["pictures"], 1)
	var front := SIZE * Grid.TILE_SIZE.y * 0.5
	var at := Vector2(-size.x * 0.5, front - row()["base"])
	var shown := picture()
	var tone := Color(_glow, _roof if shown >= row()["walled"] else 1.0)
	draw_texture_rect_region(sheet, Rect2(at, size),
		Rect2(Vector2(shown, 0) * size, size), tone)
	if finished() and row()["chimney"] != null:
		_smoke(at + row()["chimney"])


## Puffs on a staggered loop: each one is born small at the chimney, swells,
## leans with the wind and fades, and the next one is already on its way. Whole
## pixels, like everything else drawn over the art.
func _smoke(from: Vector2) -> void:
	var tone := Color(SMOKE, SMOKE.a * _roof)
	for i in PUFFS:
		var age := fmod(_time / PUFF_LIFE + float(i) / PUFFS, 1.0)
		var where := from + Vector2(sin(age * 4.0 + i) * 2.0 + age * PUFF_DRIFT,
			-age * PUFF_RISE)
		draw_circle(where.round(), roundf(2.0 + age * 3.5),
			Color(tone, tone.a * 0.8 * (1.0 - age)))
```

**`scripts/main.gd`**

```gdscript
extends Node2D

## Owns the world's state: what you carry, what you have made, what you have left
## in you, and everything you have changed about the map.
##
## What it no longer does is *build* the map. The field used to be 40x40 and was
## laid out cell by cell in `_ready()`; the world is now 280x280, which is fifty
## times the ground and about ninety-six thousand nodes if you keep doing that.
## So `World` answers what any cell is without being asked first, `ground.gd`
## draws the few hundred you can see, and this file keeps only two things around
## you: the props you could walk up to and the walls that stop you walking into
## water. Everything outside that square is forgotten, because asking again gives
## the same answer.
##
## The rules are unchanged, and still all here: this is the only place that spends
## energy, spends materials or mutates what you carry. Everything else reports
## upwards by signal.

const CropScene := preload("res://scenes/crop.tscn")
const PropScene := preload("res://scenes/prop.tscn")
const VillagerScene := preload("res://scenes/villager.tscn")

## How much of the world is real at once, in cells to a chunk and chunks each way
## from the one you are standing in. Fifty by fifty cells, against a view of
## thirty by seventeen, so nothing is ever created or destroyed within sight.
##
## Keyed on the chunk rather than the cell on purpose: rebuilding every time you
## cross a cell is four times a second, and there is nothing to do most of those
## times. This way it happens once every ten cells and the work between is none.
const CHUNK := 10
const CHUNKS := 2

## How far a wall reaches out past its own cell, in pixels.
##
## It exists because of where the bank is *drawn*. A cell of dry land with the
## river beside it wears a bank tile, and that tile has water lapping into the
## outer few pixels of the cell - so standing right up against the boundary put
## him ankle deep in painted river, which looked like a bug and was really the art
## and the collision disagreeing about where the water starts.
##
## Growing the wall is the cheap half of that argument and it is also the right
## half: the water in the picture is where the water is. Kept small enough that a
## one-cell gap is still a gap - 32 less twice this is 20 pixels, and he is 8
## across - because the fords are one and two cells wide and they have to stay
## crossable.
const BANK := 6.0

## How much faster than his own pace he walks round a house he is building: it
## is a busy man's walk, and at a stroll each stage took a quarter of a minute.
const BUILD_HURRY := 1.7

## Which noise each gesture makes. A table rather than an `if` on the tool,
## because the sound belongs to the *gesture*: chopping with an axe and hitting a
## trunk with your fists are the same job and two different noises, and it is
## `Player.ACTIONS` that already tells the two apart.
const ACTION_SOUNDS := {
	Player.SWING: &"golpe",
	Player.CHOP: &"talar",
	Player.MINE: &"picar",
	Player.PICK: &"recoger",
	Player.PLANT: &"sembrar",
	Player.TILL: &"sembrar",
}

## A day's worth of work. Everything else is priced against this number: with a
## tree at 4 a hit, a full day fells about sixteen of them. It was 100, and
## tiredness came on in half a morning; doubling it here rather than halving every
## price leaves every price where it is next to the others, which is the part that
## was right.
const MAX_ENERGY := 200

## What breaking the ground takes out of you, what dropping a seed into the open
## furrow does, what pulling a ripe plant up does, and what banking a fire up and
## getting it lit does.
##
## Tilling and sowing used to be one action costing one price, and splitting them
## put nearly all of that price on the tilling - which is where it belongs. The
## work in a field is the digging; the seed is a flick of the wrist. And the
## furrow survives the harvest, so a field costs the three once and the one every
## time after that.
const TILL_ENERGY := 3
const PLANT_ENERGY := 1
const HARVEST_ENERGY := 1
const FIRE_ENERGY := 3

## What lighting a cold hearth again takes: the wood a fire burns, without the herb
## or the stones a new one is built from. Cheaper than a new fire, which is what
## makes a hearth worth coming back to rather than leaving behind.
const RELIGHT := {&"wood": 2}

## How often stripping a bush turns up a seed as well as the herbs, as a
## percentage. This is where every seed in the game comes from to begin with:
## before you have a field you have bushes, and half of them are carrying
## something worth putting in the ground. After that a harvest pays you back in
## its own grain and the bushes stop mattering.
const SEED_CHANCE := 50

## Below this fraction of your energy you are tired. It is the energy bar's own
## threshold rather than a number of this file's, so the red bar means exactly
## "cansado": you drag your feet, and you cannot swing at anything.
const TIRED_BELOW := EnergyBar.WARN

## What a night beside a fire in the open leaves you with, against a roof's full
## hundred. Generous on purpose - a fire is already the thing you cannot sleep
## without, so the roof has to be worth having and not worth needing.
const ROUGH_SLEEP := 0.6

## What a cast takes out of you, and how often the line comes back with something.
const CAST_ENERGY := 2
const CATCH_CHANCE := 70

## How near a shoal has to be, in cells, to cast at it. Two, measured from the
## bank, is the far row of a narrow river - so both rows are within reach and
## nothing beyond them is.
const SHOAL_REACH := 2

## How near a fire has to be to sleep by it. One cell: you lie down beside it, or
## you do not lie down.
const FIRE_REACH := 1

## How close you have to be to somebody to talk to them with the action key, in
## pixels from feet to feet: arm's reach and a bit, a little more than a prop's
## (`REACH`), because a person is not something you stand on.
const TALK := 64.0
## How close somebody coming to see you gets before they stop and wait for you
## to speak, in pixels.
const COME_CLOSE := 72.0

## How far the action key reaches past the cell under your feet, in pixels from
## them to the middle of the cell, and how far round from straight ahead
## something can be and still count (a dot product: -0.2 is a little past side
## on). See `_target`.
const REACH := 56.0
const AHEAD := -0.2
## How far from your door a teacher first appears on the way to you, in cells:
## just past the edge of the screen, so you see them walk in rather than appear.
const COME_FROM := 16
## How long after one teacher has taught you the next sets off, in real
## milliseconds.
const NEXT_TEACHER := 30000
## How briskly they come. Faster than anybody's stroll, because they are coming
## to see you and you are standing there waiting.
const HURRY_PACE := 36.0
const HURRY_FPS := 11.0

## A cell nobody is ever standing in, so that the first comparison against it
## always differs.
const NOWHERE := Vector2i(1 << 30, 1 << 30)

@onready var _ground: Node2D = $Ground
@onready var _plot: Plot = $Plot
@onready var _entities: Node2D = $Entities
@onready var _player: Player = $Entities/Player
@onready var _walls: StaticBody2D = $Walls
@onready var _hud: CanvasLayer = $HUD
@onready var _clock: Clock = $Clock
@onready var _craft: CanvasLayer = $CraftMenu
@onready var _map: CanvasLayer = $MapScreen
@onready var _thought: CanvasLayer = $Thought
@onready var _shoals: Node2D = $Shoals
@onready var _jukebox: Jukebox = $Jukebox
@onready var _sound: Sound = $Sound
@onready var _quit: CanvasLayer = $QuitDialog

var _crops := {}  # Vector2i -> Node2D
var _props := {}  # Vector2i -> Harvestable, only the ones standing near you
## Folk number -> Villager, only the ones whose routine has them near you now.
##
## Keyed on the person and not on the cell, unlike everything else streamed
## here, because a villager is the one thing in the live square that moves: a
## dictionary keyed on where they are would need rewriting every time one took
## a step, and would be wrong for the fraction of a second they spend between
## two cells.
var _folk := {}
## What the world no longer looks like: cell -> the kind that is there now, or
## `Harvestable.GONE` for nothing. The only record of your work on the map, and it
## holds one entry per cell you have actually touched rather than one per cell.
var _worked := {}
## Cell -> the clock time (`Clock.now`) at which what is there grows back: a
## stripped bush, for now. Beside `_worked` rather than in it because it is the
## other half of the same fact - what is there, and until when - and the prop
## cannot keep it, since it is forgotten when you walk away. One entry per bush you
## have actually stripped, so walking it is never a walk over the world.
var _regrows := {}
## The props faded right now because he is behind them. Kept so the ones he steps
## out from behind can be brought back, which nothing else would notice.
var _veiled := {}
## Where the shoal rings were last worked out for, and whether the rod was in hand.
var _reach_key := []
## Every bridge laid, for a saved game to carry. `_decks` says where the planks
## are; this says how they were laid, which is what drawing them again needs.
var _bridges: Array[Bridge] = []
var _carried := {&"wood": 0, &"stone": 0, &"herb": 0, &"fish": 0}
var _tools := {}  # Toolkit kind -> uses left; only what you have actually made
## Crop kind -> grains of it in the bag, and which of them the hoe is set to put
## in the ground. Two dictionaries rather than four more entries in `_carried`,
## because the grain *is* the seed: sowing spends one of these and harvesting
## hands several back, so there is only ever one number per crop.
var _seeds := {}
var _sowing := Crop.NONE
## The cells you have broken the ground on. A seed only takes in one of these, and
## a harvest leaves the cell in it - the furrow outlasts what grew in it, which is
## what makes a field a field rather than a thing you dig again every morning.
##
## Only the rule lives here. What tilled soil *looks* like is `ground.gd`'s own
## record, because the ground is drawn from the camera out and this dictionary is
## read by the player's feet.
var _tilled := {}
var _held := Toolkit.NONE
var _energy := MAX_ENERGY
var _day := 1
var _house: House = null
## The teachers' own buildings, once each has shown you where theirs goes:
## teacher (`Folk` number) -> `House`.
var _sites := {}
## Which of the two is going up while `_building`.
var _site: House = null
## The room behind the house's door, and whether he is in it. While he is, he is
## not anywhere in the world: `_process` stops asking it where he is, and the
## keys that act on the world have nothing to act on.
var _interior: Interior
var _indoors := false
## Going in or out takes a blink, and the doorway must not fire again during it.
var _crossing := false
var _fires := {}  # Vector2i -> Campfire
## The animals whose homes are in the live square, by home; and when the one
## living on a cell last ran off, so it is not back the moment you turn round.
## Neither is saved: which rabbit has bolted is a thing of the afternoon.
var _critters := {}  # Vector2i -> Critter
## The blocks of the map you have seen, one byte each (`Chart.FOG`); saved.
var _seen_map := PackedByteArray()
## Teacher (`Folk` number) -> how far their lesson has got (`Folk.COMING`,
## `ASKING`, `TAUGHT`). Only those whose lesson has begun; saved. Which tools he
## knows from people is read off this (`_taught`), so it is not kept twice.
var _lessons := {}
## When a teacher who is on their way may turn up, in real milliseconds, for the
## ones sent for while you are out (`Folk.KINDS`' `after`): not on the heels of
## the one before. Not saved: a loaded game sends for them at once.
var _due := {}

var _fled := {}  # Vector2i -> Clock.now()
## The cells a bridge has laid a deck over. Water as far as `World` is concerned,
## and walkable as far as your feet are, which is the whole of what a bridge is.
var _decks := {}
var _resting := false
## Whether he is walking round the house building it, which nothing else may
## interrupt.
var _building := false
## Where everybody has walked lately; see `Tracks`.
var _tracks: Tracks
## What is currently lit up, so it can be put back when you step off it.
var _lit: Node2D = null
## Where the streaming last ran, and where the hints last looked. Both start
## nowhere, so that the first frame counts as arriving somewhere.
var _chunk := NOWHERE
var _cell := NOWHERE
## Which way he was looking when the hints last ran.
var _look := Vector2i.ZERO
## Which zone you are in, and which ones you have ever been in. `-1` is no zone at
## all, so waking up counts as arriving in the plain.
var _zone := -1
var _seen := {}


func _ready() -> void:
	_player.position = Grid.cell_to_world(World.START)
	_player.plant_requested.connect(_on_plant_requested)
	_player.gather_requested.connect(_on_gather_requested)
	# He knows when a foot lands; this knows what it lands on.
	_player.stepped.connect(_on_stepped)
	_hud.use_sound(_sound)
	_thought.use_sound(_sound)
	_limit_camera()
	# Footprints go on the ground, over the grass and under whatever stands on it.
	_tracks = Tracks.new()
	_ground.add_child(_tracks)
	# The flowers stand among everything else, sorted by their base; the ground
	# decides which there are, and puts them here.
	var flowers := Node2D.new()
	flowers.name = "Flowers"
	flowers.y_sort_enabled = true
	_entities.add_child(flowers)
	_ground.flowers = flowers
	_stand_in_front()
	# The hearth is there before anything else, saved game or not: it is part of
	# the place, not something you made. So is the plot the house goes on, staked
	# out and waiting: a house with nothing built is that.
	_place_fire(World.HEARTH)
	_found_house(World.PLOT)
	# Under the entities, so he is drawn over the floor.
	_interior = Interior.new()
	_interior.position = Interior.AT
	add_child(_interior)
	move_child(_interior, _entities.get_index())
	_clock.phase_changed.connect(_hud.show_phase)
	# Every two minutes, and at dawn after a night slept through, which is often
	# enough for something that takes a day.
	_clock.phase_changed.connect(func(_phase: int) -> void: _regrow())
	_clock.phase_changed.connect(_send_folk)
	# Bees are out in the day only. Theirs is a flag rather than a question,
	# because there are as many of them as there are flowers with bees in view.
	_clock.phase_changed.connect(func(phase: int) -> void:
		Bees.out = not Clock.PHASES[phase]["night"])
	_clock.day_changed.connect(_on_day_changed)
	_clock.announce()
	_hud.tool_picked.connect(_hold)
	_hud.seed_picked.connect(_sow_with)
	_craft.tool_picked.connect(_hold)
	_craft.craft_requested.connect(_on_craft_requested)
	_craft.seed_picked.connect(_sow_with)
	_show_tools()
	_show_seeds()
	_quit.save_requested.connect(_save)
	if SaveGame.resume:
		SaveGame.resume = false
		_load(SaveGame.read())
	else:
		_wake()


## How long the camera takes to pull back from the opening shot's fire to where
## it stays.
const OPENING_OUT := 3.0


## The first morning: the opening shot, then he is asleep beside the hearth and
## gets up. Waking is the same nine frames as lying down to sleep, played
## backwards, so it costs no art and he gets up the way he lies down; its `lead`
## keeps him lying there through the dissolve.
##
## The game is paused while the painting plays - the clock, the HUD, him - and
## starts again the moment it begins to dissolve. The camera starts where the
## painting left off, its fire the same size (`Intro.handover_zoom`) in the same
## spot (`Intro.landing`, reached with the camera's `offset`), holds still for the
## dissolve and then pulls back and re-centres on him.
func _wake() -> void:
	_player.face(Vector2.RIGHT)
	var intro := Intro.new()
	add_child(intro)
	get_tree().paused = true
	await intro.revealing
	get_tree().paused = false
	_player.act(Player.WAKE)
	var camera: Camera2D = _player.get_node("Camera2D")
	var zoom := intro.handover_zoom()
	var fire := Grid.cell_to_world(World.HEARTH) + Campfire.RING - _player.position
	camera.zoom = Vector2.ONE * zoom
	camera.offset = fire - intro.landing() / zoom
	camera.reset_smoothing()
	var tween := create_tween().set_parallel()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(camera, "zoom", Vector2.ONE, OPENING_OUT).set_delay(Intro.REVEAL)
	tween.tween_property(camera, "offset", Vector2.ZERO, OPENING_OUT).set_delay(Intro.REVEAL)
	# On his feet, what he wants first: a roof, and what it takes.
	await _player.action_hit
	_thought.think(&"casa")


func _process(_delta: float) -> void:
	if _crossing:
		return
	if _indoors:
		if _interior.leaving(_player.position):
			_go_out()
		return
	if not _building and _house.at_door(_player.position):
		_go_in()
		return
	_tend_teachers()
	var cell := _player_cell()
	_aim(cell)
	_see_through(cell)
	_mark_plot(cell)
	_mark_reach(cell)
	for building: House in _buildings():
		building.show_inside(building.covers(cell))
		building.beckon(building.next_stage() == 0 and not _building
			and Toolkit.can_pay(_carried, building.stages()[0]["costs"]))

	# Turning on the spot changes what the key would act on, so it counts as
	# arriving somewhere new - and it has to, because a solid tree is a tree you
	# can only ever face. Pressed up against one, your cell never changes again.
	var look := _player.facing_step()
	if cell == _cell and look == _look:
		return
	if cell != _cell:
		_look_around(cell)
	_cell = cell
	_look = look
	var zone := World.zone_at(cell)
	# Somewhere too small to be a place - a brook - is the place either side.
	if World.ZONES[zone].get("quiet", false) and _zone >= 0:
		zone = _zone
	if zone != _zone:
		_zone = zone
		_arrive(zone)
	var chunk := _chunk_of(cell)
	if chunk != _chunk:
		_chunk = chunk
		_stream()
	_notice(cell)


## Opening the workshop and reaching for a tool live here rather than in the
## player, because what you own is here. Note that closing the workshop does
## *not*: it pauses the tree, and a paused node gets no input, so the screen has
## to let itself out.
func _unhandled_input(event: InputEvent) -> void:
	# Building is a walk the game takes for you, and nothing starts until it is
	# over - not even the workshop, which would pause him halfway round.
	if _building:
		return
	if event.is_action_pressed("craft"):
		_refresh_craft()
		_craft.open()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("build"):
		if not _indoors:
			_on_build_requested()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("rest"):
		_on_rest_requested()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("map") and not _indoors:
		# Everything the map shows belongs to this file, so it is handed over
		# rather than looked up: the screen keeps nothing between openings.
		_map.open(_player_cell(),
			_buildings().reduce(func(cells: Array, b: House) -> Array:
				return cells + House.footprint(b.origin), []),
			_fires.keys(), _decks.keys(), _seen_map)
		get_viewport().set_input_as_handled()
		return
	# Nine slots and nine keys, out of two tables. A kind's number is still its
	# key; the crops are simply shifted past the tools, which is what `SEED_KEY`
	# says and what the slots draw.
	for kind in Toolkit.KINDS:
		if event.is_action_pressed("slot_%d" % (kind + 1)):
			_hold(kind)
			get_viewport().set_input_as_handled()
			return
	for crop in Crop.KINDS:
		if event.is_action_pressed("slot_%d" % (crop + ToolSlot.SEED_KEY)):
			_sow_with(crop)
			get_viewport().set_input_as_handled()
			return


func _limit_camera() -> void:
	# Stop the camera at the scenery's outer edge so the void beyond is never
	# visible, which is what lets the border stay narrow.
	var camera: Camera2D = _player.get_node("Camera2D")
	var margin := World.BORDER * Grid.TILE_SIZE
	var half := Grid.TILE_SIZE * 0.5
	var field := Rect2(Grid.cell_to_world(Vector2i.ZERO) - half,
		Vector2(World.SIZE) * Grid.TILE_SIZE)
	camera.limit_left = int(field.position.x - margin.x)
	camera.limit_top = int(field.position.y - margin.y)
	camera.limit_right = int(field.end.x + margin.x)
	camera.limit_bottom = int(field.end.y + margin.y)


## Through the door and into the room, behind a blink. The ground is hidden and
## stops drawing, because the camera is about to be somewhere it has nothing for.
func _go_in() -> void:
	_crossing = true
	await _hud.blink()
	_indoors = true
	_ground.visible = false
	_ground.process_mode = Node.PROCESS_MODE_DISABLED
	_player.position = _interior.arrival()
	_player.face(Vector2.UP)
	_frame_camera(_interior.view())
	_crossing = false


## And back out, in front of the door.
func _go_out() -> void:
	_crossing = true
	await _hud.blink()
	_indoors = false
	_ground.visible = true
	_ground.process_mode = Node.PROCESS_MODE_INHERIT
	_player.position = _house.position + House.OUTSIDE
	_player.face(Vector2.DOWN)
	_limit_camera()
	_player.get_node("Camera2D").reset_smoothing()
	_crossing = false
	_call_teachers()


## Holds the camera still on a room smaller than the screen: limits a screen
## wide, centred on it, so there is nowhere for the camera to go.
func _frame_camera(room: Rect2) -> void:
	var camera: Camera2D = _player.get_node("Camera2D")
	var half := get_viewport().get_visible_rect().size * 0.5
	var middle := room.get_center()
	camera.limit_left = int(middle.x - half.x)
	camera.limit_right = int(middle.x + half.x)
	camera.limit_top = int(middle.y - half.y)
	camera.limit_bottom = int(middle.y + half.y)
	camera.reset_smoothing()


## Lights up whatever the action key would act on, and nothing at all when the
## answer is nothing.
##
## The order is the same order `_on_gather_requested` resolves in, and that is not
## a coincidence: if the two disagreed, the highlight would be lying about what the
## key does.
##
## `_lit` is remembered because something that was brightened has to be put back,
## and the thing that brightened it is the only one who knows.
##
## There used to be a box round the cell under your feet as well, kept for the one
## case where the cell *was* the target: bare ground about to be sown. It is gone.
## The box was on screen the whole time you were walking, which made it furniture
## rather than information - and what it said, you already knew, because it was
## drawn around your own feet. Silence when there is nothing to act on is the
## louder signal.
func _aim(cell: Vector2i) -> void:
	var aim: Node2D = null
	var crop: Crop = _crops.get(cell)
	var prop: Harvestable = _props.get(_target(cell))
	var person := _person_ahead()
	if person:
		aim = person
	elif crop and crop.ripe():
		aim = crop
	elif prop and prop.workable():
		aim = prop

	if aim == _lit:
		return
	if _lit and is_instance_valid(_lit):
		_lit.highlight(false)
	_lit = aim
	if _lit:
		_lit.highlight(true)


## With the hoe in your hands, says on the ground whether the cell under you would
## take a furrow - or, already broken, a seed. Asks `_sowable`, the same question
## `_till` and the seed key ask, so the colour cannot promise what the key refuses.
func _mark_plot(cell: Vector2i) -> void:
	if _held != Toolkit.HOE or _tools.get(Toolkit.HOE, 0) <= 0:
		_plot.clear()
		return
	_plot.show_at(cell, _sowable(cell))


## With the rod in your hands, rings every shoal a cast from here would reach -
## the same `SHOAL_REACH` square `_cast` searches, so a ring is a promise the key
## keeps. Asked again only when the cell or what you hold changes: it is two dozen
## questions to the world, and the answer does not move while you stand still.
func _mark_reach(cell: Vector2i) -> void:
	var rod: bool = _held == Toolkit.ROD and _tools.get(Toolkit.ROD, 0) > 0
	var key := [cell, rod]
	if key == _reach_key:
		return
	_reach_key = key
	var spots := []
	if rod:
		for step: Vector2i in _around(SHOAL_REACH):
			if not _decks.has(cell + step) and World.has_shoal(cell + step):
				spots.append(Grid.cell_to_world(cell + step))
	_shoals.show_reach(spots)


## Fades whatever is drawn over him, and brings back what no longer is.
##
## Only what stands in front - a bigger `y` than his, which is exactly what the Y
## sort draws on top - and only where its paint lands on him: his feet, his middle
## or his head. The cells looked at are the ones a tree three cells tall planted
## below him could reach up from, so it is a dozen lookups a frame, never a sweep.
func _see_through(cell: Vector2i) -> void:
	var body := _player.global_position
	var points := [body + Vector2(0, -4), body + Vector2(0, -20), body + Vector2(0, -36)]
	var veiled := {}
	for dy in range(0, 3):
		for dx in range(-1, 2):
			var prop: Harvestable = _props.get(cell + Vector2i(dx, dy))
			if not prop or prop.global_position.y <= body.y:
				continue
			for point: Vector2 in points:
				if prop.covers(point):
					veiled[prop] = true
					break
	# Untyped: a prop that was streamed out while faded is a freed object here,
	# and a typed loop variable refuses to hold one.
	for prop in _veiled:
		if is_instance_valid(prop) and not veiled.has(prop):
			prop.veil(false)
	for prop: Harvestable in veiled:
		prop.veil(true)
	_veiled = veiled


## The cell the action key acts on.
##
## Underfoot first: you are standing on it, so there is nothing to be ambiguous
## about. Failing that, the nearest workable prop round you that you are more or
## less facing - not only the one square ahead. It used to be exactly that
## square, which meant standing *on* a pebble to pick it up and squarely in front
## of a tree to fell it, and a step that left you half a cell off was a key that
## did nothing. Now it is within `REACH` pixels of your feet and not behind you
## (`AHEAD`), nearest first, with what is in front of you counting as nearer.
##
## One thing is kept from the old rule. With a hoe, a fire or a rod in your hands,
## the key means something about the ground you are on, so only what you could
## not stand in (`Harvestable.reachable`) is reached for from beside it: a bush at
## your elbow must not win over the furrow you meant to dig.
func _target(cell: Vector2i) -> Vector2i:
	var here: Harvestable = _props.get(cell)
	if here and here.workable():
		return cell
	var facing := Vector2.from_angle(_player.heading() * TAU / Player.HEADINGS)
	var loose := _held not in [Toolkit.HOE, Toolkit.FIRE, Toolkit.ROD]
	var best := cell
	var nearest := INF
	for step: Vector2i in World.RING:
		var prop: Harvestable = _props.get(cell + step)
		if not prop or not prop.workable():
			continue
		if not loose and not Harvestable.reachable(prop.kind):
			continue
		var off := Grid.cell_to_world(cell + step) - _player.position
		var ahead := off.normalized().dot(facing)
		if off.length() > REACH or ahead < AHEAD:
			continue
		var score := off.length() * (1.5 - ahead * 0.5)
		if score < nearest:
			nearest = score
			best = cell + step
	return best


func _on_stepped() -> void:
	if _indoors:
		_sound.play(&"paso_piedra")
		return
	_sound.play(World.ZONES[World.zone_at(_player_cell())]["step"])
	_footprint(_player)


## A footprint where someone has just put a foot down, unless it is on planks.
func _footprint(walker: Node2D) -> void:
	if not _decks.has(Grid.world_to_cell(walker.position)):
		_tracks.press(walker)


func _chunk_of(cell: Vector2i) -> Vector2i:
	return Vector2i(floori(float(cell.x) / CHUNK), floori(float(cell.y) / CHUNK))


## Brings the square of world around you into being, and lets the rest go.
##
## Four things live in that square: the props you could reach, the walls that
## make water water, the ripples that say where the fish are, and the people who
## live nearby. None of them is saved, because `World` can always say what
## belongs there, `_worked` says what you did to it, and `Folk` says who lives
## where.
func _stream() -> void:
	var live := _live()
	_stream_props(live)
	_stream_critters(live)
	_stream_walls(live)
	_stream_shoals(live)
	_stream_folk(live)


## The square of the world that is real right now.
func _live() -> Rect2i:
	var span := (CHUNKS * 2 + 1) * CHUNK
	return Rect2i((_chunk - Vector2i.ONE * CHUNKS) * CHUNK, Vector2i(span, span))


func _stream_props(live: Rect2i) -> void:
	for cell in _props.keys():
		if not live.has_point(cell):
			_props[cell].queue_free()
			_props.erase(cell)

	for y in range(live.position.y, live.end.y):
		for x in range(live.position.x, live.end.x):
			var cell := Vector2i(x, y)
			if _props.has(cell) or _crops.has(cell) or _fires.has(cell):
				continue
			if _covered(cell):
				continue
			var kind: int = _worked.get(cell, World.prop_at(cell))
			if kind != Harvestable.GONE:
				_add_prop(cell, kind)
	_stand_in_front()


## The animals of the live square, at home: the world says which cell has one
## (`World.critter_at`), and this leaves out the ones that ran off less than
## `Critter.HIDES` ago and any whose home you have since built on, dug or lit a
## fire in.
func _stream_critters(live: Rect2i) -> void:
	for home: Vector2i in _critters.keys():
		if not live.has_point(home):
			_critters[home].queue_free()
			_critters.erase(home)
	var now := _clock.now()
	for y in range(live.position.y, live.end.y):
		for x in range(live.position.x, live.end.x):
			var cell := Vector2i(x, y)
			if _critters.has(cell):
				continue
			var kind := World.critter_at(cell)
			if kind == Critter.NONE or now - _fled.get(cell, -Critter.HIDES) < Critter.HIDES:
				continue
			if _worked.has(cell) or _tilled.has(cell) or _crops.has(cell) \
					or _fires.has(cell) or _covered(cell):
				continue
			_add_critter(cell, kind)
	_stand_in_front()


func _add_critter(home: Vector2i, kind: int) -> void:
	var critter := Critter.new()
	critter.kind = kind
	critter.home = home
	critter.watch = _player
	critter.position = Grid.cell_to_world(home) + (World.prop_offset(home) * 0.5).round()
	# Its tree, if it climbs and the tree is still a tree.
	if Critter.KINDS[kind]["climbs"]:
		var tree: Harvestable = _props.get(World.refuge(home))
		if tree and tree.kind == Harvestable.TREE:
			critter.refuge = tree.position
	critter.fled.connect(func() -> void:
		_fled[home] = _clock.now()
		_critters.erase(home))
	_entities.add_child(critter)
	_critters[home] = critter


## The people whose homes are in the live square, and nobody else.
##
## This is the one streamer that does not sweep the square looking for what
## belongs in it. The table says where every person in the world lives, so the
## question "who is near?" is one comparison per person rather than two and a
## half thousand cell lookups - and it stays that when the world gets bigger. Which is the same reason `_stream_props` is keyed on
## the chunk: the cheap question is the one worth asking often.
##
## They are let go the same way the props are, and they come back standing at
## home rather than where they had wandered to. That is a pop nobody can see:
## the live square reaches twenty-five cells past the edge of the screen, so by
## the time a villager is forgotten they have been out of sight for a while.
func _stream_folk(live: Rect2i) -> void:
	for who in _folk.keys():
		if not live.has_point(Grid.world_to_cell(_folk[who].position)):
			_tracks.forget(_folk[who])
			_folk[who].queue_free()
			_folk.erase(who)

	# Where they are is where their routine has them for this part of the day,
	# not where they live: somebody who spends the afternoon at the hearth is
	# met at the hearth, already there, however long ago the afternoon began.
	var phase: int = _clock.moment()[1]
	for who: int in Folk.KINDS:
		# A teacher is nowhere until they have come to you.
		if Folk.KINDS[who].has("teaches") and _lessons.get(who, -1) < Folk.ASKING:
			continue
		var spot: Array = _spot_of(who, phase)
		if _folk.has(who) or not live.has_point(spot[0]):
			continue
		var person := VillagerScene.instantiate()
		person.who = who
		person.home = Folk.KINDS[who]["home"]
		person.anchor = spot[0]
		person.reach = spot[1]
		person.position = Grid.cell_to_world(spot[0])
		# Handed the question rather than left to answer it: whether a cell can
		# be stood in depends on the planks you laid and the trees you felled,
		# and that is this script's to know, not theirs.
		person.can_stand = _room_for_folk
		person.stepped.connect(_footprint.bind(person))
		_entities.add_child(person)
		_folk[who] = person
	_stand_in_front()


## A new part of the day: everybody in sight sets off for where their routine
## says they spend it. The ones out of sight are not moved at all - they are
## simply met at the new place when they next come into view.
func _send_folk(phase: int) -> void:
	for who: int in _folk:
		if _lessons.get(who, -1) == Folk.COMING:
			continue
		var spot: Array = _spot_of(who, phase)
		_folk[who].go(spot[0], spot[1])


## Marks what is on screen round `cell` as seen, for the map's mist.
func _look_around(cell: Vector2i) -> void:
	var side := Chart.blocks()
	if _seen_map.size() != side.x * side.y:
		_seen_map.resize(side.x * side.y)
	var low := (cell - Chart.SIGHT).clamp(Vector2i.ZERO, World.SIZE - Vector2i.ONE) / Chart.FOG
	var high := (cell + Chart.SIGHT).clamp(Vector2i.ZERO, World.SIZE - Vector2i.ONE) / Chart.FOG
	for y in range(low.y, high.y + 1):
		for x in range(low.x, high.x + 1):
			_seen_map[y * side.x + x] = 1


## Where somebody is for a part of the day: their routine's place, except for a
## teacher waiting on you, who waits by your door whatever the time.
func _spot_of(who: int, phase: int) -> Array:
	if _lessons.get(who, -1) == Folk.ASKING:
		return [_waiting_spot(), 0]
	return Routine.at(who, phase)


# --------------------------------------------------------------------------
# People who teach
# --------------------------------------------------------------------------

## Sends for whoever is on their way to you. Called each time you step out of
## the house, which is when a visitor would catch you.
func _call_teachers() -> void:
	for who: int in _lessons:
		if _lessons[who] == Folk.COMING and not _folk.has(who):
			_fetch(who)


## A teacher walks in from just off the screen, from the side their home is on,
## to wait a few steps from your door.
func _fetch(who: int) -> void:
	var wait := _waiting_spot()
	var home: Vector2i = Folk.KINDS[who]["home"]
	var side := 1 if home.x >= wait.x else -1
	var from := _free_near(_player_cell() + Vector2i(side * COME_FROM, 0))
	var person := VillagerScene.instantiate()
	person.who = who
	person.home = home
	person.position = Grid.cell_to_world(from)
	person.can_stand = _room_for_folk
	person.pace = HURRY_PACE
	person.walk_fps = HURRY_FPS
	person.stepped.connect(_footprint.bind(person))
	_entities.add_child(person)
	_folk[who] = person
	_stand_in_front()
	person.go(wait, 0)


## Beside the door, a few steps to the side, where a visitor neither blocks the
## way in nor stands in the doorway.
func _waiting_spot() -> Vector2i:
	return _free_near(Grid.world_to_cell(_house.position + House.OUTSIDE) + Vector2i(3, 0))


## The nearest cell to `cell` a person could stand in, looking outwards.
func _free_near(cell: Vector2i) -> Vector2i:
	for ring in 6:
		for dy in range(-ring, ring + 1):
			for dx in range(-ring, ring + 1):
				var at := cell + Vector2i(dx, dy)
				if maxi(absi(dx), absi(dy)) == ring and _walkable(at) \
						and not _blocked(at):
					return at
	return cell


## Every frame you are outdoors: whoever is coming to see you keeps coming,
## wherever you have got to, until they are beside you. Then they wait for you to
## speak to them: they came to say something, and they say it when you ask.
func _tend_teachers() -> void:
	for who: int in _lessons:
		if _lessons[who] == Folk.COMING and not _folk.has(who) and not _building \
				and Time.get_ticks_msec() >= _due.get(who, 0):
			_fetch(who)
	for who: int in _lessons:
		if _lessons[who] != Folk.COMING or not _folk.has(who):
			continue
		var person: Villager = _folk[who]
		if person.settled() and person.position.distance_to(_player.position) > COME_CLOSE:
			var side := 1 if person.position.x >= _player.position.x else -1
			person.go(_free_near(_player_cell() + Vector2i(side, 0)), 0)


## Whoever is within talking distance and more or less in front of you, nearest
## first, or nobody.
func _person_ahead() -> Villager:
	var facing := Vector2.from_angle(_player.heading() * TAU / Player.HEADINGS)
	var best: Villager = null
	var nearest := INF
	for person: Villager in _folk.values():
		var off := person.position - _player.position
		if off.length() > TALK:
			continue
		if off.length() > Grid.TILE_SIZE.x and off.normalized().dot(facing) < AHEAD:
			continue
		if off.length() < nearest:
			nearest = off.length()
			best = person
	return best


## The action key on a person: they turn to you and say their piece, in
## pictures. A teacher says theirs: what they want, the first time; after that,
## either what you are still short of or - with it in your bag - nothing, because
## you hand it over and they get on with it.
func _talk(person: Villager) -> void:
	_player.face(person.position - _player.position)
	person.look_at_cell(_player_cell())
	var who := person.who
	var row: Dictionary = Folk.KINDS[who]
	var state: int = _lessons.get(who, -1)
	var site: House = _sites.get(who)
	if state == Folk.BUILDING and site and not site.finished():
		# What the next stage of their building takes, and that it makes it.
		person.say([Folk.signs(site.stages()[site.next_stage()]["costs"])
			+ [&"arrow", &"house"]])
		return
	if not row.has("teaches") or state >= Folk.TAUGHT:
		person.say([row["says"]])
		return
	var kind: int = row["teaches"]
	var costs: Dictionary = Toolkit.KINDS[kind]["costs"]
	if _lessons[who] == Folk.COMING:
		_lessons[who] = Folk.ASKING
		person.go(Grid.world_to_cell(person.position), 1)
		person.say(Folk.asking(kind))
		return
	if not Toolkit.can_pay(_carried, costs):
		var missing := Toolkit.shortfall(_carried, costs)
		_hud.deny_materials(missing)
		person.say([Folk.signs(missing)])
		return
	_learn(who, person, kind, costs)


## The lesson itself: the materials change hands, he makes the tool in front of
## you, and it is yours - and so is knowing how. Everything that matters happens
## at once, here, so it holds whatever becomes of the words; the walk home waits
## for him to finish talking.
func _learn(who: int, person: Villager, kind: int, costs: Dictionary) -> void:
	for resource in costs:
		_carried[resource] -= costs[resource]
		_hud.show_amount(resource, _carried[resource])
	_lessons[who] = Folk.TAUGHT
	_tools[kind] = Toolkit.KINDS[kind]["uses"]
	if _held == Toolkit.NONE:
		_held = kind
	_sound.play(&"craftear")
	_show_tools()
	_refresh_craft()
	var tool: StringName = Folk.TOOL_SIGNS[kind]
	person.say([Folk.signs(costs) + [&"arrow", tool], [tool]])
	# Whoever was waiting for this lesson to be given sets off now.
	for next: int in Folk.KINDS:
		if Folk.KINDS[next].get("after", -1) == who and not _lessons.has(next):
			_lessons[next] = Folk.COMING
			_due[next] = Time.get_ticks_msec() + NEXT_TEACHER
	await person.finished_speaking
	if Folk.KINDS[who].has("builds"):
		_ask_for_a_house(who)
	elif is_instance_valid(person):
		var spot: Array = Routine.at(who, _clock.moment()[1])
		person.go(spot[0], spot[1])


## The next thing a teacher wants, with the lesson given: a house of their own,
## which you are to help put up. Its plot appears where they say - `site` in their
## row - they draw it for you, and they go and wait by it. From then on it is
## built like yours: `B` beside it, a stage at a time.
func _ask_for_a_house(who: int) -> void:
	var row: Dictionary = Folk.KINDS[who]
	_lessons[who] = Folk.BUILDING
	if not _sites.has(who):
		_sites[who] = _found(row["builds"], row["site"])
	var person: Villager = _folk.get(who)
	if not person:
		return
	person.say([[&"house", &"arrow", &"plot"],
		Folk.signs(_sites[who].stages()[0]["costs"]) + [&"arrow", &"house"]])
	person.go(row["home"], 1)


## Their house is up: they move in, and say what they are about now that they
## have somewhere to be it.
func _housed(who: int) -> void:
	_lessons[who] = Folk.HOUSED
	var person: Villager = _folk.get(who)
	if person:
		person.say([Folk.KINDS[who]["says"]])


## The walls, as one static body rebuilt from whatever water is nearby.
##
## There used to be four of them, ringing a square field. Water is not a ring any
## more - it is a river that wanders, a sea with a coast, and ponds in a marsh -
## so the walls are worked out from the ground instead of drawn round it. Not one
## body per cell, though: each row of unwalkable cells is merged into runs first,
## which turns the river into a handful of long rectangles rather than a thousand
## little ones.
##
## What stands on the ground is not swept into those runs. A tree used to be its
## whole cell, grown by `BANK`, so a wood was one long box; now each solid prop in
## the square gets a disc the size of its base (`girth`), centred where it is
## drawn, and you slip between two trunks the way the picture says you can. The
## props streamed in are exactly the ones in this square, so the loop over them
## is as bounded as the sweep.
func _stream_walls(live: Rect2i) -> void:
	for old in _walls.get_children():
		_walls.remove_child(old)
		old.free()

	for y in range(live.position.y, live.end.y):
		var open := false
		var run := 0
		for x in range(live.position.x, live.end.x + 1):
			# One past the edge always counts as walkable, which is what closes
			# a run that reaches the far side.
			var cell := Vector2i(x, y)
			var solid := x < live.end.x and not _decks.has(cell) \
				and not World.walkable(cell)
			if solid and not open:
				open = true
				run = x
			elif not solid and open:
				open = false
				_add_wall(run, x, y)

	for prop: Harvestable in _props.values():
		var girth: float = Harvestable.KINDS[prop.kind]["girth"]
		if girth > 0.0:
			var shape := CircleShape2D.new()
			shape.radius = girth
			var collider := CollisionShape2D.new()
			collider.shape = shape
			collider.position = prop.position
			_walls.add_child(collider)

	# Fires too, lit or cold: a ring of stones is something you walk round. All of
	# them rather than the ones in the square, because there are a handful and
	# they are kept whether you are near them or not.
	for fire: Campfire in _fires.values():
		if live.has_point(fire.cell):
			var shape := RectangleShape2D.new()
			shape.size = Campfire.FOOTPRINT.size
			var collider := CollisionShape2D.new()
			collider.shape = shape
			collider.position = fire.position + Campfire.FOOTPRINT.get_center()
			_walls.add_child(collider)


func _add_wall(from_x: int, to_x: int, y: int) -> void:
	var half := Grid.TILE_SIZE * 0.5
	var rect := Rect2(Grid.cell_to_world(Vector2i(from_x, y)) - half,
		Vector2((to_x - from_x) * Grid.TILE_SIZE.x, Grid.TILE_SIZE.y))
	rect = rect.grow(BANK)
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var collider := CollisionShape2D.new()
	collider.shape = shape
	collider.position = rect.get_center()
	_walls.add_child(collider)


func _stream_shoals(live: Rect2i) -> void:
	var spots := []
	for y in range(live.position.y, live.end.y):
		for x in range(live.position.x, live.end.x):
			var cell := Vector2i(x, y)
			if not _decks.has(cell) and World.has_shoal(cell):
				spots.append(Grid.cell_to_world(cell))
	_shoals.show_spots(spots)


func _add_prop(cell: Vector2i, kind: int) -> void:
	var prop := PropScene.instantiate()
	prop.kind = kind
	prop.look = World.roll(cell, 6151)
	prop.position = Grid.cell_to_world(cell) + World.prop_offset(cell)
	prop.gathered.connect(_on_gathered)
	# Both of these write down what the world can no longer tell you: what this
	# cell has turned into, and that it is empty now.
	prop.became.connect(func(next: int) -> void:
		# What it was, read before it is overwritten: by the time `became` arrives
		# the prop has already changed, so asking the prop would compare the new
		# kind with itself and the walls would never come down.
		var was: int = _worked.get(cell, World.prop_at(cell))
		_worked[cell] = next
		var wait: float = Harvestable.KINDS[next]["after"]
		if wait > 0.0:
			_regrows[cell] = _clock.now() + wait
		# A tree that has just become a log is a wall that has to come down. The
		# walls are otherwise only rebuilt when you cross a chunk, which would
		# leave you shoving at the ghost of something you had already felled.
		if Harvestable.blocks(was) != Harvestable.blocks(next):
			_stream_walls(_live()))
	prop.emptied.connect(func() -> void:
		_worked[cell] = Harvestable.GONE
		_props.erase(cell))
	_entities.add_child(prop)
	_props[cell] = prop


## Grows back whatever has waited long enough. Through the prop when it is
## standing near you, so it is seen to change and `became` writes it down; straight
## into `_worked` when it is not, and the stream finds it grown when you return.
func _regrow() -> void:
	var now := _clock.now()
	for cell: Vector2i in _regrows.keys():
		if _regrows[cell] > now:
			continue
		_regrows.erase(cell)
		var prop: Harvestable = _props.get(cell)
		if prop:
			prop.grow_back()
		else:
			_worked[cell] = Harvestable.KINDS[_worked[cell]]["becomes"]


## Puts the player last among the entities, which is the tie-break the Y sort uses
## when two things share a row.
##
## It matters because the active tile is the one under your feet: to work a tree you
## have to be standing *in* it, and both sprites then sit on the same `y`. Whoever
## was added last won, which was the tree - so the whole swing happened behind the
## trunk. Being last is the one place where "you are in front" is the right answer,
## and it costs nothing: anything genuinely below you still has the greater `y` and
## still draws in front.
func _stand_in_front() -> void:
	_entities.move_child(_player, -1)


func _player_cell() -> Vector2i:
	return Grid.world_to_cell(_player.position)


## Where a villager may put a foot: anywhere a person can stand, except where you
## are. They are bodies now, and one stepping into your cell would shove you.
func _room_for_folk(cell: Vector2i) -> bool:
	return _walkable(cell) and cell != _player_cell() and not _blocked(cell)


## Whether your feet can be somewhere. `World` says what the ground is; this adds
## the one thing the ground does not know about, which is the planks you have laid
## over it.
func _walkable(cell: Vector2i) -> bool:
	if _decks.has(cell):
		return true
	if not World.walkable(cell):
		return false
	# Whatever replaced the prop cleared the way: a crop grows in open ground and
	# a floor is a floor. These are the same
	# exclusions `_stream_props` makes, and they have to agree or there would be an
	# invisible tree standing inside your hut.
	if _crops.has(cell):
		return true
	# A fire is in the way, for the people who walk cell by cell as much as for
	# him; a routine that says "the hearth" means beside it.
	if _fires.has(cell):
		return false
	if _covered(cell):
		return true
	# A tree standing in a cell is as solid as the cell being water. Read from
	# `_worked` and not from `_props`, because `_worked` is the record of what you
	# changed and covers cells whose node has not been streamed in yet - and it
	# falls back to what the world says should be standing there.
	var kind: int = _worked.get(cell, World.prop_at(cell))
	return not Harvestable.blocks(kind)


# --------------------------------------------------------------------------
# What he notices
# --------------------------------------------------------------------------

## Says where you have just got to, and starts the music of the place.
##
## The name goes up every time you cross a boundary and the line under it only
## the first time, which is the difference between a caption and a lecture: after
## one visit you know what the forest is for.
func _arrive(zone: int) -> void:
	# Asked rather than remembered, because the jukebox already ignores being
	# asked for what it is playing.
	_jukebox.play(World.ZONES[zone]["music"])
	# Where you wake is not somewhere you have arrived: a banner over the opening
	# was a caption on the one place you have not walked into.
	if _seen.is_empty():
		_seen[zone] = true
		return
	var line := ""
	if not _seen.has(zone):
		_seen[zone] = true
		line = World.ZONES[zone]["note"]
	var place: String = World.ZONES[zone]["name"]
	# The table's names are lowercase because `chart.gd` uses them in the middle
	# of a sentence. Here one starts one.
	_hud.show_place(place.substr(0, 1).to_upper() + place.substr(1), line)
	# The second zone you ever stand in is the moment the world stops being one
	# field, and the moment a map is worth having.
	if _seen.size() > 1:
		_thought.think(&"mapa")


## Points out whatever is worth pointing out about where you have just walked.
##
## Called once per cell you step into, and in order of importance: `think`
## returns whether the thought was news, so the first thing he has not worked out
## yet is the only thing he says. Everything he could notice is something this
## file already knew - which is why the tutorial needed no state of its own.
##
## Every trigger here asks the same question, and it is worth saying out loud
## because the opening minutes depend on it: **can he act on this right now?**
## Not "is it nearby", not "does it exist". A lesson stops the game, so a lesson
## about something you are walking past is an interruption, and three of them in
## the first minute is how a tutorial becomes the thing you are trying to get
## through. So the prop hint looks at the cell **under his feet** rather than at
## the nine around them - which is also simply more correct, since the cell under
## his feet is the only one `E` can reach - and the field hints wait until there
## is grain in the bag to put in the ground.
func _notice(cell: Vector2i) -> void:
	var prop: Harvestable = _props.get(_target(cell))
	if prop and prop.workable() and _notice_prop(prop.kind):
		return
	if _notice_water(cell):
		return
	if _notice_field(cell):
		return
	# A floor's worth in the bag is the moment to say where it goes. The plot
	# pulses as well (`_process`), so the picture has somewhere to point.
	if _house.next_stage() == House.FLOOR \
			and Toolkit.can_pay(_carried, House.STAGES[House.FLOOR]["costs"]) \
			and _thought.think(&"cimientos"):
		return


## What to think about the ground he is standing on, in the order the work
## happens: break it, then sow it.
##
## The gate is the grain, and it is the whole of the pacing fix. "This can be
## tilled" used to fire the moment he set foot in the plain - which is the first
## few seconds of the game, before there is a seed in the world, about a job he
## cannot begin and would have to be told about again later. Now the bushes hand
## over a seed first, and the seed is what makes the ground worth mentioning.
func _notice_field(cell: Vector2i) -> bool:
	if _seeds.is_empty() or not _sowable(cell):
		return false
	if _tilled.has(cell):
		return _thought.think(&"sembrar")
	if not _tools.has(Toolkit.HOE):
		return _knows(Toolkit.HOE) and _thought.think(&"azada")
	return _thought.think(&"labrar")


## What to think about a prop within arm's reach: how to work it if he has never
## worked one, how to work it *better* once he owns the tool for it.
func _notice_prop(kind: int) -> bool:
	if kind == Harvestable.TREE:
		return _thought.think(&"con_hacha") if _tools.has(Toolkit.AXE) \
			else _thought.think(&"talar")
	if kind == Harvestable.ORE:
		return _thought.think(&"con_pico") if _tools.has(Toolkit.PICK) \
			else _thought.think(&"mena")
	return _thought.think(&"recoger")


func _notice_water(cell: Vector2i) -> bool:
	var sea := false
	var fresh := false
	for step: Vector2i in _around(1):
		var zone := World.zone_at(cell + step)
		if zone == World.MAR:
			sea = true
		elif zone == World.RIO or zone == World.POZA or zone == World.LAGO:
			fresh = true
	if not sea and not fresh:
		return false
	if _tools.has(Toolkit.ROD) and _thought.think(&"con_cana"):
		return true
	if sea and _thought.think(&"mar"):
		return true
	if fresh and _knows(Toolkit.ROD) and _thought.think(&"rio"):
		return true
	# Only once he knows what a river is for is a bridge worth thinking about.
	return fresh and _thought.known(&"rio") and _thought.think(&"puente")


## The offsets within `reach` cells, the cell itself included. Built rather than
## listed because the two callers want different reaches.
func _around(reach: int) -> Array:
	var steps := []
	for y in range(-reach, reach + 1):
		for x in range(-reach, reach + 1):
			steps.append(Vector2i(x, y))
	return steps


# --------------------------------------------------------------------------
# Working the land
# --------------------------------------------------------------------------

## Whether a seed could ever take in this cell, leaving aside whether the ground
## has been broken and whether you have a seed.
##
## Seed only takes where the table says it does, which is the plain and the marsh:
## the world got fifty times bigger and the farm did not. The rest is things
## standing in the way, the house's floor included - a floor is a floor, and
## nothing grows on it.
func _sowable(cell: Vector2i) -> bool:
	if not World.sowable(cell) or _crops.has(cell) or _props.has(cell) \
			or _fires.has(cell):
		return false
	return not _covered(cell)


## Breaks the ground open, which is the half of farming that is work.
##
## Reached through `E` with the hoe in your hands rather than through a key of its
## own, and that is the same rule the rod and the campfire already follow: with
## nothing to work underfoot, **what you are holding decides what `E` means**. So
## the hoe needed no new key, no new gesture and no new line in the instructions
## beyond its own.
##
## This used to be the first half of sowing, and the two were one action. They are
## separate now because they are separate jobs: you break a field once and sow it
## every season, and an action that did both charged you for the digging every
## time you put a seed in ground you had already dug.
func _till(cell: Vector2i) -> void:
	if _tilled.has(cell) or not _sowable(cell):
		return
	if not _has_energy(TILL_ENERGY) or not _player.act(Toolkit.KINDS[Toolkit.HOE]["acts"]):
		return
	_spend(TILL_ENERGY)
	# The hoe wears the moment the swing is paid for rather than when it lands,
	# the same instant the energy goes, so one refusal covers both.
	_wear(Toolkit.HOE)

	await _player.action_hit

	_sound.play(&"sembrar")
	_ground.till(cell)
	_tilled[cell] = true
	# The furrow is open and empty, which is the first moment the seed key means
	# anything at all.
	_thought.think(&"sembrar")


## Drops a seed into an open furrow. Everything it needs has somewhere to say so.
func _on_plant_requested() -> void:
	if _indoors:
		return
	var cell := _player_cell()
	if not _sowable(cell):
		return
	# Unbroken ground. The quick bar is what flashes either way, because the quick
	# bar is where the answer is: the hoe you have not made, or the hoe you have
	# not picked up.
	if not _tilled.has(cell):
		_hud.deny_tool()
		if not _tools.has(Toolkit.HOE):
			if _knows(Toolkit.HOE):
				_thought.think(&"azada")
		else:
			_thought.think(&"labrar")
		return
	# And the seed has to be in a slot you have chosen, which is what the four
	# boxes at the end of the quick bar are for. It used to be a setting in the
	# workshop and a line of text in a corner, and a choice you make while working
	# does not belong three keys deep in a menu.
	if _seeds.get(_sowing, 0) <= 0:
		_hud.deny_seed()
		_thought.think(&"semillas")
		return
	if not _has_energy(PLANT_ENERGY) or not _player.act(Player.PLANT):
		return
	_spend(PLANT_ENERGY)
	var sown := _sowing
	_take_seed(sown)

	await _player.action_hit

	_sound.play(&"sembrar")

	var crop := CropScene.instantiate()
	crop.kind = sown
	crop.clock = _clock
	crop.sown = _clock.now()
	crop.position = Grid.cell_to_world(cell)
	_entities.add_child(crop)
	_stand_in_front()
	_crops[cell] = crop


func _on_gather_requested() -> void:
	if _indoors:
		return
	# Somebody in front of you: the key is for them. Before anything on the
	# ground, because you would not pick a pebble up while somebody is talking
	# to you.
	var person := _person_ahead()
	if person:
		_talk(person)
		return
	var cell := _player_cell()
	# A ripe plant comes first: it is standing on a cell nothing else can be on,
	# so there is nothing to be ambiguous about.
	var crop: Crop = _crops.get(cell)
	if crop and crop.ripe():
		_harvest(cell, crop)
		return
	# A cold hearth underfoot or just ahead. Before the props, because a fire sits
	# on a cell nothing else can be on, and before the tool in your hands, because
	# lighting a new fire beside a dead one is not what anybody means.
	var cold := _cold_fire(cell)
	if cold:
		_relight(cold)
		return

	var at := _target(cell)
	var prop: Harvestable = _props.get(at)
	# Asked before paying: a stripped bush must not cost anything to poke at.
	if not prop or not prop.workable():
		# Nothing to work underfoot, so what is in your hands decides what that
		# key means. The rod casts a line and the hoguera goes in the ground -
		# which is why neither fishing nor lighting a fire needed a key of its
		# own.
		if _held == Toolkit.FIRE:
			_light_fire(cell)
		elif _held == Toolkit.ROD and _water_near(cell):
			_cast(cell)
		elif _held == Toolkit.HOE:
			_till(cell)
		return

	# Something beside you rather than under you: turn to it, so the blow lands
	# where he is looking.
	if at != cell:
		_player.face(Grid.cell_to_world(at) - _player.position)
	var recipe: Dictionary = Harvestable.KINDS[prop.kind]
	# Too worn out to swing at anything. Picking things up, planting and fishing
	# still work, which is what stops being tired from being a dead end.
	if recipe["action"] == Player.SWING and _tired():
		_hud.deny_energy()
		return
	# Priced with whatever is in your hands, and the tool wears the moment the
	# swing is paid for rather than when it lands - the same instant the energy
	# goes, so one refusal covers both. The right tool also changes how he goes
	# about it, so what you are holding is finally something you can see rather
	# than a number you have to remember.
	var helping := _helping_tool(prop.kind)
	var cost: int = recipe["energy"]
	var action: int = recipe["action"]
	if helping != Toolkit.NONE:
		cost = maxi(1, roundi(cost * Toolkit.DISCOUNT))
		action = Toolkit.KINDS[helping]["acts"]
	if not _has_energy(cost) or not _player.act(action):
		return
	_spend(cost)
	if helping != Toolkit.NONE:
		_wear(helping)
	var bare := prop.kind

	# Wait for the hands to actually arrive. `act` refused a second action, so
	# exactly one `action_hit` is coming and this cannot be left waiting.
	await _player.action_hit

	# Look the prop up again rather than trusting the one from before the wait:
	# a tree that ran out of hits freed itself while the arms were in the air.
	var still: Harvestable = _props.get(at)
	if still:
		still.hit()
	# Whatever the swing was, the noise it makes is the gesture's rather than the
	# tool's - the axe and the bare fists both hit a tree, and they hit it
	# differently.
	_sound.play(ACTION_SOUNDS.get(action, &"golpe"))

	# Having done it the hard way is the moment to think about the easy way, and
	# only then: an axe suggested before the first tree is a manual. The test is
	# that the thing you were hitting is no longer what it was - a felled tree is
	# still a prop on that cell, it is a stump now, so "is it gone" would never
	# fire for the one case this is for.
	var after: Harvestable = _props.get(at)
	if helping == Toolkit.NONE and (not after or after.kind != bare):
		if bare == Harvestable.TREE and _knows(Toolkit.AXE):
			_thought.think(&"hacha")
		elif bare == Harvestable.ORE and _knows(Toolkit.PICK):
			_thought.think(&"pico")


## Pulls a ripe plant up. It hands back several grains of itself, which is where
## every seed after the first comes from, and it leaves the cell in `_tilled` -
## a field you broke once stays broken, so the next seed goes straight in.
func _harvest(cell: Vector2i, crop: Crop) -> void:
	if not _has_energy(HARVEST_ENERGY) or not _player.act(Player.PICK):
		return
	_spend(HARVEST_ENERGY)

	await _player.action_hit

	# Looked up again rather than trusted, like the props: an await is long enough
	# for the world to have moved on.
	var still: Crop = _crops.get(cell)
	if not still:
		return
	_crops.erase(cell)
	_sound.play(&"recoger")
	_give_seed(still.kind, still.harvest())
	still.queue_free()


## Takes one grain out of the bag, and forgets the crop entirely when that was the
## last one - `_seeds` holds only what you have, like every other dictionary here.
func _take_seed(kind: int) -> void:
	_seeds[kind] -= 1
	if _seeds[kind] <= 0:
		_seeds.erase(kind)
		_sowing = _first_seed()
	_show_seeds()


func _give_seed(kind: int, amount: int) -> void:
	_seeds[kind] = _seeds.get(kind, 0) + amount
	# The first seed you ever see is the one the hoe is set to, so that finding
	# one and sowing it is two actions rather than three.
	if _sowing == Crop.NONE:
		_sowing = kind
	_show_seeds()


## Whichever crop you still have grain of, in table order, or `Crop.NONE`.
func _first_seed() -> int:
	for kind in Crop.KINDS:
		if _seeds.has(kind):
			return kind
	return Crop.NONE


## Chooses which crop the next seed comes from.
##
## Refuses out loud rather than silently, because a key that does nothing is
## indistinguishable from a key that is not bound: pressing `7` with no barley in
## the bag has to say *no barley* and not *no such key*.
func _sow_with(kind: int) -> void:
	if not _seeds.has(kind):
		_hud.deny_seed()
		return
	_sowing = kind
	_show_seeds()
	_refresh_craft()
	# Saved while somebody was on the way: they come now, to the door he is at.
	_call_teachers()


func _show_seeds() -> void:
	_hud.show_seeds(_seeds, _sowing)


## Whether there is enough left for an action. Flashes the bar when there is
## not, because otherwise nothing on screen would explain the silence.
func _has_energy(amount: int) -> bool:
	if amount <= _energy:
		return true
	_hud.deny_energy()
	return false


func _spend(amount: int) -> void:
	_energy -= amount
	_hud.show_energy(_energy, MAX_ENERGY)
	# The one place energy leaves is the one place that can notice you are spent,
	# and the first time it does is the one moment "you need a fire" is useful.
	_player.tired = _tired()
	if _tired() and _knows(Toolkit.FIRE):
		_thought.think(&"cansado")


## Whether the day has caught up with you.
func _tired() -> bool:
	return float(_energy) / MAX_ENERGY <= TIRED_BELOW


# --------------------------------------------------------------------------
# Fishing
# --------------------------------------------------------------------------

## Whether there is any water at all within casting distance - the test for
## whether pressing the key with a rod out was even an attempt at fishing.
func _water_near(cell: Vector2i) -> bool:
	for step: Vector2i in _around(SHOAL_REACH):
		if World.watery(cell + step):
			return true
	return false


## Whether any shoal is within casting distance. Asks the world cell by cell
## rather than keeping a list, which is what lets the sea be the size it is.
func _shoal_near(cell: Vector2i) -> bool:
	return _shoal_by(cell) != NO_SHOAL


## Which shoal a cast from here would land on, or `NO_SHOAL`. The same search as
## the question above, kept as a place so the splash goes where the fish are.
const NO_SHOAL := Vector2i(-1048576, -1048576)


func _shoal_by(cell: Vector2i) -> Vector2i:
	# The nearest, so the line goes to the bubbles right in front of you rather
	# than to whichever the scan happened to reach first.
	var best := NO_SHOAL
	var near := 1 << 30
	for step: Vector2i in _around(SHOAL_REACH):
		if not _decks.has(cell + step) and World.has_shoal(cell + step) \
				and step.length_squared() < near:
			best = cell + step
			near = step.length_squared()
	return best


## Casts a line, if there is anything down there to cast at. Bare water is refused
## before a thing is spent, the same way a stripped bush is free to poke at: the
## ripples already said where the fish are, so this is a mistake the game can
## simply decline. It still flashes, or a refusal and a dead key would look
## identical.
##
## Unlike everything else that costs energy, a cast that *is* allowed can still
## come back with nothing - and that miss has to say something too, for the same
## reason. It says it later than it used to: the cast now runs into the wait for a
## bite, so the answer arrives when the rod twitches rather than the instant the
## line hits the water.
func _cast(cell: Vector2i) -> void:
	if not _shoal_near(cell):
		_hud.deny_catch()
		return
	# Towards the fish before anything else: a cast thrown over your shoulder at
	# water behind you is a cast nobody would make.
	_player.face(Vector2(_shoal_by(cell) - cell))
	_player.fish_at(Grid.cell_to_world(_shoal_by(cell)))
	if not _has_energy(CAST_ENERGY) \
			or not _player.act(Toolkit.KINDS[Toolkit.ROD]["acts"]):
		return
	_spend(CAST_ENERGY)
	_wear(Toolkit.ROD)
	_sound.play(&"lanzar")

	await _player.action_hit

	var shoal := _shoal_by(cell)
	if shoal != NO_SHOAL:
		var splash := Puff.of(Puff.SPLASH)
		splash.position = Grid.cell_to_world(shoal) + Vector2(0.0, Puff.BASE * 0.5)
		_entities.add_child(splash)
	if randi() % 100 < CATCH_CHANCE:
		_sound.play(&"pica")
		_on_gathered(&"fish", 1)
	else:
		_hud.deny_catch()


# --------------------------------------------------------------------------
# Fire, shelter and sleep
# --------------------------------------------------------------------------

## Puts the fire you are carrying on the ground and lights it.
func _light_fire(cell: Vector2i) -> void:
	if not _walkable(cell) or _props.has(cell) or _crops.has(cell) \
			or _fires.has(cell):
		_hud.deny_materials()
		return
	if not _has_energy(FIRE_ENERGY) \
			or not _player.act(Toolkit.KINDS[Toolkit.FIRE]["acts"]):
		return
	_spend(FIRE_ENERGY)
	# Spent when the crouch is paid for, like every other tool: what you are
	# carrying is a hearth's worth of wood, and it stops being yours here.
	_wear(Toolkit.FIRE)

	await _player.action_hit

	_sound.play(&"hoguera")
	_place_fire(cell)
	_thought.think(&"hoguera_puesta")


## A fire on the ground at a cell, burning. Shared by lighting one and by loading
## a game that had one.
func _place_fire(cell: Vector2i) -> Campfire:
	var fire := Campfire.new()
	fire.cell = cell
	fire.position = Grid.cell_to_world(cell)
	fire.everlasting = cell == World.HEARTH
	fire.went_out.connect(func() -> void: _thought.think(&"hoguera_apagada"))
	_entities.add_child(fire)
	_stand_in_front()
	_fires[cell] = fire
	_ground.cover([cell])
	# Its stones block the way from now, not from the next time the square is
	# streamed. Before the first stream there are no walls to add it to.
	if _chunk != NOWHERE:
		_stream_walls(_live())
	return fire


## The fire you could lie down beside, or null. A cold hearth is not one.
func _fire_near(cell: Vector2i) -> Campfire:
	for step: Vector2i in _around(FIRE_REACH):
		var fire: Campfire = _fires.get(cell + step)
		if fire and fire.lit():
			return fire
	return null


## A fire gone out, under your feet or the cell you face, or null. The same two
## places `_target` looks, in the same order.
func _cold_fire(cell: Vector2i) -> Campfire:
	for at: Vector2i in [cell, cell + _player.facing_step()]:
		var fire: Campfire = _fires.get(at)
		if fire and not fire.lit():
			return fire
	return null


## Lights a cold hearth again. Checked in full, then the crouch, then the charge,
## so a refused crouch - something already playing - costs nothing.
func _relight(fire: Campfire) -> void:
	if not Toolkit.can_pay(_carried, RELIGHT):
		_hud.deny_materials(Toolkit.shortfall(_carried, RELIGHT))
		_thought.think(&"hoguera_apagada")
		return
	if not _has_energy(FIRE_ENERGY) or not _player.act(Player.PLANT):
		return
	for resource in RELIGHT:
		_carried[resource] -= RELIGHT[resource]
		_hud.show_amount(resource, _carried[resource])
	_spend(FIRE_ENERGY)

	await _player.action_hit

	_sound.play(&"hoguera")
	fire.relight()


## Sleeps until dawn, beside a fire, because there is nowhere else to sleep.
##
## This is the one rule the night got: time no longer hands your energy back and
## neither does lying down on bare ground. A fire has to be burning next to you,
## it burns one of its nights for the trouble, and a roof over the two of you is
## what makes the difference between waking up whole and waking up most of the
## way there.
func _on_rest_requested() -> void:
	# The animation and the blink are both awaited, so guard against lying down
	# twice while they play.
	if _resting:
		return
	# Indoors needs no fire: it is the room with the roof over it, and the
	# whole of a night's sleep.
	var fire: Campfire = null if _indoors else _fire_near(_player_cell())
	if not fire and not _indoors:
		_hud.deny_energy()
		_thought.think(&"sin_hoguera")
		return
	if not _player.act(Player.REST):
		return
	_resting = true

	var indoors := _indoors or (_house.finished() and _house.inside(_player.position))

	# He sits down, settles, and falls asleep. Only then does the screen go: the
	# old cut came a third of a second after the key, which read as a teleport.
	await _player.action_hit
	if fire:
		fire.burn()
	await _hud.blink()

	_clock.skip_to_dawn()
	# Never less than you lay down with. A rough night tops you up to what bare
	# ground allows; it does not take away what an early night had left you.
	_energy = maxi(_energy, MAX_ENERGY if indoors else int(MAX_ENERGY * ROUGH_SLEEP))
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	_resting = false
	if not indoors:
		_thought.think(&"al_raso")
	else:
		# The first night under his own roof. The old man has seen the house go
		# up, and comes round in the morning, when he steps out.
		for who: int in Folk.KINDS:
			if Folk.KINDS[who].get("comes", &"") == &"cama" and not _lessons.has(who):
				_lessons[who] = Folk.COMING


## Puts up the next stage of the shelter, founding one under your feet if there is
## not one yet - or lays a bridge, if you are standing on a bank with water in
## front of you. One key, because they are the same intention: make this place
## somewhere you can be.
func _on_build_requested() -> void:
	var cell := _player_cell()

	# Whichever building you are at that still has something to put up: yours,
	# or Urko's once he has shown you where.
	var site: House = null
	for building: House in _buildings():
		if not building.finished() and building.at_hand(cell, _player.position):
			site = building
			break

	# The bank goes first. A house on the water's edge was never going to happen,
	# and a bridge from anywhere else cannot, so there is nothing to be ambiguous
	# about.
	if not site and _lay_bridge(cell):
		return
	# You have to be at it, in it or a step from it. A house you can finish from
	# across the field is a menu entry, not a place.
	if not site:
		_hud.deny_materials()
		return
	if not _pay_for(site.stages()[site.next_stage()]):
		return
	_refresh_craft()
	_raise(site)


## Builds the stage that has just been paid for, by walking round the house and
## working at each side of it: the stage rises a quarter at a time, with every
## blow, and goes up for good when he is back at the door. At the door and not
## where he started, because where he started may be where a wall now stands.
##
## Paid first and built after, like every other job here, so a stage can never
## be half-paid; saving in the middle of it saves it as built (`_save`), because
## the price is already out of your bag.
func _raise(site: House) -> void:
	_building = true
	_site = site
	var stage: Dictionary = site.stages()[site.next_stage()]
	var middle := site.position + House.PLAN.get_center()
	var works := House.ROUND.filter(func(spot: Array) -> bool: return spot[1]).size()
	var done := 0
	site.hold_open(true)
	for spot: Array in House.ROUND:
		var at: Vector2 = site.position + spot[0]
		_player.walk_to(at, BUILD_HURRY)
		await _player.arrived
		if not spot[1]:
			continue
		_player.face(middle - at)
		_player.act(stage["acts"])
		await _player.action_hit
		_sound.play(ACTION_SOUNDS.get(stage["acts"], &"golpe"))
		var chips := Puff.of(stage["chips"])
		chips.position = at.lerp(middle, 0.35)
		_entities.add_child(chips)
		done += 1
		site.rise(float(done) / works)
	site.hold_open(false)
	var finished_stage := site.next_stage()
	site.advance()
	_building = false
	_site = null
	_refresh_craft()
	for who: int in _sites:
		if _sites[who] == site:
			if site.finished():
				_housed(who)
			return
	# What building it taught him, in pictures, one after the other.
	for kind in Toolkit.KINDS:
		if Toolkit.KINDS[kind]["learnt"] == finished_stage:
			_thought.think(Toolkit.KINDS[kind]["idea"])


## Whether he knows how to make a tool yet: read off the house, see
## `Toolkit.KINDS`' `learnt`, and off who has taught him.
func _knows(kind: int) -> bool:
	return Toolkit.known(kind, _house.built(), _taught())


## The tools somebody has shown him how to make, as a set.
func _taught() -> Dictionary:
	var taught := {}
	for who: int in _lessons:
		if _lessons[who] >= Folk.TAUGHT:
			taught[Folk.KINDS[who]["teaches"]] = true
	return taught


## Lays planks over the water in front of you, and says whether that is what the
## key was for. Whichever of the four sides has water with land beyond it wins;
## on a bank there is only ever one.
func _lay_bridge(cell: Vector2i) -> bool:
	for step: Vector2i in World.AROUND:
		var span := Bridge.span(cell, step)
		if span.is_empty():
			continue
		if not _pay_for(Bridge.price(span)):
			# It was a bridge you were asking for, and you could not afford it.
			# Saying so is the answer; falling through to found a house on the
			# bank would not be.
			return true
		_place_bridge(span, step)
		# The walls were built when those cells were still water.
		_stream()
		return true
	return false


## Planks over a span. Shared by laying a bridge and by loading a game that had
## one; the caller rebuilds the walls, once, however many it laid.
func _place_bridge(span: Array, step: Vector2i) -> void:
	var bridge := Bridge.new()
	bridge.cells = span
	bridge.step = step
	# Under the entities and over the ground, which is exactly where a deck
	# belongs: you walk on it, and it never hides you.
	_ground.add_child(bridge)
	_bridges.append(bridge)
	for deck: Vector2i in span:
		_decks[deck] = true


func _found_house(centre: Vector2i) -> void:
	_house = _found(House.HOME, centre)


## Stakes out a building of `kind` on the ground, nothing built yet.
func _found(kind: int, centre: Vector2i) -> House:
	var building := House.new()
	building.kind = kind
	building.origin = centre
	building.position = Grid.cell_to_world(centre)
	# In `Entities` so the Y sort puts the walls in front of you when you are
	# behind them, the same way it already does with the trees.
	_entities.add_child(building)
	_stand_in_front()
	_ground.cover(House.footprint(centre))
	return building


## Your house, and Urko's workshop once there is one.
func _buildings() -> Array:
	return [_house] + _sites.values()


## Whether a cell is under either of them.
func _covered(cell: Vector2i) -> bool:
	return _buildings().any(func(b: House) -> bool: return b.covers(cell))


## Whether a cell is taken up by the walls of either, for people walking round.
func _blocked(cell: Vector2i) -> bool:
	return _buildings().any(func(b: House) -> bool: return b.blocks(cell))


## Charges a building stage, in materials and in effort, or refuses without taking
## anything. Both halves are checked before either is spent, so a stage can never
## half-happen and leave you paying twice for it.
func _pay_for(stage: Dictionary) -> bool:
	var costs: Dictionary = stage["costs"]
	if not Toolkit.can_pay(_carried, costs):
		_hud.deny_materials(Toolkit.shortfall(_carried, costs))
		return false
	if not _has_energy(stage["energy"]):
		return false
	for resource in costs:
		_carried[resource] -= costs[resource]
		_hud.show_amount(resource, _carried[resource])
	_spend(stage["energy"])
	_sound.play(&"construir")
	return true


# --------------------------------------------------------------------------
# What you carry and what you have made
# --------------------------------------------------------------------------

## The tool in your hands, if it is the one this job wants and has anything left
## in it. Anything else - empty hands, the wrong tool, a broken one - is
## `Toolkit.NONE`, so the caller has one thing to test.
func _helping_tool(prop_kind: int) -> int:
	if _tools.get(_held, 0) <= 0:
		return Toolkit.NONE
	return _held if Toolkit.KINDS[_held]["helps"] == prop_kind else Toolkit.NONE


## Puts a tool in your hands, or back down if it was already there. Reaching for
## a slot you have made nothing for does nothing at all.
func _hold(kind: int) -> void:
	if not _tools.has(kind):
		return
	_held = Toolkit.NONE if _held == kind else kind
	if _held == Toolkit.FIRE:
		_thought.think(&"hoguera_mano")
	_show_tools()
	_refresh_craft()


## Uses a tool up by one job, and drops it out of the bag when there is nothing
## left of it.
func _wear(kind: int) -> void:
	_tools[kind] -= 1
	if _tools[kind] <= 0:
		_tools.erase(kind)
		if _held == kind:
			_held = Toolkit.NONE
	_show_tools()


func _on_craft_requested(kind: int) -> void:
	# Asked again here rather than trusting the greyed-out button: the workshop
	# decides what to draw, this decides what happens.
	if not Toolkit.affordable(_carried, kind) or not _knows(kind):
		return

	var costs: Dictionary = Toolkit.KINDS[kind]["costs"]
	for resource in costs:
		_carried[resource] -= costs[resource]
		_hud.show_amount(resource, _carried[resource])

	# Making one you already carry leaves it as good as new instead of handing
	# you a second: two axes of different wear in the same pair of hands is not a
	# decision worth having.
	_sound.play(&"craftear")
	_tools[kind] = Toolkit.KINDS[kind]["uses"]
	# Straight into empty hands, so the first thing you make is ready to use.
	if _held == Toolkit.NONE:
		_hold(kind)

	_show_tools()
	_refresh_craft()


func _show_tools() -> void:
	_hud.show_tools(_tools, _held)
	# Every change of what is in your hands comes through here - picking a tool
	# up, putting it down, wearing it out, loading a game - so this is the one
	# place he needs telling what to walk with.
	_player.holding = _held


func _refresh_craft() -> void:
	_craft.show_state(_carried, _tools, _held, _energy, MAX_ENERGY, _day, _house,
		_seeds, _sowing, _taught())


## Dawn no longer hands your energy back - sleeping does, and where you sleep is
## what decides how much. Time passing is not rest.
func _on_day_changed(day: int) -> void:
	_day = day
	_hud.show_day(day)


func _on_gathered(resource: StringName, amount: int) -> void:
	_carried[resource] += amount
	_hud.show_amount(resource, _carried[resource])
	# Half the bushes are carrying a seed as well as their herbs, and which seed
	# is a roll rather than a rule: the four crops arrive in the order the field
	# happens to hand them to you.
	if resource == &"herb" and randi() % 100 < SEED_CHANCE:
		_give_seed(randi() % Crop.KINDS.size(), 1)
	# The moment the bag is worth opening is the moment something in it is worth
	# making, and this is the one function that watches the bag fill up.
	for kind in Toolkit.KINDS:
		if _knows(kind) and Toolkit.affordable(_carried, kind):
			_thought.think(&"taller")
			return


# --------------------------------------------------------------------------
# Saving and loading
# --------------------------------------------------------------------------

## Writes the game down and says whether it took.
##
## Everything here is something this script already owns, which is the whole
## reason saving is short: what you carry and have made, what you did to the map
## (`_worked`, the furrows, what is growing back), what you built, where you are,
## and what time it is. What is *not* here is everything the world can answer
## again - the trees nobody felled, the river, the villagers at home - because
## asking again gives the same answer.
func _save() -> void:
	var crops := {}
	for cell: Vector2i in _crops:
		var crop: Crop = _crops[cell]
		crops[cell] = [crop.kind] + crop.growth()
	var fires := {}
	for cell: Vector2i in _fires:
		fires[cell] = _fires[cell].nights()
	var bridges := []
	for bridge in _bridges:
		bridges.append([bridge.cells, bridge.step])
	var data := {
		# Indoors is not a place in the world, so a game saved there is saved at
		# the door.
		"at": _house.position + House.OUTSIDE if _indoors else _player.position,
		"heading": _player.heading(),
		"energy": _energy, "carried": _carried, "tools": _tools, "held": _held,
		"seeds": _seeds, "sowing": _sowing,
		"worked": _worked, "regrows": _regrows, "tilled": _tilled.keys(),
		"crops": crops, "fires": fires, "bridges": bridges,
		"house": [_house.origin, _house.built() + (1 if _site == _house else 0)],
		"sites": _saved_sites(),
		"clock": _clock.moment(), "said": _thought.said(), "seen": _seen.keys(),
		"lessons": _lessons, "seen_map": _seen_map,
	}
	_quit.say("Partida guardada." if SaveGame.write(data) else "No se ha podido guardar.")


## The teachers' buildings for a save: where, and how far up - counting the
## stage being built, which is paid for.
func _saved_sites() -> Dictionary:
	var out := {}
	for who: int in _sites:
		var site: House = _sites[who]
		out[who] = [site.origin, site.built() + (1 if _site == site else 0)]
	return out


## Puts a saved game back. Called from `_ready`, before the first frame, so the
## first stream already builds the world you left rather than a fresh one that
## then has to be corrected.
func _load(data: Dictionary) -> void:
	if data.is_empty():
		return
	_player.position = data["at"]
	_player.face(Vector2.from_angle(data["heading"] * TAU / Player.HEADINGS))
	_energy = data["energy"]
	_carried = data["carried"]
	_tools = data["tools"]
	_held = data["held"]
	_seeds = data["seeds"]
	_sowing = data["sowing"]
	_worked = data["worked"]
	_regrows = data["regrows"]
	# The clock before the crops, because a crop's age is the clock's time since
	# it was sown.
	var moment: Array = data["clock"]
	_clock.resume(moment[0], moment[1], moment[2])
	for cell: Vector2i in data["tilled"]:
		_tilled[cell] = true
		_ground.till(cell)
	for cell: Vector2i in data["crops"]:
		var saved: Array = data["crops"][cell]
		var crop := CropScene.instantiate()
		crop.kind = saved[0]
		crop.clock = _clock
		crop.sown = saved[1]
		# A game saved when crops still grew by the second kept the stage they had
		# reached instead: give them that much of their days.
		if saved.size() == 3:
			crop.sown = _clock.now() - saved[1] / float(Crop.STAGES - 1) \
				* Crop.KINDS[saved[0]]["days"] * Clock.DAY
		crop.position = Grid.cell_to_world(cell)
		_entities.add_child(crop)
		_crops[cell] = crop
	for cell: Vector2i in data["fires"]:
		var fire: Campfire = _fires[cell] if _fires.has(cell) else _place_fire(cell)
		fire.resume(data["fires"][cell])
	for laid: Array in data["bridges"]:
		_place_bridge(laid[0], laid[1])
	if not data["house"].is_empty():
		# A game from before the plot could have its house anywhere.
		if data["house"][0] != _house.origin:
			_house.queue_free()
			_found_house(data["house"][0])
		for i in data["house"][1]:
			_house.advance()
	for zone: int in data["seen"]:
		_seen[zone] = true
	_thought.remember(data["said"])
	_lessons = data.get("lessons", {})
	var sites: Dictionary = data.get("sites", {})
	for who: int in sites:
		_sites[who] = _found(Folk.KINDS[who]["builds"], sites[who][0])
		for i in sites[who][1]:
			_sites[who].advance()
	_seen_map = data.get("seen_map", PackedByteArray())

	for resource in _carried:
		_hud.show_amount(resource, _carried[resource])
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	_stand_in_front()
	_show_tools()
	_show_seeds()
	_refresh_craft()
```

**`data/rutinas/tarsa.txt`**

```text
# La rutina de Tarsa, la cantera, que enseña a hacer picos y vive al oeste del
# claro. No aparece hasta que Urko te ha enseñado el hacha (ver scripts/folk.gd).
#
#     Momento:   lugar   qué-hace
#
# Mira data/rutinas/ameka.txt para lo que significa cada cosa.

Amanecer:   casa       pasear
Mediodía:   casa       quieto
Tarde:      hoguera    pasear
Noche:      casa       quieto
```
