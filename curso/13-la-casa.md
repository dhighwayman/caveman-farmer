# 13. La casa

Al terminar esta lección, en el claro hay una parcela marcada con cuatro
estacas: el sitio de la casa. Cuando te acercas, un bocadillo encima te dice con
dibujos lo que le falta a la siguiente etapa (tantas piedras y tantos troncos).
Con la tecla de acción (**E**) le entregas lo que lleves de eso en la bolsa, una
bolsa cada vez; cuando ya no le falta nada, la misma tecla gasta la energía y el cavernícola da la
vuelta a la casa trabajando en cada lado, y la etapa sube golpe a golpe: el
suelo, las paredes, el tejado. Acabada, sale humo y el tejado se vuelve
transparente cuando estás dentro.

También llegan los **pictogramas**: los dibujos con que se dice todo en este
juego, porque nadie tiene palabras todavía. El primero que se ve es el rayo que
ahora acompaña a la barra de energía.

## Los pictogramas

`assets/ui/glyphs.png` es una fila de dibujos de PixelLab, ocre y carbón como
pinturas de una cueva: casa, madera, piedra, hierba, parcela, flecha, más, las
herramientas, fuego, sueño, energía, lleno y cansado. Crea `scripts/bubble.gd`:
es el bocadillo de los pensamientos, que usarás en la lección siguiente, pero en
esta lección lo que importa son sus constantes. `SIGNS` es la imagen, `GLYPHS`
los nombres en el orden de las columnas (el número de un dibujo es su posición en
la lista), `GLYPH` el tamaño de cada uno y `ROCK` el color de la losa de roca
sobre la que se pintan.

<!-- código: scripts/bubble.gd -->
**`scripts/bubble.gd`**

```gdscript
class_name Bubble
extends Control

## The thought bubble: a slab of rock with a row of pictures on it and three
## dots trailing down towards whoever is thinking it.
##
## Drawn, like the rest of the small interface: the slab has to be exactly as
## wide as the row it holds, and a panel that measures its own contents cannot be
## a stretched nine-patch without lying about one or the other.
##
## The control itself covers the whole screen and does its own centring inside
## `_draw`, which is why there is no layout here at all - a bubble that changes
## size every time it speaks would otherwise spend its life fighting a container.
##
## It arrives rather than appearing. `pop` runs from 0 to 1 while it does, and
## everything about the arrival is read off that one number: the box floats up
## the last few pixels from the caveman's side of the screen, the three dots come
## in one after the other from the bottom, and the frame flares pale and settles.
## Nothing here scales - the pop is whole pixels and colour only, because pixel
## art tweened through fractional scales goes to mush.

## How far below the top of the screen the box sits: clear of the top edge,
## and above the caveman, who is in the middle.
const FROM_TOP := 62.0

## The box around the pictures, and the dots under it.
const PAD := Vector2(9.0, 7.0)
const NOTCH := 3.0
const DOTS := 3
const DOT_STEP := 7.0

const BACK := Color(0.09, 0.08, 0.06, 0.90)
const FRAME := Color(0.72, 0.62, 0.44)

## What the frame flares to on the way in, and how far below its place the box
## starts. Five pixels is enough to read as movement.
const FLARE := Color(1.00, 0.93, 0.70)
const RISE := 5.0

## Pictures, because there are no words yet: what he works out - that he wants a
## roof, what it takes, where it goes - is thought in the drawings of his time: ochre and charcoal on a slab of rock, the way they were painted on cave
## walls. The drawings are PixelLab's (`assets/ui/glyphs.png`, through
## `pixellab.py objects`, one column each in `GLYPHS` order), drawn at their own
## size like every other picture in the game. `arrow` reads as "makes" and
## `plus` as "and".
const SIGNS := preload("res://assets/ui/glyphs.png")
const GLYPHS := [&"house", &"wood", &"stone", &"herb", &"plot", &"arrow", &"plus",
	&"axe", &"pick", &"hoe", &"rod", &"fire", &"sleep", &"energy", &"full", &"tired"]
const GLYPH := Vector2(28.0, 30.0)
const GLYPH_GAP := 6.0
const ROCK := Color(0.80, 0.71, 0.55, 0.96)

var _signs: Array = []

## How far into its arrival the bubble is: 0 the instant it is given something to
## say, 1 once it has settled. `thought.gd` tweens it.
var pop := 1.0:
	set(value):
		pop = value
		queue_redraw()


## Thinks a row of pictures: names from `GLYPHS`, left to right.
func show_signs(signs: Array) -> void:
	_signs = signs
	queue_redraw()


func _draw() -> void:
	if not _signs.is_empty():
		_draw_signs()


## A row of glyphs on a slab of rock, framed, with the dots under it.
func _draw_signs() -> void:
	var row := Vector2(_signs.size() * GLYPH.x + (_signs.size() - 1) * GLYPH_GAP, GLYPH.y)
	var box := Rect2(
		Vector2(roundf((size.x - row.x) * 0.5 - PAD.x),
			FROM_TOP + roundf((1.0 - pop) * RISE)),
		(row + PAD * 2.0).ceil())
	_panel(box, ROCK)
	var at := box.position + PAD
	for name: StringName in _signs:
		draw_texture_rect_region(SIGNS, Rect2(at, GLYPH),
			Rect2(Vector2(GLYPHS.find(name) * GLYPH.x, 0.0), GLYPH))
		at.x += GLYPH.x + GLYPH_GAP
	_dots(box, ROCK)


## The panel: a rectangle with its four corner pixels taken off. Rounding a
## corner at this scale is not a curve, it is a missing pixel, and drawing three
## rectangles instead of one is the cheapest way to say so.
func _panel(box: Rect2, back := BACK) -> void:
	var frame := FRAME.lerp(FLARE, 1.0 - pop)
	draw_rect(Rect2(box.position + Vector2(0.0, NOTCH),
		Vector2(box.size.x, box.size.y - NOTCH * 2.0)), back)
	draw_rect(Rect2(box.position + Vector2(NOTCH, 0.0),
		Vector2(box.size.x - NOTCH * 2.0, box.size.y)), back)
	# The frame, as four lines rather than an outlined rect, so it follows the
	# notches instead of squaring them off again.
	var left := box.position.x
	var right := box.end.x
	var top := box.position.y
	var bottom := box.end.y
	draw_line(Vector2(left + NOTCH, top), Vector2(right - NOTCH, top), frame, 1.0)
	draw_line(Vector2(left + NOTCH, bottom), Vector2(right - NOTCH, bottom),
		frame, 1.0)
	draw_line(Vector2(left, top + NOTCH), Vector2(left, bottom - NOTCH), frame, 1.0)
	draw_line(Vector2(right, top + NOTCH), Vector2(right, bottom - NOTCH),
		frame, 1.0)


## The three dots, getting smaller as they go down, so the bubble reads as
## thinking rather than as speech. They hang from the middle of the box, pointing
## at the caveman, who is always in the middle of the screen.
##
## On the way in they arrive from him upwards, the furthest one first, which is
## the order that reads as a thought travelling rather than as a panel switching
## on. `DOTS + 1` steps rather than `DOTS`, so the last dot lands before the pop
## is over instead of exactly on it.
func _dots(box: Rect2, back := BACK) -> void:
	for i in DOTS:
		if pop * (DOTS + 1) < DOTS - i:
			continue
		var radius := 3.0 - i * 0.7
		var at := Vector2(box.get_center().x - 14.0,
			box.end.y + 4.0 + i * DOT_STEP)
		draw_circle(at, radius + 1.0, FRAME.lerp(FLARE, 1.0 - pop))
		draw_circle(at, radius, back)
```
<!-- /código -->

El resto del fichero (`_draw_signs`, `_panel`, `_dots`) dibuja el bocadillo del
pensamiento; lo verás funcionar en la lección 14.

## El rayo de la barra

`scripts/energy_bar.gd` dibuja ahora a su izquierda el pictograma `energy`, y la
barra a su lado con su propia altura (`BAR`), centrada. Es el mismo rayo que
saldrá en los pensamientos sobre la fuerza: cuando él piense que dormir junto al
fuego la devuelve, esta barra es lo que se rellena. Sustituye el fichero entero:

<!-- código: scripts/energy_bar.gd -->
**`scripts/energy_bar.gd`**

