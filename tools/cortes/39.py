# 39 - Peces que saltan: las sombras de los peces bajo cada banco, los saltos
# con su salpicón, y una pesca con picadas y el pez saliendo del agua en el sedal.

CUTS = {
    "scripts/school.gd": [gone()],
    "scripts/shoals.gd": [
        cut('''var _reach: Array[Vector2] = []
## The fish swimming to your float, if a line is out: see `School.draw`.
var _lure := {}

''',
            '''var _reach: Array[Vector2] = []

'''),
        cut('''	_spots.assign(spots)
	if not _lure.is_empty() and not _spots.has(_lure["at"]):
		_lure = {}
	set_process(not _spots.is_empty())
	queue_redraw()


## A line has gone out at the shoal at `at`, and its float will land on it:
## one of its fish goes over to look.
func lure(at: Vector2) -> void:
	_lure = {"at": at, "since": _time, "fled": -1.0}


## The hook came up empty: the fish that was at the float bolts.
func scare() -> void:
	if not _lure.is_empty():
		_lure["fled"] = _time

''',
            '''	_spots.assign(spots)
	set_process(not _spots.is_empty())
	queue_redraw()

'''),
        cut('''		_ring(at + Vector2(0.0, 4.0), Color(RING_TONE, 0.85 * breath))
	School.draw(self, _spots, _time, _lure)
	for i in _spots.size():
''',
            '''		_ring(at + Vector2(0.0, 4.0), Color(RING_TONE, 0.85 * breath))
	for i in _spots.size():
'''),
    ],
    "scripts/rod.gd": [
        cut('''
## Seconds after the float lands that something down there tries it: each one a
## dip of the float and a ring on the water. The bite itself is the end of the
## wait, when `main.gd` says how it went.
const NIBBLES := [1.3, 1.9, 2.4]
const NIBBLE := 0.16
## How long a ring takes to spread and fade, and how wide it gets.
const RIPPLE := 0.9
const RIPPLE_SIZE := Vector2(9.0, 4.0)
const RIPPLE_TONE := Color(0.90, 0.96, 1.0)
## How long a fish takes to come up the line to his hands, and how high it swings.
const REEL := 0.4
const REEL_HIGH := 14.0

var heading := Player.SOUTH
''',
            '''
var heading := Player.SOUTH
'''),
        cut('''## 0 with the rod over his shoulder, 1 with it out and the float on the water.
var cast := 0.0:
	set(value):
		cast = value
		if cast < 1.0:
			_wet = 0.0
			_reeled = -1.0

var _time := 0.0
## How long the float has been on the water.
var _wet := 0.0
## How long since the wait ended, or -1 while it has not; and whether there was
## a fish.
var _reeled := -1.0
var _caught := false


## The wait is over: with `caught`, the fish comes up out of the water on the
## line; without, the float bobs up on a slack line.
func reel(caught: bool) -> void:
	_reeled = 0.0
	_caught = caught

''',
            '''## 0 with the rod over his shoulder, 1 with it out and the float on the water.
var cast := 0.0

var _time := 0.0

'''),
        cut('''		_time += delta
		if cast >= 1.0:
			_wet += delta
		if _reeled >= 0.0:
			_reeled += delta
		queue_redraw()
''',
            '''		_time += delta
		queue_redraw()
'''),
        cut('''	var aim := back.slerp(out, swing * swing)
	# A fish on: the rod jerks up and back, bent with the weight, as it comes in.
	var hooked := _caught and _reeled >= 0.0
	if hooked:
		aim = aim.slerp(back, 0.45 * sin(minf(_reeled / REEL, 1.0) * PI * 0.5))
	var tip := (hand + aim * LENGTH).round()
''',
            '''	var aim := back.slerp(out, swing * swing)
	var tip := (hand + aim * LENGTH).round()
'''),
        cut('''		return
	if hooked:
		_fish_on(tip, hand + toward * 8.0)
		return
	# The float flies from the tip to the water on a little arc, then bobs; dips
	# when something tries it, and bobs up high when the wait comes up empty.
	var flight := clampf((cast - LET_GO) / (1.0 - LET_GO), 0.0, 1.0)
	var bob := roundf(sin(_time * 3.0)) if flight >= 1.0 else 0.0
	var dip := 0.0
	for at: float in NIBBLES:
		if _wet >= at and _wet < at + NIBBLE:
			dip = 2.0
	if _reeled >= 0.0:
		dip = -2.0 * maxf(0.0, 1.0 - _reeled * 3.0)
	var lands := target + Vector2(0.0, bob + dip)
	var float_at := tip.lerp(lands, flight) + Vector2(0.0, -10.0 * sin(flight * PI))
	if flight >= 1.0:
		for at: float in [0.0] + NIBBLES:
			_ripple(target, _wet - at)
	_line(tip, float_at, SAG * flight * (2.0 if _reeled >= 0.0 else 1.0))
	draw_rect(Rect2(float_at.round() + Vector2(-1, -2), Vector2(3, 2)), FLOAT_TOP)
	draw_rect(Rect2(float_at.round() + Vector2(-1, 0), Vector2(3, 1)), FLOAT_BOTTOM)


## The fish on the end of a tight line: up out of the water on an arc to `to`,
## by his hands, wriggling all the way.
func _fish_on(tip: Vector2, to: Vector2) -> void:
	var part := minf(_reeled / REEL, 1.0)
	var at := target.lerp(to, part) + Vector2(0.0, -REEL_HIGH * sin(part * PI))
	_ripple(target, _reeled)
	_line(tip, at, 0.0)
	# Hung by the mouth, which is at the top of the picture.
	School.draw_fish(self, at.round() + Vector2(0.0, 22.0), int(_time * School.FPS) % School.FRAMES,
		to.x < target.x)


## A ring spreading on the water round `at`, `age` seconds old.
func _ripple(at: Vector2, age: float) -> void:
	if age < 0.0 or age >= RIPPLE:
		return
	var part := age / RIPPLE
	var size := RIPPLE_SIZE * (0.3 + 0.7 * part)
	var points := PackedVector2Array()
	for i in 17:
		var a := TAU * i / 16.0
		points.append((at + Vector2(0.0, 1.0) + Vector2(cos(a) * size.x, sin(a) * size.y)).round())
	draw_polyline(points, Color(RIPPLE_TONE, 0.7 * (1.0 - part)), 1.0)

''',
            '''		return
	# The float flies from the tip to the water on a little arc, then bobs.
	var flight := clampf((cast - LET_GO) / (1.0 - LET_GO), 0.0, 1.0)
	var bob := roundf(sin(_time * 3.0)) if flight >= 1.0 else 0.0
	var lands := target + Vector2(0.0, bob)
	var float_at := tip.lerp(lands, flight) + Vector2(0.0, -10.0 * sin(flight * PI))
	_line(tip, float_at, SAG * flight)
	draw_rect(Rect2(float_at.round() + Vector2(-1, -2), Vector2(3, 2)), FLOAT_TOP)
	draw_rect(Rect2(float_at.round() + Vector2(-1, 0), Vector2(3, 1)), FLOAT_BOTTOM)

'''),
    ],
    "scripts/player.gd": [
        cut('''## fourth frame, because the first three are him lifting the rod into place, and
## repeating those would have him put it down and pick it up again; and it holds
## its last frame after the bite, while the fish comes up on the line. Lying down to
## sleep is nine frames of *going* to sleep, played once, and then the last one,
''',
            '''## fourth frame, because the first three are him lifting the rod into place, and
## repeating those would have him put it down and pick it up again. Lying down to
## sleep is nine frames of *going* to sleep, played once, and then the last one,
'''),
        cut('''		"lands": FRAMES, "then": -1},
	WAIT: {"fps": 6.0, "from": 3, "loops": 3, "holds": 4,
		"lands": FRAMES, "then": -1},
''',
            '''		"lands": FRAMES, "then": -1},
	WAIT: {"fps": 6.0, "from": 3, "loops": 2, "holds": NO_HOLD,
		"lands": FRAMES, "then": -1},
'''),
        cut('''
## How the wait for a bite ended, told when it does (`action_hit`): a fish on
## the line comes up out of the water on it, an empty hook just goes slack. The
## wait `holds` its last frame for as long as that takes to see.
func reel(caught: bool) -> void:
	_rod.reel(caught)


## How long a cast takes, from the key to the float on the water.
static func cast_time() -> float:
	return float(FRAMES) / ACTIONS[CAST]["fps"]


## How far round from straight ahead something can be and still count as in
''',
            '''
## How far round from straight ahead something can be and still count as in
'''),
    ],
    "scripts/main.gd": [
        cut('''	_sound.play(&"lanzar")
	# One of the shoal's fish comes over to the float once it is down.
	_shoals.lure(Grid.cell_to_world(shoal))

''',
            '''	_sound.play(&"lanzar")

'''),
        cut('''		_sound.play(&"pica")
		_player.reel(true)
		_on_gathered(&"fish", Toolkit.MASTER_CATCH if _bag.masters.has(Toolkit.ROD) else 1)
''',
            '''		_sound.play(&"pica")
		_on_gathered(&"fish", Toolkit.MASTER_CATCH if _bag.masters.has(Toolkit.ROD) else 1)
'''),
        cut('''	else:
		_player.reel(false)
		_shoals.scare()
		_hud.deny_catch()
''',
            '''	else:
		_hud.deny_catch()
'''),
    ],
}
