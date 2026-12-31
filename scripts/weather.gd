class_name Weather
extends Node2D

## What the sky does today: rolled at every dawn, at random, and kept all day.
##
## A table like every other (`KINDS`): a kind of weather is a row - its name,
## how likely a day of it is, how much it greys the world, how many drops fall -
## so a new kind is one more row. For now there are two.
##
## The drops are drawn, not imported, over whatever part of the world the camera
## sees: it is a child of the camera, in the world, so the day's tint (`Clock`)
## darkens it at night like everything else, and a fire's light leaves it
## alone. Drops fall slanted, each to a height of its own, and land as a little
## ring, which is what makes it read as rain on the ground and not scratches on
## the screen. Indoors there is none (`indoors`).

const CLEAR := 0
const RAIN := 1

## `chance` is a weight: out of all the rows' together, so ninety and ten is a
## rainy day in ten. `tint` multiplies the day's (`Clock`), `drops` is how many
## are falling at once at full strength.
const KINDS := {
	CLEAR: {"name": "Despejado", "chance": 90, "tint": Color.WHITE, "drops": 0},
	RAIN: {"name": "Lluvia", "chance": 10, "tint": Color(0.64, 0.68, 0.80), "drops": 320},
}

## How long a change of weather takes to come in or clear, in seconds.
const TURN := 6.0
## How the drops fall, in pixels a second, and how long each streak is.
const FALL := Vector2(-60.0, 420.0)
const STREAK := 0.04
const DROP := Color(0.78, 0.85, 1.00, 0.7)
## The ring a drop leaves: how wide it gets and how long it lasts.
const SPLASH := Vector2(5.0, 2.0)
const SPLASH_FOR := 0.18

## What the day's tint is multiplied by now: `Clock` reads it.
static var tint := Color.WHITE

var kind := CLEAR
## Whether he is indoors, where it does not rain.
var indoors := false
## How far the weather has come in, 0 to 1: the drops thin out and the grey
## lifts together.
var _strength := 0.0
## Each drop: where it is on the screen, from the middle, the height it lands
## at, and how long its ring has been spreading (negative while falling).
var _drops: Array[Dictionary] = []
## The grey and the drops of the last weather that had any, for it to clear
## from: a clear day has neither.
var _sky := Color.WHITE
var _most := 0


func _ready() -> void:
	z_index = 90
	light_mask = 0


## A new day's weather, at random by `chance`.
func roll() -> void:
	var total := 0
	for row: int in KINDS:
		total += KINDS[row]["chance"]
	var pick := randi() % total
	for row: int in KINDS:
		pick -= KINDS[row]["chance"]
		if pick < 0:
			_become(row)
			return


## Today's weather as it was saved: at full strength at once, not coming in.
func restore(saved: int) -> void:
	_become(saved if KINDS.has(saved) else CLEAR)
	_strength = 1.0 if KINDS[kind]["drops"] > 0 else 0.0


func _become(row: int) -> void:
	kind = row
	if KINDS[row]["drops"] > 0:
		_sky = KINDS[row]["tint"]
		_most = KINDS[row]["drops"]


func _process(delta: float) -> void:
	var wants: int = KINDS[kind]["drops"]
	_strength = move_toward(_strength, 1.0 if wants > 0 else 0.0, delta / TURN)
	tint = Color.WHITE.lerp(_sky, _strength)
	var most := int(_most * _strength) if not indoors else 0
	while _drops.size() < most:
		_drops.append(_new_drop(true))
	if _drops.size() > most:
		_drops.resize(most)
	var half := _half()
	for drop: Dictionary in _drops:
		if drop["ring"] >= 0.0:
			drop["ring"] += delta
			if drop["ring"] > SPLASH_FOR:
				drop.merge(_new_drop(false), true)
			continue
		drop["at"] += FALL * delta
		if drop["at"].y >= drop["lands"]:
			drop["ring"] = 0.0
		elif drop["at"].x < -half.x:
			drop["at"].x += half.x * 2.0
	visible = not _drops.is_empty()
	queue_redraw()


func _draw() -> void:
	for drop: Dictionary in _drops:
		var at: Vector2 = drop["at"]
		if drop["ring"] < 0.0:
			draw_line(at - FALL * STREAK, at, DROP, 1.0)
			continue
		# A ring seen from above at a slant: a circle squashed to `SPLASH`.
		var grown: float = drop["ring"] / SPLASH_FOR
		var tone := DROP
		tone.a *= 1.0 - grown
		draw_set_transform(at, 0.0, Vector2(1.0, SPLASH.y / SPLASH.x))
		draw_arc(Vector2.ZERO, SPLASH.x * grown * 0.5 + 0.5, 0.0, TAU, 8, tone, 1.0)
		draw_set_transform(Vector2.ZERO)


## Half of what the camera sees, in the world's pixels.
func _half() -> Vector2:
	var camera := get_parent() as Camera2D
	var zoom := camera.zoom if camera else Vector2.ONE
	return get_viewport_rect().size / zoom * 0.5


## A drop somewhere above the screen - or anywhere on it, for the first ones, so
## rain does not start as a curtain coming down - and the height it lands at.
func _new_drop(anywhere: bool) -> Dictionary:
	var half := _half()
	var lands := randf_range(-half.y, half.y)
	var top := randf_range(-half.y, lands) if anywhere else -half.y - randf_range(0.0, half.y * 0.3)
	return {"at": Vector2(randf_range(-half.x, half.x * 1.3), top), "lands": lands, "ring": -1.0}
