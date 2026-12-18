# 39. Peces que saltan

Desde la lección 23, un banco de peces es un puñado de burbujas: dicen *dónde*
están los peces, pero nunca se ve ninguno. Y pescar es lanzar, esperar dos
segundos mirando el corcho y que el contador suba o parpadee. En esta lección
los peces aparecen:

- bajo cada banco, **sus sombras** dan vueltas despacio por debajo del agua;
- de vez en cuando uno **salta**: sale con un salpicón, hace un arco en el aire
  coleteando y vuelve a entrar con otro;
- al pescar, uno de ellos **se acerca al corcho**, el corcho da **picadas** (se
  hunde un poco y deja un anillo en el agua), y al final, si pica, **el pez sale
  del agua colgado del sedal** y vuela hasta las manos del cavernícola. Si no
  pica, el corcho sube con el sedal flojo y la sombra huye.

## El dibujo del pez

El pez en el aire es de PixelLab, como todo el arte del mundo: una trucha
plateada de 32 píxeles, curvada en pleno salto, animada coleteando. Está en
`assets/fish.png`, nueve fotogramas en una fila, el primero en reposo. El
apéndice de arte explica cómo se pide y se recorta.

Las sombras, en cambio, se dibujan con código: una mancha oscura bajo el agua no
tiene contorno ni píxeles que puedan salir mal, y tiene que apuntar hacia donde
nada, cosa que un dibujo sólo podría hacer en ocho pasos.

## Una función, no una lista

Lo importante de esta lección es lo que **no** hace: no guarda ningún pez. Un
banco aparece y desaparece con el cuadrado vivo, y se muda cuando lo pescas; si
cada pez fuese un nodo, habría que crearlo, moverlo y borrarlo en cada uno de
esos momentos. En su lugar, dónde está cada pez se *calcula* a partir de la
hora y de la posición del banco, igual que el mundo entero se calcula a partir
de la celda (lección 2): el pez número `i` del banco está en un punto de una
elipse que gira con el tiempo, y el banco salta si «le toca» en su turno de
unos siete segundos, según un `hash` de su posición y del número de turno.
Pintar dos veces el mismo instante da el mismo dibujo, y no hay nada que
olvidar.

Crea `scripts/school.gd`. Es un `RefCounted` con funciones `static`: no es un
nodo, es la forma de pintar los peces de un banco, y `Shoals` le presta su
lienzo.

<!-- código: scripts/school.gd -->
**`scripts/school.gd`**

```gdscript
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
```
<!-- /código -->

Fíjate en tres cosas:

- `_circling` da la posición **y la dirección** de cada sombra: la derivada del
  punto en la elipse. `_shadow` la usa para orientar el cuerpo y la cola.
- `_leap` usa `fmod` para saber cuánto va del turno actual. Los dos salpicones
  son el de `Puff.SPLASH`, el mismo de cuando el sedal entra en el agua, pero
  pintados aquí con `Puff.draw_frame` en vez de como nodos.
- `_lured` es el pez que va al corcho: sigue dando vueltas mientras el corcho
  vuela (`Player.cast_time`), nada hasta él con `smoothstep`, se queda
  mordisqueando, y si el anzuelo sale vacío huye y se desvanece.

## Los bancos

`Shoals` ya pinta las burbujas de todos los bancos; ahora también llama a
`School.draw` y guarda el único estado que hay: el pez que acude al corcho
(`_lure`). `lure` lo pone, `scare` lo hace huir, y `show_spots` lo olvida si
su banco ya no está.

<!-- código: scripts/shoals.gd -->
**`scripts/shoals.gd`** (cambios)

```gdscript
var _reach: Array[Vector2] = []
## The fish swimming to your float, if a line is out: see `School.draw`.
var _lure := {}


func show_spots(spots: Array) -> void:
	_spots.assign(spots)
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


func _draw() -> void:
	var breath := 0.6 + 0.4 * sin(_time * 4.0)
	for at: Vector2 in _reach:
		_ring(at + Vector2(0.0, 4.0), Color(RING_TONE, 0.85 * breath))
	School.draw(self, _spots, _time, _lure)
	for i in _spots.size():
		# Staggered by shoal so the whole river does not bubble in time.
		var frame := int(_time * FPS + i * 3.7) % Puff.FRAMES
		Puff.draw_frame(self, Puff.BUBBLES, frame,
			_spots[i] + Vector2(0.0, Puff.BASE * 0.5))
```
<!-- /código -->

## La caña

La espera es ahora más larga (tres vueltas en vez de dos) y, al acabar,
**mantiene** el último fotograma un momento (`holds`): es el rato en que el pez
sube por el sedal. `action_hit` sigue saliendo justo al final de la espera,
antes de esa pausa, así que es el momento de la picada. `reel` le dice a la
caña cómo ha ido, y `cast_time` es lo que dura un lance, para que el pez sepa
cuándo ha caído el corcho sin tener otro número que pueda no coincidir.

<!-- código: scripts/player.gd -->
**`scripts/player.gd`** (cambios)

