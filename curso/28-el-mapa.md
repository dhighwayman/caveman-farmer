# 28. El mapa

El mundo mide 280×280 casillas y la pantalla enseña unas treinta de ancho. En esta
lección la tecla `map` (M) abre un mapa: de cerca, con cada árbol y cada piedra,
desplazable con las teclas de andar; con `Z` y `X` o la rueda del ratón se acerca y
se aleja, desde el mundo entero hasta casi casilla a casilla.
Encima van tu casa, tus hogueras, tus puentes, la gente del pueblo y tú mismo, y lo
que aún no has visto queda bajo una niebla.

## Un mapa dibujado desde el mundo

El mapa pasó por dos versiones antes de ésta. Primero se *muestreaba* el mundo:
la zona de cada pocas casillas, en un color plano. Era siempre correcto y bastante
feo, bloques de color con bordes en escalera. Luego fue una acuarela, bonita pero de
otro juego: andabas entre las baldosas de PixelLab y abrías un mapa pintado.

Ahora es el mundo otra vez, pero dibujado. El script `tools/draw_map.gd` le pide a
`World.ground_of` la baldosa de cada una de las 78.400 casillas, la reduce a unos
pocos píxeles, pone encima los árboles del bosque y las rocas de la cantera con sus
propios dibujos encogidos y escribe `assets/ui/map.png` (420×420, el mundo entero)
y `assets/ui/map_detail.png` (cuatro píxeles por casilla, con cada prop). También
se inventa un relieve que el mundo no tiene: una altura por casilla a partir del
ruido del propio mundo y de lo alta que es cada clase de tierra (`RISE`), iluminada
desde el noroeste (`LIGHT`), y el agua más oscura cuanto más lejos de la orilla.

No forma parte del código del curso: es una herramienta que se ejecuta aparte, y
los dos PNG ya están en `assets/` desde la lección 0. Es un script y no algo que
haga el mapa al abrirse porque es el único bucle sobre el mundo entero, y tarda unos
segundos. Si algún día cambias la geografía, vuelve a dibujarlo:

```
godot --headless --script res://tools/draw_map.gd
```

## Chart: el mapa y lo que va encima

`Chart` es un `Control` que dibuja el mapa en `_draw`. Nada de lo que va encima
está en el dibujo: tú, la casa, las hogueras y los puentes se colocan desde sus
coordenadas en el mundo, así que siempre están en su sitio se dibuje como se dibuje
el mapa.

El mapa se ve por una ventana (`WINDOW`, 560×420) y a uno de cinco niveles de zoom,
`LEVELS`: cuántos píxeles de mapa mide una casilla, 1,5, 3, 4, 8 y 12. Se abre en
el nivel `OPENS` (4 píxeles por casilla). `_view` es la casilla que queda en el
centro de la ventana: empieza en ti, se desplaza con `move_left`, `move_right`,
`move_up` y `move_down` (en `_process`, a `PAN` píxeles de ventana por segundo sea
cual sea el zoom) y `zoom(by)` sube o baja un nivel sin moverla.

Lo importante es que **ningún nivel reescala un píxel a medias**. Cada uno es un
múltiplo entero de uno de los dos dibujos: `_source` elige `map.png` por debajo de
`DETAIL` y `map_detail.png` desde ahí, y `_native` dice cuántos píxeles mide una
casilla en ese dibujo (`ZOOM / STEP`, 1,5, en el entero; `DETAIL`, 4, en el de
cerca). Así 1,5 es `map.png` tal cual y 3 es al doble; 4 es `map_detail.png` tal
cual, y 8 y 12 al doble y al triple. `_span` es cuánto de la ventana ocupa el
mapa (toda, salvo que el mundo entero quepa con sitio de sobra, como a 1,5), y
`_corner` qué píxel ampliado queda en la esquina: el centro de la vista, sin
salirse del mundo y redondeado a un píxel entero del dibujo. `_place` convierte
una casilla en un punto de la ventana a partir de esos dos.

Las marcas son cuadrados con un contorno oscuro (`MARK`, `EDGE`). En el mapa de
colores planos bastaba un cuadradito marrón de tres píxeles; sobre la hierba con
textura desaparece, porque es el mismo marrón. El contorno hace que una marca sea
una marca y no una mota del terreno.