```gdscript
class_name EnergyBar
extends Control

## How much work is left in you, as a bar that empties, behind the bolt the
## thoughts use for strength (`Bubble.GLYPHS`' `energy`): when he thinks that
## sleeping by the fire gives it back, this is the thing it gives back to.

const BORDER := Color(0.48, 0.40, 0.29)
const BACK := Color(0.16, 0.13, 0.10)
const FULL := Color(0.44, 0.76, 0.36)
const LOW := Color(0.82, 0.28, 0.24)

## Below this fraction the bar turns red, before you run out rather than after.
##
## `main.gd` reads it as the line where you are *tired*, rather than keeping a
## number of its own: a bar that goes red at one threshold while your legs give
## out at another would be a bar that lies.
const WARN := 0.35

## The bar's own height, centred beside the glyph, and the gap between them.
const BAR := 7.0
const GAP := 4.0

var _level := 1.0


func show_level(amount: int, most: int) -> void:
	_level = 0.0 if most <= 0 else clampf(float(amount) / most, 0.0, 1.0)
	queue_redraw()


## Flashes red for "not enough". Nothing else on screen can explain why the axe
## did not swing, so the bar has to.
func deny() -> void:
	var tween := create_tween()
	tween.tween_property(self, "modulate", Color.WHITE, 0.35).from(Color(2.0, 0.5, 0.5))


func _draw() -> void:
	var glyph := Bubble.GLYPH
	draw_texture_rect_region(Bubble.SIGNS, Rect2(Vector2(0.0, roundf((size.y - glyph.y) * 0.5)), glyph),
		Rect2(Vector2(Bubble.GLYPHS.find(&"energy") * glyph.x, 0.0), glyph))
	var bar := Rect2(glyph.x + GAP, roundf((size.y - BAR) * 0.5),
		size.x - glyph.x - GAP, BAR)
	draw_rect(bar, BACK)
	# Floor the width so a nearly-full bar never spills over its own border.
	var inner := bar.size - Vector2(2.0, 2.0)
	draw_rect(Rect2(bar.position + Vector2.ONE, Vector2(floorf(inner.x * _level), inner.y)),
		LOW if _level <= WARN else FULL)
	draw_rect(bar, BORDER, false, 1.0)
```
<!-- /código -->

En `scenes/hud.tscn`, el `Energy` pasa a tener *Custom Minimum Size* `(0, 30)`:
la altura de un pictograma, y sin anchura propia, porque ya la dan los contadores; y debajo de `Energy` hay un **`Label`** nuevo
llamado **`Short`**, invisible, con el color de fuente
`Color(1, 0.62, 0.5)` en *Theme Overrides → Colors → Font Color*. Es la línea que
dirá cuánto falta («Faltan 2 madera y 1 piedra»).

<!-- código: scenes/hud.tscn -->
**`scenes/hud.tscn`**

```ini
[gd_scene load_steps=8 format=3]

[ext_resource type="Script" path="res://scripts/hud.gd" id="1_hud"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_fish.png" id="8_fish"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_wood.png" id="2_wood"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_stone.png" id="3_stone"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_herb.png" id="4_herb"]
[ext_resource type="Script" path="res://scripts/energy_bar.gd" id="5_energy"]
[ext_resource type="Script" path="res://scripts/clock_dial.gd" id="6_dial"]

[node name="HUD" type="CanvasLayer"]
script = ExtResource("1_hud")

[node name="Panel" type="PanelContainer" parent="."]
offset_left = 4.0
offset_top = 4.0
offset_right = 4.0
offset_bottom = 4.0

[node name="Box" type="VBoxContainer" parent="Panel"]
layout_mode = 2
theme_override_constants/separation = 4

[node name="Counters" type="HBoxContainer" parent="Panel/Box"]
layout_mode = 2
theme_override_constants/separation = 10

[node name="Wood" type="HBoxContainer" parent="Panel/Box/Counters"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Counters/Wood"]
layout_mode = 2
texture = ExtResource("2_wood")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Counters/Wood"]
layout_mode = 2
text = "0"
vertical_alignment = 1

[node name="Stone" type="HBoxContainer" parent="Panel/Box/Counters"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Counters/Stone"]
layout_mode = 2
texture = ExtResource("3_stone")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Counters/Stone"]
layout_mode = 2
text = "0"
vertical_alignment = 1

[node name="Herb" type="HBoxContainer" parent="Panel/Box/Counters"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Counters/Herb"]
layout_mode = 2
texture = ExtResource("4_herb")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Counters/Herb"]
layout_mode = 2
text = "0"
vertical_alignment = 1

[node name="Fish" type="HBoxContainer" parent="Panel/Box/Counters"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Counters/Fish"]
layout_mode = 2
texture = ExtResource("8_fish")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Counters/Fish"]
layout_mode = 2
text = "0"
vertical_alignment = 1

[node name="Energy" type="Control" parent="Panel/Box"]
custom_minimum_size = Vector2(0, 30)
layout_mode = 2
script = ExtResource("5_energy")

[node name="Short" type="Label" parent="Panel/Box"]
visible = false
layout_mode = 2
theme_override_colors/font_color = Color(1, 0.62, 0.5, 1)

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

[node name="Hotbar" type="PanelContainer" parent="."]
anchors_preset = 7
anchor_left = 0.5
anchor_top = 1.0
anchor_right = 0.5
anchor_bottom = 1.0
offset_top = -4.0
offset_bottom = -4.0
grow_horizontal = 2
grow_vertical = 0

[node name="Rows" type="VBoxContainer" parent="Hotbar"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Bag" type="HBoxContainer" parent="Hotbar/Rows"]
layout_mode = 2
theme_override_constants/separation = 12
alignment = 1

[node name="Wood" type="HBoxContainer" parent="Hotbar/Rows/Bag"]
layout_mode = 2
theme_override_constants/separation = 2

[node name="Icon" type="TextureRect" parent="Hotbar/Rows/Bag/Wood"]
layout_mode = 2
texture = ExtResource("2_wood")
stretch_mode = 3

[node name="Count" type="Label" parent="Hotbar/Rows/Bag/Wood"]
layout_mode = 2
text = "0/10"
vertical_alignment = 1

[node name="Stone" type="HBoxContainer" parent="Hotbar/Rows/Bag"]
layout_mode = 2
theme_override_constants/separation = 2

[node name="Icon" type="TextureRect" parent="Hotbar/Rows/Bag/Stone"]
layout_mode = 2
texture = ExtResource("3_stone")
stretch_mode = 3

[node name="Count" type="Label" parent="Hotbar/Rows/Bag/Stone"]
layout_mode = 2
text = "0/10"
vertical_alignment = 1

[node name="Herb" type="HBoxContainer" parent="Hotbar/Rows/Bag"]
layout_mode = 2
theme_override_constants/separation = 2

[node name="Icon" type="TextureRect" parent="Hotbar/Rows/Bag/Herb"]
layout_mode = 2
texture = ExtResource("4_herb")
stretch_mode = 3

[node name="Count" type="Label" parent="Hotbar/Rows/Bag/Herb"]
layout_mode = 2
text = "0/10"
vertical_alignment = 1

[node name="Fish" type="HBoxContainer" parent="Hotbar/Rows/Bag"]
layout_mode = 2
theme_override_constants/separation = 2

[node name="Icon" type="TextureRect" parent="Hotbar/Rows/Bag/Fish"]
layout_mode = 2
texture = ExtResource("8_fish")
stretch_mode = 3

[node name="Count" type="Label" parent="Hotbar/Rows/Bag/Fish"]
layout_mode = 2
text = "0/10"
vertical_alignment = 1
```
<!-- /código -->

`deny_materials` en `scripts/hud.gd` es la negativa de los materiales: hace
destellar sólo los contadores que se han quedado cortos y escribe debajo cuánto
falta de cada uno, porque «no tienes bastante» te manda a buscar sin saber
cuánto. Sin lista de faltas (una negativa que no era de la bolsa) destellan
todos.

<!-- código: scripts/hud.gd -->
**`scripts/hud.gd`** (cambios)