```gdscript
## Everything an action differs in.
##
## `fps` is how fast it plays, `from` the first frame of its row that is played,
## `loops` how many times those frames repeat, `holds` how long the last frame
## stays up after that, `lands` which frame is the one that counts, and `then`
## what it runs into when it is over.
##
## `lands` was the same for every blow when every row was four frames - the
## third. PixelLab's are nine and each one is paced its own way: the fists are
## up by the third frame and come down on the sixth, the axe is lifted for five and
## bites on the seventh, the pick on the fifth. So it is a column, read off the frames, and it is
## the frame the hands or the blade **arrive** rather than the one they start
## down on, because that is the frame the chip should fly off.
##
## `loops` and `holds` are the difference between a row that is a cycle and a row
## that is a story, and getting them the wrong way round shows immediately. The
## wait for a bite is him standing with the rod out, so it repeats - from the
## fourth frame, because the first three are him lifting the rod into place, and
## repeating those would have him put it down and pick it up again; and it holds
## its last frame after the bite, while the fish comes up on the line. Lying down to
## sleep is nine frames of *going* to sleep, played once, and then the last one,
## a man asleep, held.
##
## A `lands` of `FRAMES`, one past the last, is "when it is over": the three slow
## ones count at the end, not in the middle.
##
## `then` is what turns a cast into a cast followed by a wait - one action as far
## as everything else is concerned, because exactly one `action_hit` still comes
## out of it.
##
## Three columns only the waking needs, and so optional: `plays` is another
## action's rows to borrow, `backwards` runs them from the last frame to the first,
## and `lead` holds that first frame before anything moves. Waking up is lying
## down to sleep in reverse, from a man asleep to a man standing, and the
## sleeping lasts a moment first, so you see him lying there before he stirs.
const ACTIONS := {
	SWING: {"fps": 16.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": 5, "then": -1},
	PICK: {"fps": 14.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": 5, "then": -1},
	PLANT: {"fps": 14.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": 5, "then": -1},
	CHOP: {"fps": 16.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": 6, "then": -1},
	MINE: {"fps": 16.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": 4, "then": -1},
	CAST: {"fps": 12.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": FRAMES, "then": WAIT},
	REST: {"fps": 6.0, "from": 0, "loops": 1, "holds": 6,
		"lands": FRAMES, "then": -1},
	WAIT: {"fps": 6.0, "from": 3, "loops": 3, "holds": 4,
		"lands": FRAMES, "then": -1},
	TILL: {"fps": 14.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": 5, "then": -1},
	STRAIN: {"fps": 10.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": FRAMES, "then": -1},
	GIVE: {"fps": 10.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": 4, "then": -1},
	THROW: {"fps": 14.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": 6, "then": -1},
	WAKE: {"fps": 6.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": FRAMES, "then": -1, "plays": REST, "backwards": true, "lead": 9},
}


func fish_at(point: Vector2) -> void:
	...


## How the wait for a bite ended, told when it does (`action_hit`): a fish on
## the line comes up out of the water on it, an empty hook just goes slack. The
## wait `holds` its last frame for as long as that takes to see.
func reel(caught: bool) -> void:
	_rod.reel(caught)


## How long a cast takes, from the key to the float on the water.
static func cast_time() -> float:
	return float(FRAMES) / ACTIONS[CAST]["fps"]
```
<!-- /código -->

La caña (`rod.gd`) cuenta cuánto lleva el corcho en el agua (`_wet`) y, a los
tiempos de `NIBBLES`, lo hunde dos píxeles y deja un anillo (`_ripple`). Cuando
`reel` dice que hay pez, la punta se dobla hacia atrás, el sedal se tensa y el
pez de `School.draw_fish` sube en arco hasta sus manos, coleteando. Sin pez, el
corcho salta un poco y el sedal cuelga el doble.

<!-- código: scripts/rod.gd -->
**`scripts/rod.gd`**