Tú no eres una cruz: eres el cavernícola, sacado de la fila de frente de
`player_walk.png`, sin arte nuevo. El tamaño de cada fotograma se mide de la hoja
(`_you_cell`) en vez de escribirse a mano, porque ese número escrito a mano ya se
quedó viejo una vez, cuando la hoja se redibujó más ancha. Debajo de los pies lleva
una sombra, que es lo único que está exactamente en tu casilla, y sube y baja un
píxel (`BOB`): con tanto detalle detrás, lo único que se encuentra solo es lo que se
mueve.

Los demás también salen, más pequeños. `_mark_person` dibuja a cada aldeano con la
fila de frente de su propia hoja, quieto, a la mitad de tamaño (`PERSON`) y sin
subir y bajar, sobre una sombra también a la mitad: así se ve quién anda por ahí
sin que nadie se confunda contigo. Cada hoja se carga una vez, la primera vez que
abres el mapa con esa persona en él (`_sheets`, con `Folk.sheet_of`), y el tamaño de
un fotograma vuelve a medirse de la hoja: `Villager.FRAMES` columnas por
`Player.HEADINGS` filas.

La niebla es lo que no has visto. El mundo se divide en bloques de `FOG` casillas,
y `main.gd` guarda un byte por bloque. `_mist` hace con ellos una imagen de un píxel
por bloque y la escala al tamaño del mapa con interpolación bilineal, así que lo que
conoces se funde con lo que no en vez de acabar en cuadros.

Crea `scripts/chart.gd`:

<!-- código: scripts/chart.gd -->
**`scripts/chart.gd`**

