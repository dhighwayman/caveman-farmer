# 6. El reloj

Al terminar esta lección el día pasará: ocho momentos de dos minutos, del amanecer
a la madrugada, que tiñen el mundo de naranja, de blanco o de azul de luna, y
cuentan los días. En la esquina superior derecha de la pantalla habrá un reloj con
un anillo de ocho piedras, el sol o la luna en medio, el número del día y el
nombre del momento.

## Ocho momentos

Crea `scripts/clock.gd`:

<!-- código: scripts/clock.gd -->
**`scripts/clock.gd`**

```gdscript
class_name Clock
extends CanvasModulate

## The day, as eight moments of two minutes each.
##
## It *is* a CanvasModulate rather than owning one: tinting the world is most of
## what a clock does in a game with no sky. A CanvasModulate only stains the
## canvas it belongs to, so sitting in the world layer it leaves the HUD and the
## quit dialog alone - they stay readable at midnight without any extra work.

signal phase_changed(phase: int)
signal day_changed(day: int)

const SECONDS_PER_PHASE := 120.0

## A whole day, in the same seconds. What "it grows back tomorrow" is measured in.
const DAY := SECONDS_PER_PHASE * 8

## Every moment of the day: what to call it, what the world looks like then, and
## whether the sky has a moon in it.
##
## The night tints are dim but blue-shifted rather than merely dark - the blue
## channel stays about twice the red - which reads as moonlight instead of as a
## screen someone turned down. Midnight sits at a quarter of noon's brightness:
## unmistakably night, but you can still see what you are chopping.
const PHASES := [
	{"name": "Amanecer", "tint": Color(1.00, 0.84, 0.74), "night": false},
	{"name": "Mediodía", "tint": Color(1.00, 1.00, 1.00), "night": false},
	{"name": "Tarde", "tint": Color(1.00, 0.97, 0.90), "night": false},
	{"name": "Atardecer", "tint": Color(1.00, 0.76, 0.58), "night": false},
	{"name": "Anochecer", "tint": Color(0.58, 0.50, 0.62), "night": true},
	{"name": "Noche", "tint": Color(0.30, 0.34, 0.56), "night": true},
	{"name": "Medianoche", "tint": Color(0.20, 0.24, 0.46), "night": true},
	{"name": "Madrugada", "tint": Color(0.33, 0.37, 0.56), "night": true},
]

## The tint the world is under right now, for whatever has to stay out of it:
## a balloon over somebody's head is read, not lit (`Speech`).
static var tint := Color.WHITE

var _phase := 0
var _elapsed := 0.0
var _day := 1


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= SECONDS_PER_PHASE:
		_elapsed -= SECONDS_PER_PHASE
		_advance()

	# Slide towards the next moment's colour instead of cutting to it. Two
	# minutes is long enough that a jump would read as a bug, and the slide is
	# what makes dusk feel like dusk falling.
	var next := (_phase + 1) % PHASES.size()
	color = PHASES[_phase]["tint"].lerp(PHASES[next]["tint"],
		_elapsed / SECONDS_PER_PHASE)
	tint = color


## Announces the current state to whoever has just connected. A child's `_ready`
## runs *before* its parent's, so emitting from `_ready` would shout the first
## moment of the first day into an empty room.
func announce() -> void:
	phase_changed.emit(_phase)
	day_changed.emit(_day)


## Sleeps the night off: jumps to the next dawn and says so.
##
## Always a day later, even if you lie down at dawn — you slept, and a night that
## did not pass would make "wake up" a lie. It emits the same two signals
## `_advance` does, so nothing downstream has to know a night was skipped rather
## than lived through.
func skip_to_dawn() -> void:
	_phase = 0
	_elapsed = 0.0
	_day += 1
	color = PHASES[_phase]["tint"]
	phase_changed.emit(_phase)
	day_changed.emit(_day)


## How long the world has been going, in seconds of the day rather than of the
## wall clock: a night slept through counts as the night it skipped, which is
## what something that grows back by tomorrow has to be measured against. A timer
## would not know you had slept.
func now() -> float:
	return ((_day - 1) * PHASES.size() + _phase) * SECONDS_PER_PHASE + _elapsed


## Where in the days it is, for a saved game.
func moment() -> Array:
	return [_day, _phase, _elapsed]


## Puts the clock back where a saved game left it, and says so to whoever is
## listening, the way `skip_to_dawn` does.
func resume(day: int, phase: int, elapsed: float) -> void:
	_day = day
	_phase = phase
	_elapsed = elapsed
	color = PHASES[_phase]["tint"]
	announce()


func _advance() -> void:
	_phase = (_phase + 1) % PHASES.size()
	# The day turns over before anybody hears about the phase, or a listener
	# asking `now()` at dawn would be told it was still the dawn before.
	if _phase == 0:
		_day += 1
	phase_changed.emit(_phase)
	if _phase == 0:
		day_changed.emit(_day)
```
<!-- /código -->