```gdscript
class_name Rod
extends Node2D

## The fishing rod, the line and the float, drawn rather than imported.
##
## PixelLab was asked three times for a caveman holding one rod and drew two, or
## one with stray threads, or one from the front and none from behind - a long
## thin stick is the thing it draws worst. And a drawn rod could never have done
## the other half of the job anyway: the line has to end on the water you cast
## at, which moves with you and is not in any picture. So the sheet holds a man
## gripping nothing, and this puts the stick in his fists.
##
## `Player` drives it: where the fists are, how far through the cast he is,
## where the float lands, and how the wait ended (`reel`). It knows nothing
## about fish but what the float shows: the nibbles before a bite, and the one
## on the end of the line coming up out of the water.

## Where his fists are in the gripping pose, from his feet, one per heading in
## `Player`'s clockwise order. Read off the `grip_wait` frames by eye: the hands
## move a pixel or two as he breathes, which a rod held in them hides.
const HANDS := [Vector2(9, -20), Vector2(-1, -12), Vector2(0, -19), Vector2(-14, -21),
	Vector2(-10, -18), Vector2(-15, -23), Vector2(0, -20), Vector2(14, -24)]

## The three that face away from the camera, where the rod is in front of him
## and so behind him on screen.
const AWAY := [Player.NORTH_WEST, Player.NORTH, Player.NORTH_EAST]

const LENGTH := 24.0
## How much the line hangs between the tip and the float, in pixels at its middle.
const SAG := 5.0
## How far through the cast the line leaves the tip: before this he is still
## swinging the rod forward and there is nothing to throw yet.
const LET_GO := 0.55

const WOOD := Color(0.62, 0.42, 0.22)
const WOOD_EDGE := Color(0.18, 0.10, 0.05)
const LINE := Color(0.92, 0.92, 0.86, 0.75)
const FLOAT_TOP := Color(0.90, 0.22, 0.18)
const FLOAT_BOTTOM := Color(0.96, 0.94, 0.88)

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
## Where the float goes, relative to his feet.
var target := Vector2.ZERO
## 0 with the rod over his shoulder, 1 with it out and the float on the water.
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


func _process(delta: float) -> void:
	if visible:
		_time += delta
		if cast >= 1.0:
			_wet += delta
		if _reeled >= 0.0:
			_reeled += delta
		queue_redraw()


func _draw() -> void:
	var hand: Vector2 = HANDS[heading]
	var toward := (target - hand).normalized()
	if toward == Vector2.ZERO:
		toward = Vector2.DOWN
	var up := Vector2.UP
	# Out over the water and a little up, and back over his shoulder at the start
	# of the cast: one angle swung into the other.
	var out := (toward + up * 0.6).normalized()
	var back := (-toward * 0.5 + up).normalized()
	var swing := clampf(cast / LET_GO, 0.0, 1.0)
	var aim := back.slerp(out, swing * swing)
	# A fish on: the rod jerks up and back, bent with the weight, as it comes in.
	var hooked := _caught and _reeled >= 0.0
	if hooked:
		aim = aim.slerp(back, 0.45 * sin(minf(_reeled / REEL, 1.0) * PI * 0.5))
	var tip := (hand + aim * LENGTH).round()

	draw_line(hand, tip, WOOD_EDGE, 3.0)
	draw_line(hand, tip, WOOD, 1.0)

	if cast <= LET_GO:
		return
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


## The line from the tip to the float, hanging: a curve through a point `sag`
## below the middle, in short straight pieces.
func _line(from: Vector2, to: Vector2, sag: float) -> void:
	var middle := (from + to) * 0.5 + Vector2(0.0, sag)
	var points := PackedVector2Array()
	for i in 9:
		var t := i / 8.0
		points.append(from.lerp(middle, t).lerp(middle.lerp(to, t), t).round())
	draw_polyline(points, LINE, 1.0)
```
<!-- /código -->

## Juntarlo todo

En `_cast`, el pez acude al lanzar, y al picar se le cuenta a la caña y, si
falla, al banco:

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
## Casts a line, if there is anything down there to cast at. Bare water is refused
## before a thing is spent, the same way a stripped bush is free to poke at: the
## ripples already said where the fish are, so this is a mistake the game can
## simply decline. It still flashes, or a refusal and a dead key would look
## identical.
##
## Unlike everything else that costs energy, a cast that *is* allowed can still
## come back with nothing - and that miss has to say something too, for the same
## reason. It says it later than it used to: the cast now runs into the wait for a
## bite, so the answer arrives when the rod twitches rather than the instant the
## line hits the water.
func _cast(cell: Vector2i) -> void:
	var shoal := _shoal_by(cell)
	if shoal == NO_SHOAL:
		_hud.deny_catch()
		return
	# Towards the fish before anything else: a cast thrown over your shoulder at
	# water behind you is a cast nobody would make.
	_player.face(Vector2(shoal - cell))
	_player.fish_at(Grid.cell_to_world(shoal))
	if _full(&"fish"):
		return
	if not _has_energy(CAST_ENERGY) \
			or not _player.act(Toolkit.KINDS[Toolkit.ROD]["acts"]):
		return
	_spend(CAST_ENERGY)
	_wear(Toolkit.ROD)
	_sound.play(&"lanzar")
	# One of the shoal's fish comes over to the float once it is down.
	_shoals.lure(Grid.cell_to_world(shoal))

	await _player.action_hit

	var splash := Puff.of(Puff.SPLASH)
	splash.position = Grid.cell_to_world(shoal) + Vector2(0.0, Puff.BASE * 0.5)
	_entities.add_child(splash)
	if randi() % 100 < CATCH_CHANCE:
		_sound.play(&"pica")
		_player.reel(true)
		_on_gathered(&"fish", Toolkit.MASTER_CATCH if _bag.masters.has(Toolkit.ROD) else 1)
		# Those fish are caught or scared off: the shoal moves along the water.
		_move_shoal(shoal)
		_streamer.reshoal(_live())
		_reach_key = []
	else:
		_player.reel(false)
		_shoals.scare()
		_hud.deny_catch()
```
<!-- /código -->

## Pruébalo

Pulsa **F5** y acércate al estanque al suroeste de la plaza. Bajo las burbujas
verás sombras dando vueltas, y si esperas unos segundos, un pez saltará fuera
del agua y volverá a caer. Con la caña en la mano, lanza: una sombra se acerca
al corcho, el corcho da tres picadas, y si pica, el pez sale del agua colgado
del sedal.
