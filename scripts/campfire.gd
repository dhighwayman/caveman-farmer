class_name Campfire
extends Node2D

## A fire, lit where you put it, and the only place you can sleep.
##
## Drawn rather than sprited, for the reason the shoals are: a fire is not a
## shape, it is a movement. A four-frame sprite of a flame loops, and a loop you
## can see the period of stops looking like fire; three tongues each breathing on
## a different beat never repeat. The stones and the logs around it are shapes and
## are drawn as shapes, and they are what say where the fire *is* when the flames
## are low.
##
## Three things had to be unlearned to stop it looking like a brooch. The glow was
## one flat disc, and a circle of constant alpha on flat grass has a visible rim;
## it is now rings that fall off quadratically, which has no edge to see. The
## stones sat on a perfect ellipse at one size, which reads as a necklace rather
## than as stones - they are a short table of deliberately uneven ones now. And
## every stone was drawn last, so the ones *behind* the fire covered the flames:
## the ring is split, the back half goes down before the fire and the front half
## after, which is the only thing here that makes it a hearth with something
## burning in it.
##
## It is a node in `Entities` like the hut and the props, so the Y sort puts you
## behind it when you are north of it, and it holds one number: how many more
## nights it will burn.

## Emitted when the last night burns out and the node is about to go away.
signal died

## How many nights one fire lasts. Three, so a fire is a small camp rather than a
## permanent address: enough to work a corner of the map out and come back, not
## enough to forget you ever built one.
const NIGHTS := 3

## The hearth: where each stone sits on the ring, and how big it is. A table of
## uneven ones rather than a loop round a circle, because five stones a man pushed
## into place are not at 72 degree intervals and are not the same size. Angles are
## clockwise from the right, and the ring is squashed vertically because the whole
## game is seen from a high three quarters.
const RING := Vector2(12.0, 5.5)
const STONES := [
	{"at": 0.12, "size": Vector2(6.0, 5.0)},
	{"at": 0.30, "size": Vector2(5.0, 4.0)},
	{"at": 0.46, "size": Vector2(6.0, 4.0)},
	{"at": 0.62, "size": Vector2(4.0, 4.0)},
	{"at": 0.78, "size": Vector2(5.0, 5.0)},
	{"at": 0.94, "size": Vector2(4.0, 3.0)},
]

## The flames: how many tongues, how tall the tallest gets, how much of that is
## the flicker, and how fast each one breathes.
const TONGUES := 3
const FLAME_H := 15.0
const FLICKER := 4.0
const BEAT := [3.1, 4.3, 5.7]

## How wide a tongue is at the bottom and at the top. A tongue that narrows to a
## point is a spike, and three spikes are a crown; leaving two pixels up there
## rounds it off, which at this size is all "rounded" can mean.
const TONGUE_BASE := 4.5
const TONGUE_TIP := 1.0

const STONE := Color(0.64, 0.62, 0.59)
const STONE_LIT := Color(0.82, 0.74, 0.62)
const STONE_DARK := Color(0.33, 0.31, 0.30)
const LOG := Color(0.36, 0.24, 0.15)
const LOG_LIT := Color(0.60, 0.38, 0.19)
const EMBER := Color(1.00, 0.45, 0.12)
const FLAME_OUTER := Color(0.94, 0.44, 0.11)
const FLAME := Color(1.00, 0.74, 0.22)
const FLAME_CORE := Color(1.00, 0.96, 0.76)

## The light it throws: how far it reaches, how strong it is at the middle, and in
## how many rings it fades out. Six is enough that the banding is invisible at
## this alpha and few enough to be free.
const GLOW_REACH := 30.0
const GLOW := Color(1.00, 0.60, 0.22)
const GLOW_ALPHA := 0.15
const GLOW_RINGS := 6

## Which cell it stands on. Set it before adding the node to the tree.
var cell := Vector2i.ZERO

var _nights := NIGHTS
var _time := 0.0


