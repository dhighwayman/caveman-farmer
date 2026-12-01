class_name Villager
extends Node2D

## One of the twenty, wandering around where they live.
##
## Mounted exactly like the player - eight frames across, one row per heading
## down in `Player`'s clockwise order, feet on the node - because the sheets come
## out of the same PixelLab export, at the same 48-pixel canvas, as his. They are
## the same people as him, so they are the same size as him. What it does *not*
## share is the player's way of moving: a villager walks one whole cell at a time
## and only ever into a cell it has asked about, so it needs no physics of its
## own. It does have a body - `Body`, a disc at the feet like his - so that you
## walk round people rather than through them; it is a `StaticBody2D` carried
## along by the node, which is all it takes for him to bump into it. What stops
## it shoving you is the question it asks before each step: `can_stand` is false
## on the cell you are in.
##
## The wander is the one thing in this game that is *not* derived from the cell
## it happens in. Everything `World` knows is a function so it can be forgotten
## and asked again; this is forgotten and not asked again, and that is fine,
## because nothing later has to agree with where somebody was standing. What it
## buys is that twenty villagers do not step in time with each other, which they
## would if their wander came out of the same seeded roll their homes do.

## Which frame of each row they stand on: the first, as for the player, because
## they walk on the same PixelLab template and it starts every direction at rest.
const STANDING := Player.STANDING
## How many frames a row of their sheet has: the template's eight, as the
## scene's `hframes` says. The map reads it to cut one out.
const FRAMES := 8

## A foot has come down: frames 2 and 6 of PixelLab's eight-frame walking
## template, which every villager is drawn with - the widest stride, half a
## cycle apart.
signal stepped
const FOOTFALLS := [2, 6]

## They have finished saying what they were saying (`say`).
signal finished_speaking

## A step goes to one of the four cells beside them, `World.SIDES`. Diagonals
## are left out on purpose: a villager that can move diagonally cuts corners round
## a pond, and the whole reason this never needs a path is that every step is one
## cell it has checked.

## Slower than the player, and not by a little. They are not going anywhere, and
## anything close to his pace reads as twenty people with an errand.
@export var pace := 20.0
@export var walk_fps := 7.0
@export var breath := 1.7

## How long they stand about, once they have stopped.
@export var rest_min := 0.8
@export var rest_max := 3.5

## How often a step ends in standing still rather than another step, as a
## percentage. Low enough that they do get somewhere, high enough that they are
## not pacing.
const SETTLES := 45

var who := 0
var home := Vector2i.ZERO
## `main.gd`'s `_walkable`. Handed in rather than reached for, because whether a
## cell can be stood in depends on what the player has done to it - the planks
## over the river, the tree he felled - and that is `main.gd`'s to know.
var can_stand := Callable()

## Where they are spending this part of the day and how far they stray from it,
## from their `Routine`. Set before adding the node; home and their own `roam`
## if nobody says otherwise.
var anchor := Vector2i.ZERO
var reach := 0

## How far round a straight line a path may look before giving up, in cells: the
## search is a box round the two ends grown by this much, so it is bounded, and a
## place across the river with no ford inside that box is a place they do not go.
const DETOUR := 12

## How long they wait for whoever is standing in their way before looking for
## another way round, in seconds.
const BLOCKED := 1.5

## How far, in pixels, and how quickly they lean in to hand something over.
const LEAN := 4.0
const LEAN_TIME := 0.18

## The cells still to walk to get to `anchor`, nearest first.
var _path: Array[Vector2i] = []

@onready var _sprite: Sprite2D = $Walk
var _speech: Speech

var _cell := Vector2i.ZERO
var _row := Player.SOUTH
var _rest := 0.0
var _walk_time := 0.0
var _breath_time := 0.0
var _last_step := -1


func _ready() -> void:
	_sprite.texture = Folk.sheet_of(who)
	# Feet on the node. Measured from the sheet rather than written in the scene,
	# because PixelLab cuts each person's cell to what they reach - a broad man is
	# a taller cell than a slight woman - and the cell's bottom edge is the floor.
	_sprite.offset.y = -_sprite.texture.get_height() / float(_sprite.vframes) / 2.0
	_cell = Grid.world_to_cell(position)
	if reach == 0 and anchor == Vector2i.ZERO:
		anchor = home
		reach = Folk.KINDS[who]["roam"]
	_rest = randf_range(rest_min, rest_max)
	# Staggered on purpose: without it every villager in a village starts its
	# first step on the same frame and the place looks mechanical for as long as
	# it takes them to drift apart.
	_walk_time = randf() * _sprite.hframes
	_face(Player.SOUTH)
	_speech = Speech.new()
	_speech.finished.connect(finished_speaking.emit)
	add_child(_speech)


func _process(delta: float) -> void:
	var goal := Grid.cell_to_world(_cell)
	if position.is_equal_approx(goal):
		_stand(delta)
		return
	position = position.move_toward(goal, pace * delta)
	_walk_time += delta * walk_fps
	var step := int(_walk_time) % _sprite.hframes
	_sprite.frame = _row * _sprite.hframes + step
	if step != _last_step and step in FOOTFALLS:
		stepped.emit()
	_last_step = step
	_sprite.position.y = 0.0


