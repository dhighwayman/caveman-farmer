class_name Harvestable
extends Node2D

## Anything in the field you can work on: trees and ore that take several hits,
## loose wood and stones you just pick up, and bushes you strip of herbs.
##
## All of them behave the same way - take a hit, maybe hand something over,
## maybe turn into something else - so one script and one table covers them all.
## What each looks like is `LOOKS`: a row of props.png each, several to a kind,
## and most of them moving.

## Emitted when a hit hands something over.
signal gathered(resource: StringName, amount: int)
## The same for one of the errands' finds (`Errand.KINDS`), which is a kind
## number rather than a material: the row's `find` column.
signal found(find: int, amount: int)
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
## What a felled tree leaves: its own foot, cut flat. A kind of its own rather
## than a look of `WOOD`, because a loose log in the grass and the stump of the
## tree you just felled are not the same picture - the stump is that tree's
## roots, and which tree it was is the cell's `look`, which both share.
const STUMP := 6
## The four finds that grow in the world as well as turning up on an errand:
## a yew felled for its wood, a pine bled of its resin (and the pine it is
## until the resin is back), flax pulled up (and the stubble it leaves, which
## grows back), and an outcrop of obsidian worn away. All four are materials,
## sharing the bag with the wood, the stone or the herb (`Bag.SHARES`).
const YEW := 7
const RESIN := 8
const BLED := 9
const FLAX := 10
const PICKED_FLAX := 11
const OBSIDIAN := 12

## What a kind turns into when it has nothing left to turn into.
const GONE := -1

