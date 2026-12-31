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
## The cantina's: the top of its stone stack.
const CANTINA_CHIMNEY := Vector2(92.0, 2.0)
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
## it a carpenter's. No front wall and no door in one: the front is open, and
## walking in under the roof is going into its room (`Interior`), where Urko works
## and the wood is kept. It stands on the same floor and is walked round the same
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

## The three stores the later teachers want, a picture a stage (`blows` 1): the
## first teachers' buildings have two pictures a stage, and these three - asked
## for when every picture was ten of PixelLab's generations - have the footing,
## the frame and the finished thing. Bruk's granary on its stilts, where the
## seed is kept; Ameka's fishing hut with its drying racks; the hunter's
## smokehouse, hung with meat. All three are built of what the land gives -
## wood, stone and thatch - and never of what you hunt or catch: that is what
## they are for, not what they are made of.
const GRANARY_STAGES := [
	{"name": "Plataforma", "costs": {&"wood": 10, &"stone": 2}, "energy": 10,
		"acts": Player.SWING, "chips": Puff.WOOD},
	{"name": "Paredes", "costs": {&"wood": 6, &"herb": 6}, "energy": 10,
		"acts": Player.PLANT, "chips": Puff.LEAVES},
	{"name": "Techo", "costs": {&"herb": 10, &"wood": 2}, "energy": 10,
		"acts": Player.PICK, "chips": Puff.LEAVES},
]
const FISHERY_STAGES := [
	{"name": "Postes", "costs": {&"wood": 8}, "energy": 10,
		"acts": Player.SWING, "chips": Puff.WOOD},
	{"name": "Armazón", "costs": {&"wood": 8, &"herb": 2}, "energy": 10,
		"acts": Player.SWING, "chips": Puff.WOOD},
	{"name": "Techo", "costs": {&"herb": 10, &"wood": 2}, "energy": 10,
		"acts": Player.PICK, "chips": Puff.LEAVES},
]
const SMOKEHOUSE_STAGES := [
	{"name": "Postes", "costs": {&"wood": 10}, "energy": 10,
		"acts": Player.SWING, "chips": Puff.WOOD},
	{"name": "Armazón", "costs": {&"wood": 8, &"stone": 2}, "energy": 10,
		"acts": Player.SWING, "chips": Puff.WOOD},
	{"name": "Techo", "costs": {&"herb": 8, &"wood": 2}, "energy": 10,
		"acts": Player.PICK, "chips": Puff.LEAVES},
]

## The cantina: the cook's kitchen and the pots for what you grow. It stands on
## the house's floor and has the house's walls and door - PixelLab drew it as a
## state of the finished house - but they are of stone, and a stone chimney
## goes up through its thatch: a picture a stage (`cantina.png`), the floor
## being the house's own.
const CANTINA_STAGES := [
	{"name": "Suelo", "costs": {&"stone": 8, &"wood": 4}, "energy": 10,
		"acts": Player.PLANT, "chips": Puff.STONE},
	{"name": "Paredes", "costs": {&"wood": 12, &"stone": 2}, "energy": 12,
		"acts": Player.SWING, "chips": Puff.WOOD},
	{"name": "Tejado", "costs": {&"herb": 10, &"wood": 4}, "energy": 10,
		"acts": Player.PICK, "chips": Puff.LEAVES},
]

## Ruma's workshop, where the inventor makes what is not a tool: a hut on
## stilts like the granary, a picture a stage.
const INVENTOR_STAGES := [
	{"name": "Plataforma", "costs": {&"wood": 10, &"stone": 4}, "energy": 10,
		"acts": Player.SWING, "chips": Puff.WOOD},
	{"name": "Paredes", "costs": {&"wood": 8, &"herb": 6}, "energy": 10,
		"acts": Player.PLANT, "chips": Puff.LEAVES},
	{"name": "Techo", "costs": {&"herb": 10, &"wood": 4}, "energy": 10,
		"acts": Player.PICK, "chips": Puff.LEAVES},
]

