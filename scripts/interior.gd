class_name Interior
extends Node2D

## The inside of a building, which is somewhere else.
##
## The house is drawn the way the rest of the world is, from above at an angle,
## and its roof faded while you were under it so you could see yourself indoors.
## That showed a room the size of the house's floor, which is five cells by
## three - enough to stand in, not enough to live in. So the door goes to a room
## of its own, seven cells by six: about three times the floor, which is a lie
## every game tells about houses and the one that makes the inside worth going to.
##
## It is not on the map. Each room stands at `AT` plus its own `SPACING` along,
## far outside the world, and going in is moving him there behind a blink;
## nothing about the world has to know, and `main.gd` stops asking the world
## about where he is while he is in one.
##
## Every building has one now, and they are rows of `ROOMS`, keyed by
## `House.KINDS`: your hut and the five the teachers want. Each is one PixelLab
## `create_room`, used as it came: walls, floor and furniture painted together.
## Which is why the furniture needs `blocks` - a room picture has no idea what
## can be walked through. The teachers' rooms have two things the hut does not:
## a `store`, the heap what they deal in is kept in - logs, cut blocks, seed,
## fish, meat - which is where you put down what you carry, and a `master` spot,
## where whoever works there is standing when you come in. The hut has a
## `hearth`: the ring of stones in the middle of the floor, which takes a couple
## of logs to light (`main.gd`'s `_light_hearth`) and burns until you sleep.
## The fishing hut and the smokehouse have a `fire` painted in theirs instead:
## not yours to light or sleep by, it burns on its own at night, while whoever
## lives there is in (`main.gd` sets `lit` at each moment of the day).

## Where the rooms stand: well outside the world and its border, so the camera
## can never show the world and a room together, nor two rooms.
const AT := Vector2(-4096.0, -4096.0)
const SPACING := Vector2(0.0, -4096.0)

## The walls round a seven-by-six floor with a doorway in the middle of the
## bottom one, which all three rooms are.
const WALLS := [
	Rect2(0, 0, 256, 48), Rect2(0, 0, 16, 256), Rect2(240, 0, 16, 256),
	Rect2(0, 240, 112, 16), Rect2(144, 240, 112, 16),
]