```gdscript
const SHORT := Color(2.0, 0.6, 0.5)
## How long the line saying what is missing stays up, and how long it takes to go.
const SHORT_FOR := 2.6
const SHORT_FADE := 0.5


@onready var _bag := {
	...
@onready var _short: Label = $Panel/Box/Short


var _sound: Sound = null
var _short_tween: Tween


func deny_energy() -> void:
	...


## Flashes what a building stage wanted and did not get. The counters rather than
## the energy bar, because those are the numbers that were short - a refusal that
## points at the wrong thing is worse than a silent one.
##
## `missing` is `Bag.shortfall`: only those counters flash, and a line under
## them says how many more of each, because "not enough" sends you off to fetch
## you do not know how much. Empty is a refusal that was not about the bag at all
## (the wrong place for a fire, say), and then every counter flashes as before.
func deny_materials(missing := {}) -> void:
	if _sound:
		_sound.play(&"negar")
	for resource in _counts:
		if missing.is_empty() or missing.has(resource):
			_flash(_counts[resource], SHORT)
	if missing.is_empty():
		return
	_short.text = Bag.lacking(missing)
	_short.visible = true
	if _short_tween:
		_short_tween.kill()
	_short_tween = create_tween()
	_short_tween.tween_property(_short, "modulate:a", 1.0, 0.1).from(1.0)
	_short_tween.tween_interval(SHORT_FOR)
	_short_tween.tween_property(_short, "modulate:a", 0.0, SHORT_FADE)
	_short_tween.tween_callback(_short.hide)
```
<!-- /código -->

## Lo que dice un edificio

Crea `scripts/speech.gd`. Un `Speech` es un bocadillo **encima de quien habla**,
con un piquito hacia abajo, que se mueve con él porque es su hijo. Un pensamiento
(lección 14) es del cavernícola y va arriba de la pantalla; esto es de otro (un
aldeano, o aquí, un edificio que pide sus materiales).

<!-- código: scripts/speech.gd -->
**`scripts/speech.gd`**

```gdscript
class_name Speech
extends Node2D

## What somebody says to him, over their own head.
##
## Nobody here has words yet, so what people say is drawn: the same pictograms he
## thinks in (`Bubble.GLYPHS`, on the same slab of rock), in a balloon over the
## one saying them with a tail pointing down at them. A thought (`bubble.gd`) is
## his, so it sits at the top of the screen trailing dots down to him in the
## middle; this is somebody else's, so it hangs over *them*, wherever they are
## standing, and walks with them, being their child.
##
## A row can hold numbers as well as pictures: an int is drawn as "3x", the count
## of the picture after it (`Speech.signs`), painted like the pictures are.
##
## It is read, not lit: the world's tint (`Clock.tint`) is undone over it, so a
## building asking at dusk asks in the same pale rock as the thought at the top
## of the screen.
##
## `say` takes several lines - each a row of pictures - and shows them one after
## the other, each for as long as a row of pictures takes to read, which is how
## something longer than one idea stays a balloon and not a page.

signal finished

## How far over the feet the tail ends: just above a 48-pixel head. A building
## sets its own `above`, over its roof.
const ABOVE := 50.0
const PAD := Vector2(6.0, 5.0)
const TAIL := 5.0

## Like a thought: a little to notice it, a second a picture to read it.
const LINGER := 1.4
const PER_SIGN := 0.8
const FADE := 0.25

const FRAME := Color(0.20, 0.15, 0.10)

## The counts, painted the way the plus and the arrow are (colours read off
## `glyphs.png`) rather than written in the interface's font: "3x [wood]" is one
## row of cave painting, not a label beside a picture. Red ochre (`PAINT`), a
## duller rim just inside its top and left (`RIM`), a shadow just inside its
## bottom and right (`SHADE`), and a charcoal outline round it all (`EDGE`).
## Digits are three dabs by five. The "x" is seven by seven in finer dabs
## (`X_DAB`), because a diagonal of big square dabs is a row of dots: so it is
## nearly as tall as a digit and lighter, a sign between the number and the thing
## rather than one more digit, with `APART` more room before it.
const PAINT := Color("8c2c1d")
const RIM := Color("842d21")
const SHADE := Color("441c16")
const EDGE := Color("0b0302")
const DAB := 3.0
const X_DAB := 2.0
const KERN := 2.0
const APART := 4.0
const DIGITS := {
	"0": ["###", "#.#", "#.#", "#.#", "###"],
	"1": [".#.", "##.", ".#.", ".#.", "###"],
	"2": ["###", "..#", "###", "#..", "###"],
	"3": ["###", "..#", ".##", "..#", "###"],
	"4": ["#.#", "#.#", "###", "..#", "..#"],
	"5": ["###", "#..", "###", "..#", "###"],
	"6": ["###", "#..", "###", "#.#", "###"],
	"7": ["###", "..#", ".#.", ".#.", ".#."],
	"8": ["###", "#.#", "###", "#.#", "###"],
	"9": ["###", "#.#", "###", "..#", "###"],
	"x": ["##...##", "###.###", ".#####.", "..###..", ".#####.", "###.###", "##...##"],
}

## Character -> its painted picture, made the first time it is needed.
static var _painted := {}

var above := ABOVE
var _fade: Tween
var _signs: Array = []
var _run := 0


func _ready() -> void:
	# Over everything in the world, whatever the Y sort makes of the speaker.
	z_as_relative = false
	z_index = 100
	modulate.a = 0.0


func _process(_delta: float) -> void:
	var tint := Clock.tint
	self_modulate = Color(1.0 / maxf(tint.r, 0.01), 1.0 / maxf(tint.g, 0.01),
		1.0 / maxf(tint.b, 0.01))


## Materials as pictures: each kind once, with how many in front of it as a
## number and a multiplier (drawn as "12x", painted like the pictures), and `plus` between
## kinds. It used to be one picture per piece, so that nobody had to have
## invented numbers - which was true to the age and unreadable at twelve logs.
static func signs(amounts: Dictionary) -> Array:
	var row := []
	for resource: StringName in amounts:
		if not row.is_empty():
			row.append(&"plus")
		if amounts[resource] > 1:
			row.append(amounts[resource])
		row.append(resource)
	return row


## Says these rows of pictures, one after the other. Saying something new cuts
## off whatever was being said: the latest is the one that matters.
func say(lines: Array) -> void:
	_run += 1
	var run := _run
	for line: Array in lines:
		_signs = line
		queue_redraw()
		create_tween().tween_property(self, "modulate:a", 1.0, FADE)
		await get_tree().create_timer(LINGER + line.size() * PER_SIGN).timeout
		if run != _run:
			return
	var out := create_tween()
	out.tween_property(self, "modulate:a", 0.0, FADE)
	await out.finished
	if run == _run:
		_signs = []
		finished.emit()


## Keeps one row up until `release`, for something that goes on asking for as
## long as you are there - a building wanting its materials. A new row replaces
## the last one at once, with no fade, because it is the same request getting
## smaller.
func hold(line: Array) -> void:
	_run += 1
	_signs = line
	queue_redraw()
	if modulate.a < 1.0:
		_fade_to(1.0)


func release() -> void:
	if _signs.is_empty():
		return
	_run += 1
	var run := _run
	await _fade_to(0.0).finished
	if run == _run:
		_signs = []
		queue_redraw()


## One fade at a time: a new one stops the last, so asking again while the
## balloon is still going stops it going.
func _fade_to(alpha: float) -> Tween:
	if _fade:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(self, "modulate:a", alpha, FADE)
	return _fade


## Whether anything is being said right now.
func busy() -> bool:
	return not _signs.is_empty()


func _draw() -> void:
	if _signs.is_empty():
		return
	var glyph := Bubble.GLYPH
	var row := Vector2(-Bubble.GLYPH_GAP, glyph.y)
	for item: Variant in _signs:
		row.x += _width(item) + Bubble.GLYPH_GAP
	var box := Rect2(Vector2(-roundf(row.x * 0.5) - PAD.x,
		-above - TAIL - row.y - PAD.y * 2.0), row + PAD * 2.0)
	draw_rect(box.grow(1.0), FRAME)
	draw_rect(box, Bubble.ROCK)
	# The tail: a little triangle under the middle, pointing at the speaker.
	var foot := Vector2(0.0, box.end.y)
	draw_colored_polygon(PackedVector2Array([foot + Vector2(-TAIL, -1.0),
		foot + Vector2(TAIL, -1.0), foot + Vector2(0.0, TAIL)]), Bubble.ROCK)
	draw_line(foot + Vector2(-TAIL, 0.0), foot + Vector2(0.0, TAIL), FRAME)
	draw_line(foot + Vector2(TAIL, 0.0), foot + Vector2(0.0, TAIL), FRAME)
	var at := box.position + PAD
	for item: Variant in _signs:
		if item is int:
			_paint(_count(item), at)
		else:
			draw_texture_rect_region(Bubble.SIGNS, Rect2(at, glyph),
				Rect2(Vector2(Bubble.GLYPHS.find(item) * glyph.x, 0.0), glyph))
		at.x += _width(item) + Bubble.GLYPH_GAP


func _count(amount: int) -> String:
	return "%dx" % amount


## Paints a count from `at`, each character on the glyphs' middle line.
func _paint(text: String, at: Vector2) -> void:
	var x := at.x
	for letter in text:
		if letter == "x":
			x += APART
		var picture := _picture(letter)
		var top := at.y + roundf((Bubble.GLYPH.y - picture.get_height()) * 0.5)
		# The picture carries its one-pixel outline on every side.
		draw_texture(picture, Vector2(x - 1.0, top))
		x += _wide(letter) + KERN


## One character as a picture, pixel by pixel, because the rim and the shadow
## depend on which neighbours are paint - which is what makes a stroke read as
## daubed rather than stamped.
static func _picture(letter: String) -> Texture2D:
	if _painted.has(letter):
		return _painted[letter]
	var rows: Array = DIGITS[letter]
	var dab := int(X_DAB if letter == "x" else DAB)
	var inner := Vector2i(rows[0].length() * dab, rows.size() * dab)
	var image := Image.create_empty(inner.x + 2, inner.y + 2, false, Image.FORMAT_RGBA8)
	var paint := func(x: int, y: int) -> bool:
		return x >= 0 and y >= 0 and x < inner.x and y < inner.y \
			and rows[y / dab][x / dab] == "#"
	for y in range(-1, inner.y + 1):
		for x in range(-1, inner.x + 1):
			var colour := Color.TRANSPARENT
			if paint.call(x, y):
				if not paint.call(x + 1, y) or not paint.call(x, y + 1):
					colour = SHADE
				elif not paint.call(x - 1, y) or not paint.call(x, y - 1):
					colour = RIM
				else:
					colour = PAINT
			else:
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						if paint.call(x + dx, y + dy):
							colour = EDGE
			image.set_pixel(x + 1, y + 1, colour)
	_painted[letter] = ImageTexture.create_from_image(image)
	return _painted[letter]


## How wide an item of a row is: a glyph's cell, or the painted count.
func _width(item: Variant) -> float:
	if not item is int:
		return Bubble.GLYPH.x
	var width := -KERN
	for letter in _count(item):
		width += _wide(letter) + KERN + (APART if letter == "x" else 0.0)
	return width


static func _wide(letter: String) -> float:
	return DIGITS[letter][0].length() * (X_DAB if letter == "x" else DAB)
```
<!-- /código -->

