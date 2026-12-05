# 29. La música

Hasta ahora sólo suenan los efectos. En esta lección cada sitio tiene su música: la
llanada una, el bosque otra, la piedra fría de la cantera y las cumbres otra, el
agua otra. Al cruzar de una zona a otra, la pieza que sonaba se apaga mientras sube
la nueva, y cruzar una frontera suena a llegar a algún sitio.

## Una pieza por clase de sitio

Hay dieciséis zonas y no dieciséis piezas: eso sería un disco, no un juego. Las
zonas se agrupan por cómo se sienten y no por lo que son, así que la cantera, las
cumbres, el páramo y los riscos comparten la misma música de vacío frío, y el río,
el mar, el lago, la playa y la poza comparten una de agua abierta. Cuál le toca a cada zona es una
columna más de `World.ZONES`, `music`, junto a todo lo demás de la zona: una zona
nueva llega con su música por ser una fila.

Hay un detalle: el arroyo. Es tan estrecho que se vadea, y sería absurdo que la
música cambiara cada vez que pasas por encima de uno. Así que lleva `quiet: true`:
un sitio demasiado pequeño para ser un sitio, que no cambia la música porque a los
dos lados sigues en el mismo lugar.

<!-- código: scripts/world.gd -->
**`scripts/world.gd`** (cambios)

```gdscript
## Everything the zones differ in.
##
## `ground` is what it is made of: a tileset of two faces, or one plain tile for
## the places you never stand in. `lush` is how much of a tileset's ground wears
## its rich face - thick grass rather than bare earth, snow rather than stone, moss
## rather than leaf litter - and it is a column because it is most of what makes
## the snowfield a snowfield and the badland bare. It is not quite a percentage:
## 50 is half and half, but three waves added together bunch up in the middle, so
## the ends come fast - 42 is under a third rich, 58 is seven tenths, 62 four
## fifths. `walk` is whether your feet can be there -
## which is also what makes something scenery rather than a resource, because the
## active cell is the one under your feet, so a tree you cannot stand in is a tree
## you cannot fell. `sow` is whether seed takes, and it is the plain's one real
## privilege: the world is fifty times bigger but the farm is still the farm.
## `fish` is the percentage of that zone's cells with a shoal in them, zero for
## dry land. `finds` is what is scattered there, as percentages of its cells, in
## exactly the shape the old field's `SCATTER` had - a zone *is* a scatter, which
## is why "the forest is where the trees are" needed no new machinery.
## The forest's trees were halved when they were redrawn at PixelLab's size: at 24
## in a hundred, trees three cells across closed over the path, and over you.
## Then everything was halved again, every zone, keeping the proportions between
## them: a screen with something on every other step is a screen you pick your way
## through rather than look across, and what you find is worth more for being
## found. The deep forest is the exception, because its trees are not finds - you
## cannot walk in there - but the wall that says where the map ends.
##
## `step` is the noise his feet make on it. Four zones of water have one anyway
## and never use it, because a column with a hole in it is a column somebody has
## to remember is special.
##
## `music` is which of the four beds plays there. Four for sixteen zones, because
## sixteen pieces would be a record rather than a game: what a place sounds like
## is coarser than what it is, and the quarry, the snowline, the badland and the crags
## are all the same kind of empty.
const ZONES := {
	LLANADA: {
		"name": "la llanada", "ground": PLAIN, "lush": 58, "edge": 22, "walk": true, "sow": true,
		"fish": 0, "finds": {Harvestable.TREE: 2, Harvestable.ORE: 1,
			Harvestable.BUSH: 2, Harvestable.WOOD: 1, Harvestable.STONE: 1},
		"step": &"paso_hierba", "music": &"llanura",
	},
	BOSQUE: {
		"name": "el bosque", "ground": FOREST, "lush": 50, "edge": 20, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.TREE: 6, Harvestable.WOOD: 3,
			Harvestable.BUSH: 2},
		"step": &"paso_hierba", "music": &"bosque",
	},
	CANTERA: {
		"name": "la cantera", "ground": QUARRY, "lush": 45, "edge": 72, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.ORE: 10, Harvestable.STONE: 6},
		"step": &"paso_piedra", "music": &"piedra",
	},
	CUMBRES: {
		"name": "las cumbres", "ground": SNOWS, "lush": 62, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.ORE: 5, Harvestable.STONE: 3},
		"step": &"paso_piedra", "music": &"piedra",
	},
	PARAMO: {
		"name": "el páramo", "ground": BADLAND, "lush": 42, "edge": 78, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.ORE: 3, Harvestable.STONE: 1,
			Harvestable.BUSH: 1},
		"step": &"paso_piedra", "music": &"piedra",
	},
	MARISMA: {
		"name": "la marisma", "ground": MARSHES, "lush": 52, "walk": true, "sow": true,
		"fish": 0, "finds": {Harvestable.BUSH: 7, Harvestable.WOOD: 2},
		"step": &"paso_hierba", "music": &"llanura",
	},
	CIENAGA: {
		"name": "la ciénaga", "ground": BOGS, "lush": 50, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.BUSH: 6},
		"step": &"paso_hierba", "music": &"bosque",
	},
	PLAYA: {
		"name": "la playa", "ground": BEACH_SAND, "lush": 60, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.STONE: 1},
		"step": &"paso_arena", "music": &"agua",
	},
	VADO: {
		"name": "el vado", "ground": BEACH_SAND, "lush": 40, "walk": true, "sow": false,
		"fish": 0, "finds": {},
		"step": &"paso_arena", "music": &"llanura",
	},
	RIO: {
		"name": "el río", "ground": SHORE, "lush": 0, "walk": false, "sow": false,
		"fish": 6, "finds": {}, "step": &"paso_arena", "music": &"agua",
	},
	MAR: {
		"name": "el mar", "ground": SHORE, "lush": 0, "walk": false, "sow": false,
		"fish": 5, "finds": {}, "step": &"paso_arena", "music": &"agua",
	},
	POZA: {
		"name": "la poza", "ground": SHORE, "lush": 0, "walk": false, "sow": false,
		"fish": 9, "finds": {}, "step": &"paso_arena", "music": &"agua",
	},
	FRONDA: {
		"name": "la fronda", "ground": CANOPY, "lush": 0, "walk": false, "sow": false,
		"fish": 0, "finds": {Harvestable.TREE: 55}, "step": &"paso_hierba", "music": &"bosque",
	},
	LAGO: {
		"name": "el lago", "ground": SHORE, "lush": 0, "walk": false, "sow": false,
		"fish": 8, "finds": {}, "step": &"paso_arena", "music": &"agua",
	},
	# A brook: shallow enough to wade, so a line of water across the plain is
	# not a wall, and `quiet` so that stepping over one does not change the
	# music - the place is still the place on both sides.
	ARROYO: {
		"name": "el arroyo", "ground": SHORE, "lush": 0, "walk": true, "sow": false,
		"fish": 3, "finds": {}, "step": &"paso_arena", "music": &"llanura",
		"quiet": true,
	},
	RISCOS: {
		"name": "los riscos", "ground": CRAG, "lush": 75, "walk": false, "sow": false,
		"fish": 0, "finds": {Harvestable.ORE: 70}, "step": &"paso_piedra", "music": &"piedra",
	},
}
```
<!-- /código -->