## Everything the rooms differ in, in the picture's pixels. `blocks` are the
## feet of the furniture - only their feet, so you can stand a little behind
## them; `store` the heap you put things in, or an empty rect; `master` where
## the one who works there stands (a whole cell, so they do not walk off to the
## middle of one), beside what they work at, and `works` the way they face it.
## The rooms with no fire painted in them have one all the same, a campfire's
## ring of stones set on the floor (`fire` with `ring`), and every room a `bed`,
## where whoever lives there sleeps at night, by the fire.
## The doorway and where you appear are PixelLab's own (its
## door's `trigger` and `arrive`), and the same in every room.
##
## The hut: the pots, the baskets, the ring of stones and the woodpile; the
## straw bed is left out, it is for lying on. The carpentry: the workbench, the
## sawhorse, the chopping stump and the log stack, which is its store. The
## stoneyard: the stone table, the water trough, a block to sit on, a boulder
## waiting to be split, and the stacked cut blocks, its store. The granary: its
## jars and sacks of seed by the left wall (the store), the herbs and the flax on
## the floor below them, baskets, a big pot and a quern. The fishing hut: the baskets of fish (the store), the drying racks, the
## fire pit, a pot, the nets, a stump and a bucket. The smokehouse: the racks of
## meat along the back wall (the store), the tripod, the fire ring, the hides,
## the spears and the baskets. The cantina is the hut's picture again, for
## now: the clay pots at the back are its store, and the hearth is where the
## cook cooks, always burning. Ruma's workshop: the workbench with a wheel on
## it, the pile of poles, the logs and a stool, the coils of rope and the
## baskets of pegs; it keeps nothing, and he stands at his bench.
##
## A store's heap is drawn as full as it is: `heap` is that corner of the
## picture at each of `HEAP_LEVELS` - bare, a little, piled up - side by side
## (`pixellab.py stores`), laid over the picture at `heap_at`. The bare and
## the little are PixelLab inpaintings of the corner, because the room was
## painted with its store full (the cantina's with its pots bare).
##
## A store that keeps more than one thing shows each: `heap` is the first of its
## building's `stores`, and `piles` the rest, material -> its picture (`art`, at
## the same three levels) and where it goes (`at`), a patch of bare floor beside
## the heap with the pile inpainted on it - so its bare level is the room
## itself. The pile's patch is furniture too, in `blocks`.
const ROOMS := {
	House.HOME: {"picture": preload("res://assets/interior/hut.png"),
		"blocks": [Rect2(144, 56, 40, 18), Rect2(18, 120, 22, 38),
			Rect2(98, 118, 60, 34), Rect2(212, 122, 28, 30)],
		"store": Rect2(), "master": Vector2.ZERO, "hearth": Vector2(128, 145)},
	House.WORKSHOP: {"picture": preload("res://assets/interior/carpentry.png"),
		"blocks": [Rect2(90, 64, 76, 24), Rect2(16, 96, 40, 68),
			Rect2(188, 100, 46, 26), Rect2(26, 204, 46, 22), Rect2(70, 130, 46, 28),
			Rect2(148, 144, 40, 28)],
		"store": Rect2(16, 88, 40, 78), "master": Vector2(160, 128), "works": Player.EAST,
		"hearth": Vector2.INF, "fire": Vector2(84, 188), "ring": true, "bed": Vector2(168, 196),
		"heap": preload("res://assets/interior/carpentry_store.png"), "heap_at": Vector2(8, 76),
		"piles": {&"oak": {"art": preload("res://assets/interior/carpentry_oak.png"),
			"at": Vector2(60, 112)},
			&"yew": {"art": preload("res://assets/interior/carpentry_yew.png"),
			"at": Vector2(140, 128)}}},
	House.STONEYARD: {"picture": preload("res://assets/interior/stoneyard.png"),
		"blocks": [Rect2(178, 48, 62, 80), Rect2(112, 128, 64, 25),
			Rect2(16, 98, 28, 76), Rect2(66, 124, 28, 20), Rect2(212, 190, 26, 22),
			Rect2(138, 72, 32, 28), Rect2(54, 188, 32, 28)],
		"store": Rect2(178, 40, 62, 88), "master": Vector2(128, 160), "works": Player.NORTH,
		"hearth": Vector2.INF, "fire": Vector2(176, 192), "ring": true, "bed": Vector2(84, 166),
		"heap": preload("res://assets/interior/stoneyard_store.png"), "heap_at": Vector2(160, 36),
		"piles": {&"obsidian": {"art": preload("res://assets/interior/stoneyard_obsidian.png"),
			"at": Vector2(132, 60)},
			&"resin": {"art": preload("res://assets/interior/stoneyard_resin.png"),
			"at": Vector2(48, 176)}}},
	House.GRANARY: {"picture": preload("res://assets/interior/granary.png"),
		"blocks": [Rect2(18, 62, 52, 28), Rect2(16, 132, 54, 40), Rect2(108, 60, 54, 16),
			Rect2(198, 72, 44, 26), Rect2(114, 132, 28, 18), Rect2(204, 160, 38, 74),
			Rect2(78, 168, 36, 30), Rect2(26, 188, 36, 30)],
		"store": Rect2(16, 40, 56, 132), "master": Vector2(160, 128), "works": Player.WEST,
		"hearth": Vector2.INF, "fire": Vector2(156, 188), "ring": true, "bed": Vector2(184, 136),
		"heap": preload("res://assets/interior/granary_store.png"), "heap_at": Vector2(8, 36),
		"piles": {&"herb": {"art": preload("res://assets/interior/granary_herb.png"),
			"at": Vector2(72, 156)},
			&"flax": {"art": preload("res://assets/interior/granary_flax.png"),
			"at": Vector2(20, 176)}}},
	House.FISHERY: {"picture": preload("res://assets/interior/fishery.png"),
		"blocks": [Rect2(16, 110, 32, 84), Rect2(102, 140, 56, 26), Rect2(20, 80, 64, 10),
			Rect2(100, 80, 70, 10), Rect2(214, 100, 26, 22), Rect2(196, 150, 44, 46),
			Rect2(44, 200, 32, 24), Rect2(78, 210, 20, 14)],
		"store": Rect2(16, 96, 34, 98), "master": Vector2(160, 192), "works": Player.EAST,
		"hearth": Vector2.INF, "bed": Vector2(188, 128),
		"heap": preload("res://assets/interior/fishery_store.png"), "heap_at": Vector2(8, 92),
		"fire": Vector2(128, 166)},
	House.SMOKEHOUSE: {"picture": preload("res://assets/interior/smokehouse.png"),
		"blocks": [Rect2(22, 80, 50, 18), Rect2(156, 142, 54, 28), Rect2(200, 75, 40, 90),
			Rect2(16, 175, 30, 60), Rect2(190, 195, 50, 30)],
		"store": Rect2(64, 40, 152, 32), "master": Vector2(192, 128), "works": Player.EAST,
		"hearth": Vector2.INF, "bed": Vector2(112, 150),
		"heap": preload("res://assets/interior/smokehouse_store.png"), "heap_at": Vector2(56, 32),
		"fire": Vector2(181, 163)},
	House.CANTINA: {"picture": preload("res://assets/interior/hut.png"),
		"blocks": [Rect2(144, 56, 40, 18), Rect2(18, 120, 22, 38),
			Rect2(98, 118, 60, 34), Rect2(212, 122, 28, 30)],
		"store": Rect2(140, 36, 48, 40), "master": Vector2(192, 128), "works": Player.WEST,
		"hearth": Vector2(128, 145), "bed": Vector2(60, 76),
		"heap": preload("res://assets/interior/cantina_store.png"), "heap_at": Vector2(128, 28)},
	House.INVENTOR: {"picture": preload("res://assets/interior/inventor.png"),
		"blocks": [Rect2(88, 52, 64, 22), Rect2(20, 60, 52, 38), Rect2(198, 56, 42, 22),
			Rect2(218, 84, 20, 12), Rect2(22, 124, 24, 46), Rect2(218, 118, 22, 40)],
		"store": Rect2(), "master": Vector2(128, 96), "works": Player.NORTH,
		"hearth": Vector2.INF, "fire": Vector2(176, 176), "ring": true, "bed": Vector2(88, 180)},
}