```gdscript
class_name Chart
extends Control

## The world, small enough to see all of, with you on it.
##
## It used to *sample* the world: `World.zone_at` every `STEP` cells and the
## zone's own colour, which was always correct and rather ugly - flat blocks
## of colour with stepped edges. Then it was a painting, which was pretty and was
## a picture of some other game: you walked about in PixelLab's tiles and opened
## a map in watercolour.
##
## Now it is the world again, drawn rather than sampled: `tools/draw_map.gd`
## asks `World.ground_of` for every cell, shrinks each tile to a few pixels and
## puts the woods' trees and the quarry's boulders on top as their own sprites,
## shrunk the same way, and writes `assets/ui/map.png`. So the map has the
## ground's own colours, and the day the geography changes, running it again
## brings the map along.
##
## Nothing on top of the map is in the picture. You, the house, the fires and the
## bridges are placed from world coordinates, so they stay exactly right however
## the map is drawn - which is also why the picture fills its square edge to
## edge, with no margin of its own: the frame round it is drawn by `_draw`.

## The picture, and the two numbers that place things on it.
##
## `STEP` and `ZOOM` decide where a cell lands on the map: two and three means a
## cell is 1.5 pixels of map, so the whole 280 cell world is the 420 pixel square
## `draw_map.gd` writes. It is drawn at exactly its own size and never scaled.
const MAP := preload("res://assets/ui/map.png")
const STEP := 2
const ZOOM := 3

## And the close-up: `draw_map.gd`'s `DETAIL` pixels a cell, every tree and stone
## on it. The map is seen through a `WINDOW` that starts on you and pans (`PAN`
## window pixels a second) with the walking keys, at one of `LEVELS` - map
## pixels a cell, from the whole world to close up, opening on `OPENS`. Each
## level is a whole multiple of one of the two pictures, the whole map below
## `DETAIL` and the close-up from it, so zooming never resamples a pixel.
const DETAIL_MAP := preload("res://assets/ui/map_detail.png")
const DETAIL := 4
const WINDOW := Vector2(560.0, 420.0)
const PAN := 260.0
const LEVELS := [1.5, 3.0, 4.0, 8.0, 12.0]
const OPENS := 2

## What you have put on the map yourself, drawn over the terrain, and how far its
## dark outline sticks out past it.
##
## Everything drawn on top of the map got bigger and got an outline when the map
## stopped being flat colour. A three pixel brown square was perfectly findable on flat
## blocks of colour and disappears completely into textured grass - it is the same
## brown. The outline is what makes a mark a mark rather than a speck of terrain,
## whatever it happens to be sitting on.
const MARK := 4.0
const EDGE := 1.0

## You, drawn from the walk sheet rather than as a shape.
##
## It was a cross, and a cross is the honest answer while the map is flat blocks
## of colour: it is the one shape nothing in the world draws. On the ground it is
## a pen mark on a landscape, and it says where you are without saying that the
## thing there is *you*. The caveman himself says both, and there is no new art in
## it: the front row of the sheet he is already drawn with, standing still.
##
## The frame is taken from `Player` rather than written down again, because the
## pass pose was *measured* out of the sheet and a copy of that number here is a
## copy that goes stale the day the sheet is redrawn.
##
## Drawn at exactly its own size, like the map and like the tool icons: a
## sprite resampled at draw time is the one thing on this screen that would look
## like a different game.
const YOU_SHEET := preload("res://assets/player_walk.png")

## Measured off the sheet rather than written down: eight frames of walk across,
## one row per heading down. It was written down once, as 26x36, and the map cut
## a sliver of the next frame into him the day the sheet was redrawn wider.
var _you_cell := YOU_SHEET.get_size() / Vector2(Player.WALK_FRAMES, Player.HEADINGS * Player.WALKS)

## The shadow he stands on, and it is not decoration. The sprite is drawn *above*
## the point, because that is where a standing figure goes, so the only thing on
## the map that is actually at your cell is this: a dark smudge under his feet.
const SOLE := Vector2(9.0, 3.0)
## How big somebody else is on the map, next to you. The one thing on the map
## drawn smaller than its picture, on purpose: a village of full-size people
## would hide the village.
const PERSON := 0.5
const SHADOW := Color(0.07, 0.06, 0.05, 0.55)

const BACK := Color(0.09, 0.08, 0.06, 0.94)
const FRAME := Color(0.72, 0.62, 0.44)
const INK := Color(0.97, 0.94, 0.86)
const FADED := Color(0.97, 0.94, 0.86, 0.55)
const OUTLINE := Color(0.07, 0.06, 0.05)
const HOUSE := Color(0.85, 0.55, 0.30)
const FIRE := Color(1.00, 0.52, 0.16)
const BRIDGE := Color(0.62, 0.45, 0.27)

## The margin round the map inside its panel, and the room left under it for the
## two lines of text.
const PAD := 10.0
const FOOTER := 26.0

## How fast he breathes on the map, in radians a second. The marker used to blink
## for the same reason the player breathes: with this much detail drawn behind
## it, the only thing that finds itself is the thing that moves. A figure that
## comes and goes reads as a fault, and one that bobs a pixel reads as a man
## standing there, so it is the same trick `Player.breath` plays and the same one
## pixel.
const BOB := 2.1

## What you have not seen. The map is drawn whole, from the world, but you only
## know the parts you have been near: the world is cut into blocks of `FOG`
## cells and `main.gd` keeps one byte per block, set once you have had it on
## screen (`SIGHT` cells either way of you). The rest is under `MIST`, and its
## edge is soft - the blocks are smoothed up to the map's size - so what you
## know fades into what you do not rather than ending in squares.
const FOG := 4
const SIGHT := Vector2i(16, 10)
const MIST := Color(0.09, 0.08, 0.06, 0.93)

var _fog: ImageTexture = null
var _fog_detail: ImageTexture = null
var _level := OPENS
## The cell in the middle of the window.
var _view := Vector2.ZERO
var _you := Vector2i.ZERO
var _house_at := []
var _fires := []
var _decks := []
## Who -> the cell they are on (`Village.whereabouts`), and their sheets, loaded
## once, when the map is opened, rather than while it draws.
var _people := {}
var _sheets := {}
## What has been seen, a byte per `FOG` block (empty: everything): nobody is
## shown under the mist, or the map would give away where people live.
var _seen := PackedByteArray()
var _time := 0.0


func _ready() -> void:
	set_process(false)


## Everything that is yours, handed over when the map is opened. Nothing is kept
## between openings, because `main.gd` is where all of it lives.
func show_world(you: Vector2i, house: Array, fires: Array, decks: Array,
		people: Dictionary, seen := PackedByteArray()) -> void:
	_fog = _mist(seen, MAP.get_size()) if not seen.is_empty() else null
	_fog_detail = _mist(seen, DETAIL_MAP.get_size()) if not seen.is_empty() else null
	_you = you
	_level = OPENS
	_view = Vector2(you) + Vector2(0.5, 0.5)
	_house_at = house
	_fires = fires
	_decks = decks
	_people = people
	_seen = seen
	for who: int in people:
		if not _sheets.has(who):
			_sheets[who] = Folk.sheet_of(who)
	set_process(true)
	queue_redraw()


func rest() -> void:
	set_process(false)


func _process(delta: float) -> void:
	_time += delta
	# The same speed across the window whatever the zoom, so a key held pans a
	# screenful in the same time close up as far out.
	_view = (_view + Input.get_vector("move_left", "move_right", "move_up",
		"move_down") * PAN / _scale() * delta).clamp(Vector2.ZERO, Vector2(World.SIZE))
	queue_redraw()


## Closer (`by` 1) or further out (-1), keeping the middle of the window where it
## is.
func zoom(by: int) -> void:
	_level = clampi(_level + by, 0, LEVELS.size() - 1)
	queue_redraw()


## How many map pixels a cell is at this zoom.
func _scale() -> float:
	return LEVELS[_level]


## The picture this zoom is drawn from, and how many of its pixels a cell is.
func _source() -> Texture2D:
	return MAP if _scale() < DETAIL else DETAIL_MAP


func _native() -> float:
	return float(ZOOM) / STEP if _scale() < DETAIL else float(DETAIL)


## How much of the window the map fills: all of it, unless the whole world is
## smaller than that.
func _span() -> Vector2:
	return (Vector2(World.SIZE) * _scale()).min(WINDOW)


## Which zoomed pixel is at the window's corner: the view's middle, kept inside
## the world, and on a whole pixel of the picture so it is never resampled.
func _corner() -> Vector2:
	var most := Vector2(World.SIZE) * _scale() - _span()
	var corner := (_view * _scale() - _span() * 0.5).clamp(Vector2.ZERO, most)
	var times := _scale() / _native()
	return (corner / times).round() * times


## Where a cell's middle is, from the window's corner.
func _place(cell: Vector2i) -> Vector2:
	return Vector2(cell) * _scale() + Vector2.ONE * _scale() * 0.5 - _corner()


func _draw() -> void:
	var span := _span()
	var panel := Rect2(((size - span) * 0.5).round()
		- Vector2(PAD, PAD), span + Vector2(PAD * 2.0, PAD * 2.0 + FOOTER))
	draw_rect(panel, BACK)
	draw_rect(panel, FRAME, false, 1.0)

	var at := panel.position + Vector2(PAD, PAD)
	var times := _scale() / _native()
	var region := Rect2(_corner() / times, span / times)
	var detail := _source() == DETAIL_MAP
	draw_texture_rect_region(_source(), Rect2(at, span), region)
	var fog := _fog_detail if detail else _fog
	if fog:
		draw_texture_rect_region(fog, Rect2(at, span), region)

	for deck: Vector2i in _decks:
		_mark(at, deck, BRIDGE)
	for fire: Vector2i in _fires:
		_mark(at, fire, FIRE)
	for cell: Vector2i in _house_at:
		_mark(at, cell, HOUSE)
	for who: int in _people:
		_mark_person(at, who, _people[who])
	_mark_you(at)

	var font := get_theme_default_font()
	var font_size := get_theme_default_font_size()
	var line := at + Vector2(0.0, span.y + 9.0 + font.get_ascent(font_size))
	draw_string(font, line, "Estoy en %s"
		% World.ZONES[World.zone_at(_you)]["name"],
		HORIZONTAL_ALIGNMENT_LEFT, span.x, font_size, INK)
	draw_string(font, line, "Flechas: mover  Z / X: acercar / alejar  M: cerrar",
		HORIZONTAL_ALIGNMENT_RIGHT, span.x, font_size, FADED)


## How many blocks the world is, a side.
static func blocks() -> Vector2i:
	return (World.SIZE + Vector2i(FOG - 1, FOG - 1)) / FOG


## The mist as a picture the map's size: a pixel per block, clear where seen,
## smoothed up.
static func _mist(seen: PackedByteArray, to: Vector2i) -> ImageTexture:
	var side := blocks()
	var image := Image.create(side.x, side.y, false, Image.FORMAT_RGBA8)
	for y in side.y:
		for x in side.x:
			image.set_pixel(x, y, Color(MIST, 0.0) if seen[y * side.x + x] else MIST)
	image.resize(to.x, to.y, Image.INTERPOLATE_BILINEAR)
	return ImageTexture.create_from_image(image)


func _mark(at: Vector2, cell: Vector2i, tone: Color) -> void:
	var middle := _place(cell)
	if not Rect2(Vector2.ZERO, _span()).has_point(middle):
		return
	var box := Rect2((at + middle - Vector2(MARK, MARK) * 0.5).round(), Vector2(MARK, MARK))
	draw_rect(box.grow(EDGE), OUTLINE)
	draw_rect(box, tone)


## You, standing on the map where you are standing in the world.
##
## The shadow goes down at the true point and the figure above it, which is what
## lets the body be clamped into the panel without lying: walk to the top edge of
## the world and he leans down into the map rather than climbing out over the
## frame, while the smudge under him stays on the cell he is really on.
func _mark_you(at: Vector2) -> void:
	var middle := (at + _place(_you)).round()
	if not Rect2(at, _span()).has_point(middle):
		return
	draw_rect(Rect2(middle - SOLE * 0.5, SOLE), SHADOW)

	var frame: int = Player.STANDING
	var cut := Rect2(Vector2(frame, Player.SOUTH) * _you_cell, _you_cell)
	# Whole pixels, always: half a pixel of offset resamples the sprite.
	var box := Vector2(middle.x - _you_cell.x * 0.5,
		middle.y - _you_cell.y + floor(sin(_time * BOB) + 1.0) - 1.0).round()
	box.y = maxf(box.y, at.y)
	draw_texture_rect_region(YOU_SHEET, Rect2(box, _you_cell), cut)


## Somebody else, small: their own sheet's front row, standing, at half size
## with no bob, so the people of the place are on the map without anyone being
## mistaken for you.
func _mark_person(at: Vector2, who: int, cell: Vector2i) -> void:
	var block := cell / FOG
	if not _seen.is_empty() and not _seen[block.y * blocks().x + block.x]:
		return
	var middle := (at + _place(cell)).round()
	if not Rect2(at, _span()).has_point(middle):
		return
	var sheet: Texture2D = _sheets[who]
	var frame := sheet.get_size() / Vector2(Villager.FRAMES, Player.HEADINGS)
	var small := (frame * PERSON).round()
	draw_rect(Rect2(middle - SOLE * 0.25, SOLE * 0.5), SHADOW)
	var box := Vector2(middle.x - small.x * 0.5, middle.y - small.y).round()
	box.y = maxf(box.y, at.y)
	draw_texture_rect_region(sheet, Rect2(box, small),
		Rect2(Vector2(Villager.STANDING, Player.SOUTH) * frame, frame))
```
<!-- /código -->