- **`signs(amounts)`** convierte una lista de materiales en una fila de dibujos:
  cada material una vez, con delante cuántos si son más de uno, y `plus` entre
  uno y otro. Un número va como un entero en la fila.
- **Los números se pintan**, no se escriben con la fuente: `DIGITS` es cada cifra
  en una rejilla de tres por cinco manchas, y `_picture` la convierte en imagen
  píxel a píxel, con borde de carbón, un brillo arriba a la izquierda y una
  sombra abajo a la derecha, como los pictogramas. Así «3x [madera]» es una sola
  pintura y no una etiqueta al lado de un dibujo. La «x» es distinta: siete por
  siete manchas más finas (`X_DAB` en vez de `DAB`), porque una diagonal de
  manchas grandes y cuadradas se lee como una fila de puntos. Así sale casi tan
  alta como una cifra pero más ligera, un signo entre el número y la cosa y no
  una cifra más, y lleva `APART` píxeles de aire delante. `_wide` dice lo ancho
  que es cada carácter con su propio tamaño de mancha.
- **`say(lines)`** dice varias filas una tras otra, cada una el tiempo que tarda
  en leerse. **`hold(line)`** deja una fila puesta hasta `release()`: es lo que
  usa un edificio, que sigue pidiendo mientras estás cerca; una fila nueva
  sustituye a la anterior sin fundido, porque es la misma petición haciéndose más
  pequeña.
- **No se tiñe con la hora**: `_process` deshace el tinte del reloj
  (`Clock.tint`), para que al anochecer se lea igual que de día.

## La casa

Crea `scripts/house.gd`. Su cabecera cuenta la historia de cómo se dibujó, y ya
habla de la carpintería de Urko, que es otro edificio de la misma clase y llega
en la lección 21: por eso las diferencias entre edificios están en `KINDS`,
aunque de momento sólo tenga una fila, `HOME`.

<!-- código: scripts/house.gd -->
**`scripts/house.gd`**

