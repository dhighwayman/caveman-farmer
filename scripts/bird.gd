class_name Bird
extends Node2D

## A few small birds: pecking about on the open ground, or one sitting up in a
## tree, and off in a flurry when you come near.
##
## Where they are is the world's to say, like the rabbits (`World.bird_at`), and
## the `Streamer` brings them and lets them go with the live square, keeping
## when a flock last flew in its `fled`, so the place is empty for a while
## after. A node is a whole flock - one to `flock.y` birds, each a sprite of
## its own - because birds on the ground are never one, and they go up
## together, each a moment after the last.
##
## Flying away is the point of them: each bird makes for the edge of the screen
## away from you, fast enough to leave it while you walk, but not in a straight
## line - its heading swings either side of that way (`WANDER`, on its own
## beat), so a flock breaks up and flutters off in a direction rather than along
## a ruled line. The shadow stays on the
## ground under each one and fades as it rises, which is what says it is in the
## air. No body, ever: you walk through where they were.

signal fled

const NONE := -1
const SPARROW := 0
const ROBIN := 1

## `zones` is where they live on the ground and `share` how many cells in ten
## thousand there have a flock; `trees` is how many trees in ten thousand have
## one sitting in them, in those zones and the forest's; `flock` how many there
## are on the ground, least and most. Their rows of `SHEET` are `kind * 2`
## (pecking: frame 0 standing, then a peck) and `kind * 2 + 1` (flying, frames
## `FLAP_FROM` on a beat of the wings), PixelLab objects at 16 pixels facing
## right, `pixellab.py objects ... birds.png`.
const KINDS := {
	SPARROW: {"name": "gorrión", "zones": [World.LLANADA, World.PARAMO, World.MARISMA],
		"share": 24, "trees": 250, "flock": Vector2i(2, 4)},
	ROBIN: {"name": "petirrojo", "zones": [World.LLANADA, World.BOSQUE],
		"share": 10, "trees": 300, "flock": Vector2i(1, 2)},
}
const SHEET := preload("res://assets/birds.png")
const FRAMES := 9
const ROWS := 4
## The sprite's `offset`, as `pixellab.py objects` printed it: the feet on the
## node.
const OFFSET := Vector2(0.0, -7.0)

## How close you can come, in pixels, on the ground and to the foot of a tree.
const SCARE := 130.0
const SCARE_PERCHED := 100.0
## How far apart a flock pecks, in pixels either way of its cell's middle.
const SPREAD := Vector2(14.0, 9.0)
## A bird in a tree sits this high over the tree's base, and this far either side.
const PERCH := Vector2(18.0, 46.0)
const PERCH_HIGH := 22.0
## Pecking: a peck at `PECK_FPS`, then a stand of somewhere in `IDLE`; now and
## then it turns round instead.
const PECK_FPS := 12.0
const IDLE := Vector2(0.6, 2.8)
## Flying: how fast (pixels a second, least and most: he walks at 105), how
## fast it climbs and how high it goes, how far its heading swings either side
## of its way out (radians) and how long a swing takes, how far either way of
## straight away from you that way is, and how long the second bird waits
## after the first.
const SPEED := Vector2(190.0, 250.0)
const CLIMB := 70.0
const HIGH := Vector2(28.0, 60.0)
const WANDER := 0.45
const WANDER_BEAT := Vector2(0.7, 1.6)
const SCATTER := 0.45
const STAGGER := Vector2(0.03, 0.18)
const FLAP_FPS := 16.0
const FLAP_FROM := 1
## How long they are given to get away before they fade, and how long that
## takes; they are let go sooner, the moment all are `GONE` pixels from you,
## which is off the screen.
const FLY_FOR := 4.0
const GONE := 560.0
const FADE := 0.4
## How long, in game seconds, before a flock is back.
const AWAY := Clock.DAY * 0.3
const SHADOW := Vector2(4.0, 1.5)
const SHADOW_TINT := Color(0.0, 0.0, 0.0, 0.22)

var kind := SPARROW
var home := Vector2i.ZERO
## In a tree: one bird, up in the canopy, the node at the tree's foot so it is
## sorted in front of it.
var perched := false
## What it is afraid of. Read, never touched.
var watch: Node2D

## One per bird: `[sprite, ground, height, clock, heading, velocity, beat, phase,
## delay, ceiling, way]` - where it is over the ground and how high, its
## pecking clock, its flight, the height it climbs to and the way out it keeps to.
var _birds := []
var _flying := -1.0