## A shed's walls: the house's back and sides (`WALLED_IN`), and no front.
const SHED_WALLS := [WALLED_IN[0], WALLED_IN[1], WALLED_IN[2]]
## The way into a shed: the whole front of its floor, between the side walls.
## It was only the middle, and a shed you could walk into anywhere under its
## roof without being in its room was a shed with an invisible front wall.
const SHED_DOOR := Rect2(-60.0, 44.0, 120.0, 30.0)
## The stoneyard is drawn with a low stone wall across the left of its front and
## the cut blocks heaped across the right, so those stop you and the way in is
## the gap between them, read off the picture.
const STONEYARD_WALLS := [WALLED_IN[0], WALLED_IN[1], WALLED_IN[2],
	Rect2(-77.0, 64.0, 41.0, 17.0), Rect2(38.0, 64.0, 40.0, 17.0)]
const STONEYARD_DOOR := Rect2(-36.0, 44.0, 74.0, 30.0)

const HOME := 0
const WORKSHOP := 1
const STONEYARD := 2
const GRANARY := 3
const FISHERY := 4
const SMOKEHOUSE := 5
const CANTINA := 6
const INVENTOR := 7

## Everything the buildings differ in. `stages` what each go costs, `sheet` the
## row of pictures (`pictures` of them, `blows` per stage, standing `base`
## pixels down the cell); `walled` the first picture he can hide behind, and
## `solid_after` the stage after which its walls stop you; `walls` those walls,
## `door` the way in (an empty rect for none) and `inside` the room;
## `chimney` where smoke comes out, or nowhere; `stores` what its room keeps
## (`Interior.ROOMS`' `store`): its materials - the carpentry every wood, the
## granary its farmer's herbs with the seed - or nothing.
##
## The sheds have no front wall, so their `door` is not a gap in one: it is
## their whole open front, under the roof, and walking in anywhere is going in.
## The stoneyard's front is stone wall on one side and block heap on the other,
## so it is walled at the corners and entered by the gap between
## (`STONEYARD_WALLS`, `STONEYARD_DOOR`); the granary, a hut on stilts with a
## real doorway, has the house's walls and door. `OUTSIDE` is where he comes out
## of every one.
const KINDS := {
	HOME: {"name": "casa", "stages": STAGES, "sheet": SHEET, "pictures": PICTURES,
		"blows": BLOWS, "base": BASE, "walled": WALLED, "solid_after": WALLS,
		"walls": WALLED_IN, "door": DOOR, "inside": INSIDE, "chimney": CHIMNEY,
		"stores": []},
	WORKSHOP: {"name": "carpintería", "stages": WORKSHOP_STAGES,
		"sheet": preload("res://assets/workshop.png"), "pictures": 7, "blows": 2,
		"base": BASE, "walled": 2, "solid_after": 0,
		"walls": SHED_WALLS,
		"door": SHED_DOOR, "inside": Rect2(), "chimney": null, "stores": [&"wood", &"oak", &"yew"]},
	STONEYARD: {"name": "cantería", "stages": STONEYARD_STAGES,
		"sheet": preload("res://assets/stoneyard.png"), "pictures": 7, "blows": 2,
		"base": 174.0, "walled": 2, "solid_after": 0,
		"walls": STONEYARD_WALLS,
		"door": STONEYARD_DOOR, "inside": Rect2(), "chimney": null, "stores": [&"stone", &"obsidian", &"resin"]},
	GRANARY: {"name": "granero", "stages": GRANARY_STAGES,
		"sheet": preload("res://assets/granary.png"), "pictures": 4, "blows": 1,
		"base": 176.0, "walled": 2, "solid_after": 0, "walls": WALLED_IN,
		"door": DOOR, "inside": Rect2(), "chimney": null, "stores": [Bag.SEEDS, &"herb", &"flax"]},
	FISHERY: {"name": "pesquero", "stages": FISHERY_STAGES,
		"sheet": preload("res://assets/fishery.png"), "pictures": 4, "blows": 1,
		"base": 167.0, "walled": 2, "solid_after": 0, "walls": SHED_WALLS,
		"door": SHED_DOOR, "inside": Rect2(), "chimney": null, "stores": [&"fish"]},
	SMOKEHOUSE: {"name": "ahumadero", "stages": SMOKEHOUSE_STAGES,
		"sheet": preload("res://assets/smokehouse.png"), "pictures": 4, "blows": 1,
		"base": 167.0, "walled": 2, "solid_after": 0, "walls": SHED_WALLS,
		"door": SHED_DOOR, "inside": Rect2(), "chimney": null, "stores": [&"meat"]},
	CANTINA: {"name": "cantina", "stages": CANTINA_STAGES,
		"sheet": preload("res://assets/cantina.png"), "pictures": 4, "blows": 1,
		"base": 174.0, "walled": 2, "solid_after": WALLS, "walls": WALLED_IN,
		"door": DOOR, "inside": INSIDE, "chimney": CANTINA_CHIMNEY,
		"stores": [Bag.HARVEST]},
	INVENTOR: {"name": "taller", "stages": INVENTOR_STAGES,
		"sheet": preload("res://assets/inventor.png"), "pictures": 4, "blows": 1,
		"base": 176.0, "walled": 2, "solid_after": 0, "walls": WALLED_IN,
		"door": DOOR, "inside": Rect2(), "chimney": null, "stores": []},
}

