class_name Harvestable
extends Node2D

## Anything in the field you can work on: trees and ore that take several hits,
## loose wood and stones you just pick up, and bushes you strip of herbs.
##
## The five of them behave the same way - take a hit, maybe hand something over,
## maybe turn into something else - so one script and one table covers them all.
## What each looks like is `LOOKS`: a row of props.png each, several to a kind,
## and most of them moving.

## Emitted when a hit hands something over.
signal gathered(resource: StringName, amount: int)
## Emitted when it turns into something else - a tree into a log, a stripped bush
## back into a bush. The world is a function of the cell, so it can say what
## *should* be standing here but not what you have already done to it: this is how
## `main.gd` gets to write that down, and it is why walking away from a felled
## tree and coming back does not find it standing again.
signal became(kind: int)
## Emitted when there is nothing left and the node is about to go away.
signal emptied

const TREE := 0
const WOOD := 1
const ORE := 2
const STONE := 3
const BUSH := 4
const PICKED_BUSH := 5

## What a kind turns into when it has nothing left to turn into.
const GONE := -1

## Everything the five differ in. `hits` is how many times you have to work it,
## `energy` what one of those hits takes out of you, `action` how the caveman
## goes about it, `gives`/`amount` what the last hit hands over, `becomes` what
## it leaves behind, `after` how long that takes to happen on its own, and `solid`
## whether you can walk through it.
##
## Felling costs and picking up barely does, which is what makes the two-step
## loop - tree, then log - read as work followed by reward. And the six
## situations need only two animations: you swing at what is standing and stoop
## for what is lying about.
##
## **A felled tree pays twice**, and that is where most of the wood in the game
## comes from: the last blow hands over three, and the log it leaves is worth two
## more. Putting the bulk of it on the *tree* rather than on the log is what keeps
## a stray log lying in the grass worth picking up without making it the best
## source of timber in the world - which is what raising the log's own yield would
## have done, since the tree and the log are the same kind.
##
## `looks` is which rows of `LOOKS` it can be drawn as, and the cell picks one, so
## a wood is three kinds of tree without being three kinds of thing. A felled tree
## is a stump with its logs beside it or a pile of logs on their own, and either
## reads as "pick me up".
##
## `chips` is what flies off each blow - a `Puff` row - and is wood off a trunk and
## grit off a rock, because a blow you can only hear is half a blow.
##
## `solid` is only true for the two things that take several blows, and that is
## not arbitrary either: those are the two that are **drawn standing up**. You can
## see that a tree occupies space, so being stopped by it is what you expect;
## being stopped by a stone lying flat on the ground is not.
const KINDS := {
	TREE: {"hits": 3, "energy": 4, "action": Player.SWING,
		"gives": &"wood", "amount": 3, "becomes": WOOD, "after": 0.0,
		"solid": true, "looks": [0, 1, 2], "chips": Puff.WOOD},
	WOOD: {"hits": 1, "energy": 1, "action": Player.PICK,
		"gives": &"wood", "amount": 2, "becomes": GONE, "after": 0.0,
		"solid": false, "looks": [3, 4], "chips": Puff.NONE},
	ORE: {"hits": 4, "energy": 5, "action": Player.SWING,
		"gives": &"stone", "amount": 3, "becomes": STONE, "after": 0.0,
		"solid": true, "looks": [5], "chips": Puff.STONE},
	STONE: {"hits": 1, "energy": 1, "action": Player.PICK,
		"gives": &"stone", "amount": 2, "becomes": GONE, "after": 0.0,
		"solid": false, "looks": [6], "chips": Puff.NONE},
	BUSH: {"hits": 1, "energy": 1, "action": Player.PICK,
		"gives": &"herb", "amount": 1, "becomes": PICKED_BUSH, "after": 0.0,
		"solid": false, "looks": [7], "chips": Puff.NONE},
	PICKED_BUSH: {"hits": 0, "energy": 0, "action": Player.PICK,
		"gives": &"", "amount": 0, "becomes": BUSH, "after": 25.0,
		"solid": false, "looks": [8], "chips": Puff.NONE},
}