`Clock` **es** un `CanvasModulate`, no tiene uno. Un `CanvasModulate` multiplica el
color de todo lo que se dibuja en su lienzo, y teñir el mundo es casi todo lo que
hace un reloj en un juego sin cielo. Como sólo afecta a su propio lienzo, lo que
vaya en otra capa (el HUD, más adelante los menús) se queda sin teñir y se lee bien
a medianoche sin hacer nada.

`PHASES` es otra tabla: cada momento del día es una fila con su nombre, su tinte y
si es de noche. Los tintes de noche no son sólo oscuros: el azul se queda en torno
al doble del rojo, y eso se lee como luz de luna y no como una pantalla con el
brillo bajado. La medianoche está a un cuarto del brillo del mediodía: es de noche
sin duda, pero se ve lo que haces.

En `_process`, el tiempo avanza y, cuando pasan `SECONDS_PER_PHASE` segundos,
`_advance` pasa al siguiente momento y emite `phase_changed` (y `day_changed` al
llegar al amanecer, después de sumar el día, para que quien pregunte la hora al
recibir la señal no oiga que todavía es el amanecer de ayer). El color no salta:
se desliza hacia el del momento siguiente durante los dos minutos, que es lo que
hace que el anochecer se vea caer.

`announce` existe por un detalle del orden de arranque de Godot: el `_ready` de un
hijo se ejecuta **antes** que el de su padre. Si el reloj emitiera sus señales en
su propio `_ready`, nadie estaría conectado aún para oírlas. Así que `main.gd`
conecta primero y luego le pide que lo anuncie.

El resto (`skip_to_dawn`, `now`, `moment`, `resume` y la variable estática `tint`)
no se usa todavía: sirven para dormir, para que los cultivos crezcan en días de
juego y para la partida guardada.

## El reloj en pantalla

La esfera se dibuja, no es un sprite. Son ocho cuadrados y dos círculos, y un
script que los dibuja recorriendo `Clock.PHASES` no puede desfasarse de la tabla
como lo haría una imagen hecha a mano. Crea `scripts/clock_dial.gd`:

<!-- código: scripts/clock_dial.gd -->
**`scripts/clock_dial.gd`**

```gdscript
extends Control

## The eight moments drawn as a ring of stones, with the sun or the moon inside.
##
## Drawn rather than a sprite, for the same reason the energy bar is: it is
## eight squares and two circles, and a script that draws them cannot go out of
## step with `Clock.PHASES` the way a hand-made image would.

const RADIUS := 13.0
const PIP := 3.0
const PIP_NOW := 5.0
const DISC := 5.0

const STONE := Color(0.36, 0.31, 0.25)
const STONE_NOW := Color(1.00, 0.93, 0.72)
const SUN := Color(1.00, 0.83, 0.32)
const MOON := Color(0.84, 0.88, 1.00)
const MOON_DARK := Color(0.33, 0.36, 0.52)

var _phase := 0
var _night := false


func show_phase(phase: int, night: bool) -> void:
	_phase = phase
	_night = night
	queue_redraw()


func _draw() -> void:
	var middle := (size * 0.5).round()

	for i in Clock.PHASES.size():
		# Start at the top and run clockwise, so the ring reads like a dial.
		var angle := TAU * i / Clock.PHASES.size() - PI * 0.5
		var side := PIP_NOW if i == _phase else PIP
		var at := middle + Vector2(cos(angle), sin(angle)) * RADIUS
		# Round to whole pixels, or a 3-pixel stone lands on half a pixel and
		# comes out grey and four wide.
		draw_rect(Rect2((at - Vector2(side, side) * 0.5).round(), Vector2(side, side)),
			STONE_NOW if i == _phase else STONE)

	if _night:
		draw_circle(middle, DISC, MOON)
		# A darker disc, offset, leaves a lit crescent. Cheaper than a mask, and
		# it does not need to know what colour the panel behind it is.
		draw_circle(middle + Vector2(2.0, -1.0), DISC - 1.0, MOON_DARK)
	else:
		draw_circle(middle, DISC, SUN)
		for i in 4:
			var angle := TAU * i / 4.0 + PI * 0.25
			var dir := Vector2(cos(angle), sin(angle))
			draw_line((middle + dir * 7.0).round(), (middle + dir * 9.0).round(),
				SUN, 1.0)
```
<!-- /código -->