## How far over the top of the picture its balloon's tail ends, in pixels.
const ASK_ABOVE := -6.0
## And over the back of the plot, before there is a picture to go over.
const ASK_OVER_PLOT := 14.0
## How far from its floor he can be for it to ask, in pixels.
const NEAR := 72.0

## How much of the hut is left standing while you are inside it, so you can see
## yourself indoors, and how long it takes to get out of the way.
const ROOF_INSIDE := 0.25
const FADE := 0.18

## Which cell the house is centred on, and which of `KINDS` it is. Set both
## before adding the node to the tree.
var origin := Vector2i.ZERO
var kind := HOME

var _built := 0
## What has been handed over towards the next stage, by material. A building
## takes its materials as you bring them, a bagful at a time, so a stage can ask
## for more than a bag holds; it is built once nothing is missing.
var given := {}
## The board in front of it saying what it still wants, and what it said last.
var _asking: Needs
var _asked := {}
## How much of the next stage is up, while he is building it: 0 is none of it,
## and a quarter more with every blow.
var _rising := 0.0
## Whether the plot is asking to be built on: it pulses, the way a prop does
## when `E` is aimed at it, once you are carrying a floor's worth.
var _beckon: Tween
var _glow := Color.WHITE
## The walls' body, and whether it is held open while he builds: the walk round
## the house starts wherever he pressed the key, which may be on the plot.
##
## Its last shape is the whole floor (`PLAN`), and it is the only one that
## stops you until the building is finished: a building going up is somewhere
## you walk round, not into. Its walls came up round you a stage at a time, and
## between two stages there was nothing to stop you walking in through the gap
## left for the door and finding yourself walled in when the next one went up.
var _body: StaticBody2D
var _site_shape: CollisionShape2D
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
		_body.add_child(Grid.box(wall))
	_site_shape = Grid.box(PLAN)
	_body.add_child(_site_shape)
	add_child(_body)
	_solidify()
	_asking = Needs.new()
	add_child(_asking)
	_place_asking()


## Its row of `KINDS`.
func row() -> Dictionary:
	return KINDS[kind]


## What each stage costs and how it is built.
func stages() -> Array:
	return row()["stages"]


## Whether the walls stop you: once they are up, and not while he is building.
func solid() -> bool:
	return _built > row()["solid_after"] and not _open