## The rows of `props.png`, from PixelLab through `pixellab.py objects`, and what
## is in each, left to right. `idle` loops for as long as it stands there, `hit`
## plays once each time it is worked, and `fall` plays once when the last blow
## lands - on top of whatever it leaves behind, so the tree goes down over its own
## stump rather than vanishing and leaving one. A row with one idle frame is a
## picture that does not move. The numbers are the ones the script prints.
##
## The stripped grass is a picture of its own, a low ring of stubble, and it does
## not move: there is nothing left on it for the wind to catch. PixelLab was
## asked for it twice - the first time it drew the whole clump again in green -
## and also for the stubble growing back, which came out as stubble shuffling in
## place and is not used: the clump springing back after `after` seconds says it
## well enough.
const LOOKS := [
	{"idle": 9, "hit": 9, "fall": 9},  # broadleaf
	{"idle": 9, "hit": 9, "fall": 9},  # pine
	{"idle": 9, "hit": 9, "fall": 9},  # oak
	{"idle": 1, "hit": 0, "fall": 0},  # stump and logs
	{"idle": 1, "hit": 0, "fall": 0},  # logs
	{"idle": 1, "hit": 9, "fall": 0},  # boulder
	{"idle": 1, "hit": 0, "fall": 0},  # stones
	{"idle": 9, "hit": 0, "fall": 0},  # grass in seed
	{"idle": 1, "hit": 0, "fall": 0},  # stubble
]

## How fast each of the three plays. The idle is slow because it is wind, and a
## wood that sways at walking pace looks like it is in a gale; the blow is fast
## because it has to finish before the next one lands.
const IDLE_FPS := 7.0
const HIT_FPS := 20.0
const FALL_FPS := 12.0


## Whether a kind blocks the way. A free function because `main.gd` asks it about
## cells it has no node for - `_worked` remembers a kind, not a `Harvestable` -
## and `GONE` has to answer "no" without a row of its own.
static func blocks(kind: int) -> bool:
	return KINDS.get(kind, {}).get("solid", false)

## What a thing looks like when the action key is aimed at it, at the top and the
## bottom of its pulse.
##
## Warm rather than white: white washes the colour out of a sprite this small, and
## the point is to say "this one", not "this one, faded".
##
## And it pulses, because a steady tint on a tree in a wood full of trees is a
## tree that is slightly the wrong colour. The same reasoning the ripples on the
## water and the cross on the map were built on: at this size, movement is found
## before colour is.
const LIT := Color(1.55, 1.45, 1.10)
const LIT_LOW := Color(1.12, 1.08, 0.96)

## How long one breath of that pulse takes, one way.
const PULSE := 0.75

## Which of the five this one is. Set it before adding the node to the tree.
@export var kind := TREE
## Which of its kind's looks, as a number from 0 to 99 that is the cell's own -
## `main.gd` rolls it from the cell, so a tree you walk away from is the same tree
## when you come back. It also sets where in its sway it starts, so a wood does
## not move in step.
@export var look := 0

@onready var _sprite: Sprite2D = $Sprite2D

var _hits_left := 0
var _shake: Tween
var _pulse: Tween
var _row := 0
var _time := 0.0
## When the blow being played started, on `_time`, or below zero for none.
var _struck := -1.0


func _ready() -> void:
	_time = look / 100.0 * 9.0 / IDLE_FPS
	_take_shape()


## Only the rows that move ask for this, and a still one only while a blow plays:
## a forest is six hundred trees, and a stone does not need a clock.
func _process(delta: float) -> void:
	_time += delta
	var shape: Dictionary = LOOKS[_row]
	var first := _row * _sprite.hframes
	if _struck >= 0.0:
		var into := int((_time - _struck) * HIT_FPS)
		if into < shape["hit"]:
			_sprite.frame = first + shape["idle"] + into
			return
		_struck = -1.0
	_sprite.frame = first + int(_time * IDLE_FPS) % int(shape["idle"])
	set_process(shape["idle"] > 1)