Las piedras empiezan arriba y siguen en el sentido de las agujas, la del momento
actual más grande y clara. Las posiciones se redondean a píxeles enteros: una
piedra de 3 píxeles sobre medio píxel sale gris y de cuatro de ancho. La luna
creciente es un disco claro tapado por otro más oscuro desplazado, más barato que
una máscara.

Y `scripts/hud.gd`, que recibe lo que le dicen y lo pone en las etiquetas (la
cabecera ya habla de cosas que llegarán, como los materiales y la bolsa):

<!-- código: scripts/hud.gd -->
**`scripts/hud.gd`**

```gdscript
extends CanvasLayer

## Everything drawn over the world: what you have, what you carry, what you have
## left in you, where the day is, and what is in your hands.
##
## Two counts of each material, because there are two answers, and they are two
## rows in the corner, each behind the picture of where it is: the bag
## (`Bubble.GLYPHS`' `bag`), what is on his back out of how much he can carry,
## which decides whether he can pick up one more; and the stores (`store`), what
## is put by in the buildings, a material at a time as its store is built. A
## price is paid out of both. They used to be the sum of the two in the corner
## and the bag over the quick bar, which said "you have twelve" and "you have
## three" about the same logs, and left you to work out where the other nine were.


@onready var _dial: Control = $Clock/Box/Dial
@onready var _day: Label = $Clock/Box/Text/Day
@onready var _moment: Label = $Clock/Box/Text/Moment

func show_phase(phase: int) -> void:
	_moment.text = Clock.PHASES[phase]["name"]
	_dial.show_phase(phase, Clock.PHASES[phase]["night"])


func show_day(day: int) -> void:
	_day.text = "Día %d" % day
```
<!-- /código -->

Ahora la escena del HUD. **Escena → Nueva escena**:

1. Raíz: un `CanvasLayer` llamado `HUD`, con `scripts/hud.gd`. Una `CanvasLayer`
   dibuja encima del mundo y no se mueve con la cámara, y como es otro lienzo, el
   tinte del reloj no le afecta.
2. Hijo `PanelContainer` llamado `Clock`. En la barra de la vista 2D elige el
   preajuste de anclaje **Arriba a la derecha**, y en el inspector pon los
   **Offsets** como en el bloque de abajo (4 píxeles de separación del borde) y
   **Grow Direction → Horizontal** en `Begin`, para que crezca hacia la izquierda.
3. Dentro, un `HBoxContainer` llamado `Box` con **Separation** `6`.
4. Dentro de `Box`, un `Control` llamado `Dial` con **Custom Minimum Size**
   `(32, 32)` y `scripts/clock_dial.gd`, y un `VBoxContainer` llamado `Text` con
   **Separation** `2` y **Alignment** `Center`.
5. Dentro de `Text`, dos `Label`: `Day` con el texto `Día 1` y `Moment` con
   `Amanecer`.

Guárdala como `scenes/hud.tscn`:

<!-- código: scenes/hud.tscn -->
**`scenes/hud.tscn`**

```ini
[gd_scene load_steps=3 format=3]

[ext_resource type="Script" path="res://scripts/hud.gd" id="1_hud"]
[ext_resource type="Script" path="res://scripts/clock_dial.gd" id="6_dial"]

[node name="HUD" type="CanvasLayer"]
script = ExtResource("1_hud")

[node name="Clock" type="PanelContainer" parent="."]
anchors_preset = 1
anchor_left = 1.0
anchor_right = 1.0
offset_left = -4.0
offset_top = 4.0
offset_right = -4.0
offset_bottom = 4.0
grow_horizontal = 0

[node name="Box" type="HBoxContainer" parent="Clock"]
layout_mode = 2
theme_override_constants/separation = 6

[node name="Dial" type="Control" parent="Clock/Box"]
custom_minimum_size = Vector2(32, 32)
layout_mode = 2
script = ExtResource("6_dial")

[node name="Text" type="VBoxContainer" parent="Clock/Box"]
layout_mode = 2
theme_override_constants/separation = 2
alignment = 1

[node name="Day" type="Label" parent="Clock/Box/Text"]
layout_mode = 2
text = "Día 1"

[node name="Moment" type="Label" parent="Clock/Box/Text"]
layout_mode = 2
text = "Amanecer"
```
<!-- /código -->

