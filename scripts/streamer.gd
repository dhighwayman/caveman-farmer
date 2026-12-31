class_name Streamer
extends Node

## The square of the world round him that is real: the props he could walk up
## to, the animals living among them, the walls that make water water and the
## ripples that say where the fish are.
##
## None of it is saved, because `World` can always say what belongs there and
## `main.gd` says what you did to it - which is why everything this needs to know
## about your work is asked of `main.gd` through the Callables below rather than
## kept here. `main.gd` owns it and is the only thing that calls it, and it
## changes nothing you own: a prop it brings in is handed to `wire`, and
## `main.gd` listens to it.
##
## It is one sweep of the square. It used to be four - props, animals, walls,
## ripples - each walking the same two and a half thousand cells.

const PropScene := preload("res://scenes/prop.tscn")

## How far a wall reaches out past its own cell, in pixels.
##
## It exists because of where the bank is *drawn*. A cell of dry land with the
## river beside it wears a bank tile, and that tile has water lapping into the
## outer few pixels of the cell - so standing right up against the boundary put
## him ankle deep in painted river. Growing the wall is the right half of that
## argument: the water in the picture is where the water is. Kept small enough
## that a one-cell gap is still a gap - 32 less twice this is 20 pixels, and he is
## 8 across - because the fords are one and two cells wide.
const BANK := 6.0

## Cell -> Harvestable, only the ones standing in the square.
var props := {}
## Home cell -> Critter, and when the one living on a cell last ran off, so it is
## not back the moment you turn round. Neither is saved: which rabbit has bolted
## is a thing of the afternoon.
var critters := {}
var fled := {}
## Cell -> the flock of birds on it (`Bird`), and when each flock last flew off,
## the same way: a flock is on the ground, or a bird up a tree, never both.
var birds := {}
var flown := {}
## Cell -> the disc of a solid prop, so felling it takes away just that one.
var trunks := {}

var entities: Node2D
var player: Player
var clock: Clock
var walls: StaticBody2D
var shoals: Node2D
## What stands on a cell now (`main.gd`'s `_prop_kind`).
var kind_at: Callable
## Whether a cell has something of yours on it that no prop can share: a crop, a
## fire, a building.
var taken: Callable
## Whether a cell is as the world made it, for an animal to live on.
var untouched: Callable
## Whether a bridge's planks are over a cell.
var decked: Callable
## Every fire there is.
var fires: Callable
## Where fish have moved lately (`World.has_shoal`).
var moved: Callable
## Called with each prop brought in and its cell, to listen to it.
var wire: Callable
## Whether oak grows yet: not until Urko's carpentry is up. Oak takes places
## in the bag like the wood, and a bag full of oak that nothing wants yet left a
## new player with no room for the wood the first buildings ask for. Until
## then an oak is drawn, felled and gathered as the broadleaf it would be.
var oaks: Callable


## Lets go of what has left the square and brings in what has come into it, in
## one pass: walls a row of runs at a time, and in the same row every prop,
## animal and shoal.
func stream(live: Rect2i) -> void:
	for cell: Vector2i in props.keys():
		if not live.has_point(cell):
			props[cell].queue_free()
			props.erase(cell)
	for home: Vector2i in critters.keys():
		if not live.has_point(home):
			critters[home].queue_free()
			critters.erase(home)
	for home: Vector2i in birds.keys():
		if not live.has_point(home):
			birds[home].queue_free()
			birds.erase(home)
	for old in walls.get_children():
		walls.remove_child(old)
		old.free()
	trunks.clear()

	var spots := []
	var homes := []
	var nests := []
	var now := clock.now()
	for y in range(live.position.y, live.end.y):
		var open := false
		var run := 0
		for x in range(live.position.x, live.end.x + 1):
			var cell := Vector2i(x, y)
			# One past the edge always counts as walkable, which is what closes
			# a run that reaches the far side.
			var inside := x < live.end.x
			var solid: bool = inside and not decked.call(cell) and not World.walkable(cell)
			if solid and not open:
				open = true
				run = x
			elif not solid and open:
				open = false
				_add_wall(run, x, y)
			if not inside:
				continue
			if not props.has(cell) and not taken.call(cell):
				var kind: int = kind_at.call(cell)
				if kind != Harvestable.GONE:
					_add_prop(cell, kind)
			if not critters.has(cell):
				var animal := World.critter_at(cell)
				if animal != Critter.NONE \
						and now - fled.get(cell, -Critter.HIDES) >= Critter.HIDES \
						and untouched.call(cell):
					homes.append([cell, animal])
			if not birds.has(cell):
				var bird := World.bird_at(cell)
				if bird != Bird.NONE and now - flown.get(cell, -Bird.AWAY) >= Bird.AWAY:
					nests.append([cell, bird])
			if not decked.call(cell) and World.has_shoal(cell, moved.call()):
				spots.append(Grid.cell_to_world(cell))

	# Animals after props, because a squirrel's tree may be further down the
	# square than its home.
	for home: Array in homes:
		_add_critter(home[0], home[1])
	for nest: Array in nests:
		_add_birds(nest[0], nest[1])
	for cell: Vector2i in props:
		_add_trunk(cell)
	# Fires too, lit or cold: a ring of stones is something you walk round.
	for fire: Campfire in fires.call():
		if live.has_point(fire.cell):
			add_fire_wall(fire)
	shoals.show_spots(spots)
	entities.move_child(player, -1)