const DOOR := Rect2(112, 242, 32, 14)
const ARRIVE := Vector2(128, 224)

## How close to the store his feet have to be for the action key to reach it,
## and to the hearth.
const STORE_REACH := 40.0

## The heap's levels, and how much on it shows it full: a stack's worth, which
## is a place of the bag emptied. What arrives drops onto the heap from `DROP`
## pixels up over `SETTLE` seconds, so a store you fill is seen to fill.
const HEAP_LEVELS := 3
const DROP := 6.0
const SETTLE := 0.35
const HEARTH_REACH := 48.0
const HEARTH_ASKS := 90.0

## The flames that sit in the hearth's ring when it is lit: a PixelLab object
## with a flicker, `pixellab.py objects ... hearth.png "hearth_flames@burning"`,
## standing on its base. Not the campfire, whose sheet brings its own ring of
## stones to set down on top of the one painted in the room.
const FLAMES := preload("res://assets/hearth.png")
const FLAME_FRAMES := 8
const FLAME_FPS := 9.0
## The warm light on the floor round it, drawn like the campfire's.
const GLOW := Color(1.00, 0.60, 0.22, 0.12)
const GLOW_RINGS := 5
const GLOW_REACH := 44.0

## What lies round the room, where the world would be.
const OUTSIDE := Color(0.05, 0.04, 0.03)

## Which room this is: a `House` kind. Set before adding it to the tree.
var kind := House.HOME

## Whether its hearth is burning.
var lit := false:
	set(value):
		lit = value
		if _flames:
			_flames.visible = lit or ROOMS[kind].get("ring", false)
			if not lit and ROOMS[kind].get("ring", false):
				_flames.frame = Campfire.OUT * Campfire.FRAMES
		set_process(lit)
		queue_redraw()

## Whether the store is lit up: the action key would put what you carry on it.
## The heap is part of the room's picture, so it is lit by drawing its corner of
## the picture again brighter - the same `Harvestable.LIT` a prop is lit with,
## because it is the same promise.
var store_lit := false:
	set(value):
		if value != store_lit:
			store_lit = value
			queue_redraw()

## How full each heap looks, material -> an index into its picture's levels,
## and the ones they are turning from, faded out as `_settle` goes from 0 to 1.
var _level := {}
var _was := {}
var _settle := 1.0:
	set(value):
		_settle = value
		queue_redraw()