## Brightens it, or puts it back. What `E` is about to work is the one thing on
## screen worth pointing at, and the cell box used to point at the ground instead.
##
## A tint on the sprite rather than an outline behind it: `modulate` multiplies,
## so lightening is the one thing it can do well and flattening to a silhouette is
## the one thing it cannot.
func highlight(on: bool) -> void:
	if _pulse:
		_pulse.kill()
		_pulse = null
	if not on:
		_sprite.modulate = Color.WHITE
		return
	_sprite.modulate = LIT
	_pulse = create_tween().set_loops()
	_pulse.tween_property(_sprite, "modulate", LIT_LOW, PULSE)
	_pulse.tween_property(_sprite, "modulate", LIT, PULSE)


## Whether there is anything left to do here. Asked before charging for the
## effort, so a stripped bush is free to walk over and poke at.
func workable() -> bool:
	return _hits_left > 0


## Works this prop once. False if there is nothing left to do here.
func hit() -> bool:
	if _hits_left <= 0:
		return false

	_hits_left -= 1
	_burst(KINDS[kind]["chips"])
	if _hits_left > 0:
		_flinch()
		return true

	var recipe: Dictionary = KINDS[kind]
	var was := _row
	if recipe["amount"] > 0:
		gathered.emit(recipe["gives"], recipe["amount"])
	_become(recipe["becomes"])
	_fall(was)
	return true


func _take_shape() -> void:
	var looks: Array = KINDS[kind]["looks"]
	_row = looks[look % looks.size()]
	_sprite.frame = _row * _sprite.hframes
	_hits_left = KINDS[kind]["hits"]
	set_process(LOOKS[_row]["idle"] > 1)


## A blow that does not finish the job. Its own frames if it has any - the canopy
## jolts, chips fly off the rock - and a shove sideways if it has none, so a hit
## always reads as a hit.
func _flinch() -> void:
	if LOOKS[_row]["hit"] == 0:
		_nudge()
		return
	_struck = _time
	set_process(true)


## The last blow, drawn as a copy of what was there going down on top of what it
## left. A copy, because the kind has already changed by now - `main.gd` needs the
## log to exist the moment the tree is felled, so that it is the log the next key
## press finds - and the falling tree is something to watch, not something to hit.
func _fall(row: int) -> void:
	var frames: int = LOOKS[row]["fall"]
	if frames == 0 or not is_inside_tree():
		return
	_burst(Puff.LEAVES)
	var ghost := _sprite.duplicate() as Sprite2D
	ghost.modulate = Color.WHITE
	add_child(ghost)
	var first: int = row * _sprite.hframes + LOOKS[row]["idle"] + LOOKS[row]["hit"]
	var play := ghost.create_tween()
	play.tween_method(func(at: float) -> void: ghost.frame = first + int(at),
		0.0, frames - 0.01, frames / FALL_FPS)
	play.tween_callback(ghost.queue_free)


func _become(next: int) -> void:
	if next == GONE:
		emptied.emit()
		queue_free()
		return

	kind = next
	_take_shape()
	became.emit(kind)

	# A stripped bush is the one kind that turns back into another one on its
	# own, without anybody hitting it.
	var wait: float = KINDS[kind]["after"]
	if wait > 0.0:
		await get_tree().create_timer(wait).timeout
		_become(KINDS[kind]["becomes"])


## A burst at the foot of it, a little up so it comes off the thing and not the
## ground under it.
func _burst(what: int) -> void:
	if what == Puff.NONE or not is_inside_tree():
		return
	var puff := Puff.of(what)
	puff.position = Vector2(0.0, -6.0)
	add_child(puff)


func _nudge() -> void:
	# A shove sideways and back, so a hit that does not finish the job still
	# reads as a hit. Killing the previous one keeps fast taps from fighting
	# over the same property and leaving the sprite off-centre.
	if _shake:
		_shake.kill()
	_sprite.position.x = 0.0
	_shake = create_tween()
	_shake.tween_property(_sprite, "position:x", 2.0, 0.05)
	_shake.tween_property(_sprite, "position:x", 0.0, 0.10)