## El tocadiscos

Las piezas están en `assets/audio/`: `llanura.mp3`, `bosque.mp3`, `piedra.mp3`,
`agua.mp3` y `menu.mp3`, que sonará en el menú de la próxima lección. `TRACKS` es
la tabla de todas, y cualquier otra decisión musical del juego es una referencia a
ella.

`Jukebox` tiene dos `AudioStreamPlayer`, y eso es toda la maquinaria. Cambiar la
pieza de un solo reproductor corta la música en seco en la frontera, y una frontera
es una mancha de dos casillas de ancho: la oirías saltar de una a otra mientras
caminas por el borde. Con dos, el que se va baja mientras el que llega sube.

`play` alterna entre los dos: pone la pieza nueva en el que estaba callado, la marca
para repetirse en bucle (en el propio stream, para que la tabla sea el único sitio
donde se nombra una pieza) y lanza un `Tween` en paralelo que sube uno hasta `LEVEL`
y baja el otro hasta `SILENT`. Al final para el que se ha ido, porque un reproductor
a -40 dB sigue decodificando un mp3 para nadie. El fundido dura `FADE`, 2,2
segundos: con medio segundo se nota la maquinaria, con dos se nota el sitio. Y
`LEVEL` está bastante bajo porque la música generada llega masterizada fuerte y
tiene que ir por debajo de todo lo demás.

Pedir la pieza que ya suena no hace nada. Eso deja a quien llama pedirla a cada
paso sin tener que acordarse de qué pidió la última vez.

El nodo y sus reproductores van con `PROCESS_MODE_ALWAYS`: la música no se para
con el inventario ni con el mapa. Una pausa que calla el mundo es una pausa que suena a
que el juego se ha colgado.

Crea `scripts/jukebox.gd`:

<!-- código: scripts/jukebox.gd -->
**`scripts/jukebox.gd`**

```gdscript
class_name Jukebox
extends Node

## The music, and the crossfade between one bed and the next.
##
## Four beds for sixteen zones, because sixteen would be a record rather than
## a game: the zones are grouped by what they feel like, not by what they are, so
## the quarry, the snowline and the badland share one piece of cold empty music
## and the river, the sea, the beach and the ponds share one of open water. Which
## group a zone belongs to is a `music` column in `World.ZONES`, next to
## everything else about it, so a zone you add arrives with a bed by being a row.
##
## Two players rather than one, and that is the whole of the machinery. Swapping
## the stream on a single player cuts the music dead at the boundary, and a
## boundary is a smudge two cells wide - you would hear it snap back and forth as
## you walked along it. With two, the outgoing one fades while the incoming one
## rises, and crossing a frontier sounds like arriving somewhere.

## Everything there is to play. A table, and every other music decision in the
## game is a reference into it.
const TRACKS := {
	&"menu": preload("res://assets/audio/menu.mp3"),
	&"llanura": preload("res://assets/audio/llanura.mp3"),
	&"bosque": preload("res://assets/audio/bosque.mp3"),
	&"piedra": preload("res://assets/audio/piedra.mp3"),
	&"agua": preload("res://assets/audio/agua.mp3"),
}

## How long a crossfade takes. Long, because this is ambience and not a cue: at
## half a second you notice the machinery, and at two you notice the place.
const FADE := 2.2

## Where a bed sits. Generated music arrives mastered loud, and this is meant to
## be under everything else rather than over it.
const LEVEL := -14.0

## Quiet enough to be off. Godot has no "silent" short of stopping the player, so
## the fade-out runs down to this and then stops it for real.
const SILENT := -40.0

var _players: Array[AudioStreamPlayer] = []
var _playing := &""
var _live := 0
var _fade: Tween


func _ready() -> void:
	# The music does not stop for the workshop or the map. A pause that silences
	# the world is a pause that sounds like the game crashed.
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 2:
		var player := AudioStreamPlayer.new()
		player.process_mode = Node.PROCESS_MODE_ALWAYS
		player.volume_db = SILENT
		add_child(player)
		_players.append(player)


## Puts a track on, fading whatever was playing out underneath it. Asking for the
## one already playing does nothing, which is what lets the caller ask on every
## step without having to remember what it asked last time.
func play(track: StringName) -> void:
	if track == _playing or not TRACKS.has(track):
		return
	_playing = track

	var going := _players[_live]
	_live = 1 - _live
	var coming := _players[_live]

	coming.stream = TRACKS[track]
	# Set on the stream rather than in the import settings, so the table above is
	# the only place a track is mentioned at all.
	coming.stream.loop = true
	coming.volume_db = SILENT
	coming.play()

	if _fade:
		_fade.kill()
	_fade = create_tween()
	_fade.set_parallel(true)
	_fade.tween_property(coming, "volume_db", LEVEL, FADE)
	_fade.tween_property(going, "volume_db", SILENT, FADE)
	# Stopping matters: a player left running at -40 dB is still decoding an mp3
	# for nobody.
	_fade.chain().tween_callback(going.stop)
```
<!-- /código -->

En `scenes/main.tscn` añade un `Node` llamado **`Jukebox`** con ese script, como
primer hijo de `Main`, justo encima de `Sound`:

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
[ext_resource type="Script" path="res://scripts/jukebox.gd" id="12_jukebox"]
[ext_resource type="Script" path="res://scripts/sound.gd" id="13_sound"]
[ext_resource type="Script" path="res://scripts/plot.gd" id="14_plot"]
[ext_resource type="PackedScene" path="res://scenes/bench.tscn" id="15_bench"]

[node name="Main" type="Node2D" unique_id=2028791780]
script = ExtResource("1_main")

[node name="Jukebox" type="Node" parent="."]
script = ExtResource("12_jukebox")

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

## Cambiar de pieza al cambiar de zona

En `main.gd`, `_zone` es la zona en la que estás, para su música; empieza en `-1`,
ninguna, para que el primer fotograma pida la pieza del sitio donde estés. En
`_process`, cada vez que cambias de casilla se mira la zona. Si es `quiet` (un
arroyo), cuenta como la zona de la que venías. Si es otra distinta, se le pide al tocadiscos su pieza.