## La pantalla del mapa

El mapa es una capa por encima de todo, como el taller: un `CanvasLayer`
autocontenido con `open()` y `close()`. Pausa el árbol mientras está abierto,
porque leer un mapa no es algo que se haga mientras corre el día. Por eso tiene que
cerrarse *él mismo*: un nodo en pausa no recibe teclado, así que lleva
`PROCESS_MODE_ALWAYS`, y la apertura vive en `main.gd` y el cierre aquí. Consume
la tecla que lo cierra (`set_input_as_handled`) y, al cerrar, devuelve el foco a
quien lo tenía.

El zoom también lo oye aquí: `Z` o la rueda hacia arriba acercan, `X` o la rueda
hacia abajo alejan, y las dos cosas llaman a `zoom` del `Chart`. Son teclas
físicas leídas directamente, no acciones del Input Map, porque sólo significan
algo con el mapa abierto. La cabecera ya habla de las otras capas y del diálogo de salir, que
llegan en la lección 30.

No guarda nada entre aperturas: todo lo que sale en el mapa es de `main.gd`, que se
lo pasa a `open` cada vez.

Crea `scripts/map_screen.gd`:

<!-- código: scripts/map_screen.gd -->
**`scripts/map_screen.gd`**

```gdscript
extends CanvasLayer

## The map screen: `M` opens it, `M` or `Esc` closes it.
##
## The fourth overlay, and it follows the same four rules the other three learned
## the hard way. It is a self-contained `CanvasLayer` that knows how to show and
## hide itself, so whoever opens it only has to say which. It pauses the tree
## while it is up, because reading a map is not something to do while the day
## turns - and therefore it has to close *itself*, since a paused node hears no
## keyboard, which is why `process_mode` is `ALWAYS` here and the opening lives in
## `main.gd` while the closing lives here. It consumes the key, because Godot
## hands `_unhandled_input` out bottom-up and an unconsumed `Esc` would carry on
## to the quit dialog. And it hands the keyboard back on the way out.
##
## It holds no state of its own at all: `main.gd` passes what is on the map when
## it opens it, because everything on the map belongs to `main.gd`.

@onready var _chart: Chart = $Chart

var _was_focused: Control = null


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	# `Z` and the wheel up go closer, `X` and the wheel down further out.
	var by := 0
	if event is InputEventKey and event.pressed and not event.echo:
		by = {KEY_Z: 1, KEY_X: -1}.get(event.physical_keycode, 0)
	elif event is InputEventMouseButton and event.pressed:
		by = {MOUSE_BUTTON_WHEEL_UP: 1, MOUSE_BUTTON_WHEEL_DOWN: -1}.get(event.button_index, 0)
	if by != 0:
		_chart.zoom(by)
		get_viewport().set_input_as_handled()
		return
	if not (event.is_action_pressed("map") or event.is_action_pressed("ui_cancel")):
		return
	close()
	get_viewport().set_input_as_handled()


func open(you: Vector2i, house: Array, fires: Array, decks: Array, people: Dictionary,
		seen := PackedByteArray()) -> void:
	_was_focused = get_viewport().gui_get_focus_owner()
	_chart.show_world(you, house, fires, decks, people, seen)
	visible = true
	get_tree().paused = true


func close() -> void:
	visible = false
	# Stop him bobbing behind a screen nobody is looking at.
	_chart.rest()
	get_tree().paused = false
	if _was_focused:
		_was_focused.grab_focus()
```
<!-- /código -->