```gdscript
class_name House
extends Node2D

## The shelter, put up in three goes: a stone floor, log walls, a thatch roof.
##
## Same shape as the props and the tools — the three stages are one behaviour with
## three sets of numbers, so `STAGES` is the whole design and how far down it you
## are is a single integer. Only a finished house is worth sleeping in, which is
## what makes the last stage feel like arriving somewhere.
##
## It used to be drawn - log walls rising up the screen from their ground lines, a
## thatch roof in courses, a ridge pole - because a hut is a box and a pitched
## roof and drawing it meant it would fit whatever `SIZE` was. PixelLab drew all
## three stages of it in the same three-quarter view the rest of the game is seen
## in, with more in them than the drawing ever had, and `SIZE` had been three since
## the day it was written. So the stages are pictures now, one per row of
## `house.png`, and the finished house has smoke coming out of it, which is the
## one thing that says somebody lives there. The house grew to five cells, and
## PixelLab drew it again, bigger - but at an angle, a diagonal house in a game
## seen from the front, so it filled the bottom of its square and left the back
## two rows empty. It is drawn a third time now, square on, as wide as its five
## cells and as tall as them, and its smoke is drawn here: PixelLab's came out
## as white sticks, so it is a few puffs that rise, drift and thin out, the way
## the fire's glow is.
##
## Its roof was a long ridge with tall plank gables at either end, which looked
## like one house cut out of a terrace. From the walls up it is drawn a fourth
## time, with a hipped roof - thatch down all four sides - and four walls of the
## same low height, so it stands on its own. Its door was then made big enough
## for him - in the finished picture by PixelLab, with the thatch lifted in an
## arch over it, and in the others by copying that door into them, because asked
## for separately each stage drew a door of its own width.
##
## And it goes up a picture at a time. It used to be the finished drawing cut
## off at a height, which put the top half of a door frame on bare earth; now
## every blow of the building puts up the next of `PICTURES`, each a PixelLab
## *state* of the finished house - asked for backwards, a piece taken away at a
## time, so they are all the same house on the same canvas.

## And there is more than one now. Urko's workshop goes up the same way, on the
## same five cells, a picture a blow - but it is a different building: an open
## shed on posts, then its thatch, then a bench, a sawhorse and a woodpile
## inside. So what differs between them is a row of `KINDS`, like everything
## else here, and the constants below are the house's row, kept by name because
## the house is what most of the game means by a house.

## How many cells on a side. Odd, so it can be centred on the cell you are
## standing on when you found it — you build the house around yourself. Five,
## where it was three: a house for a family in the middle of a clearing for a
## village, and big enough that walking round it to build it is a walk.
const SIZE := 5

const FLOOR := 0
const WALLS := 1
## Nothing left to build.
const DONE := 3

## What each stage takes out of your bag and out of you. The materials are the
## obvious ones — stones underfoot, logs standing up, straw overhead — which is
## what lets you read the costs without a legend, and the energy is priced so that
## no stage fits in a single tired afternoon.
##
## `acts` is the gesture he works it with and `chips` what flies off each time -
## stones are set down crouching, logs are knocked in with both fists, and thatch
## is bent over and tucked - so that walking round the plot raising a stage looks
## like the stage it is.
const STAGES := [
	{"name": "Suelo", "costs": {&"stone": 8, &"wood": 2}, "energy": 10,
		"acts": Player.PLANT, "chips": Puff.STONE},
	{"name": "Paredes", "costs": {&"wood": 14}, "energy": 14,
		"acts": Player.SWING, "chips": Puff.WOOD},
	{"name": "Tejado", "costs": {&"herb": 10, &"wood": 4}, "energy": 12,
		"acts": Player.PICK, "chips": Puff.LEAVES},
]

## Where the house actually stands, in pixels from its node: the floor and its
## stone footing, read off the pictures. Not the five-cell square. The house is
## drawn square on and seen from above at an angle, so its floor is the front
## three rows of the square and the roof rises over the two behind - the square
## is what it covers, this is what it stands on, and the walk round it and its
## walls are this.
const PLAN := Rect2(-77.0, -14.0, 155.0, 95.0)

## The room inside the walls, where a night counts as a night under a roof.
const INSIDE := Rect2(-60.0, 2.0, 120.0, 62.0)

## The bottoms of the walls, which is what stops you: the back, the two sides,
## and the front either side of the doorway. Only once the walls are up.
const WALLED_IN := [
	Rect2(-77.0, -14.0, 155.0, 16.0), Rect2(-77.0, -14.0, 17.0, 95.0),
	Rect2(60.0, -14.0, 18.0, 95.0), Rect2(-77.0, 64.0, 58.0, 17.0),
	Rect2(19.0, 64.0, 59.0, 17.0),
]

## Where he goes to work on it, in pixels from the node, in the order he goes:
## round `PLAN` clockwise from the front, half a step outside it, stopping to
## work at the middle of each side (`true`) and only passing the corners
## (`false`), so he walks round the house rather than through it. It used to be
## the five-cell square, a step outside, which had him working the back of the
## floor from two cells behind it.
const ROUND := [
	[Vector2(0, 99), true], [Vector2(-95, 99), false], [Vector2(-95, 33), true],
	[Vector2(-95, -32), false], [Vector2(0, -32), true], [Vector2(96, -32), false],
	[Vector2(96, 33), true], [Vector2(96, 99), false], [Vector2(0, 99), false],
]

## Every picture of it, left to right on one row of `house.png`, from PixelLab
## through `pixellab.py objects`, standing on their base `BASE` pixels down the
## cell. The base goes on the near edge of the plot, which is where the front of
## the house meets the ground.
##
## The first is the plot as it is before anything is paid for: earth marked out
## with a stake at each corner. Then four per stage, one for each blow of the
## walk round it (`ROUND`), the fourth being the stage done: the footing, a
## third of the floor, two thirds, the floor; posts, the walls a third up, two
## thirds, full height; the bare rafters, the eaves thatched, two thirds, the
## finished house.
const SHEET := preload("res://assets/house.png")
const PICTURES := 13
const BLOWS := 4
const BASE := 167.0
## The first picture with walls high enough to hide him behind them, and so the
## first that fades while he is inside.
const WALLED := 6

## Where the smoke comes out, from the top left of the picture: the middle of
## the ridge, read off the sheet by eye.
const CHIMNEY := Vector2(104.0, 5.0)
## How many puffs are in the air at once, how long each one lasts, how high it
## gets and how far the wind takes it.
const PUFFS := 4
const PUFF_LIFE := 3.2
const PUFF_RISE := 30.0
const PUFF_DRIFT := 9.0
const SMOKE := Color(0.86, 0.85, 0.82)

const HOME := 0

## Everything the buildings differ in. `stages` what each go costs, `sheet` the
## row of pictures (`pictures` of them, `blows` per stage, standing `base`
## pixels down the cell); `walled` the first picture he can hide behind, and
## `solid_after` the stage after which its walls stop you; `walls` those walls,
## `inside` the room; `chimney` where smoke comes out, or nowhere.
const KINDS := {
	HOME: {"name": "casa", "stages": STAGES, "sheet": SHEET, "pictures": PICTURES,
		"blows": BLOWS, "base": BASE, "walled": WALLED, "solid_after": WALLS,
		"walls": WALLED_IN, "inside": INSIDE, "chimney": CHIMNEY},
}

## How far over the top of the picture its balloon's tail ends, in pixels.
const ASK_ABOVE := -6.0
## And over the back of the plot, before there is a picture to go over.
const ASK_OVER_PLOT := 14.0
## How far from its floor he can be for it to ask, in pixels.
const NEAR := 72.0

## How much of the hut is left standing while you are inside it, so you can see
## yourself indoors, and how long it takes to get out of the way.
const ROOF_INSIDE := 0.25
const FADE := 0.18

## Which cell the house is centred on, and which of `KINDS` it is. Set both
## before adding the node to the tree.
var origin := Vector2i.ZERO
var kind := HOME

var _built := 0
## What has been handed over towards the next stage, by material. A building
## takes its materials as you bring them, a bagful at a time, so a stage can ask
## for more than a bag holds; it is built once nothing is missing.
var given := {}
## The balloon over it saying what it still wants, and what it said last.
var _asking: Speech
var _asked := {}
## How much of the next stage is up, while he is building it: 0 is none of it,
## and a quarter more with every blow.
var _rising := 0.0
## Whether the plot is asking to be built on: it pulses, the way a prop does
## when `E` is aimed at it, once you are carrying a floor's worth.
var _beckon: Tween
var _glow := Color.WHITE
## The walls' body, and whether it is held open while he builds: the walk round
## the house starts wherever he pressed the key, which may well be indoors.
var _body: StaticBody2D
var _open := false
var _time := 0.0
var _roof := 1.0
var _roof_wanted := 1.0
var _fade: Tween


## Every cell a house centred here would cover. Static because the check for
## whether there is room has to happen *before* there is a house to ask.
static func footprint(centre: Vector2i) -> Array:
	var cells := []
	var reach := SIZE / 2
	for y in range(-reach, reach + 1):
		for x in range(-reach, reach + 1):
			cells.append(centre + Vector2i(x, y))
	return cells


func _ready() -> void:
	# A plot with nothing on it but its stakes: the floor is the first thing
	# that is built, and it is built the way the other two are.
	set_process(false)
	_body = StaticBody2D.new()
	for wall: Rect2 in row()["walls"]:
		_body.add_child(Grid.box(wall))
	add_child(_body)
	_solidify()
	_asking = Speech.new()
	add_child(_asking)
	_place_asking()


## Its row of `KINDS`.
func row() -> Dictionary:
	return KINDS[kind]


## What each stage costs and how it is built.
func stages() -> Array:
	return row()["stages"]


## Whether the walls stop you: once they are up, and not while he is building.
func solid() -> bool:
	return _built > row()["solid_after"] and not _open


## Holds the walls open while he walks round building, or shuts them again.
func hold_open(open: bool) -> void:
	_open = open
	_solidify()


func _solidify() -> void:
	if not _body:
		return
	for hold: CollisionShape2D in _body.get_children():
		hold.set_deferred("disabled", not solid())


## Whether a point of the world is indoors.
func inside(at: Vector2) -> bool:
	return row()["inside"].has_point(at - position)


## Whether he is close enough for it to tell him what it wants - a few steps
## from where it stands - and so for the action key to give it to it. One
## question for both: when the key's reach was a step and the balloon's was a
## few, the balloon asked from where the key could not answer, and the stone
## stayed in the bag.
func near(at: Vector2) -> bool:
	return PLAN.grow(NEAR).has_point(at - position)


## Whether a cell is taken up by the house for someone walking round it: the
## cells whose middle is on its floor, once the walls are up.
func blocks(cell: Vector2i) -> bool:
	return solid() and PLAN.has_point(Grid.cell_to_world(cell) - position)


## Only for the smoke, so only once there is a roof for it to come out of.
func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


## What the next stage still wants: its costs, less what has been given. Empty
## when it has everything, and when there is no next stage.
func needs() -> Dictionary:
	if finished():
		return {}
	var out := {}
	var costs: Dictionary = stages()[next_stage()]["costs"]
	for resource: StringName in costs:
		var short: int = costs[resource] - given.get(resource, 0)
		if short > 0:
			out[resource] = short
	return out


## Takes `amount` of a material towards the next stage.
func give(resource: StringName, amount: int) -> void:
	if amount > 0:
		given[resource] = given.get(resource, 0) + amount


## Where the balloon hangs: over the stakes while it is a plot, whose picture
## is mostly empty sky, and over the roof once there is anything standing.
func _place_asking() -> void:
	if _built == 0:
		_asking.above = -PLAN.position.y + ASK_OVER_PLOT
	else:
		_asking.above = row()["base"] - SIZE * Grid.TILE_SIZE.y * 0.5 + ASK_ABOVE


## Says over itself what it still wants, or stops saying it. Pictures, like
## everybody: a count and a glyph a material, then the building it makes.
## Asked every frame, so it only speaks up when what it would say changes.
func ask(on: bool) -> void:
	var wanted := needs() if on else {}
	if wanted == _asked:
		return
	_asked = wanted
	if wanted.is_empty():
		_asking.release()
	else:
		_asking.hold(Speech.signs(wanted) + [&"arrow", &"house"])


## Which stage comes next, or `DONE`.
func next_stage() -> int:
	return _built if _built < stages().size() else DONE


func finished() -> bool:
	return _built >= stages().size()


## How many stages are up, for a saved game.
func built() -> int:
	return _built


func advance() -> void:
	_built += 1
	given = {}
	_place_asking()
	_rising = 0.0
	_solidify()
	set_process(finished() and row()["chimney"] != null)
	queue_redraw()


## Raises the stage being built to `part` of the way up, while he works on it.
func rise(part: float) -> void:
	_rising = part
	queue_redraw()


## Which picture is up: the plot, or how far the building has got, a picture a
## blow.
func picture() -> int:
	var blows: int = row()["blows"]
	return mini(_built * blows + roundi(_rising * blows), row()["pictures"] - 1)


## Makes the empty plot pulse, or stops it. Only ever the plot: once the floor
## is going in there is no doubt left about where the house is.
func beckon(on: bool) -> void:
	on = on and _built == 0 and _rising == 0.0
	if (_beckon != null) == on:
		return
	if _beckon:
		_beckon.kill()
		_beckon = null
		_set_glow(Color.WHITE)
		return
	_beckon = create_tween().set_loops()
	_beckon.tween_method(_set_glow, Color.WHITE, Harvestable.LIT, Harvestable.PULSE)
	_beckon.tween_method(_set_glow, Harvestable.LIT, Color.WHITE, Harvestable.PULSE)


func _set_glow(value: Color) -> void:
	_glow = value
	queue_redraw()


func covers(cell: Vector2i) -> bool:
	var away := cell - origin
	var reach := SIZE / 2
	return absi(away.x) <= reach and absi(away.y) <= reach


## Fades the roof while you are under it. Without this the house would be a place
## you can only be told you are inside of.
func show_inside(inside: bool) -> void:
	var wanted := ROOF_INSIDE if inside else 1.0
	if is_equal_approx(_roof_wanted, wanted):
		return
	_roof_wanted = wanted
	if _fade:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_method(_set_roof, _roof, wanted, FADE)


func _set_roof(value: float) -> void:
	_roof = value
	queue_redraw()


## The picture it is up to, faded while you are inside it once it has walls to
## hide you - a floor has nothing to see through.
func _draw() -> void:
	var sheet: Texture2D = row()["sheet"]
	var size := sheet.get_size() / Vector2(row()["pictures"], 1)
	var front := SIZE * Grid.TILE_SIZE.y * 0.5
	var at := Vector2(-size.x * 0.5, front - row()["base"])
	var shown := picture()
	var tone := Color(_glow, _roof if shown >= row()["walled"] else 1.0)
	draw_texture_rect_region(sheet, Rect2(at, size),
		Rect2(Vector2(shown, 0) * size, size), tone)
	if finished() and row()["chimney"] != null:
		_smoke(at + row()["chimney"])


## Puffs on a staggered loop: each one is born small at the chimney, swells,
## leans with the wind and fades, and the next one is already on its way. Whole
## pixels, like everything else drawn over the art.
func _smoke(from: Vector2) -> void:
	var tone := Color(SMOKE, SMOKE.a * _roof)
	for i in PUFFS:
		var age := fmod(_time / PUFF_LIFE + float(i) / PUFFS, 1.0)
		var where := from + Vector2(sin(age * 4.0 + i) * 2.0 + age * PUFF_DRIFT,
			-age * PUFF_RISE)
		draw_circle(where.round(), roundf(2.0 + age * 3.5),
			Color(tone, tone.a * 0.8 * (1.0 - age)))
```
<!-- /código -->