Pero `_process` no corre mientras el juego está en pausa, y la cinemática del
principio lo pausa entero. Para que la música de la llanada empiece con el cuadro
y no cuando se disuelve, `_wake` se la pide al tocadiscos antes de pausar: el
tocadiscos suena también en pausa (`PROCESS_MODE_ALWAYS`), y cuando `_process`
vuelva a pedir la misma pieza, no pasará nada. El bloque de cambios trae `_wake`
y `_process` enteros, para sustituirlos.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
@onready var _shoals: Node2D = $Shoals
@onready var _jukebox: Jukebox = $Jukebox


var _look := Vector2i.ZERO
## Which zone you are in, for its music. `-1` is no zone at all, so waking up
## starts the plain's.
var _zone := -1


## The first morning: the opening shot, then he is asleep beside the hearth and
## gets up. Waking is the same nine frames as lying down to sleep, played
## backwards, so it costs no art and he gets up the way he lies down; its `lead`
## keeps him lying there through the dissolve.
##
## The game is paused while the painting plays - the clock, the HUD, him - and
## starts again the moment it begins to dissolve. The camera starts where the
## painting left off, its fire the same size (`Intro.handover_zoom`) in the same
## spot (`Intro.landing`, reached with the camera's `offset`), holds still for the
## dissolve and then pulls back and re-centres on him.
func _wake() -> void:
	_player.face(Vector2.RIGHT)
	var intro := Intro.new()
	add_child(intro)
	# The place's music starts under the painting, not after it: the jukebox
	# plays through a pause, and the zone check that would start it waits for
	# the game. Asking again then for the same piece changes nothing.
	_jukebox.play(World.ZONES[World.zone_at(_player_cell())]["music"])
	get_tree().paused = true
	await intro.revealing
	get_tree().paused = false
	_player.act(Player.WAKE)
	var camera: Camera2D = _player.get_node("Camera2D")
	var zoom := intro.handover_zoom()
	var fire := Grid.cell_to_world(World.HEARTH) + Campfire.RING - _player.position
	camera.zoom = Vector2.ONE * zoom
	camera.offset = fire - intro.landing() / zoom
	camera.reset_smoothing()
	var tween := create_tween().set_parallel()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(camera, "zoom", Vector2.ONE, OPENING_OUT).set_delay(Intro.REVEAL)
	tween.tween_property(camera, "offset", Vector2.ZERO, OPENING_OUT).set_delay(Intro.REVEAL)
	await tween.finished
	# Then the first thing there is to do: the camera goes in on the empty plot,
	# and on the way back he says what it wants.
	_show_site(_house, PLOT_ZOOM, &"casa")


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
		_room.store_lit = not _storable().is_empty()
		if host:
			host.highlight(not _room.store_lit and _village.ahead(true) == host)
		# Quiet while he is talking: the two balloons hang in the same place.
		_room.ask(_room.near_hearth(_player.position) and not _says.busy(), RELIGHT)
		# At his own hearth for the first time: what lighting it is for, and,
		# once it burns, what it lets him do.
		if _room.kind == House.HOME and _room.at_hearth(_player.position):
			_thought.think(&"dormir_casa" if _room.lit else &"hogar")
		return
	if not _building:
		for building: House in _all:
			if building.at_door(_player.position):
				_go_in(building)
				return
	_village.tend(_building)
	if _hearth_due and not (_building or _handing or _resting or _player.walking_to()):
		_hearth_due = false
		if _thought.think(&"cansado"):
			_show_hearth()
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
		# What a building still wants is always up over it, from wherever it can
		# be seen: a list you had to walk back to read was a list you forgot.
		# Only the one going up says nothing, because it has everything.
		building.ask(shown or not (_building and building == _site))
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
	var zone := World.zone_at(cell)
	# Somewhere too small to be a place - a brook - is the place either side.
	if World.ZONES[zone].get("quiet", false) and _zone >= 0:
		zone = _zone
	if zone != _zone:
		_zone = zone
		# Asked rather than remembered, because the jukebox already ignores
		# being asked for what it is playing.
		_jukebox.play(World.ZONES[zone]["music"])
	var chunk := _chunk_of(cell)
	if chunk != _chunk:
		_chunk = chunk
		_stream()
	_notice(cell)
```
<!-- /código -->

## Pruébalo

Pulsa **F5**. La música de la llanada entra poco a poco con la cinemática, y
sigue sonando cuando despiertas. Camina hasta el bosque: al cruzar la frontera
una pieza se apaga mientras sube la otra, sin cortes. Baja a la playa, o cruza el
río por un puente, y sonará la del agua; vadea un arroyo y la música no cambia.
Abre el inventario o el mapa: el juego se para, pero la música sigue sonando.