Y la escena `scenes/map_screen.tscn`: un `CanvasLayer` llamado **`MapScreen`** con
**Layer** `8` y `map_screen.gd`. Dentro, un `ColorRect` **`Dim`** que ocupa toda la
pantalla (preset *Full Rect*) en negro al 60%, y un `Control` **`Chart`**, también
a pantalla completa, con `chart.gd` y **Mouse → Filter** en `Ignore`:

<!-- código: scenes/map_screen.tscn -->
**`scenes/map_screen.tscn`**

```ini
[gd_scene load_steps=3 format=3]

[ext_resource type="Script" path="res://scripts/map_screen.gd" id="1_map"]
[ext_resource type="Script" path="res://scripts/chart.gd" id="2_chart"]

[node name="MapScreen" type="CanvasLayer"]
layer = 8
script = ExtResource("1_map")

[node name="Dim" type="ColorRect" parent="."]
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
color = Color(0, 0, 0, 0.6)

[node name="Chart" type="Control" parent="."]
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
mouse_filter = 2
script = ExtResource("2_chart")
```
<!-- /código -->

Instancia `map_screen.tscn` en `scenes/main.tscn` como último hijo de `Main`:

<!-- código: scenes/main.tscn -->
**`scenes/main.tscn`**

```ini
[gd_scene format=3 uid="uid://cunr3b5g8jare"]

[ext_resource type="Script" uid="uid://hexjxobnbboy" path="res://scripts/main.gd" id="1_main"]
[ext_resource type="PackedScene" path="res://scenes/player.tscn" id="3_player"]
[ext_resource type="PackedScene" path="res://scenes/hud.tscn" id="5_hud"]
[ext_resource type="Script" uid="uid://bg6t0pes637td" path="res://scripts/clock.gd" id="6_clock"]
[ext_resource type="PackedScene" path="res://scenes/craft_menu.tscn" id="7_craft"]
[ext_resource type="Script" uid="uid://ccjeygbke682l" path="res://scripts/shoals.gd" id="8_shoals"]
[ext_resource type="Script" path="res://scripts/ground.gd" id="9_ground"]
[ext_resource type="PackedScene" path="res://scenes/thought.tscn" id="10_thought"]
[ext_resource type="PackedScene" path="res://scenes/map_screen.tscn" id="11_map"]
[ext_resource type="Script" path="res://scripts/sound.gd" id="13_sound"]
[ext_resource type="Script" path="res://scripts/plot.gd" id="14_plot"]
[ext_resource type="PackedScene" path="res://scenes/bench.tscn" id="15_bench"]

[node name="Main" type="Node2D" unique_id=2028791780]
script = ExtResource("1_main")

[node name="Sound" type="Node" parent="."]
script = ExtResource("13_sound")

[node name="Clock" type="CanvasModulate" parent="." unique_id=1399128379]
script = ExtResource("6_clock")

[node name="Ground" type="Node2D" parent="." unique_id=530614623]
script = ExtResource("9_ground")

[node name="Shoals" type="Node2D" parent="." unique_id=1485892007]
script = ExtResource("8_shoals")

[node name="Plot" type="Node2D" parent="."]
script = ExtResource("14_plot")

[node name="Walls" type="StaticBody2D" parent="."]

[node name="Entities" type="Node2D" parent="." unique_id=1318997843]
y_sort_enabled = true

[node name="Player" parent="Entities" unique_id=1660768600 instance=ExtResource("3_player")]

[node name="HUD" parent="." unique_id=918535596 instance=ExtResource("5_hud")]

[node name="CraftMenu" parent="." unique_id=2044189491 instance=ExtResource("7_craft")]

[node name="Bench" parent="." instance=ExtResource("15_bench")]

[node name="MapScreen" parent="." instance=ExtResource("11_map")]

[node name="Thought" parent="." instance=ExtResource("10_thought")]
```
<!-- /código -->