func _ready() -> void:
	# Always, so a fire keeps flickering behind the workshop screen. It costs
	# nothing and a frozen fire under a paused menu looks broken.
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


## How many nights are left in it. Zero never happens: the fire frees itself.
func nights() -> int:
	return _nights


## Burns one night. The fire is what makes sleeping possible, so it is also what
## makes sleeping cost something other than the night itself.
func burn() -> void:
	_nights -= 1
	if _nights <= 0:
		died.emit()
		queue_free()


## Back to front, which is the whole of why it reads as a hearth: the light, the
## stones behind it, what is burning, and then the stones in front of it.
func _draw() -> void:
	var breath := 1.0 + sin(_time * 2.7) * 0.05
	_glow(breath)
	_ring(true)

	# The two logs, crossed. Wider than the flames are, so they still say what is
	# burning when the fire is at the bottom of its breath.
	draw_rect(Rect2(Vector2(-10.0, -2.0), Vector2(20.0, 4.0)), LOG)
	draw_rect(Rect2(Vector2(-10.0, -2.0), Vector2(20.0, 1.0)), LOG_LIT)
	draw_rect(Rect2(Vector2(-3.0, -7.0), Vector2(5.0, 11.0)), LOG)

	# The embers, which are what stays bright between two beats of the flames.
	draw_rect(Rect2(Vector2(-6.0, -3.0), Vector2(12.0, 3.0)), EMBER)

	for i in TONGUES:
		_tongue(i, breath)

	_ring(false)


## The light, as rings that fade out quadratically. One disc of constant alpha has
## a rim you can see on flat ground, which is exactly what a fire does not have.
func _glow(breath: float) -> void:
	for i in GLOW_RINGS:
		var at := float(GLOW_RINGS - i) / GLOW_RINGS
		draw_circle(Vector2(0.0, -2.0), GLOW_REACH * at * breath,
			Color(GLOW, GLOW_ALPHA * (1.0 - at) * (1.0 - at)))


## Half the hearth: the stones above the middle line before the fire is drawn, the
## ones below it after.
func _ring(behind: bool) -> void:
	for stone in STONES:
		var angle: float = stone["at"] * TAU
		var at := Vector2(cos(angle) * RING.x, sin(angle) * RING.y + 1.0)
		if (at.y < 0.5) != behind:
			continue
		var size: Vector2 = stone["size"]
		var box := Rect2(at - size * 0.5, size)
		draw_rect(box, STONE)
		# Lit along the top from the fire beside it and dark underneath, which is
		# what rounds a four-pixel rectangle into a stone.
		draw_rect(Rect2(box.position, Vector2(size.x, 1.0)), STONE_LIT)
		draw_rect(Rect2(Vector2(box.position.x, box.end.y - 1.0),
			Vector2(size.x, 1.0)), STONE_DARK)


## One tongue of flame: a narrow trapezoid whose tip breathes, leaning the way the
## last one did not, with a darker one behind it and a pale core inside. Two of
## them would pulse together; three on periods that do not divide into each other
## take long enough to come back into step that it never reads as a loop.
func _tongue(i: int, breath: float) -> void:
	var lean := (float(i) / (TONGUES - 1) - 0.5) * 8.0
	var tall: float = (FLAME_H - absf(lean) * 0.4
		+ sin(_time * BEAT[i] + i) * FLICKER) * breath
	var base := Vector2(lean, -2.0)

	for shape in [[TONGUE_BASE + 1.0, tall, FLAME_OUTER],
			[TONGUE_BASE, tall - 2.0, FLAME],
			[TONGUE_BASE * 0.4, tall * 0.45, FLAME_CORE]]:
		var wide: float = shape[0]
		var high: float = shape[1]
		var tip := maxf(TONGUE_TIP, wide * 0.2)
		draw_colored_polygon(PackedVector2Array([
			base + Vector2(-wide, 0.0),
			base + Vector2(wide, 0.0),
			base + Vector2(lean * 0.35 + tip, -high),
			base + Vector2(lean * 0.35 - tip, -high)]), shape[2])