Las ideas que hay que entender:

- **`STAGES` es todo el diseño.** Tres etapas con una fila cada una: el suelo
  (8 piedras y 2 troncos), las paredes (14 troncos) y el tejado (10 de hierba y 4
  troncos), con la energía que cuestan, el gesto con que se trabajan (`acts`:
  agachado para poner piedras, a puñetazos para clavar troncos, doblado para
  meter la paja) y lo que salta en cada golpe (`chips`). Cuánto llevas construido
  es un solo entero, `_built`.
- **Las etapas piden más de lo que cabe en la bolsa** (14 troncos, con diez de
  máximo). Por eso el edificio guarda lo entregado en `given`, y `needs()` es lo
  que cuesta la etapa menos lo que ya tiene. Se construye cuando no le falta nada.
- **`ask(on)`** pone o quita el bocadillo con lo que falta, más la flecha y la
  casa: «tantas piedras y tantos troncos hacen la casa». Se llama cada fotograma,
  así que sólo habla cuando lo que diría cambia.
- **Trece dibujos** (`PICTURES`) en una fila de `assets/house.png`: la parcela con
  sus estacas, y luego cuatro por etapa, uno por golpe de la vuelta. Cada uno es
  un *estado* de PixelLab de la casa acabada, pedidos al revés, quitando una
  pieza cada vez, para que sean la misma casa en el mismo lienzo. `rise(part)`
  sube la etapa en curso y `picture()` dice qué dibujo toca.
- **`PLAN` es donde la casa se apoya de verdad**, no el cuadrado de 5x5 casillas
  que tapa: la casa se ve desde arriba en ángulo, así que el suelo son las tres
  filas de delante y el tejado se levanta sobre las dos de atrás. `ROUND` es la
  vuelta que da para construirla: medio paso por fuera de `PLAN`, parándose a
  trabajar en el centro de cada lado y sólo pasando por las esquinas.
- **Las paredes paran** cuando están levantadas: `WALLED_IN` son los pies de las
  paredes (detrás, los lados y el frente a cada lado de la puerta), en un
  `StaticBody2D`. Mientras construye se abren (`hold_open`), porque la vuelta
  puede empezar desde dentro.
- **`near(at)`** responde a dos preguntas a la vez: si está lo bastante cerca para
  que la casa le pida, y si la tecla de acción le llega. Cuando eran dos distancias distintas,
  la casa pedía desde donde la tecla no alcanzaba.
- **`beckon(on)`** hace latir la parcela vacía, con el mismo pulso que un objeto
  apuntado, mientras llevas algo que le sirve.
- **`show_inside`** desvanece el tejado y las paredes mientras estás dentro, y
  una casa acabada echa humo por la chimenea (`_smoke`): unas bocanadas dibujadas
  que suben, se ladean y se deshacen.

## Flores fuera

Una casa se dibuja desde su borde delantero hacia arriba y las flores le
asomarían por las paredes. En `scripts/ground.gd`, `cover(cells)` apunta casillas
cubiertas en `_covered` y `_show_flowers` ya no pone flores en ellas.

<!-- código: scripts/ground.gd -->
**`scripts/ground.gd`** (cambios)

```gdscript
## Cells something has been built over, where nothing may grow any more.
var _covered := {}  # Vector2i -> true
var _shown := Rect2i()


func _breeze(delta: float) -> void:
	...


## Keeps the flowers off cells something now stands on: the house, which is
## drawn from its front edge up and would have them poking out round its walls,
## and a fire, which would have one standing in its flames.
func cover(cells: Array) -> void:
	for cell in cells:
		_covered[cell] = true
		_pick(cell)
	queue_redraw()


## Brings the flowers in view into being and lets the ones out of view go.
func _show_flowers() -> void:
	if not flowers:
		return
	for cell: Vector2i in _blooms.keys():
		if not _shown.has_point(cell):
			_blooms[cell].queue_free()
			_blooms.erase(cell)
	for y in range(_shown.position.y, _shown.end.y):
		for x in range(_shown.position.x, _shown.end.x):
			var cell := Vector2i(x, y)
			if _blooms.has(cell) or _covered.has(cell):
				continue
			var frame: int = _adorns.get(cell, -2)
			if frame == -2:
				frame = World.adorn_at(cell)
				_adorns[cell] = frame
			if frame < 0:
				continue
			var bloom := Sprite2D.new()
			bloom.texture = World.DECOR
			bloom.hframes = World.DECOR_FRAMES
			bloom.vframes = int(World.DECOR.get_height() / World.DECOR_CELL.y)
			bloom.frame_coords = Vector2i(0, frame)
			# The node on its base, which is what it is sorted by: in the lower
			# half of the cell, and shoved about a little like the props, so a
			# meadow is not planted in rows.
			bloom.position = Grid.cell_to_world(cell) \
				+ (World.prop_offset(cell) * 0.5).round() + Vector2(0.0, 8.0)
			bloom.offset.y = World.DECOR_CELL.y * 0.5 - World.DECOR_BASE
			if World.roll(cell, 7727) < Bees.SHARE:
				var bees := Bees.new()
				bees.salt = World.roll(cell, 9091) / 100.0
				bees.count = 1 + World.roll(cell, 6133) % 2
				bloom.add_child(bees)
			flowers.add_child(bloom)
			_blooms[cell] = bloom
```
<!-- /código -->