## Lo que has visto

En `main.gd`, `_seen_map` es la niebla: un byte por bloque. `_look_around` marca
como vistos los bloques que caen dentro de `Chart.SIGHT` casillas a tu alrededor,
que es más o menos lo que cabe en pantalla. Se llama desde `_process` sólo cuando
cambias de casilla, no en cada fotograma. Como siempre, cada función de un bloque
de cambios se sustituye entera.

<!-- código: scripts/main.gd _map _seen_map _process _look_around -->
**`scripts/main.gd`** (cambios)

```gdscript
@onready var _bench: Bench = $Bench
@onready var _map: CanvasLayer = $MapScreen


var _fires := {}  # Vector2i -> Campfire
## The blocks of the map you have seen, one byte each (`Chart.FOG`); saved.
var _seen_map := PackedByteArray()


func _process(_delta: float) -> void:
	if _crossing:
		return
	if _indoors:
		if _room.leaving(_player.position):
			_go_out()
			return
		var host := _village.host
		# The heap lights up when the key would put what you carry on it, the way
		# a tree lights up when it would fell it: otherwise a store is a corner of
		# a picture you would have to be told about. And it wins over the one
		# who works here, whose bench is never far from it.
		_room.store_lit = _storable() != &""
		if host:
			host.highlight(not _room.store_lit and _village.ahead(true) == host)
		_room.ask(_room.near_hearth(_player.position), RELIGHT)
		return
	if not _building:
		for building: House in _all:
			if building.at_door(_player.position):
				_go_in(building)
				return
	_village.tend(_building)
	var cell := _player_cell()
	_aim(cell)
	_see_through(cell)
	_mark_plot(cell)
	_mark_reach(cell)
	# A cold fire near you asks for its wood; a burning one, the first time you
	# come back to one, says over itself what a night beside it is worth - the
	# fire's to explain, not his to think.
	var beside: Campfire = null
	for fire: Campfire in _fires.values():
		var near := fire.position.distance_to(_player.position) < FIRE_ASKS
		fire.ask(not _building and near, RELIGHT)
		if near and fire.lit():
			beside = fire
	if not beside:
		_left_fire = true
	elif _left_fire:
		var line: Array = _thought.learn(&"junto_al_fuego")
		if not line.is_empty():
			beside.say(line)
	for building: House in _all:
		# Not while building it: walking round it is walking behind it, and the
		# roof fading in and out on the way round is not something to watch.
		building.show_inside(building.covers(cell) and not _building)
		var wanted := building.needs()
		var shown := building == _showing
		building.ask(shown or not _building and building.near(_player.position))
		# The plot nobody has started on pulses while you carry something for it,
		# and while the camera has gone over to show it to you.
		building.beckon(shown or building.next_stage() == 0 and building.given.is_empty()
			and not _building and _carries_any(wanted))

	# Turning on the spot changes what the key would act on, so it counts as
	# arriving somewhere new - and it has to, because a solid tree is a tree you
	# can only ever face. Pressed up against one, your cell never changes again.
	var look := _player.facing_step()
	if cell == _cell and look == _look:
		return
	if cell != _cell:
		_look_around(cell)
	_cell = cell
	_look = look
	var chunk := _chunk_of(cell)
	if chunk != _chunk:
		_chunk = chunk
		_stream()
	_notice(cell)


func _live() -> Rect2i:
	...


## Marks what is on screen round `cell` as seen, for the map's mist.
func _look_around(cell: Vector2i) -> void:
	var side := Chart.blocks()
	if _seen_map.size() != side.x * side.y:
		_seen_map.resize(side.x * side.y)
	var low := (cell - Chart.SIGHT).clamp(Vector2i.ZERO, World.SIZE - Vector2i.ONE) / Chart.FOG
	var high := (cell + Chart.SIGHT).clamp(Vector2i.ZERO, World.SIZE - Vector2i.ONE) / Chart.FOG
	for y in range(low.y, high.y + 1):
		for x in range(low.x, high.x + 1):
			_seen_map[y * side.x + x] = 1
```
<!-- /código -->