func _ready() -> void:
	var flock: Vector2i = KINDS[kind]["flock"]
	var count := 1 if perched else flock.x + World.roll(home, 6229) % (flock.y - flock.x + 1)
	for i in count:
		var sprite := Sprite2D.new()
		sprite.texture = SHEET
		sprite.hframes = FRAMES
		sprite.vframes = ROWS
		sprite.offset = OFFSET
		sprite.frame_coords = Vector2i(0, kind * 2)
		sprite.flip_h = randf() < 0.5
		add_child(sprite)
		var ground := Vector2.ZERO
		var height := 0.0
		if perched:
			ground = Vector2(randf_range(-PERCH.x, PERCH.x), 1.0)
			height = PERCH.y + randf() * PERCH_HIGH
		else:
			ground = Vector2(randf_range(-SPREAD.x, SPREAD.x),
				randf_range(-SPREAD.y, SPREAD.y)).round()
		_birds.append([sprite, ground, height, -randf_range(IDLE.x, IDLE.y),
			0.0, Vector2.ZERO, randf_range(WANDER_BEAT.x, WANDER_BEAT.y), randf() * TAU, 0.0, 0.0, 0.0])
	_place()


func _process(delta: float) -> void:
	if _flying < 0.0:
		_rest(delta)
		if watch and _scared():
			_take_off()
	else:
		_fly(delta)
	_place()
	queue_redraw()


func _scared() -> bool:
	var near := SCARE_PERCHED if perched else SCARE
	return watch.global_position.distance_to(global_position) < near


## Pecking about: a peck, a stand, sometimes a turn.
func _rest(delta: float) -> void:
	for bird: Array in _birds:
		var sprite: Sprite2D = bird[0]
		bird[3] += delta
		if bird[3] < 0.0:
			continue
		var frame := int(bird[3] * PECK_FPS)
		if frame < FRAMES:
			sprite.frame_coords = Vector2i(frame, kind * 2)
			continue
		sprite.frame_coords = Vector2i(0, kind * 2)
		bird[3] = -randf_range(IDLE.x, IDLE.y)
		if randf() < 0.3:
			sprite.flip_h = not sprite.flip_h


func _take_off() -> void:
	_flying = 0.0
	var away := (global_position - watch.global_position).normalized()
	if away == Vector2.ZERO:
		away = Vector2.RIGHT
	var wait := 0.0
	for bird: Array in _birds:
		var heading := away.angle() + randf_range(-SCATTER, SCATTER)
		bird[4] = heading
		bird[10] = heading
		bird[5] = Vector2.from_angle(heading) * randf_range(SPEED.x, SPEED.y)
		bird[8] = wait
		bird[9] = maxf(bird[2], 0.0) + randf_range(HIGH.x, HIGH.y)
		wait += randf_range(STAGGER.x, STAGGER.y)
		bird[0].z_index = 60
	fled.emit()


## Off in a flutter: each bird away at its own speed, its heading wandering on
## its own beat, climbing to its own height; then gone.
func _fly(delta: float) -> void:
	_flying += delta
	for bird: Array in _birds:
		if _flying < bird[8]:
			continue
		var sprite: Sprite2D = bird[0]
		var speed: float = bird[5].length()
		bird[7] += delta * TAU / bird[6]
		bird[4] = bird[10] + sin(bird[7]) * WANDER
		bird[5] = Vector2.from_angle(bird[4]) * speed
		bird[1] += bird[5] * delta
		bird[2] = move_toward(bird[2], bird[9], CLIMB * delta)
		var frame := FLAP_FROM + int((_flying - bird[8]) * FLAP_FPS) % (FRAMES - FLAP_FROM)
		sprite.frame_coords = Vector2i(frame, kind * 2 + 1)
		sprite.flip_h = bird[5].x < 0.0
	var far := watch == null or _birds.all(func(bird: Array) -> bool:
		return (global_position + bird[1]).distance_to(watch.global_position) > GONE)
	if far:
		queue_free()
	elif _flying > FLY_FOR:
		modulate.a = 1.0 - (_flying - FLY_FOR) / FADE
		if _flying > FLY_FOR + FADE:
			queue_free()


func _place() -> void:
	for bird: Array in _birds:
		bird[0].position = (bird[1] - Vector2(0.0, bird[2])).round()


## A shadow under each bird on the ground, fainter the higher it is; none for
## one up a tree until it has left it, since the tree's shadow is there.
func _draw() -> void:
	for bird: Array in _birds:
		if perched and _flying < 0.0:
			continue
		var fade := clampf(1.0 - bird[2] / (HIGH.y * 1.5), 0.0, 1.0)
		if fade <= 0.0:
			continue
		var tint := SHADOW_TINT
		tint.a *= fade
		draw_set_transform(bird[1].round(), 0.0, SHADOW)
		draw_circle(Vector2.ZERO, 1.0, tint)
	draw_set_transform(Vector2.ZERO)
