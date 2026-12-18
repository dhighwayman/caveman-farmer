class_name School
extends RefCounted

## The fish of a shoal: shadows circling under the bubbles, one now and then
## leaping out and falling back in, and the one that comes to your float.
##
## The bubbles say where; this says *what*. Everything here is worked out from
## the clock and the shoal's position, nothing remembered, for the same reason
## the world is a function: shoals come and go with the live square and move
## when fished, and a fish that only exists while it is drawn never has to be
## told any of that. `Shoals` draws it, with its own `_time`.
##
## The shadows are drawn, not sprites: a dark shape under the water has no
## outline and no pixels of its own to get wrong, and it has to point the way
## it swims, which a picture could only do in eight steps. The fish in the air
## is PixelLab's (`fish.png`: a trout curled in a leap, wriggling, `pixellab.py
## objects ... fish.png "fish_leap@wriggle"`), and PixelLab's splash
## (`Puff.SPLASH`) is where it goes out and where it comes back in.

const SHEET := preload("res://assets/fish.png")
## The wriggle's frames, frame 0 at rest, and how fast it plays.
const FRAMES := 9
const FPS := 16.0

## How many fish a shoal has, how wide they circle - an ellipse, because the
## water is seen from above at a slant - and how fast, in turns a second.
const FISH := 3
const CIRCLE := Vector2(12.0, 5.0)
const SWIM := 0.13
## A shadow: how long, how wide, how dark. Deep blue rather than black, because
## it is water over the fish and not nothing.
const LENGTH := 8.0
const GIRTH := 2.2
const SHADE := Color(0.03, 0.09, 0.16, 0.40)
## Where under the bubbles they circle: the bubbles stand on the cell's base.
const UNDER := Vector2(0.0, 6.0)

## A shoal leaps at most once every `EVERY` seconds - give or take a third, a
## shoal each, so the river never leaps in time - and only in `SHARE` percent of
## those turns. A leap takes `LEAP` seconds, goes `SPAN` pixels and rises `HIGH`.
const EVERY := 7.0
const SHARE := 55
const LEAP := 0.7
const SPAN := 22.0
const HIGH := 16.0

## The fish that comes to the float: how long it takes to get there once the
## float is on the water (`Player.cast_time`), and how long it takes to bolt
## when the hook comes up empty.
const COMES := 1.1
const BOLTS := 0.6


## Every shoal's fish. `lure` is the one at the float, if any: `{at, since,
## fled}` - its shoal, where the float lands too, when the cast was made, and
## when it bolted (`-1.0` while it is still there).
static func draw(canvas: CanvasItem, spots: Array[Vector2], time: float, lure: Dictionary) -> void:
	for spot: Vector2 in spots:
		var seed := _seed(spot)
		var lured: bool = not lure.is_empty() and lure["at"] == spot
		for i in FISH:
			if lured and i == 0:
				_lured(canvas, spot, seed, time, lure)
			else:
				var swim := _circling(spot, seed, i, time)
				_shadow(canvas, swim[0], swim[1], 1.0)
		_leap(canvas, spot, seed, time)


## A number from the shoal's place, so each one circles, turns and leaps its own way.
static func _seed(spot: Vector2) -> int:
	return absi(hash(Vector2i(spot)))


## Where the `i`th fish is and which way it is going: round the ellipse, all of
## a shoal the same way, each at its own pace that quickens and slows.
static func _circling(spot: Vector2, seed: int, i: int, time: float) -> Array:
	var way := 1.0 if seed % 2 == 0 else -1.0
	var phase := (seed % 628) / 100.0 + i * TAU / FISH
	var angle := phase + way * TAU * (time * SWIM + 0.08 * sin(time * 0.7 + i * 2.1))
	var reach := CIRCLE * (1.0 - 0.22 * i)
	var at := spot + UNDER + Vector2(cos(angle) * reach.x, sin(angle) * reach.y)
	var going := Vector2(-sin(angle) * reach.x, cos(angle) * reach.y) * way
	return [at, going.normalized()]


## The fish that heard the float: it circles until the float is down, swims to
## it and stays nosing under it; once the hook comes up empty it bolts and
## fades, and is back in its ring a moment later.
static func _lured(canvas: CanvasItem, spot: Vector2, seed: int, time: float, lure: Dictionary) -> void:
	var swim := _circling(spot, seed, 0, time)
	var since: float = time - lure["since"] - Player.cast_time()
	if since <= 0.0:
		_shadow(canvas, swim[0], swim[1], 1.0)
		return
	var to: Vector2 = lure["at"] + Vector2(0.0, 2.0)
	var way: Vector2 = (to - swim[0]).normalized()
	var part := smoothstep(0.0, COMES, since)
	# Nosing at it: a little back and forth once it is there.
	var at: Vector2 = swim[0].lerp(to - way * (3.0 + sin(time * 9.0)), part)
	var heading: Vector2 = swim[1].slerp(way, part) if part < 1.0 else way
	if lure["fled"] < 0.0:
		_shadow(canvas, at, heading, 1.0)
		return
	var gone: float = (time - lure["fled"]) / BOLTS
	if gone < 1.0:
		var off := -way.rotated(0.6) * 30.0 * (1.0 - pow(1.0 - gone, 3.0))
		_shadow(canvas, at + off, -way.rotated(0.6), 1.0 - gone)
	elif gone > 2.0:
		_shadow(canvas, swim[0], swim[1], minf(gone - 2.0, 1.0))