## Dónde está cada uno

El mapa no sabe dónde está nadie; se lo dice `Village.whereabouts()`, un diccionario
de quién → casilla. Quien está cargado cerca de ti sale donde está de verdad; quien
no, donde su rutina dice que está a esta hora del día (`_spot_of` con la fase del
reloj), que es justo donde aparecería si fueras a buscarlo. Un maestro que todavía
no ha llegado al pueblo (por debajo de `Folk.ASKING`) no sale: no puedes saber dónde
está alguien a quien no conoces.

<!-- código: scripts/village.gd -->
**`scripts/village.gd`** (cambios)

```gdscript
func next_after(who: int) -> void:
	...


## Where everybody about is, for the map: whoever is streamed in where they
## stand, everybody else where their routine has them now. A teacher who has
## not come yet is nowhere, as in `stream`.
func whereabouts() -> Dictionary:
	var out := {}
	var phase: int = clock.moment()[1]
	for who: int in Folk.KINDS:
		if folk.has(who):
			out[who] = Grid.world_to_cell(folk[who].position)
		elif not (Folk.KINDS[who].has("teaches") and state(who) < Folk.ASKING):
			out[who] = _spot_of(who, phase)[0]
	return out
```
<!-- /código -->

Para cortar un fotograma de la hoja de un aldeano, el mapa necesita saber cuántas
columnas tiene. Es el `hframes` de `villager.tscn`, ocho, y se escribe como
constante en `Villager` para que el mapa la lea de ahí:

<!-- código: scripts/villager.gd -->
**`scripts/villager.gd`** (cambios)

```gdscript
const STANDING := Player.STANDING
## How many frames a row of their sheet has: the template's eight, as the
## scene's `hframes` says. The map reads it to cut one out.
const FRAMES := 8
```
<!-- /código -->

Y la tecla. Con `map` pulsada (y fuera de casa), `main.gd` abre la pantalla con todo
lo que va encima: tu casilla, las casillas de todos los edificios (`House.footprint`
de cada uno), las hogueras, los tablones de los puentes, dónde está la gente
(`_village.whereabouts()`) y la niebla.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
## Opening the workshop and reaching for a tool live here rather than in the
## player, because what you own is here. Note that closing the workshop does
## *not*: it pauses the tree, and a paused node gets no input, so the screen has
## to let itself out.
func _unhandled_input(event: InputEvent) -> void:
	# Building is a walk the game takes for you, and nothing starts until it is
	# over - not even the workshop, which would pause him halfway round.
	if _building or _handing:
		return
	if event.is_action_pressed("craft"):
		_refresh_craft()
		_craft.open()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("map") and not _indoors:
		# Everything the map shows belongs to this file, so it is handed over
		# rather than looked up: the screen keeps nothing between openings.
		_map.open(_player_cell(),
			_all.reduce(func(cells: Array, b: House) -> Array:
				return cells + House.footprint(b.origin), []),
			_fires.keys(), _decks.keys(), _village.whereabouts(), _seen_map)
		get_viewport().set_input_as_handled()
		return
	# Nine slots and nine keys, out of two tables. A kind's number is still its
	# key; the crops are simply shifted past the tools, which is what `SEED_KEY`
	# says and what the slots draw.
	for kind in Toolkit.KINDS:
		if event.is_action_pressed("slot_%d" % (kind + 1)):
			_hold(kind)
			get_viewport().set_input_as_handled()
			return
	for crop in Crop.KINDS:
		if event.is_action_pressed("slot_%d" % (crop + ToolSlot.SEED_KEY)):
			_sow_with(crop)
			get_viewport().set_input_as_handled()
			return
```
<!-- /código -->

## Pruébalo

Pulsa **F5** y pulsa **M**. Se abre el mapa de cerca, centrado en ti: el
cavernícola respira de pie sobre su sombra, y alrededor sólo se ve lo que tenías en
pantalla; el resto está bajo la niebla. Muévete con las flechas o WASD. Pulsa **X**
(o baja la rueda) dos veces para ver el mundo entero, y **Z** (o sube la rueda)
para volver a acercarte, hasta ver cada árbol grande; el centro de la ventana se
queda donde estaba y el dibujo nunca se ve borroso. Abajo pone en qué zona estás. Cierra con **M** o **Esc**:
mientras estaba abierto, el reloj no ha avanzado.

Camina un rato y vuelve a abrirlo: la zona que has recorrido se ha despejado, con
los bordes suaves. Si tienes una hoguera o un puente, aparecen como cuadrados
naranja y marrón. Los aldeanos que conoces salen pequeños, de frente, donde están o
donde les toca estar a esta hora.