## Conectarlo

En `scenes/main.tscn`, añade dos nodos a `Main`:

- Un `CanvasModulate` llamado `Clock`, con `scripts/clock.gd`, el primero de los
  hijos.
- Una instancia de `scenes/hud.tscn` al final, después de `Entities`.

<!-- código: scenes/main.tscn -->
**`scenes/main.tscn`**

```ini
[gd_scene format=3 uid="uid://cunr3b5g8jare"]

[ext_resource type="Script" uid="uid://hexjxobnbboy" path="res://scripts/main.gd" id="1_main"]
[ext_resource type="PackedScene" path="res://scenes/player.tscn" id="3_player"]
[ext_resource type="PackedScene" path="res://scenes/hud.tscn" id="5_hud"]
[ext_resource type="Script" uid="uid://bg6t0pes637td" path="res://scripts/clock.gd" id="6_clock"]
[ext_resource type="Script" path="res://scripts/ground.gd" id="9_ground"]

[node name="Main" type="Node2D" unique_id=2028791780]
script = ExtResource("1_main")

[node name="Clock" type="CanvasModulate" parent="." unique_id=1399128379]
script = ExtResource("6_clock")

[node name="Ground" type="Node2D" parent="." unique_id=530614623]
script = ExtResource("9_ground")

[node name="Walls" type="StaticBody2D" parent="."]

[node name="Entities" type="Node2D" parent="." unique_id=1318997843]
y_sort_enabled = true

[node name="Player" parent="Entities" unique_id=1660768600 instance=ExtResource("3_player")]

[node name="HUD" parent="." unique_id=918535596 instance=ExtResource("5_hud")]
```
<!-- /código -->

En `scripts/main.gd`, las referencias a los dos nodos y el día actual:

<!-- código: scripts/main.gd _hud _clock _day -->
**`scripts/main.gd`** (cambios)

```gdscript
@onready var _walls: StaticBody2D = $Walls
@onready var _hud: CanvasLayer = $HUD
@onready var _clock: Clock = $Clock
```

**`scripts/main.gd`** (cambios)

```gdscript
var _streamer := Streamer.new()
var _day := 1
```
<!-- /código -->

`_ready` conecta las señales del reloj al HUD y luego le pide que se anuncie:

<!-- código: scripts/main.gd _ready -->
**`scripts/main.gd`** (cambios)

```gdscript
func _ready() -> void:
	_player.position = Grid.cell_to_world(World.START)
	_limit_camera()
	_streamer.entities = _entities
	_streamer.player = _player
	_streamer.walls = _walls
	add_child(_streamer)
	_clock.phase_changed.connect(_hud.show_phase)
	_clock.day_changed.connect(_on_day_changed)
	_clock.announce()
	_wake()
```
<!-- /código -->

Y el que recibe el cambio de día, al final del fichero. Su comentario habla de
energía y de dormir, que llegan en las lecciones 11 y 15; de momento sólo apunta
el día y se lo pasa al HUD.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
func _player_cell() -> Vector2i:
	...


# --------------------------------------------------------------------------
# What you carry and what you have made
# --------------------------------------------------------------------------

## A new day only turns the counter: energy comes back from sleeping, and where
## you sleep decides how much, because time passing is not rest.
func _on_day_changed(day: int) -> void:
	_day = day
	_hud.show_day(day)
```
<!-- /código -->

## Pruébalo

Pulsa **F5**. Arriba a la derecha aparece el reloj: «Día 1», «Amanecer», el sol en
medio y la primera piedra del anillo resaltada. El mundo tiene un tono anaranjado
que se va aclarando. Cada dos minutos cambia el momento y avanza la piedra; al
cabo de ocho minutos es de noche, el sol se cambia por la luna y el mundo se tiñe
de azul, pero el reloj se sigue leyendo igual de bien. A los dieciséis minutos
llega el «Día 2».

Para no esperar tanto, baja un rato `SECONDS_PER_PHASE` a `5.0`; acuérdate de
devolverlo a `120.0`.