## Andar solo

Construir es una vuelta que el juego da por ti. En `scripts/player.gd`,
`walk_to(point, hurry)` le manda a un punto: mientras `_goal` no es `NOWHERE`,
`_physics_process` le lleva en línea recta, ignorando las teclas y atravesando lo
que haya (una vuelta automática no puede quedarse atascada en un árbol), y al
llegar emite `arrived`. Lo hace al final del fotograma, para que quien espera
pueda empezar una acción enseguida. `hurry` acelera también el ciclo de andar,
así que los pies siguen pisando. Mientras anda solo, la tecla de acción no hace
nada.

<!-- código: scripts/player.gd -->
**`scripts/player.gd`** (cambios)

```gdscript
signal action_hit
## Emitted when a walk started by `walk_to` gets where it was going.
signal arrived


@onready var _act: Sprite2D = $Act

## Somewhere he is walking to by himself, or `NOWHERE`. While he is, the keys do
## nothing: building a house is a walk round it that the game takes for you.
const NOWHERE := Vector2.INF
var _goal := NOWHERE
## How much faster than his own pace he goes there.
var _hurry := 1.0


func _physics_process(delta: float) -> void:
	if _action != NONE:
		# Feet planted while working. An action you can stroll out of halfway
		# through does not read as effort.
		velocity = Vector2.ZERO
		move_and_slide()
		_animate_action(delta)
		return

	var input := Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down")
	).normalized()

	var pace := speed * (tired_pace if tired else 1.0)
	var got_there := false
	if _goal != NOWHERE:
		pace *= _hurry
		# Straight there, through whatever is in the way: the way round a house
		# is clear by the time there is a house, and a walk the game takes for
		# you must not be able to get stuck on a tree.
		var way := _goal - position
		if way.length() <= pace * delta:
			position = _goal
			_goal = NOWHERE
			input = Vector2.ZERO
			got_there = true
		else:
			input = way.normalized()
			position += input * pace * delta
	else:
		velocity = input * pace
		move_and_slide()

	if input != Vector2.ZERO:
		_want = heading_of(input)
	_turn(delta)

	if input == Vector2.ZERO:
		_walk_time = 0.0
		_last_step = -1
		_walk.frame = _walk_row() * _walk.hframes + STANDING
		_breath_time += delta
		# A whole pixel or none. At this scale half a pixel is not a smaller
		# movement, it is a blurred sprite, and the screen is scaled by any
		# fraction, so nothing downstream would round it back.
		_walk.position.y = roundf((sin(_breath_time * breath) - 1.0) * 0.5)
	else:
		_breath_time = 0.0
		_walk.position.y = 0.0
		# Wind the cycle down with the pace, or a tired caveman would trudge
		# along scrubbing his legs at full speed.
		_walk_time += delta * walk_fps * (pace / speed)
		var step := STANDING + 1 + int(_walk_time) % (WALK_FRAMES - 1)
		_walk.frame = _walk_row() * _walk.hframes + step
		# Only on the frame it *changes* to a footfall, or a slow tired walk would
		# fire the same step several frames running.
		if step != _last_step and step in FOOTFALLS:
			stepped.emit()
		_last_step = step
	# Last, so that whoever was waiting can start an action straight away without
	# this frame's walking drawing over it.
	if got_there:
		arrived.emit()


## Walks him to a point in the world on his own, `hurry` times his usual pace -
## the cycle speeds up with it, so his feet still land; `arrived` says when he is
## there.
func walk_to(point: Vector2, hurry := 1.0) -> void:
	_goal = point
	_hurry = hurry


## Whether the game is walking him somewhere, which is also whether the keys are
## his.
func walking_to() -> bool:
	return _goal != NOWHERE


func _unhandled_input(event: InputEvent) -> void:
	if walking_to():
		return
	if event.is_action_pressed("gather"):
		gather_requested.emit()
```
<!-- /código -->

## Levantarla

Ahora `scripts/main.gd`. Recuerda que en un bloque de cambios cada función que ya
existe se sustituye entera y las nuevas van donde indica el bloque.

La casa existe desde el principio: `_ready` la coloca en `World.PLOT` con
`_found_house`, antes de poner en marcha el `Streamer`, así que `_house` nunca es nulo. `_all` es la lista
de todos los edificios (de momento uno). Las casillas que cubre un edificio ya no
dan objetos ni animales: `taken` y `untouched` del `Streamer` preguntan a
`_covered`. En `_process`, cada edificio decide si desvanecer el tejado, si
pedir y si latir; `_carries_any` dice si la bolsa lleva algo de lo que pide.

<!-- código: scripts/main.gd BUILD_HURRY _house _all _site _building _ready _process _carries_any -->
**`scripts/main.gd`** (cambios)

```gdscript
const CHUNKS := 2

## How much faster than his own pace he walks round a house he is building: it
## is a busy man's walk, and at a stroll each stage took a quarter of a minute.
const BUILD_HURRY := 1.7


var _day := 1
var _house: House = null
## Every building there is, yours first: asked about every frame and from inside
## every path search, so kept rather than built each time.
var _all: Array[House] = []
## Which of the two is going up while `_building`.
var _site: House = null

## Whether he is walking round the house building it, which nothing else may
## interrupt.
var _building := false
var _lit: Node2D = null


func _ready() -> void:
	_player.position = Grid.cell_to_world(World.START)
	_player.gather_requested.connect(_on_gather_requested)
	# He knows when a foot lands; this knows what it lands on.
	_player.stepped.connect(_on_stepped)
	_hud.use_sound(_sound)
	_limit_camera()
	# The flowers stand among everything else, sorted by their base; the ground
	# decides which there are, and puts them here.
	var flowers := Node2D.new()
	flowers.name = "Flowers"
	flowers.y_sort_enabled = true
	_entities.add_child(flowers)
	_ground.flowers = flowers
	_stand_in_front()
	# The plot the house goes on is there before anything else, saved game or
	# not, staked out and waiting: a house with nothing built is that.
	_found_house(World.PLOT)
	_streamer.entities = _entities
	_streamer.player = _player
	_streamer.clock = _clock
	_streamer.walls = _walls
	_streamer.kind_at = _prop_kind
	_streamer.taken = func(cell: Vector2i) -> bool:
		return _covered(cell)
	_streamer.untouched = func(cell: Vector2i) -> bool:
		return not (_worked.has(cell) or _covered(cell))
	_streamer.wire = _wire_prop
	add_child(_streamer)
	_clock.phase_changed.connect(_hud.show_phase)
	# Every two minutes, and at dawn after a night slept through, which is often
	# enough for something that takes a day.
	_clock.phase_changed.connect(func(_phase: int) -> void: _regrow())
	# Bees are out in the day only. Theirs is a flag rather than a question,
	# because there are as many of them as there are flowers with bees in view.
	_clock.phase_changed.connect(func(phase: int) -> void:
		Bees.out = not Clock.PHASES[phase]["night"])
	_clock.day_changed.connect(_on_day_changed)
	_clock.announce()
	_wake()


func _process(_delta: float) -> void:
	var cell := _player_cell()
	_aim(cell)
	_see_through(cell)
	for building: House in _all:
		# Not while building it: walking round it is walking behind it, and the
		# roof fading in and out on the way round is not something to watch.
		building.show_inside(building.covers(cell) and not _building)
		var wanted := building.needs()
		building.ask(not _building and building.near(_player.position))
		# The plot nobody has started on pulses while you carry something for it.
		building.beckon(building.next_stage() == 0 and building.given.is_empty()
			and not _building and _carries_any(wanted))

	# Turning on the spot changes what the key would act on, so it counts as
	# arriving somewhere new - and it has to, because a solid tree is a tree you
	# can only ever face. Pressed up against one, your cell never changes again.
	var look := _player.facing_step()
	if cell == _cell and look == _look:
		return
	_cell = cell
	_look = look
	var chunk := _chunk_of(cell)
	if chunk != _chunk:
		_chunk = chunk
		_stream()


func _prop_kind(cell: Vector2i) -> int:
	...


# --------------------------------------------------------------------------
# What he notices
# --------------------------------------------------------------------------

## Whether the bag holds any of what something wants.
func _carries_any(wanted: Dictionary) -> bool:
	for resource: StringName in wanted:
		if _bag.carried.get(resource, 0) > 0:
			return true
	return false
```
<!-- /código -->