## Everything they differ in. `hits` is how many times you have to work it,
## `energy` what one of those hits takes out of you, `action` how the caveman
## goes about it, `gives`/`amount` what every hit hands over (bare-handed: the
## right tool multiplies it, `Toolkit.YIELD`), `becomes` what
## it leaves behind, `after` how long that takes to happen on its own - in the
## clock's seconds, and counted by `main.gd`, see `_regrow` - and `solid` whether
## you can walk through it.
##
## Felling costs and picking up barely does, which is what makes the two-step
## loop - tree, then log - read as work followed by reward. And every one of
## them needs only one of two animations: you swing at what is standing and stoop
## for what is lying about.
##
## **A felled tree pays twice**, and that is where most of the wood in the game
## comes from: every blow hands over a log (two with the axe), and the stump it
## leaves is worth one more. Putting the bulk of it on the *tree* rather than on
## what lies about is what keeps a stray log in the grass worth picking up
## without making it the best source of timber in the world.
##
## A row with `find` hands over one of the errands' finds instead of `gives`
## (`found`), and `like` is the kind a tool takes it for - the axe fells a yew
## as it fells any tree.
##
## `looks` is which rows of `LOOKS` it can be drawn as, and the cell picks one, so
## a wood is three kinds of tree without being three kinds of thing. A felled tree
## is a stump, and its `looks` are in the same order as the tree's - broadleaf,
## pine, oak - so the same `look` that chose the tree chooses its stump: the roots
## you were looking at a moment ago, sawn off. They are not drawn apart from the
## trees but cut out of them: each tree's first frame with everything above the
## trunk cleared, and only the sawn top asked of PixelLab, so every root is the
## tree's own pixel for pixel. A pile of logs lying about is `WOOD`.
##
## `chips` is what flies off each blow - a `Puff` row - and is wood off a trunk and
## grit off a rock, because a blow you can only hear is half a blow.
##
## `solid` is only true for the two things that take several blows, and that is
## not arbitrary either: those are the two that are **drawn standing up**. You can
## see that a tree occupies space, so being stopped by it is what you expect;
## being stopped by a stone lying flat on the ground is not.
##
## `verb` is what the action button says while it is the thing the key would
## work: the word for the job, which is why a tree is felled and a log only
## picked up.
##
## `girth` is how much of it stops you, as a radius in pixels round its base: the
## trunk, not the canopy, and the foot of the rock. It used to be the whole cell
## and a margin, which made a wood a wall - two trees side by side were one long
## box you could not slip between, when what the picture shows is two trunks with
## room for a man between them. Zero for everything you walk over.
const KINDS := {
	TREE: {"verb": "Talar", "hits": 3, "energy": 4, "action": Player.SWING,
		"gives": &"wood", "amount": 1, "becomes": STUMP, "after": 0.0,
		"solid": true, "girth": 7.0, "looks": [0, 1, 2], "chips": Puff.WOOD},
	WOOD: {"verb": "Recoger", "hits": 1, "energy": 1, "action": Player.PICK,
		"gives": &"wood", "amount": 1, "becomes": GONE, "after": 0.0,
		"solid": false, "girth": 0.0, "looks": [4], "chips": Puff.NONE},
	ORE: {"verb": "Picar", "hits": 4, "energy": 5, "action": Player.SWING,
		"gives": &"stone", "amount": 1, "becomes": STONE, "after": 0.0,
		"solid": true, "girth": 11.0, "looks": [5], "chips": Puff.STONE},
	STONE: {"verb": "Recoger", "hits": 1, "energy": 1, "action": Player.PICK,
		"gives": &"stone", "amount": 1, "becomes": GONE, "after": 0.0,
		"solid": false, "girth": 0.0, "looks": [6], "chips": Puff.NONE},
	BUSH: {"verb": "Recolectar", "hits": 1, "energy": 1, "action": Player.PICK,
		"gives": &"herb", "amount": 1, "becomes": PICKED_BUSH, "after": 0.0,
		"solid": false, "girth": 0.0, "looks": [7], "chips": Puff.NONE},
	PICKED_BUSH: {"verb": "", "hits": 0, "energy": 0, "action": Player.PICK,
		"gives": &"", "amount": 0, "becomes": BUSH, "after": Clock.DAY,
		"solid": false, "girth": 0.0, "looks": [8], "chips": Puff.NONE},
	STUMP: {"verb": "Arrancar", "hits": 1, "energy": 1, "action": Player.PICK,
		"gives": &"wood", "amount": 1, "becomes": GONE, "after": 0.0,
		"solid": false, "girth": 0.0, "looks": [3, 9, 10], "chips": Puff.NONE},
	YEW: {"verb": "Talar tejo", "like": TREE, "hits": 3, "energy": 5, "action": Player.SWING,
		"gives": &"yew", "amount": 1, "becomes": STUMP, "after": 0.0,
		"solid": true, "girth": 7.0, "looks": [11], "chips": Puff.WOOD},
	RESIN: {"verb": "Sacar resina", "hits": 3, "energy": 2, "action": Player.PICK,
		"gives": &"resin", "amount": 1, "becomes": BLED, "after": 0.0,
		"solid": true, "girth": 7.0, "looks": [12], "chips": Puff.NONE},
	BLED: {"verb": "", "hits": 0, "energy": 0, "action": Player.PICK,
		"gives": &"", "amount": 0, "becomes": RESIN, "after": Clock.DAY,
		"solid": true, "girth": 7.0, "looks": [1], "chips": Puff.NONE},
	FLAX: {"verb": "Arrancar lino", "hits": 1, "energy": 1, "action": Player.PICK,
		"gives": &"flax", "amount": 2, "becomes": PICKED_FLAX, "after": 0.0,
		"solid": false, "girth": 0.0, "looks": [13], "chips": Puff.NONE},
	PICKED_FLAX: {"verb": "", "hits": 0, "energy": 0, "action": Player.PICK,
		"gives": &"", "amount": 0, "becomes": FLAX, "after": Clock.DAY,
		"solid": false, "girth": 0.0, "looks": [8], "chips": Puff.NONE},
	OBSIDIAN: {"verb": "Picar obsidiana", "like": ORE, "hits": 4, "energy": 5, "action": Player.SWING,
		"gives": &"obsidian", "amount": 1, "becomes": GONE, "after": 0.0,
		"solid": true, "girth": 9.0, "looks": [14], "chips": Puff.STONE},
}