var _flames: Sprite2D
var _time := 0.0
## The balloon over a cold hearth asking for its wood, and what it asked last.
var _asking: Speech
var _asked := {}


## Every room, each at its own place, ready to be added.
static func build_all() -> Dictionary:
	var rooms := {}
	for kind: int in ROOMS:
		var room := Interior.new()
		room.kind = kind
		room.position = AT + SPACING * kind
		rooms[kind] = room
	return rooms


func _ready() -> void:
	var body := StaticBody2D.new()
	for block: Rect2 in WALLS + ROOMS[kind]["blocks"]:
		body.add_child(Grid.box(block))
	if ROOMS[kind].get("ring", false):
		var ring := Campfire.FOOTPRINT
		body.add_child(Grid.box(Rect2(_flame_at() + ring.position, ring.size)))
	add_child(body)
	if ROOMS[kind].get("ring", false):
		# No fire painted in this room: a campfire's own ring of stones, cold
		# by day, its burning row at night.
		_flames = Sprite2D.new()
		_flames.texture = Campfire.SHEET
		_flames.hframes = Campfire.FRAMES
		_flames.vframes = Campfire.ROWS
		_flames.offset.y = Campfire.SHEET.get_height() / float(Campfire.ROWS) * 0.5 - Campfire.BASE
		_flames.position = _flame_at()
		add_child(_flames)
	elif _flame_at() != Vector2.INF:
		_flames = Sprite2D.new()
		_flames.texture = FLAMES
		_flames.hframes = FLAME_FRAMES
		_flames.offset.y = -FLAMES.get_height() * 0.5
		_flames.position = _flame_at()
		add_child(_flames)
	if has_hearth():
		_asking = Speech.new()
		_asking.position = ROOMS[kind]["hearth"]
		_asking.above = Campfire.ASK_ABOVE
		add_child(_asking)
	lit = lit


func _process(delta: float) -> void:
	_time += delta
	if ROOMS[kind].get("ring", false):
		_flames.frame = Campfire.BURNING * Campfire.FRAMES + int(_time * Campfire.FPS) % Campfire.FRAMES
	else:
		_flames.frame = int(_time * FLAME_FPS) % FLAME_FRAMES


## Where he appears, coming in.
func arrival() -> Vector2:
	return position + ARRIVE


## Whether his feet are in the doorway, on the way out.
func leaving(at: Vector2) -> bool:
	return DOOR.has_point(at - position)


## Where whoever works here stands, in the world.
func master_spot() -> Vector2:
	return position + ROOMS[kind]["master"]


## Where whoever works here sleeps, in the world: by their fire, or on the
## cantina's straw bed.
func bed_spot() -> Vector2:
	return position + ROOMS[kind]["bed"]


## The way the master faces at work: their bench, the sawhorse, the quern,
## the nets, the hides or the pot - beside it, side on where there is room, so
## what their hands do shows.
func works_facing() -> int:
	return ROOMS[kind].get("works", Player.SOUTH)


## The middle of the store's heap, in the world: where what is put away goes.
func store_spot() -> Vector2:
	return position + (ROOMS[kind]["store"] as Rect2).get_center()


## The store's heap, in the world, for a spotlight to light.
func store_rect() -> Rect2:
	var store: Rect2 = ROOMS[kind]["store"]
	return Rect2(position + store.position, store.size)


## Shows each heap as full as `amounts` (material -> how many) says: bare at
## nothing, piled up from a stack's worth (`Bag.STACK`), a little in between.
## `settle` drops what changed in, for something just put away; without it, as
## when you walk in, it is simply there.
func fill(amounts: Dictionary, settle := true) -> void:
	var was := {}
	for keeps: StringName in heaps():
		var amount: int = amounts.get(keeps, 0)
		var level := 0 if amount <= 0 else (HEAP_LEVELS - 1 if amount >= Bag.STACK else 1)
		if level != _level.get(keeps, -1):
			was[keeps] = _level.get(keeps, -1) if settle else -1
			_level[keeps] = level
	if was.is_empty():
		return
	_was = was
	_settle = 0.0 if settle and was.values().any(func(level: int) -> bool: return level >= 0) \
		else 1.0
	if _settle < 1.0:
		create_tween().tween_property(self, "_settle", 1.0, SETTLE) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	queue_redraw()