Construir no tiene tecla propia: es la misma tecla de acción, `gather` (**E**),
que ya golpea y recoge. `_on_gather_requested` empieza preguntando a `_build` si
hay a mano un edificio con algo por levantar, y si lo hay, la tecla es suya y no
llega a los objetos. «A mano» es lo bastante cerca para que el edificio esté
pidiendo (`near`): una casa que se pudiese acabar desde la otra punta del campo
sería una opción de menú, no un sitio.

`_build` devuelve si había edificio, haga lo que haga con él. Primero le entrega
de la bolsa lo que pide (`Bag.take_out`). Si aún le falta algo: si has entregado
algo, se agacha a dejarlo y el bocadillo se encoge; si no tenías nada, la
negativa con lo que falta. Y si ya no le falta nada, comprueba y gasta la energía
de la etapa y la levanta. Mientras da la vuelta construyendo, la tecla no hace
nada: el jugador anda solo (`walking_to`) y no emite `gather_requested`. Los
comentarios hablan de los almacenes y de los maestros, que aún no existen.

<!-- código: scripts/main.gd _on_gather_requested _build -->
**`scripts/main.gd`** (cambios)

```gdscript
func _on_gather_requested() -> void:
	var cell := _player_cell()
	# A building at hand that still has something to put up: the same key that
	# works the land builds on it.
	if _build():
		return
	var at := _target(cell)
	var prop: Harvestable = _streamer.props.get(at)
	# Asked before paying: a stripped bush must not cost anything to poke at.
	if not prop or not prop.workable():
		return

	# Something beside you rather than under you: turn to it, so the blow lands
	# where he is looking.
	if at != cell:
		_player.face(Grid.cell_to_world(at) - _player.position)
	var recipe: Dictionary = Harvestable.KINDS[prop.kind]
	# A bag full of what this gives: he reaches for it and cannot. Before the
	# energy, which a refusal must not cost.
	if _full(recipe["gives"]):
		return
	# Too worn out to swing at anything. Picking things up, planting and fishing
	# still work, which is what stops being tired from being a dead end.
	if recipe["action"] == Player.SWING and _tired():
		_hud.deny_energy()
		return
	var cost: int = recipe["energy"]
	var action: int = recipe["action"]
	if not _has_energy(cost) or not _player.act(action):
		return
	_spend(cost)

	# Wait for the hands to actually arrive. `act` refused a second action, so
	# exactly one `action_hit` is coming and this cannot be left waiting.
	await _player.action_hit

	# Look the prop up again rather than trusting the one from before the wait:
	# a tree that ran out of hits freed itself while the arms were in the air.
	var still: Harvestable = _streamer.props.get(at)
	if still:
		still.hit()
	# Whatever the swing was, the noise it makes is the gesture's rather than the
	# tool's - the axe and the bare fists both hit a tree, and they hit it
	# differently.
	_sound.play(ACTION_SOUNDS.get(action, &"golpe"))


func _tired() -> bool:
	...


# --------------------------------------------------------------------------
# Fire, shelter and sleep
# --------------------------------------------------------------------------

## The action key at a building that still has something to put up: it hands
## over what the next stage wants, and once nothing is missing, puts it up.
## Returns whether there was one at hand - close enough for it to be asking,
## because a house you can finish from across the field is a menu entry, not a
## place.
func _build() -> bool:
	# Yours, or a teacher's once they have shown you where.
	var site: House = null
	for building: House in _all:
		if not building.finished() and building.near(_player.position):
			site = building
			break
	if not site:
		return false
	# Whatever it still wants that you have goes onto it first - the bag, then
	# the stores - so a stage can want more than a bag holds, and a full store
	# is a stage built in one go.
	var handed := {}
	var wanted := site.needs()
	for resource: StringName in wanted:
		var amount := _bag.take_out(resource, wanted[resource])
		if amount > 0:
			site.give(resource, amount)
			_show_stock(resource)
			handed[resource] = amount
	var missing := site.needs()
	if not missing.is_empty():
		if not handed.is_empty():
			_player.act(Player.PLANT)
			_sound.play(&"recoger")
			site.ask(true)
		else:
			_hud.deny_materials(missing)
		return true
	# Everything is there: the work itself, if there is the strength for it.
	var stage: Dictionary = site.stages()[site.next_stage()]
	if not _has_energy(stage["energy"]):
		return true
	_spend(stage["energy"])
	_sound.play(&"construir")
	site.ask(false)
	_raise(site)
	return true
```
<!-- /código -->

`_raise` es la vuelta: anda a cada punto de `House.ROUND` (a `BUILD_HURRY` veces
su paso) y, en los que son de trabajar, se gira hacia el centro, hace el gesto de
la etapa, y al llegar el golpe suena, saltan las astillas y la etapa sube un
cuarto. Acaba en la puerta y no donde empezó, porque donde empezó puede haber
ahora una pared. Se paga primero y se construye después, como todo, así que una
etapa nunca queda pagada a medias.

<!-- código: scripts/main.gd _raise -->
**`scripts/main.gd`** (cambios)

```gdscript
func _build() -> bool:
	...


## Builds the stage that has just been given everything it wanted, by walking round the house and
## working at each side of it: the stage rises a quarter at a time, with every
## blow, and goes up for good when he is back at the door. At the door and not
## where he started, because where he started may be where a wall now stands.
##
## Paid first and built after, like every other job here, so a stage can never
## be half-paid; saving in the middle of it saves it as built (`_save`), because
## the price is already out of your bag.
func _raise(site: House) -> void:
	_building = true
	_site = site
	var stage: Dictionary = site.stages()[site.next_stage()]
	var middle := site.position + House.PLAN.get_center()
	var works := House.ROUND.filter(func(spot: Array) -> bool: return spot[1]).size()
	var done := 0
	site.hold_open(true)
	for spot: Array in House.ROUND:
		var at: Vector2 = site.position + spot[0]
		_player.walk_to(at, BUILD_HURRY)
		await _player.arrived
		if not spot[1]:
			continue
		_player.face(middle - at)
		_player.act(stage["acts"])
		await _player.action_hit
		_sound.play(ACTION_SOUNDS.get(stage["acts"], &"golpe"))
		var chips := Puff.of(stage["chips"])
		chips.position = at.lerp(middle, 0.35)
		_entities.add_child(chips)
		done += 1
		site.rise(float(done) / works)
	site.hold_open(false)
	site.advance()
	_building = false
	_site = null
```
<!-- /código -->

Por último, `_found` crea un edificio, lo mete en `Entities` para que el orden en
Y lo ponga delante o detrás de ti como a los árboles, aparta las flores de su
cuadrado y lo apunta en `_all`. `_covered` pregunta a todos.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
func _raise(site: House) -> void:
	...


func _found_house(centre: Vector2i) -> void:
	_house = _found(House.HOME, centre)


## Stakes out a building of `kind` on the ground, nothing built yet.
func _found(kind: int, centre: Vector2i) -> House:
	var building := House.new()
	building.kind = kind
	building.origin = centre
	building.position = Grid.cell_to_world(centre)
	# In `Entities` so the Y sort puts the walls in front of you when you are
	# behind them, the same way it already does with the trees.
	_entities.add_child(building)
	_stand_in_front()
	_ground.cover(House.footprint(centre))
	_all.append(building)
	return building


## Whether a cell is under any building.
func _covered(cell: Vector2i) -> bool:
	for building: House in _all:
		if building.covers(cell):
			return true
	return false
```
<!-- /código -->

## Pruébalo

Pulsa **F5**. En el claro está la parcela con sus estacas, y a la izquierda
de la barra de energía, el rayo. Acércate: encima de la parcela aparece un
bocadillo con «8x [piedra] + 2x [madera] [flecha] [casa]». Pulsa **E** junto a ella con la
bolsa vacía: suena la negativa, destellan los contadores y debajo pone lo que falta.

Ve a buscar piedras y madera. Con la bolsa cargada la parcela late. Pulsa **E**
junto a ella: lo que llevas se entrega y el bocadillo pide sólo lo que queda.
Cuando lo tenga todo, otra **E**: el cavernícola da la vuelta a la parcela a paso
rápido, trabajando en cada lado, y el suelo sube a trozos. Haz lo mismo con las
paredes, que piden más de lo que cabe en la bolsa (tendrás que entregarlas en
dos viajes) y que luego no te dejan pasar más que por la puerta, y con el tejado.
Al acabar, sale humo; entra y el tejado se vuelve transparente.

Entre recoger y construir se va buena parte de la energía del día. Como aún no
se puede dormir, si el cansancio te alcanza antes de acabar, el tejado tendrá
que esperar a la lección 15.