## The rows of `props.png`, from PixelLab through `pixellab.py objects`, and what
## is in each, left to right. `idle` loops for as long as it stands there, `hit`
## plays once each time it is worked, and `fall` plays once when the last blow
## lands - on top of whatever it leaves behind, so the tree goes down over its own
## stump rather than vanishing and leaving one. A row with one idle frame is a
## picture that does not move. The numbers are the ones the script prints.
##
## `gives`, on a row, is what it hands over instead of its kind's `gives`: the
## oak is a broadleaf to fell, but it is oak that comes off it, and off its stump.
##
## `worn` is how many pictures of it being worn down follow those, each a still:
## the boulder cracks, splits and crumbles a blow at a time instead of shaking
## four times and turning into stones on the fifth. They are PixelLab *states* of
## the boulder, each asked of the one before, so they stay the same rock. The
## stages are spread evenly over its `hits`, and the last blow still leaves the
## kind's remains.
##
## The stripped grass is a picture of its own, a low ring of stubble, and it does
## not move: there is nothing left on it for the wind to catch. PixelLab was
## asked for it twice - the first time it drew the whole clump again in green -
## and also for the stubble growing back, which came out as stubble shuffling in
## place and is not used: the clump springing back a day later says it well
## enough.
const LOOKS := [
	{"idle": 9, "hit": 9, "fall": 9},  # broadleaf
	{"idle": 9, "hit": 9, "fall": 9},  # pine
	{"idle": 9, "hit": 9, "fall": 9, "gives": &"oak"},  # oak
	{"idle": 1, "hit": 0, "fall": 0},  # broadleaf stump
	{"idle": 1, "hit": 0, "fall": 0},  # logs
	{"idle": 1, "hit": 9, "fall": 0, "worn": 3},  # boulder, cracked, split, crumbled
	{"idle": 1, "hit": 0, "fall": 0},  # stones
	{"idle": 9, "hit": 0, "fall": 0},  # grass in seed
	{"idle": 1, "hit": 0, "fall": 0},  # stubble
	{"idle": 1, "hit": 0, "fall": 0},  # pine stump
	{"idle": 1, "hit": 0, "fall": 0, "gives": &"oak"},  # oak stump
	{"idle": 9, "hit": 9, "fall": 9},  # yew
	{"idle": 9, "hit": 9, "fall": 0},  # pine weeping resin
	{"idle": 9, "hit": 0, "fall": 0},  # flax in flower
	{"idle": 1, "hit": 9, "fall": 0, "worn": 3},  # obsidian, cracked, split, rubble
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


## Whether a kind can be worked from the cell beside it rather than only from on
## top of it.
##
## Everything solid, because you cannot stand in it. And everything something
## solid leaves behind, because that is where you are standing when it appears:
## the last blow fells the tree or splits the boulder in the cell in front of you,
## and the logs or the stones it leaves were unreachable until you stepped onto
## them - there, highlighted for nobody, as if the work had not finished. Read off
## `becomes` rather than written down as a column of its own, so a new solid kind
## brings its remains along with it. Loose stones found lying about are the same
## kind, so they answer the same way, which is the point: what the boulder leaves
## is picked up like any stones you come across. Loose logs are not what a tree
## leaves - that is its stump - so they are picked up from on top, like a bush.
##
## Bushes are not, on purpose. They are everywhere, and anything reachable from
## beside you wins over what is in your hands - a hoe facing a bush would pick
## the bush instead of tilling where you stand.
static func reachable(kind: int) -> bool:
	if blocks(kind):
		return true
	for row: Dictionary in KINDS.values():
		if row["solid"] and row["becomes"] == kind:
			return true
	return false


## Whether the hoe turns a kind under: what is left of a plant once it has been
## picked - the bush's and the flax's stubble - which has nothing on it to work
## and nothing that stands in the way. Read off the table, as `reachable` is:
## no hits and not solid. A furrow dug through it takes it for good.
static func ploughed(kind: int) -> bool:
	return KINDS.has(kind) and KINDS[kind]["hits"] == 0 and not blocks(kind)


## Dug under by the hoe: gone, as if it had been picked up, and `emptied` has
## `main.gd` write it down so nothing grows back.
func plough() -> void:
	_become(GONE)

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

## Which of them this one is. Set it before adding the node to the tree.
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
var _veil: Tween
var _veiled := false
## Whether the last blow is still being played out. What it left is already there
## as far as `main.gd` knows, but hidden and not yet workable until it lands.
var _falling := false

## How see-through something gets while it stands between you and the camera.
## Enough to make him out through it, not so much that the tree stops being a tree.
const VEILED := 0.45
## How long it takes to fade either way. Quick, but not a cut: a canopy that blinks
## out the instant you step under it reads as a bug.
const VEIL_TIME := 0.18

## The sheet as pixels, so `covers` can ask whether a point of the drawing is
## actually drawn. One copy for every prop, read from the GPU texture the first time
## anybody asks, because every prop is cut from the same sheet.
static var _pixels: Image = null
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
	_sprite.frame = _still()
	set_process(shape["idle"] > 1)


## The frame it stands on between blows: where it is in its idle, or, once it has
## been worked and its row draws wear, how worn it is.
func _still() -> int:
	var shape: Dictionary = LOOKS[_row]
	var first := _row * _sprite.hframes
	var stage := _wear()
	if stage > 0:
		return first + shape["idle"] + shape["hit"] + shape["fall"] + stage - 1
	return first + int(_time * IDLE_FPS) % int(shape["idle"])


## How worn it is, from 0 to its row's `worn`, by how many of its hits it has
## taken. With four hits and three stages each blow but the last is one stage.
func _wear() -> int:
	var worn: int = LOOKS[_row].get("worn", 0)
	var hits: int = KINDS[kind]["hits"]
	if worn == 0 or hits == 0:
		return 0
	return mini((hits - _hits_left) * (worn + 1) / hits, worn)


## Brightens it, or puts it back. What `E` is about to work is the one thing on
## screen worth pointing at, and the cell box used to point at the ground instead.
##
## A tint on the sprite rather than an outline behind it: `modulate` multiplies,
## so lightening is the one thing it can do well and flattening to a silhouette is
## the one thing it cannot.
func highlight(on: bool) -> void:
	_pulse = glow(_sprite, _pulse, on)


## Lights a sprite with the pulse, or puts it back, and returns the pulse to keep
## (null when off) - stopping `old`, the one it had. A crop is lit the same way,
## and calls this rather than keeping a copy of the colours.
static func glow(sprite: CanvasItem, old: Tween, on: bool) -> Tween:
	if old:
		old.kill()
	if not on:
		sprite.modulate = Color.WHITE
		return null
	sprite.modulate = LIT
	var pulse := sprite.create_tween().set_loops()
	pulse.tween_property(sprite, "modulate", LIT_LOW, PULSE)
	pulse.tween_property(sprite, "modulate", LIT, PULSE)
	return pulse


## Whether this drawing, as it is right now, has paint at a point in the world.
## The picture rather than its cell, because a cell 96 wide round a pine 40 wide
## would fade the tree for walking past it.
func covers(point: Vector2) -> bool:
	if _pixels == null:
		_pixels = _sprite.texture.get_image()
	var size := Vector2(_sprite.texture.get_size()) / Vector2(_sprite.hframes, _sprite.vframes)
	var at := point - global_position - _sprite.position - _sprite.offset + size * 0.5
	if not Rect2(Vector2.ZERO, size).has_point(at):
		return false
	var corner := Vector2(_sprite.frame % _sprite.hframes, _sprite.frame / _sprite.hframes) * size
	return _pixels.get_pixelv(Vector2i(corner + at)).a > 0.5


## Fades it so you can be seen through it, or brings it back. On the node rather
## than the sprite, so it multiplies with the highlight instead of fighting it.
func veil(on: bool) -> void:
	if on == _veiled:
		return
	_veiled = on
	if _veil:
		_veil.kill()
	_veil = create_tween()
	_veil.tween_property(self, "modulate:a", VEILED if on else 1.0, VEIL_TIME)


## Whether there is anything left to do here. Asked before charging for the
## effort, so a stripped bush is free to walk over and poke at.
func workable() -> bool:
	return _hits_left > 0 and not _falling


## Works this prop once, and hands over this blow's share: its `amount`, times
## `times` - `Toolkit.YIELD` with the right tool in hand. Every blow pays, so a
## tree you walk away from half-felled has still given you something. False if
## there is nothing left to do here.
func hit(times := 1) -> bool:
	if _hits_left <= 0:
		return false

	_hits_left -= 1
	_burst(KINDS[kind]["chips"])
	var recipe: Dictionary = KINDS[kind]
	if recipe["amount"] > 0 and recipe.has("find"):
		found.emit(recipe["find"], recipe["amount"] * times)
	elif recipe["amount"] > 0:
		gathered.emit(gives(), recipe["amount"] * times)
	if _hits_left > 0:
		_flinch()
		return true

	var was := _row
	_become(recipe["becomes"])
	_fall(was, recipe["chips"])
	return true


## The material a blow here hands over: its look's, or else its kind's.
func gives() -> StringName:
	return LOOKS[_row].get("gives", KINDS[kind]["gives"])


## Wears another of its kind's looks from now on (`Streamer.relook`).
func relook(value: int) -> void:
	look = value
	_take_shape()


func _take_shape() -> void:
	var looks: Array = KINDS[kind]["looks"]
	_row = looks[look % looks.size()]
	_sprite.frame = _row * _sprite.hframes
	_hits_left = KINDS[kind]["hits"]
	set_process(LOOKS[_row]["idle"] > 1)


## A blow that does not finish the job. Its own frames if it has any - the canopy
## jolts, chips fly off the rock - and a shove sideways if it has none, so a hit
## always reads as a hit. A worn rock plays its shudder only the first time:
## those frames are of the whole boulder, so after that it is the worn picture
## that takes the shove.
func _flinch() -> void:
	if LOOKS[_row]["hit"] == 0 or _wear() > 1:
		_sprite.frame = _still()
		_nudge()
		return
	_struck = _time
	set_process(true)


## The last blow, drawn as a copy of what was there going down. A copy, because
## the kind has already changed by now - `main.gd` needs to know what is there the
## moment the tree is felled, to take its wall down and write it into `_worked` -
## and the falling tree is something to watch, not something to hit.
##
## What it leaves stays hidden, and out of reach, until the copy has finished. The
## stump used to be there from the first frame with the tree still falling over
## it, which read as the remains arriving before the thing that left them had
## gone. A rock has no fall of its own: one that wears down has already crumbled
## by the last blow, so it goes straight to rubble in a second burst of grit; one
## that does not shakes a last time - its shudder stands in for a fall - and then
## it is rubble.
func _fall(row: int, chips: int) -> void:
	if LOOKS[row].get("worn", 0) > 0:
		_burst(chips)
		return
	var frames: int = LOOKS[row]["fall"]
	var from: int = LOOKS[row]["idle"] + LOOKS[row]["hit"]
	var fps := FALL_FPS
	if frames == 0:
		frames = LOOKS[row]["hit"]
		from = LOOKS[row]["idle"]
		fps = HIT_FPS
	if frames == 0 or not is_inside_tree():
		return
	if LOOKS[row]["fall"] > 0:
		_burst(Puff.LEAVES)
	var ghost := _sprite.duplicate() as Sprite2D
	ghost.modulate = Color.WHITE
	ghost.visible = true
	add_child(ghost)
	_sprite.visible = false
	_falling = true
	var first: int = row * _sprite.hframes + from
	var play := ghost.create_tween()
	play.tween_method(func(at: float) -> void: ghost.frame = first + int(at),
		0.0, frames - 0.01, frames / fps)
	play.tween_callback(func() -> void:
		ghost.queue_free()
		_sprite.visible = true
		_falling = false)


func _become(next: int) -> void:
	if next == GONE:
		emptied.emit()
		queue_free()
		return

	kind = next
	_take_shape()
	became.emit(kind)


## Turns into what this kind grows back as, on `main.gd`'s say-so. The prop does
## not keep the time itself: it is forgotten the moment you walk far enough away,
## and a wait kept on a node that is forgotten starts again every time you return.
func grow_back() -> void:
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