## Standing still: breathe, and after a while decide where to go next.
func _stand(delta: float) -> void:
	position = Grid.cell_to_world(_cell)
	_sprite.frame = _row * _sprite.hframes + STANDING
	_breath_time += delta
	# A whole pixel or none, for the same reason the player's breath is: at this
	# scale half a pixel is not a smaller movement, it is a blurred sprite.
	_sprite.position.y = roundf((sin(_breath_time * breath) - 1.0) * 0.5)
	if not _path.is_empty():
		# Someone in the way - you, usually. Wait for the cell to clear, and if
		# it does not, look for another way round - unless it is the last step,
		# where there is no way round: then they wait for you to move. They used
		# to walk into you there, because the goal is exempt from `_find`'s check.
		if can_stand.is_valid() and not can_stand.call(_path[0]):
			_rest -= delta
			if _rest <= -BLOCKED and _path.size() > 1:
				_rest = 0.0
				_path = _find(_cell, anchor)
			return
		_step_to(_path.pop_front())
		return
	_rest -= delta
	if _rest <= 0.0:
		_pick()


## Sends them somewhere for the next part of the day, to wander `stray` cells
## round it once they get there. Walked, cell by cell, along a path found now; if
## there is none they stay where they are, which is better than walking into the
## river.
func go(to: Vector2i, stray: int) -> void:
	anchor = to
	reach = stray
	_path = _find(_cell, to)


## A shortest path of four-way steps through cells they can stand on, inside the
## box `DETOUR` allows, without the start; empty if there is none or they are
## there already.
func _find(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	if from == to:
		return found
	var box := Rect2i(from, Vector2i.ZERO).expand(to).grow(DETOUR)
	box.size += Vector2i.ONE
	var came := {from: from}
	var queue: Array[Vector2i] = [from]
	while not queue.is_empty():
		var at: Vector2i = queue.pop_front()
		if at == to:
			while at != from:
				found.push_front(at)
				at = came[at]
			return found
		for step: Vector2i in World.SIDES:
			var next: Vector2i = at + step
			if came.has(next) or not box.has_point(next):
				continue
			if can_stand.is_valid() and not can_stand.call(next) and next != to:
				continue
			came[next] = at
			queue.append(next)
	return found


func _step_to(next: Vector2i) -> void:
	var step := next - _cell
	_cell = next
	_rest = 0.0
	_breath_time = 0.0
	_row = Player.heading_of(Vector2(step))


## Where to put a foot next, or nowhere.
##
## One cell, one of four, and only if it is somewhere a person can stand and
## still within `reach` of where they are spending the day. Shuffled rather than scanned in order, or every
## villager blocked on its east side would walk south for ever.
func _pick() -> void:
	_rest = randf_range(rest_min, rest_max)
	if randi() % 100 < SETTLES:
		return
	var ways := World.SIDES.duplicate()
	ways.shuffle()
	for step: Vector2i in ways:
		var next: Vector2i = _cell + step
		if maxi(absi(next.x - anchor.x), absi(next.y - anchor.y)) > reach:
			continue
		if can_stand.is_valid() and not can_stand.call(next):
			continue
		# The heading is the angle of the step, exactly as it is for the player:
		# east, south, west and north are rows 0, 2, 4 and 6. Every direction is
		# drawn, so nothing is mirrored.
		_step_to(next)
		return
	# Boxed in on all four sides. Stand still and try again in a moment rather
	# than shoving at whatever it is: this is the case where a felled tree has
	# not grown back yet and the way out will open on its own.


## Brightens them while the action key would talk to them, the way a prop is lit
## when it would work it.
func highlight(on: bool) -> void:
	_sprite.modulate = Color(1.3, 1.3, 1.25) if on else Color.WHITE


## Leans towards a point and back: handing something over. Villagers have only
## their walk drawn, so the giving is the body going with the arm, a few whole
## pixels there and back, and the thing itself (`Handover`) says the rest.
func reach_out(toward: Vector2) -> void:
	var lean := ((toward - position).normalized() * LEAN).round()
	var tween := create_tween()
	tween.tween_property(_sprite, "position", lean, LEAN_TIME).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_sprite, "position", Vector2.ZERO, LEAN_TIME).set_trans(Tween.TRANS_SINE)


## Says these rows of pictures over their head, one after another.
func say(lines: Array) -> void:
	_speech.say(lines)


## Whether they have got where they were going and are standing there.
func settled() -> bool:
	return _path.is_empty() and position.is_equal_approx(Grid.cell_to_world(_cell))


## Turns to face a cell, as you do to somebody you are talking to.
func look_at_cell(cell: Vector2i) -> void:
	if cell == _cell:
		return
	_face(Player.heading_of(Vector2(cell - _cell)))
	_rest = maxf(_rest, rest_max)


func _face(row: int) -> void:
	_row = row
	_sprite.frame = _row * _sprite.hframes + STANDING
