# 28. El mapa

El mundo mide 280×280 casillas y la pantalla enseña unas treinta de ancho. En esta
lección la tecla `map` (M) abre un mapa: primero de cerca, con cada árbol y cada
piedra, desplazable con las teclas de andar; con `Z` o la rueda, el mundo entero.
Encima van tu casa, tus hogueras, tus puentes y tú mismo, y lo que aún no has visto
queda bajo una niebla.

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
el mapa. `_place` convierte una casilla en un punto del mapa con la escala de la
vista: `ZOOM / STEP` (1,5 píxeles por casilla) en el mapa entero, `DETAIL` (4) en
el de cerca. El de cerca se ve por una ventana (`WINDOW`) que empieza centrada en ti
y se desplaza con `move_left`, `move_right`, `move_up` y `move_down`.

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
## edge, with no frame and no margin of its own.

## The picture, and the two numbers that place things on it.
##
## `STEP` and `ZOOM` decide where a cell lands on the map: two and three means a
## cell is 1.5 pixels of map, so the whole 280 cell world is the 420 pixel square
## `draw_map.gd` writes. It is drawn at exactly its own size and never scaled.
const MAP := preload("res://assets/ui/map.png")
const STEP := 2
const ZOOM := 3

## And the close-up it opens on: `draw_map.gd`'s `DETAIL` pixels a cell, every
## tree and stone on it, seen through a `WINDOW` that starts on you and pans
## (`PAN` pixels a second) with the walking keys. `Z`, or the wheel, swaps
## between it and the whole world.
const DETAIL_MAP := preload("res://assets/ui/map_detail.png")
const DETAIL := 4
const WINDOW := Vector2(560.0, 420.0)
const PAN := 260.0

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
var _whole := false
var _pan := Vector2.ZERO
var _you := Vector2i.ZERO
var _house_at := []
var _fires := []
var _decks := []
var _time := 0.0


func _ready() -> void:
	set_process(false)


## Everything that is yours, handed over when the map is opened. Nothing is kept
## between openings, because `main.gd` is where all of it lives.
func show_world(you: Vector2i, house: Array, fires: Array, decks: Array,
		seen := PackedByteArray()) -> void:
	_fog = _mist(seen, MAP.get_size()) if not seen.is_empty() else null
	_fog_detail = _mist(seen, DETAIL_MAP.get_size()) if not seen.is_empty() else null
	_you = you
	_whole = false
	_pan = _clamped(Vector2(you) * DETAIL - WINDOW * 0.5)
	_house_at = house
	_fires = fires
	_decks = decks
	set_process(true)
	queue_redraw()


func rest() -> void:
	set_process(false)


func _process(delta: float) -> void:
	_time += delta
	if not _whole:
		_pan = _clamped(_pan + Input.get_vector("move_left", "move_right", "move_up",
			"move_down") * PAN * delta)
	queue_redraw()


## Between the close-up and the whole world.
func toggle_whole() -> void:
	_whole = not _whole
	queue_redraw()


func _clamped(pan: Vector2) -> Vector2:
	return pan.clamp(Vector2.ZERO, DETAIL_MAP.get_size() - WINDOW)


## How many map pixels a cell is, and which map pixel is at the window's
## corner, for the view showing.
func _scale() -> float:
	return float(ZOOM) / STEP if _whole else float(DETAIL)


func _corner() -> Vector2:
	return Vector2.ZERO if _whole else _pan.round()


## Where a cell's middle is, from the window's corner.
func _place(cell: Vector2i) -> Vector2:
	return Vector2(cell) * _scale() + Vector2.ONE * _scale() * 0.5 - _corner()