## The bubbles again, for the square: a shoal fished out has moved.
func reshoal(live: Rect2i) -> void:
	var spots := []
	var fished: Dictionary = moved.call()
	for y in range(live.position.y, live.end.y):
		for x in range(live.position.x, live.end.x):
			var cell := Vector2i(x, y)
			if World.watery(cell) and not decked.call(cell) and World.has_shoal(cell, fished):
				spots.append(Grid.cell_to_world(cell))
	shoals.show_spots(spots)


## A felled tree's trunk out of the way, or a grown one back in it, without
## rebuilding the walls of the whole square round it.
func retrunk(cell: Vector2i) -> void:
	if trunks.has(cell):
		trunks[cell].queue_free()
		trunks.erase(cell)
	if props.has(cell):
		_add_trunk(cell)


## A fire's ring of stones, which blocks the way from the moment it is laid.
func add_fire_wall(fire: Campfire) -> void:
	walls.add_child(Grid.box(Rect2(fire.position + Campfire.FOOTPRINT.position,
		Campfire.FOOTPRINT.size)))


## A prop on a cell no sweep reaches - a cave's - brought in by hand with its
## trunk, and let go by the next sweep like any other, since no square of the
## world has it in.
func place(cell: Vector2i, kind: int) -> void:
	_add_prop(cell, kind)
	_add_trunk(cell)


## A prop that has gone from its cell for good: picked up, or burnt to nothing.
func forget(cell: Vector2i) -> void:
	props.erase(cell)


## A disc the size of a solid prop's base (`girth`), centred where it is drawn,
## so you slip between two trunks the way the picture says you can.
func _add_trunk(cell: Vector2i) -> void:
	var prop: Harvestable = props[cell]
	var girth: float = Harvestable.KINDS[prop.kind]["girth"]
	if girth > 0.0:
		trunks[cell] = Grid.disc(prop.position, girth)
		walls.add_child(trunks[cell])


## One run of water along a row: one box, not a box a cell.
func _add_wall(from_x: int, to_x: int, y: int) -> void:
	var half := Grid.TILE_SIZE * 0.5
	var rect := Rect2(Grid.cell_to_world(Vector2i(from_x, y)) - half,
		Vector2((to_x - from_x) * Grid.TILE_SIZE.x, Grid.TILE_SIZE.y))
	walls.add_child(Grid.box(rect.grow(BANK)))


func _add_prop(cell: Vector2i, kind: int) -> void:
	var prop: Harvestable = PropScene.instantiate()
	prop.kind = kind
	prop.look = _look(cell, kind)
	prop.position = Grid.cell_to_world(cell) + World.prop_offset(cell)
	wire.call(prop, cell)
	entities.add_child(prop)
	props[cell] = prop


## Which of its kind's looks a prop wears: the cell's roll, unless that is an
## oak (`LOOKS`' `gives`) before oaks grow, which is then its kind's first look.
func _look(cell: Vector2i, kind: int) -> int:
	var look := World.roll(cell, 6151)
	var looks: Array = Harvestable.KINDS[kind]["looks"]
	var at := look % looks.size()
	if Harvestable.LOOKS[looks[at]].get("gives", &"") == &"oak" and not oaks.call():
		look -= at
	return look


## Gives every prop in the live square the look it should have now: when oaks
## start growing, the broadleaves standing in for them become them in place.
func relook() -> void:
	for cell: Vector2i in props:
		var prop: Harvestable = props[cell]
		var look := _look(cell, prop.kind)
		if look != prop.look:
			prop.relook(look)


## A flock on the ground, a little off the middle of its cell, or a bird up the
## tree on it - if the tree is still standing, and the ground untouched.
func _add_birds(home: Vector2i, kind: int) -> void:
	var flock := Bird.new()
	flock.kind = kind
	flock.home = home
	flock.watch = player
	if World.prop_at(home) == Harvestable.TREE:
		var tree: Harvestable = props.get(home)
		if not tree or tree.kind != Harvestable.TREE:
			return
		flock.perched = true
		flock.position = tree.position
	elif untouched.call(home):
		flock.position = Grid.cell_to_world(home) + (World.prop_offset(home) * 0.5).round()
	else:
		return
	flock.fled.connect(func() -> void:
		flown[home] = clock.now()
		birds.erase(home))
	entities.add_child(flock)
	birds[home] = flock


## An animal at home, a little off the middle of its cell, and its tree if it
## climbs and the tree is still a tree.
func _add_critter(home: Vector2i, kind: int) -> void:
	var critter := Critter.new()
	critter.kind = kind
	critter.home = home
	critter.watch = player
	critter.position = Grid.cell_to_world(home) + (World.prop_offset(home) * 0.5).round()
	if Critter.KINDS[kind]["climbs"]:
		var tree: Harvestable = props.get(World.refuge(home))
		if tree and tree.kind == Harvestable.TREE:
			critter.refuge = tree.position
	critter.fled.connect(func() -> void:
		fled[home] = clock.now()
		critters.erase(home))
	entities.add_child(critter)
	critters[home] = critter