## A fish's shadow: a tapered body and a tail, pointing the way it swims.
static func _shadow(canvas: CanvasItem, at: Vector2, heading: Vector2, strength: float) -> void:
	if heading == Vector2.ZERO:
		heading = Vector2.RIGHT
	# Flattened like the circle it swims in: the water is seen at a slant.
	var along := heading * Vector2(1.0, 0.6)
	var across := along.orthogonal().normalized() * GIRTH
	var nose := at + along * LENGTH * 0.5
	var back := at - along * LENGTH * 0.5
	var body := PackedVector2Array([nose, at + along * 1.5 + across, back + across * 0.4,
		back - across * 0.4, at + along * 1.5 - across])
	var tail := PackedVector2Array([back + along * 0.5, back - along * 2.5 + across * 1.1,
		back - along * 2.5 - across * 1.1])
	var tone := Color(SHADE, SHADE.a * strength)
	canvas.draw_colored_polygon(body, tone)
	canvas.draw_colored_polygon(tail, tone)


## A leap, if this shoal is in the middle of one: a splash where it goes out, the
## fish on its arc with its shadow below it on the water, and a splash where it
## comes back down.
static func _leap(canvas: CanvasItem, spot: Vector2, seed: int, time: float) -> void:
	var every := EVERY * (0.7 + (seed % 61) / 90.0)
	var shifted := time + (seed % 997) / 997.0 * every
	var turn := floori(shifted / every)
	if absi(hash([seed, turn])) % 100 >= SHARE:
		return
	var into := fmod(shifted, every)
	var splash_for := Puff.FRAMES / Puff.FPS
	if into > LEAP + splash_for:
		return
	var way := _leap_way(spot, absi(hash([turn, seed])))
	if way == Vector2.ZERO:
		return
	var from := spot + UNDER + way * CIRCLE.x * 0.5
	var to := from + way * SPAN
	if into < splash_for:
		_splash(canvas, from, into)
	if into >= LEAP:
		_splash(canvas, to, into - LEAP)
		return
	var part := into / LEAP
	var ground := from.lerp(to, part)
	var lift := HIGH * 4.0 * part * (1.0 - part)
	_shadow(canvas, ground, way, 0.6 * (1.0 - lift / HIGH * 0.5))
	draw_fish(canvas, (ground - Vector2(0.0, lift)).round(), int(into * FPS) % FRAMES, way.x < 0.0)


## Which way a leap goes: its roll's way if it starts, passes and lands on
## water, else the first of the other seven eighths that does - a brook is a
## cell or two wide, and a leap across it came down in the grass - and none at
## all if no way does.
static func _leap_way(spot: Vector2, roll: int) -> Vector2:
	var angle := (roll % 628) / 100.0
	for turn in 8:
		var way := Vector2.from_angle(angle + turn * TAU / 8.0) * Vector2(1.0, 0.5)
		var from := spot + UNDER + way * CIRCLE.x * 0.5
		if [from, from + way * SPAN * 0.5, from + way * SPAN].all(func(at: Vector2) -> bool:
				return World.watery(Grid.world_to_cell(at))):
			return way
	return Vector2.ZERO


## A splash `age` seconds old: the one a line going in makes.
static func _splash(canvas: CanvasItem, at: Vector2, age: float) -> void:
	var frame := int(age * Puff.FPS)
	if frame < Puff.FRAMES:
		Puff.draw_frame(canvas, Puff.SPLASH, frame, at + Vector2(0.0, Puff.BASE * 0.25))


## One frame of the fish, its belly on `at`, facing left if `left` (it is
## drawn facing right).
static func draw_fish(canvas: CanvasItem, at: Vector2, frame: int, left: bool) -> void:
	var size := Vector2(SHEET.get_width() / FRAMES, SHEET.get_height())
	canvas.draw_set_transform(at, 0.0, Vector2(-1.0 if left else 1.0, 1.0))
	canvas.draw_texture_rect_region(SHEET, Rect2(Vector2(-size.x * 0.5, -size.y), size),
		Rect2(Vector2(frame * size.x, 0.0), size))
	canvas.draw_set_transform(Vector2.ZERO)