func _draw() -> void:
	var span := MAP.get_size() if _whole else WINDOW
	var panel := Rect2(((size - span) * 0.5).round()
		- Vector2(PAD, PAD), span + Vector2(PAD * 2.0, PAD * 2.0 + FOOTER))
	draw_rect(panel, BACK)
	draw_rect(panel, FRAME, false, 1.0)

	var at := panel.position + Vector2(PAD, PAD)
	if _whole:
		draw_texture(MAP, at)
		if _fog:
			draw_texture(_fog, at)
	else:
		draw_texture_rect_region(DETAIL_MAP, Rect2(at, span), Rect2(_corner(), span))
		if _fog_detail:
			draw_texture_rect_region(_fog_detail, Rect2(at, span), Rect2(_corner(), span))

	for deck: Vector2i in _decks:
		_mark(at, deck, BRIDGE)
	for fire: Vector2i in _fires:
		_mark(at, fire, FIRE)
	for cell: Vector2i in _house_at:
		_mark(at, cell, HOUSE)
	_mark_you(at)

	var font := get_theme_default_font()
	var font_size := get_theme_default_font_size()
	var line := at + Vector2(0.0, span.y + 9.0 + font.get_ascent(font_size))
	draw_string(font, line, "Estoy en %s"
		% World.ZONES[World.zone_at(_you)]["name"],
		HORIZONTAL_ALIGNMENT_LEFT, span.x, font_size, INK)
	draw_string(font, line, ("Z: de cerca" if _whole else "Flechas: mover  Z: todo")
		+ "  M: cerrar", HORIZONTAL_ALIGNMENT_RIGHT, span.x, font_size, FADED)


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
	if not _whole and not Rect2(Vector2.ZERO, WINDOW).has_point(middle):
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
	var span := MAP.get_size() if _whole else WINDOW
	if not Rect2(at, span).has_point(middle):
		return
	draw_rect(Rect2(middle - SOLE * 0.5, SOLE), SHADOW)

	var frame: int = Player.STANDING
	var cut := Rect2(Vector2(frame, Player.SOUTH) * _you_cell, _you_cell)
	# Whole pixels, always: half a pixel of offset resamples the sprite.
	var box := Vector2(middle.x - _you_cell.x * 0.5,
		middle.y - _you_cell.y + floor(sin(_time * BOB) + 1.0) - 1.0).round()
	box.y = maxf(box.y, at.y)
	draw_texture_rect_region(YOU_SHEET, Rect2(box, _you_cell), cut)
```
<!-- /código -->

## La pantalla del mapa

El mapa es una capa por encima de todo, como el taller: un `CanvasLayer`
autocontenido con `open()` y `close()`. Pausa el árbol mientras está abierto,
porque leer un mapa no es algo que se haga mientras corre el día. Por eso tiene que
cerrarse *él mismo*: un nodo en pausa no recibe teclado, así que lleva
`PROCESS_MODE_ALWAYS`, y la apertura vive en `main.gd` y el cierre aquí. Consume
la tecla que lo cierra (`set_input_as_handled`) y, al cerrar, devuelve el foco a
quien lo tenía. La cabecera ya habla de las otras capas y del diálogo de salir, que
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
	var zoom: bool = (event is InputEventKey and event.pressed and not event.echo
		and event.physical_keycode == KEY_Z) or (event is InputEventMouseButton
		and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,
			MOUSE_BUTTON_WHEEL_DOWN])
	if zoom:
		_chart.toggle_whole()
		get_viewport().set_input_as_handled()
		return
	if not (event.is_action_pressed("map") or event.is_action_pressed("ui_cancel")):
		return
	close()
	get_viewport().set_input_as_handled()


func open(you: Vector2i, house: Array, fires: Array, decks: Array,
		seen := PackedByteArray()) -> void:
	_was_focused = get_viewport().gui_get_focus_owner()
	_chart.show_world(you, house, fires, decks, seen)
	visible = true
	get_tree().paused = true


func close() -> void:
	visible = false
	# Stop the blink from ticking behind a screen nobody is looking at.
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
	# come back to one, is where a night's sleep gives you your strength back.
	var by_fire := false
	for fire: Campfire in _fires.values():
		var near := fire.position.distance_to(_player.position) < FIRE_ASKS
		fire.ask(not _building and near, RELIGHT)
		by_fire = by_fire or (near and fire.lit())
	if not by_fire:
		_left_fire = true
	elif _left_fire:
		_thought.think(&"junto_al_fuego")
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

Y la tecla. Con `map` pulsada (y fuera de casa), `main.gd` abre la pantalla con todo
lo que va encima: tu casilla, las casillas de todos los edificios (`House.footprint`
de cada uno), las hogueras, los tablones de los puentes y la niebla.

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
	if event.is_action_pressed("build"):
		if not _indoors:
			_on_build_requested()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("rest"):
		if not _indoors or _room.kind == House.HOME:
			_on_rest_requested()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("map") and not _indoors:
		# Everything the map shows belongs to this file, so it is handed over
		# rather than looked up: the screen keeps nothing between openings.
		_map.open(_player_cell(),
			_all.reduce(func(cells: Array, b: House) -> Array:
				return cells + House.footprint(b.origin), []),
			_fires.keys(), _decks.keys(), _seen_map)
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
pantalla; el resto está bajo la niebla. Muévete con las flechas o WASD y pulsa **Z**
para ver el mundo entero. Abajo pone en qué zona estás. Cierra con **M** o **Esc**:
mientras estaba abierto, el reloj no ha avanzado.

Camina un rato y vuelve a abrirlo: la zona que has recorrido se ha despejado, con
los bordes suaves. Si tienes una hoguera o un puente, aparecen como cuadrados
naranja y marrón.