## Whether it is going up: something built, not finished, and not being built
## right now - when the whole floor stops you (`_site_shape`).
func under_way() -> bool:
	return _built > 0 and not finished() and not _open


## Holds the walls open while he walks round building, or shuts them again.
func hold_open(open: bool) -> void:
	_open = open
	_solidify()


func _solidify() -> void:
	if not _body:
		return
	for hold: CollisionShape2D in _body.get_children():
		if hold == _site_shape:
			hold.set_deferred("disabled", not under_way())
		else:
			hold.set_deferred("disabled", not solid() or not finished())


## Whether his feet are in the doorway of a finished house, which is going in.
func at_door(at: Vector2) -> bool:
	return finished() and row()["door"].has_point(at - position)


## Whether a point of the world is indoors.
func inside(at: Vector2) -> bool:
	return row()["inside"].has_point(at - position)


## Whether he is close enough for the action key to give it what it wants - a
## few steps from where it stands. The balloon saying what that is is up from
## anywhere; this is how near you have to be to answer it.
func near(at: Vector2) -> bool:
	return PLAN.grow(NEAR).has_point(at - position)


## Whether a cell is taken up by the house for someone walking round it: the
## cells whose middle is on its floor, once the walls are up.
func blocks(cell: Vector2i) -> bool:
	return (solid() or under_way()) and PLAN.has_point(Grid.cell_to_world(cell) - position)


## Only for the smoke, so only once there is a roof for it to come out of.
func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


## What the next stage still wants: its costs, less what has been given. Empty
## when it has everything, and when there is no next stage.
func needs() -> Dictionary:
	if finished():
		return {}
	var out := {}
	var costs: Dictionary = stages()[next_stage()]["costs"]
	for resource: StringName in costs:
		var short: int = costs[resource] - given.get(resource, 0)
		if short > 0:
			out[resource] = short
	return out


## Takes `amount` of a material towards the next stage.
func give(resource: StringName, amount: int) -> void:
	if amount > 0:
		given[resource] = given.get(resource, 0) + amount


## Where the balloon hangs: over the stakes while it is a plot, whose picture
## is mostly empty sky, and over the roof once there is anything standing.
func _place_asking() -> void:
	if _built == 0:
		_asking.above = -PLAN.position.y + ASK_OVER_PLOT
	else:
		_asking.above = row()["base"] - SIZE * Grid.TILE_SIZE.y * 0.5 + ASK_ABOVE


## Shows on its board what it still wants, or takes the board down: every
## material of the next stage, with what has been handed over of it (`Needs`).
## Asked every frame, so it only changes when what it would show changes.
func ask(on: bool) -> void:
	var wanted := needs() if on else {}
	if wanted == _asked:
		return
	_asked = wanted
	if wanted.is_empty():
		_asking.hide_needs()
		return
	var stage: Dictionary = stages()[next_stage()]
	var rows := []
	for resource: StringName in stage["costs"]:
		rows.append([resource, mini(given.get(resource, 0), stage["costs"][resource]),
			stage["costs"][resource]])
	_asking.show_needs("%s: %s" % [(row()["name"] as String).capitalize(), stage["name"]], rows)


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
	given = {}
	_place_asking()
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


## What it looks like now, for a map to draw it small: the sheet, the picture
## it is up to, and where that picture stands in the world - the same numbers
## `_draw` uses, so the map shows the plot, the half-built frame or the finished
## building exactly as it stands.
func snapshot() -> Dictionary:
	var sheet: Texture2D = row()["sheet"]
	var size := sheet.get_size() / Vector2(row()["pictures"], 1)
	var front := SIZE * Grid.TILE_SIZE.y * 0.5
	return {"sheet": sheet, "region": Rect2(Vector2(picture(), 0) * size, size),
		"rect": Rect2(position + Vector2(-size.x * 0.5, front - row()["base"]), size)}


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