## The heaps of this room, material -> its picture and where it goes: the main
## one, for the first thing its building stores, and its `piles`.
func heaps() -> Dictionary:
	if not ROOMS[kind].has("heap"):
		return {}
	var out := {(House.KINDS[kind]["stores"] as Array)[0]:
		{"art": ROOMS[kind]["heap"], "at": ROOMS[kind]["heap_at"]}}
	out.merge(ROOMS[kind].get("piles", {}))
	return out


## Whether he is close enough to the store to put something in it.
func at_store(at: Vector2) -> bool:
	var store: Rect2 = ROOMS[kind]["store"]
	return store.has_area() and store.grow(STORE_REACH).has_point(at - position)


func has_hearth() -> bool:
	return ROOMS[kind]["hearth"] != Vector2.INF


## Whether its fire is one that burns on its own at night (`fire`).
func burns_at_night() -> bool:
	return ROOMS[kind].has("fire")


## Where its flames go: the hearth's ring, or the painted fire's, or nowhere.
func _flame_at() -> Vector2:
	return ROOMS[kind]["hearth"] if has_hearth() else ROOMS[kind].get("fire", Vector2.INF)


## Says over a cold hearth what lighting it takes, like a cold fire outside.
func ask(on: bool, wants: Dictionary) -> void:
	if not has_hearth():
		return
	var wanted := wants if on and not lit else {}
	if wanted == _asked:
		return
	_asked = wanted
	if wanted.is_empty():
		_asking.release()
	else:
		_asking.hold(Speech.signs(wanted) + [&"arrow", &"fire"])


## Whether he is near enough to the hearth for it to ask.
func near_hearth(at: Vector2) -> bool:
	return has_hearth() and (at - position).distance_to(ROOMS[kind]["hearth"]) < HEARTH_ASKS


## Whether he is close enough to the hearth to light it.
func at_hearth(at: Vector2) -> bool:
	return has_hearth() and (at - position).distance_to(ROOMS[kind]["hearth"]) < HEARTH_REACH


## The room, for the camera to sit on.
func view() -> Rect2:
	return Rect2(position, ROOMS[kind]["picture"].get_size())


func _draw() -> void:
	# Dark all round, so there is no world to see past the walls whatever size the
	# screen is.
	var picture: Texture2D = ROOMS[kind]["picture"]
	var room := picture.get_size()
	draw_rect(Rect2(-room * 4.0, room * 9.0), OUTSIDE)
	draw_texture(picture, Vector2.ZERO)
	var store: Rect2 = ROOMS[kind]["store"]
	var heaps := heaps()
	for keeps: StringName in heaps:
		if not _level.has(keeps):
			continue
		var heap: Texture2D = heaps[keeps]["art"]
		var at: Vector2 = heaps[keeps]["at"]
		var size := Vector2(heap.get_width() / float(HEAP_LEVELS), heap.get_height())
		var level: int = _level[keeps]
		var turning: bool = _settle < 1.0 and _was.get(keeps, -1) >= 0
		if turning:
			draw_texture_rect_region(heap, Rect2(at, size),
				Rect2(Vector2(size.x * _was[keeps], 0), size))
		var falls := DROP * (1.0 - _settle) if turning else 0.0
		draw_texture_rect_region(heap, Rect2(at + Vector2(0, -falls), size),
			Rect2(Vector2(size.x * level, 0), size), Color(1, 1, 1, _settle if turning else 1.0))
		if not store_lit:
			continue
		# Lit: the store's own corner of the main heap, and a pile whole.
		var lit := store if keeps == heaps.keys()[0] else Rect2(at, size)
		draw_texture_rect_region(heap, lit,
			Rect2(lit.position - at + Vector2(size.x * level, 0), lit.size), Harvestable.LIT)
	if heaps.is_empty() and store_lit:
		draw_texture_rect_region(picture, store, store, Harvestable.LIT)
	if lit:
		var at: Vector2 = _flame_at() + Vector2(0, -8)
		for ring in GLOW_RINGS:
			draw_circle(at, GLOW_REACH * (1.0 - float(ring) / GLOW_RINGS), GLOW)
