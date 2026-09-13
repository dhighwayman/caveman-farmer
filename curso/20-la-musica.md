# 20. La música de cada sitio

Diecinueve lecciones y el juego no hace ningún ruido. Esta le pone música: una
pieza en el menú y **cuatro camas de ambiente** que cambian según dónde estés, con
un fundido cruzado al pasar de una zona a otra.

Es una lección corta y casi toda es una decisión de diseño, no de código.

## Cinco piezas para trece zonas

La tentación es una pieza por zona. Trece piezas son un disco, no un juego: te
costarían trece encargos, veintitantos megas y, sobre todo, **no las oirías** —
cruzas de la cantera a las cumbres en diez segundos.

Las zonas se agrupan por **a qué suenan**, que es más grueso que lo que son:

| Cama | Zonas | A qué suena |
| --- | --- | --- |
| `llanura` | llanada, marisma, vado | Pastoral, abierta, sin prisa |
| `bosque` | bosque, ciénaga, fronda | Cerrada, oscura, atenta |
| `piedra` | cantera, cumbres, páramo | Fría, vacía, dura |
| `agua` | playa, río, mar, poza | Aireada, amplia, salitre |

La cantera, las cumbres y el páramo son sitios distintos y son **el mismo tipo de
vacío**. Eso es lo que justifica la agrupación, y no el ahorro.

Y como todo lo demás de una zona, cuál le toca es una columna:

```gdscript
	CANTERA: {
		"name": "la cantera", "ground": ROCK, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.ORE: 20, Harvestable.STONE: 12},
		"music": &"piedra", "chart": Color(0.56, 0.54, 0.50),
		"thought": "La cantera. Piedra a la vista por todas partes.",
	},
```

Una zona que añadas trae música por el hecho de ser una fila. Es la cuarta vez que
pasa lo mismo en este curso — el tile, la dispersión, el color del mapa y ahora el
sonido — y es exactamente el motivo de que todo esté en tablas.

## Dónde van los ficheros

La música **no se procesa**: Godot importa `.mp3` y `.ogg` tal cual, así que, a
diferencia del arte, no hay un `audio_src/` con un script que lo convierta. Los
cinco ficheros van directos a `assets/audio/`:

```
assets/audio/menu.mp3
assets/audio/llanura.mp3
assets/audio/bosque.mp3
assets/audio/piedra.mp3
assets/audio/agua.mp3
```

El apéndice cuenta con qué se generaron y con qué prompts.

## Dos reproductores, no uno

Crea `scripts/jukebox.gd`. Toda la maquinaria es esta decisión:

```gdscript
	var going := _players[_live]
	_live = 1 - _live
	var coming := _players[_live]
```

Con **un** reproductor, cambiar de pista corta la música en seco justo en la
frontera. Y una frontera aquí no es una línea: es un difuminado de dos casillas
(lección 15), así que andando por el borde del bosque oirías la música saltar
adelante y atrás varias veces. Con dos, la que se va baja mientras la que viene
sube, y cruzar una frontera suena a llegar a algún sitio.

El fundido es **largo a propósito**:

```gdscript
const FADE := 2.2
```

A medio segundo se nota la maquinaria; a dos segundos se nota el lugar. Esto es
ambiente, no un efecto de aviso.

Tres detalles que parecen menores y no lo son:

**`process_mode = ALWAYS`**, en el nodo y en los dos reproductores. El taller y el
mapa pausan el árbol, y una pausa que además apaga la música suena a que el juego
se ha colgado.

**Parar de verdad al terminar el fundido.** Godot no tiene «silencio» por debajo de
apagar el reproductor, así que la pista que sale baja hasta -40 dB y **entonces**
se para. Un reproductor a -40 dB sigue decodificando un mp3 para nadie.

**`LEVEL` a -14 dB.** La música generada llega masterizada a tope, y esto tiene que
ir por debajo de todo lo demás y no por encima.

**`scripts/jukebox.gd`**

```gdscript
class_name Jukebox
extends Node

## The music, and the crossfade between one bed and the next.
##
## Five tracks for thirteen zones, because thirteen would be a record rather than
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


## Fades everything out and stops, for leaving the field.
func hush() -> void:
	_playing = &""
	if _fade:
		_fade.kill()
	_fade = create_tween()
	for player in _players:
		_fade.parallel().tween_property(player, "volume_db", SILENT, FADE)
	_fade.chain().tween_callback(_stop_all)


func _stop_all() -> void:
	for player in _players:
		player.stop()
```

## Pedirla en cada paso

En `main.gd`, una línea donde ya se miraba en qué casilla estás:

```gdscript
	_jukebox.play(World.ZONES[World.zone_at(cell)]["music"])
```

Sin comprobar si ha cambiado. `play` ya ignora que le pidan lo que está sonando, y
**una de las dos partes tiene que hacer esa comprobación**: que la haga la que sabe
lo que suena, y así quien llama no tiene que acordarse de nada.

En el editor hace falta el nodo. En `scenes/main.tscn`, con `Main` seleccionado,
añade un hijo `Node` llamado `Jukebox`, ponlo el primero de todos y dale el script
`scripts/jukebox.gd`. Lo mismo en `scenes/menu.tscn`, y ahí `menu.gd` pide la suya
al arrancar.

Dos instancias y **no un autoload**, que es lo primero que se le ocurre a
cualquiera. Las dos escenas quieren música distinta y ninguna sobrevive a la otra:
al cambiar de escena, la del menú se libera con todo lo demás y la del campo
arranca su propio fundido desde el silencio. Un autoload existiría para compartir
algo que no se comparte.

Por eso `_on_play_pressed` tampoco funde nada al salir del menú: un fundido ahí
solo retrasaría el corte dos segundos y luego cortaría igual.

## Compruébalo

Pulsa F5.

1. En el menú suena su pieza.
2. Dale a Jugar: empieza otra, la de la llanura, subiendo desde el silencio.
3. Anda hacia el norte y cruza el vado al bosque: a mitad de camino la llanura se
   va y el bosque entra por debajo. No hay ningún corte.
4. Sigue hasta la cantera: cambia otra vez.
5. Vete al este hasta las cumbres: **no** cambia, porque comparten cama. Es a
   propósito.
6. Abre el taller con `I` o el mapa con `M`: la música sigue.
7. Vuelve al menú con `Esc`: la del menú otra vez.

## Ficheros al terminar

**`scripts/world.gd`**

```gdscript
class_name World
extends RefCounted

## The map: thirteen zones over 280 by 280 cells, and not one cell of it a node.
##
## The old field was 40x40 and was built in `_ready()`: a `Sprite2D` per tile and
## a node per prop. Fifty times the area is 78400 tiles and some eleven thousand
## props, which is not a bigger loop - it is a different design. So the world
## stopped being *built* and became something you can *ask*:
##
## - `ZONES` is the table. What a zone is called, what it is made of, whether you
##   can stand on it, sow it or fish it, and what grows there. Adding a zone is a
##   row, exactly like a prop, a tool or a moment of the day.
## - The geography is a **function**. `zone_at` works the answer out from a
##   handful of numbers - where the coast is, where the river runs, where the snow
##   starts - so nothing is generated up front, nothing is stored and nothing has
##   to be saved. Walking east for ten minutes costs no more memory than standing
##   still.
##
## Everything else follows from that. The ground is drawn from what the camera can
## see (`ground.gd`), the props and the walls exist only around you (`main.gd`),
## and both of them are free to forget, because asking again gives the same answer
## for ever. The one thing that is remembered is what *you* changed, which is a
## dictionary of the handful of cells you have actually touched.

const GRASS := preload("res://assets/tile_grass.png")
const GRASS_FLOWERS := preload("res://assets/tile_grass_flowers.png")
const LEAVES := preload("res://assets/tile_leaves.png")
const ROCK := preload("res://assets/tile_rock.png")
const SNOW := preload("res://assets/tile_snow.png")
const DIRT := preload("res://assets/tile_dirt_cracked.png")
const MARSH := preload("res://assets/tile_marsh.png")
const BOG := preload("res://assets/tile_bog.png")
const SAND := preload("res://assets/tile_sand.png")
const WATER := preload("res://assets/tile_water.png")
const SEA := preload("res://assets/tile_sea.png")
const CANOPY := preload("res://assets/tile_forest.png")

## The three transition strips, each eight edges by three wanderings. Which one a
## bank uses depends on what is lapping at it: the river and the ponds share one,
## the open sea has its own because its water is a different tile, and the deep
## forest gets the canopy fringe. Built by `import_art.py edges` out of the tiles
## either side of them, which is what makes them line up to the pixel.
const SHORE := preload("res://assets/tile_shore.png")
const COAST := preload("res://assets/tile_coast.png")
const FOREST_EDGE := preload("res://assets/tile_forest_edge.png")

## How many frames those strips hold: four straight edges and four corners, each
## drawn three ways so a long bank does not repeat every 32 pixels.
const EDGE_FRAMES := 24
const EDGE_VARIANTS := 3

const LLANADA := 0
const BOSQUE := 1
const CANTERA := 2
const CUMBRES := 3
const PARAMO := 4
const MARISMA := 5
const CIENAGA := 6
const PLAYA := 7
const VADO := 8
const RIO := 9
const MAR := 10
const POZA := 11
const FRONDA := 12

## Everything the zones differ in.
##
## `ground` is the tile it is made of. `walk` is whether your feet can be there -
## which is also what makes something scenery rather than a resource, because the
## active cell is the one under your feet, so a tree you cannot stand in is a tree
## you cannot fell. `sow` is whether seed takes, and it is the plain's one real
## privilege: the world is fifty times bigger but the farm is still the farm.
## `fish` is the percentage of that zone's cells with a shoal in them, zero for
## dry land. `finds` is what is scattered there, as percentages of its cells, in
## exactly the shape the old field's `SCATTER` had - a zone *is* a scatter, which
## is why "the forest is where the trees are" needed no new machinery.
##
## `music` is which of the five beds plays there. Five for thirteen zones, because
## thirteen pieces would be a record rather than a game: what a place sounds like
## is coarser than what it is, and the quarry, the snowline and the badland are all
## the same kind of empty.
##
## `chart` is the one pixel it gets on the map, and it is a column rather than a
## palette somewhere in `chart.gd` for the reason every other column is here: a
## zone you add is a row, and a zone that exists but has no colour on the map is a
## hole in it.
##
## `thought` is what he says to himself the first time he stands in it. Empty for
## water and for the deep forest, because you never do.
const ZONES := {
	LLANADA: {
		"name": "la llanada", "ground": GRASS, "walk": true, "sow": true,
		"fish": 0, "finds": {Harvestable.TREE: 4, Harvestable.ORE: 3,
			Harvestable.BUSH: 4, Harvestable.WOOD: 2, Harvestable.STONE: 2},
		"music": &"llanura", "chart": Color(0.47, 0.63, 0.31),
		"thought": "La llanada. Tierra blanda y abierta: aquí se puede sembrar.",
	},
	BOSQUE: {
		"name": "el bosque", "ground": LEAVES, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.TREE: 24, Harvestable.WOOD: 7,
			Harvestable.BUSH: 5},
		"music": &"bosque", "chart": Color(0.21, 0.38, 0.21),
		"thought": "El bosque. Aquí hay más madera que en toda la llanada.",
	},
	CANTERA: {
		"name": "la cantera", "ground": ROCK, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.ORE: 20, Harvestable.STONE: 12},
		"music": &"piedra", "chart": Color(0.56, 0.54, 0.50),
		"thought": "La cantera. Piedra a la vista por todas partes.",
	},
	CUMBRES: {
		"name": "las cumbres", "ground": SNOW, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.ORE: 9, Harvestable.STONE: 6},
		"music": &"piedra", "chart": Color(0.89, 0.91, 0.95),
		"thought": "Las cumbres. Hace frío, y la roca asoma entre la nieve.",
	},
	PARAMO: {
		"name": "el páramo", "ground": DIRT, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.ORE: 5, Harvestable.STONE: 3,
			Harvestable.BUSH: 1},
		"music": &"piedra", "chart": Color(0.60, 0.46, 0.31),
		"thought": "El páramo. Aquí no crece nada, pero la tierra está partida.",
	},
	MARISMA: {
		"name": "la marisma", "ground": MARSH, "walk": true, "sow": true,
		"fish": 0, "finds": {Harvestable.BUSH: 14, Harvestable.WOOD: 3},
		"music": &"llanura", "chart": Color(0.44, 0.50, 0.38),
		"thought": "La marisma. Barro blando, matas por todas partes y pozas.",
	},
	CIENAGA: {
		"name": "la ciénaga", "ground": BOG, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.BUSH: 12},
		"music": &"bosque", "chart": Color(0.24, 0.26, 0.20),
		"thought": "La ciénaga. Turba negra y agua quieta. Aquí no me quedo.",
	},
	PLAYA: {
		"name": "la playa", "ground": SAND, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.STONE: 2},
		"music": &"agua", "chart": Color(0.83, 0.75, 0.53),
		"thought": "Arena. El mar abierto empieza aquí.",
	},
	VADO: {
		"name": "el vado", "ground": SAND, "walk": true, "sow": false,
		"fish": 0, "finds": {},
		"music": &"llanura", "chart": Color(0.71, 0.66, 0.51),
		"thought": "Piedras que asoman. Por aquí se cruza el río sin mojarse.",
	},
	RIO: {
		"name": "el río", "ground": WATER, "walk": false, "sow": false,
		"fish": 6, "finds": {}, "music": &"agua", "chart": Color(0.29, 0.49, 0.63), "thought": "",
	},
	MAR: {
		"name": "el mar", "ground": SEA, "walk": false, "sow": false,
		"fish": 5, "finds": {}, "music": &"agua", "chart": Color(0.12, 0.27, 0.45), "thought": "",
	},
	POZA: {
		"name": "la poza", "ground": WATER, "walk": false, "sow": false,
		"fish": 9, "finds": {}, "music": &"agua", "chart": Color(0.31, 0.46, 0.56), "thought": "",
	},
	FRONDA: {
		"name": "la fronda", "ground": CANOPY, "walk": false, "sow": false,
		"fish": 0, "finds": {Harvestable.TREE: 55}, "music": &"bosque", "chart": Color(0.12, 0.22, 0.14), "thought": "",
	},
}

## The whole world, in cells. Fifty times the old field's 40x40, near enough:
## 78400 against 1600.
const SIZE := Vector2i(280, 280)

## How far beyond the world the scenery goes on. Only wide enough to fill the
## view once the camera stops at its limits, exactly as before - what is out
## there is deep forest to the north, west and south, and open sea to the east.
const BORDER := 8

## The geography, as the few numbers the map is actually made of.
##
## The coast runs down the east side and wanders by `COAST_SWING`; the beach is
## the last `BEACH` cells of land before it. The river runs west to east and
## empties into the sea, wandering by `RIVER_SWING` about `RIVER_Y` and widening
## from `RIVER_HALF` to `MOUTH_HALF` on the way down. The snowline caps the north,
## the dry páramo floors the south, and `BOSQUE_X` is where the woods give way to
## the quarry.
const COAST_X := 248
const COAST_SWING := 9
const BEACH := 4
const BEACH_SWING := 3
const RIVER_Y := 118
const RIVER_SWING := 13
const RIVER_HALF := 2
const MOUTH_HALF := 6
const SNOW_Y := 24
const SNOW_SWING := 6
const PARAMO_Y := 238
const PARAMO_SWING := 9
const BOSQUE_X := 140

## Where the river is shallow enough to walk. Each entry is a stretch of `x`, and
## there are two of them: one within sight of where you start, because a river
## that separates the plain from the forest has to be crossable before you own
## anything, and one far east for when you are coming back from the quarry.
##
## The rest of the river is a wall with two doors in it - until you learn to lay a
## bridge, which is `bridge.gd`.
const FORDS := [Vector2i(86, 92), Vector2i(188, 194)]

## The marsh: the delta the river leaves where it meets the sea, and how many of
## its cells are standing water rather than mud.
const MARISMA_X := 196
const MARISMA_DEPTH := 46
const POZA_CHANCE := 12

## The peat bog, which is simply somewhere rather than something the coast and the
## river imply - so unlike everything else here it is a shape rather than a rule.
##
## An ellipse with a wobbling edge and not a rectangle, and that is a lesson the
## map taught rather than the ground. On the ground the boundary dither hides a
## straight edge well enough that nobody notices; seen from above at one pixel per
## two cells, a perfect box is the one thing in the whole world that looks drawn
## by a machine.
const CIENAGA_AT := Vector2i(34, 48)
const CIENAGA_SIZE := Vector2(26.0, 18.0)
const CIENAGA_WOBBLE := 0.22

## Where you wake up on the first morning: in the plain, a few steps south of the
## first ford, so the river and the way across it are both the first things you
## see.
const START := Vector2i(89, 178)

## Added to a cell before it is hashed. Every scatter in the game is a hash of the
## coordinates, and a negative times an odd multiplier does not spread the same
## way a positive one does - the old border came out with a quarter as many shoals
## on its north bank as on its south for exactly this reason. The world now has
## cells outside itself, so every hash shifts first.
const SHIFT := 1024

## Which frame of a transition strip faces which way, for all sixteen ways water
## can surround a cell. The strips hold four straight edges and four corners, so a
## spit of land with water on three sides borrows the corner that turns its back
## on the open side. Index is the mask below; the frame is the group, and the
## wandering within it is picked per cell.
const TOP := 1
const RIGHT := 2
const BOTTOM := 4
const LEFT := 8
const EDGE_FRAME := [
	0, 0, 1, 5, 2, 0, 6, 5, 3, 4, 1, 4, 7, 7, 6, 4,
]

## The four neighbours, in mask order, so one loop builds the mask.
const AROUND := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]

## Roughly what fraction of the plain grows flowers, as a percentage.
const FLOWER_CHANCE := 12


## Which zone a cell belongs to.
##
## The one function the whole map comes out of, and it reads top to bottom like a
## description of the place: the sea first, because it is the one thing that
## carries on past the edge of the world, then everything outside, then the river,
## which cuts the land in two before the land is asked what it is.
static func zone_at(cell: Vector2i) -> int:
	var coast := COAST_X + roundi(_wave(cell.y, 13, 46) * COAST_SWING)
	if cell.x >= coast:
		return MAR
	if not inside(cell):
		return FRONDA

	# The river, taken before the beach so that it runs through it and out.
	var centre := RIVER_Y + roundi(_wave(cell.x, 7, 38) * RIVER_SWING)
	var half := RIVER_HALF + roundi((MOUTH_HALF - RIVER_HALF)
		* float(cell.x) / float(coast))
	if absi(cell.y - centre) <= half:
		for ford in FORDS:
			if cell.x >= ford.x and cell.x < ford.y:
				return VADO
		return RIO

	if cell.x >= coast - BEACH - roundi(_wave(cell.y, 29, 21) * BEACH_SWING):
		return PLAYA

	if cell.y < centre:
		if cell.y < SNOW_Y + roundi(_wave(cell.x, 23, 30) * SNOW_SWING):
			return CUMBRES
		if _in_cienaga(cell):
			return CIENAGA
		return BOSQUE if cell.x < BOSQUE_X + roundi(_wave(cell.y, 31, 26) * 8) \
			else CANTERA

	if cell.x >= MARISMA_X and cell.y < centre + MARISMA_DEPTH:
		# A pond is a cell of the marsh that happens to be under water, which is
		# why it is decided here with the rest of the geography rather than being
		# a column in the table: the marsh has ponds the way the north has snow.
		# Rolled per pair of cells rather than per cell, so a pond is a pool of
		# two or four and not a single tile of water in the mud.
		return POZA if roll(cell / 2, 907) < POZA_CHANCE else MARISMA
	if cell.y >= PARAMO_Y + roundi(_wave(cell.x, 47, 34) * PARAMO_SWING):
		return PARAMO
	return LLANADA


## Whether a cell is inside the bog. Two waves rather than an angle, because an
## `atan2` per cell is a real cost on a map that asks nineteen thousand of them and
## the wobble does not care where it comes from.
static func _in_cienaga(cell: Vector2i) -> bool:
	var away := Vector2(cell - CIENAGA_AT) / CIENAGA_SIZE
	var edge := 1.0 + (_wave(cell.x, 59, 13) + _wave(cell.y, 83, 11)) \
		* CIENAGA_WOBBLE
	return away.length_squared() < edge * edge


## Whether a cell is part of the world proper, as opposed to the scenery around
## it. Nothing outside is ever reachable, so this is only asked by `zone_at`.
static func inside(cell: Vector2i) -> bool:
	return Grid.in_bounds(cell, SIZE)


## Whether your feet can be there.
static func walkable(cell: Vector2i) -> bool:
	return ZONES[zone_at(cell)]["walk"]


## Whether seed takes there. The plain and the marsh, and nowhere else.
static func sowable(cell: Vector2i) -> bool:
	return ZONES[zone_at(cell)]["sow"]


## Whether there are fish under it, shoal or no shoal.
static func watery(cell: Vector2i) -> bool:
	return ZONES[zone_at(cell)]["fish"] > 0


## Whether this particular cell of water has a shoal in it.
##
## Fixed per cell rather than rolled, so a stretch of bank you learn is a good
## spot stays a good spot - and worked out on the spot rather than listed, which
## is what lets the sea be as big as it is.
static func has_shoal(cell: Vector2i) -> bool:
	var chance: int = ZONES[zone_at(cell)]["fish"]
	return chance > 0 and roll(cell, 45589) < chance


## Which prop stands on a cell, or `Harvestable.GONE` for bare ground. The same
## roll for every zone, read against that zone's own scatter, so the forest and
## the plain differ by a row in the table and nothing else.
static func prop_at(cell: Vector2i) -> int:
	var finds: Dictionary = ZONES[zone_at(cell)]["finds"]
	if finds.is_empty():
		return Harvestable.GONE
	var noise := roll(cell, 32452843)
	var edge := 0
	for kind in finds:
		edge += finds[kind]
		if noise < edge:
			return kind
	return Harvestable.GONE


## How far off its cell centre a prop is shoved, so a stand of trees does not
## line up on the grid and read as an orchard. Half a tile at most: any more and
## a trunk ends up in the cell next door, where nobody would think to stand.
static func prop_offset(cell: Vector2i) -> Vector2:
	var noise := roll(cell, 68111)
	return Vector2(noise % 17 - 8, (noise * 7) % 13 - 6)


## The tile a cell is drawn with, as `[texture, frame, frames]`.
##
## Three things happen here. A cell with water against it is drawn with the bank
## tile that faces the right way, which is what gives the river its shore and the
## sea its beach for free. A cell near another zone borrows its neighbour's tile
## now and then, so the boundary between the woods and the quarry is a scatter
## rather than a line - there are a hundred and fifty cells of it and a drawn
## frontier would need a strip per pair. And the plain grows its flowers.
static func ground_of(cell: Vector2i) -> Array:
	var zone := zone_at(cell)
	if ZONES[zone]["walk"] or zone == FRONDA:
		var mask := _water_around(cell)
		if mask != 0:
			var strip := _bank_strip(cell, zone)
			return [strip, EDGE_FRAME[mask] * EDGE_VARIANTS
				+ roll(cell, 15485863) % EDGE_VARIANTS, EDGE_FRAMES]
		if ZONES[zone]["walk"]:
			zone = _blurred(cell, zone)
	if zone == LLANADA and roll(cell, 73856093) < FLOWER_CHANCE:
		return [GRASS_FLOWERS, 0, 1]
	return [ZONES[zone]["ground"], 0, 1]


## Which bank tile a cell wears: the canopy fringe if it is deep forest, the
## beach if the sea is what is lapping at it, the river bank otherwise.
static func _bank_strip(cell: Vector2i, zone: int) -> Texture2D:
	if zone == FRONDA:
		return FOREST_EDGE
	for step: Vector2i in AROUND:
		if zone_at(cell + step) == MAR:
			return COAST
	return SHORE


## Which sides of a cell have a bank on them, as a mask.
##
## The river and the sea only. The marsh's ponds are water you can fish too, but
## they are puddles in mud, and the bank strips are pebbled sand with grass
## reaching in from the inland side - laid round a one-cell pond in the middle of
## a marsh, that draws a little sandy beach with a lawn on it. A bank belongs to
## something with two sides.
static func _water_around(cell: Vector2i) -> int:
	var mask := 0
	for i in AROUND.size():
		var step: Vector2i = AROUND[i]
		var zone := zone_at(cell + step)
		if zone == RIO or zone == MAR:
			mask |= 1 << i
	return mask


## The zone a cell is drawn as, which near a frontier is sometimes the one next
## door. One cell in three within two of the boundary, which is enough to read as
## the woods thinning out rather than stopping.
static func _blurred(cell: Vector2i, zone: int) -> int:
	if roll(cell, 19349663) >= 34:
		return zone
	var step: Vector2i = AROUND[roll(cell, 4256233) % AROUND.size()]
	var other := zone_at(cell + step * 2)
	return other if ZONES[other]["walk"] else zone


## A cell's own number from 0 to 99, for whichever scatter `salt` stands for.
## Every "roughly this fraction of the world" in the game comes through here.
static func roll(cell: Vector2i, salt: int) -> int:
	return absi(((cell.x + SHIFT) * salt) ^ ((cell.y + SHIFT) * 196613)) % 100


## A smooth wander between -1 and 1 along one axis: a hashed value every `period`
## cells, eased between them. This is what keeps the river and the coast from
## being straight lines without storing a single point of either.
static func _wave(along: int, seed: int, period: int) -> float:
	var step := floori(float(along) / period)
	var at := float(along - step * period) / period
	at = at * at * (3.0 - 2.0 * at)
	return lerpf(_hash(step, seed), _hash(step + 1, seed), at) * 2.0 - 1.0


static func _hash(i: int, seed: int) -> float:
	return float(absi(((i + SHIFT) * 73856093) ^ (seed * 19349663)) % 1024) / 1024.0
```

**`scripts/jukebox.gd`**

```gdscript
class_name Jukebox
extends Node

## The music, and the crossfade between one bed and the next.
##
## Five tracks for thirteen zones, because thirteen would be a record rather than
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


## Fades everything out and stops, for leaving the field.
func hush() -> void:
	_playing = &""
	if _fade:
		_fade.kill()
	_fade = create_tween()
	for player in _players:
		_fade.parallel().tween_property(player, "volume_db", SILENT, FADE)
	_fade.chain().tween_callback(_stop_all)


func _stop_all() -> void:
	for player in _players:
		player.stop()
```

**`scripts/menu.gd`**

```gdscript
extends Control

## Title screen: play, read what the keys do, or leave.
##
## The two overlays are the same pattern as the quit dialog and reuse it: a
## self-contained scene that knows how to show and hide itself, so the menu only
## has to say which button opens which.

const GAME := "res://scenes/main.tscn"

@onready var _play: Button = $Center/Box/Card/Inner/Play
@onready var _help: Button = $Center/Box/Card/Inner/Help
@onready var _quit: Button = $Center/Box/Card/Inner/Quit
@onready var _instructions: CanvasLayer = $Instructions
@onready var _quit_dialog: CanvasLayer = $QuitDialog
@onready var _jukebox: Jukebox = $Jukebox


func _ready() -> void:
	_play.pressed.connect(_on_play_pressed)
	_help.pressed.connect(_instructions.open)
	# The same dialog Escape opens, so leaving by mouse and leaving by keyboard
	# ask the same question.
	_quit.pressed.connect(_quit_dialog.open)
	# Focus it so the keyboard works without touching the mouse first.
	_play.grab_focus()
	_jukebox.play(&"menu")


func _on_play_pressed() -> void:
	# Nothing fades: changing the scene frees this jukebox with everything else in
	# it, and the field's own comes up under its own crossfade from silence. A
	# fade-out here would only delay the cut by two seconds and then cut anyway.
	get_tree().change_scene_to_file(GAME)
```

**`scripts/main.gd`**

```gdscript
extends Node2D

## Owns the world's state: what you carry, what you have made, what you have left
## in you, and everything you have changed about the map.
##
## What it no longer does is *build* the map. The field used to be 40x40 and was
## laid out cell by cell in `_ready()`; the world is now 280x280, which is fifty
## times the ground and about ninety-six thousand nodes if you keep doing that.
## So `World` answers what any cell is without being asked first, `ground.gd`
## draws the few hundred you can see, and this file keeps only two things around
## you: the props you could walk up to and the walls that stop you walking into
## water. Everything outside that square is forgotten, because asking again gives
## the same answer.
##
## The rules are unchanged, and still all here: this is the only place that spends
## energy, spends materials or mutates what you carry. Everything else reports
## upwards by signal.

const CropScene := preload("res://scenes/crop.tscn")
const PropScene := preload("res://scenes/prop.tscn")

## How much of the world is real at once, in cells to a chunk and chunks each way
## from the one you are standing in. Fifty by fifty cells, against a view of
## thirty by seventeen, so nothing is ever created or destroyed within sight.
##
## Keyed on the chunk rather than the cell on purpose: rebuilding every time you
## cross a cell is four times a second, and there is nothing to do most of those
## times. This way it happens once every ten cells and the work between is none.
const CHUNK := 10
const CHUNKS := 2

## Cells around the very first spot cleared of props, so the game does not begin
## with a tree drawn on top of you. It is written into `_worked` before anything
## is streamed in, which makes the clearing the first thing you ever changed about
## the world rather than a special case in the loop that builds it.
const CLEARING := 3

## A day's worth of work. Everything else is priced against this number: with a
## tree at 4 a hit, a full day fells about eight of them.
const MAX_ENERGY := 100

## What pushing a seed into the soil takes out of you, what pulling a ripe plant
## up does, and what banking a fire up and getting it lit does.
const PLANT_ENERGY := 2
const HARVEST_ENERGY := 1
const FIRE_ENERGY := 3

## How often stripping a bush turns up a seed as well as the herbs, as a
## percentage. This is where every seed in the game comes from to begin with:
## before you have a field you have bushes, and half of them are carrying
## something worth putting in the ground. After that a harvest pays you back in
## its own grain and the bushes stop mattering.
const SEED_CHANCE := 50

## Below this fraction of your energy you are tired. It is the energy bar's own
## threshold rather than a number of this file's, so the red bar means exactly
## "cansado": you drag your feet, and you cannot swing at anything.
const TIRED_BELOW := EnergyBar.WARN

## What a night beside a fire in the open leaves you with, against a roof's full
## hundred. Generous on purpose - a fire is already the thing you cannot sleep
## without, so the roof has to be worth having and not worth needing.
const ROUGH_SLEEP := 0.6

## What a cast takes out of you, and how often the line comes back with something.
const CAST_ENERGY := 2
const CATCH_CHANCE := 70

## How near a shoal has to be, in cells, to cast at it. Two, measured from the
## bank, is the far row of a narrow river - so both rows are within reach and
## nothing beyond them is.
const SHOAL_REACH := 2

## How near a fire has to be to sleep by it. One cell: you lie down beside it, or
## you do not lie down.
const FIRE_REACH := 1

## A cell nobody is ever standing in, so that the first comparison against it
## always differs.
const NOWHERE := Vector2i(1 << 30, 1 << 30)

@onready var _ground: Node2D = $Ground
@onready var _entities: Node2D = $Entities
@onready var _player: Player = $Entities/Player
@onready var _walls: StaticBody2D = $Walls
@onready var _highlight: Node2D = $Highlight
@onready var _hud: CanvasLayer = $HUD
@onready var _clock: Clock = $Clock
@onready var _craft: CanvasLayer = $CraftMenu
@onready var _map: CanvasLayer = $MapScreen
@onready var _thought: CanvasLayer = $Thought
@onready var _shoals: Node2D = $Shoals
@onready var _jukebox: Jukebox = $Jukebox

var _crops := {}  # Vector2i -> Node2D
var _props := {}  # Vector2i -> Harvestable, only the ones standing near you
## What the world no longer looks like: cell -> the kind that is there now, or
## `Harvestable.GONE` for nothing. The only record of your work on the map, and it
## holds one entry per cell you have actually touched rather than one per cell.
var _worked := {}
var _carried := {&"wood": 0, &"stone": 0, &"herb": 0, &"fish": 0}
var _tools := {}  # Toolkit kind -> uses left; only what you have actually made
## Crop kind -> grains of it in the bag, and which of them the hoe is set to put
## in the ground. Two dictionaries rather than four more entries in `_carried`,
## because the grain *is* the seed: sowing spends one of these and harvesting
## hands several back, so there is only ever one number per crop.
var _seeds := {}
var _sowing := Crop.NONE
var _held := Toolkit.NONE
var _energy := MAX_ENERGY
var _day := 1
var _house: House = null
var _fires := {}  # Vector2i -> Campfire
## The cells a bridge has laid a deck over. Water as far as `World` is concerned,
## and walkable as far as your feet are, which is the whole of what a bridge is.
var _decks := {}
var _resting := false
## Where the streaming last ran, and where the hints last looked. Both start
## nowhere, so that the first frame counts as arriving somewhere.
var _chunk := NOWHERE
var _cell := NOWHERE


func _ready() -> void:
	_player.position = Grid.cell_to_world(World.START)
	_jukebox.play(World.ZONES[World.zone_at(World.START)]["music"])
	_player.plant_requested.connect(_on_plant_requested)
	_player.gather_requested.connect(_on_gather_requested)
	_clear_start()
	_limit_camera()
	_clock.phase_changed.connect(_hud.show_phase)
	_clock.day_changed.connect(_on_day_changed)
	_clock.announce()
	_hud.tool_picked.connect(_hold)
	_craft.tool_picked.connect(_hold)
	_craft.craft_requested.connect(_on_craft_requested)
	_craft.seed_picked.connect(_sow_with)
	_show_tools()
	_show_seeds()


func _process(_delta: float) -> void:
	var cell := _player_cell()
	_highlight.visible = _walkable(cell)
	_highlight.position = Grid.cell_to_world(cell)
	if _house:
		_house.show_inside(_house.covers(cell))

	if cell == _cell:
		return
	_cell = cell
	# Asked on every step rather than remembered, because the jukebox already
	# ignores being asked for what it is playing - and one of the two has to do
	# that check, so it may as well be the one that knows.
	_jukebox.play(World.ZONES[World.zone_at(cell)]["music"])
	var chunk := _chunk_of(cell)
	if chunk != _chunk:
		_chunk = chunk
		_stream()
	_notice(cell)


## Opening the workshop and reaching for a tool live here rather than in the
## player, because what you own is here. Note that closing the workshop does
## *not*: it pauses the tree, and a paused node gets no input, so the screen has
## to let itself out.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("craft"):
		_refresh_craft()
		_craft.open()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("build"):
		_on_build_requested()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("rest"):
		_on_rest_requested()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("map"):
		# Everything the map shows belongs to this file, so it is handed over
		# rather than looked up: the screen keeps nothing between openings.
		_map.open(_player_cell(),
			House.footprint(_house.origin) if _house else [],
			_fires.keys(), _decks.keys())
		get_viewport().set_input_as_handled()
		return
	for kind in Toolkit.KINDS:
		if event.is_action_pressed("slot_%d" % (kind + 1)):
			_hold(kind)
			get_viewport().set_input_as_handled()
			return


## Clears the props off the spot you wake up on, by writing them out of the world
## before the world is first asked.
func _clear_start() -> void:
	for y in range(-CLEARING, CLEARING + 1):
		for x in range(-CLEARING, CLEARING + 1):
			var cell := World.START + Vector2i(x, y)
			if Vector2(Vector2i(x, y)).length() <= CLEARING:
				_worked[cell] = Harvestable.GONE


func _limit_camera() -> void:
	# Stop the camera at the scenery's outer edge so the void beyond is never
	# visible, which is what lets the border stay narrow.
	var camera: Camera2D = _player.get_node("Camera2D")
	var margin := World.BORDER * Grid.TILE_SIZE
	var half := Grid.TILE_SIZE * 0.5
	var field := Rect2(Grid.cell_to_world(Vector2i.ZERO) - half,
		Vector2(World.SIZE) * Grid.TILE_SIZE)
	camera.limit_left = int(field.position.x - margin.x)
	camera.limit_top = int(field.position.y - margin.y)
	camera.limit_right = int(field.end.x + margin.x)
	camera.limit_bottom = int(field.end.y + margin.y)


func _chunk_of(cell: Vector2i) -> Vector2i:
	return Vector2i(floori(float(cell.x) / CHUNK), floori(float(cell.y) / CHUNK))


## Brings the square of world around you into being, and lets the rest go.
##
## Three things live in that square: the props you could reach, the walls that
## make water water, and the ripples that say where the fish are. None of them is
## saved, because `World` can always say what belongs there and `_worked` says
## what you did to it.
func _stream() -> void:
	var span := (CHUNKS * 2 + 1) * CHUNK
	var live := Rect2i((_chunk - Vector2i.ONE * CHUNKS) * CHUNK,
		Vector2i(span, span))
	_stream_props(live)
	_stream_walls(live)
	_stream_shoals(live)


func _stream_props(live: Rect2i) -> void:
	for cell in _props.keys():
		if not live.has_point(cell):
			_props[cell].queue_free()
			_props.erase(cell)

	for y in range(live.position.y, live.end.y):
		for x in range(live.position.x, live.end.x):
			var cell := Vector2i(x, y)
			if _props.has(cell) or _crops.has(cell) or _fires.has(cell):
				continue
			if _house and _house.covers(cell):
				continue
			var kind: int = _worked.get(cell, World.prop_at(cell))
			if kind != Harvestable.GONE:
				_add_prop(cell, kind)
	_stand_in_front()


## The walls, as one static body rebuilt from whatever water is nearby.
##
## There used to be four of them, ringing a square field. Water is not a ring any
## more - it is a river that wanders, a sea with a coast, and ponds in a marsh -
## so the walls are worked out from the ground instead of drawn round it. Not one
## body per cell, though: each row of unwalkable cells is merged into runs first,
## which turns the river into a handful of long rectangles rather than a thousand
## little ones.
func _stream_walls(live: Rect2i) -> void:
	for old in _walls.get_children():
		_walls.remove_child(old)
		old.free()

	for y in range(live.position.y, live.end.y):
		var open := false
		var run := 0
		for x in range(live.position.x, live.end.x + 1):
			# One past the edge always counts as walkable, which is what closes
			# a run that reaches the far side.
			var solid := x < live.end.x and not _walkable(Vector2i(x, y))
			if solid and not open:
				open = true
				run = x
			elif not solid and open:
				open = false
				_add_wall(run, x, y)


func _add_wall(from_x: int, to_x: int, y: int) -> void:
	var half := Grid.TILE_SIZE * 0.5
	var rect := Rect2(Grid.cell_to_world(Vector2i(from_x, y)) - half,
		Vector2((to_x - from_x) * Grid.TILE_SIZE.x, Grid.TILE_SIZE.y))
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var collider := CollisionShape2D.new()
	collider.shape = shape
	collider.position = rect.get_center()
	_walls.add_child(collider)


func _stream_shoals(live: Rect2i) -> void:
	var spots := []
	for y in range(live.position.y, live.end.y):
		for x in range(live.position.x, live.end.x):
			var cell := Vector2i(x, y)
			if not _decks.has(cell) and World.has_shoal(cell):
				spots.append(Grid.cell_to_world(cell))
	_shoals.show_spots(spots)


func _add_prop(cell: Vector2i, kind: int) -> void:
	var prop := PropScene.instantiate()
	prop.kind = kind
	prop.position = Grid.cell_to_world(cell) + World.prop_offset(cell)
	prop.gathered.connect(_on_gathered)
	# Both of these write down what the world can no longer tell you: what this
	# cell has turned into, and that it is empty now.
	prop.became.connect(func(next: int) -> void: _worked[cell] = next)
	prop.emptied.connect(func() -> void:
		_worked[cell] = Harvestable.GONE
		_props.erase(cell))
	_entities.add_child(prop)
	_props[cell] = prop


## Puts the player last among the entities, which is the tie-break the Y sort uses
## when two things share a row.
##
## It matters because the active tile is the one under your feet: to work a tree you
## have to be standing *in* it, and both sprites then sit on the same `y`. Whoever
## was added last won, which was the tree - so the whole swing happened behind the
## trunk. Being last is the one place where "you are in front" is the right answer,
## and it costs nothing: anything genuinely below you still has the greater `y` and
## still draws in front.
func _stand_in_front() -> void:
	_entities.move_child(_player, -1)


func _player_cell() -> Vector2i:
	return Grid.world_to_cell(_player.position)


## Whether your feet can be somewhere. `World` says what the ground is; this adds
## the one thing the ground does not know about, which is the planks you have laid
## over it.
func _walkable(cell: Vector2i) -> bool:
	return _decks.has(cell) or World.walkable(cell)


# --------------------------------------------------------------------------
# What he notices
# --------------------------------------------------------------------------

## Points out whatever is worth pointing out about where you have just walked.
##
## Called once per cell you step into, and in order of importance: `think`
## returns whether the thought was news, so the first thing he has not worked out
## yet is the only thing he says. Everything he could notice is something this
## file already knew - which is why the tutorial needed no state of its own.
func _notice(cell: Vector2i) -> void:
	var zone := World.zone_at(cell)
	if _thought.think(StringName("zona_%d" % zone),
			World.ZONES[zone]["thought"]):
		return
	if zone == World.VADO and _thought.think(&"vado"):
		return
	# The second zone you ever stand in is the moment the world stops being one
	# field, and the moment a map is worth having.
	if zone != World.zone_at(World.START) and _thought.think(&"mapa"):
		return

	for step: Vector2i in _around(1):
		var prop: Harvestable = _props.get(cell + step)
		if prop and prop.workable() and _notice_prop(prop.kind):
			return

	if _notice_water(cell):
		return
	if World.sowable(cell) and not _props.has(cell) and not _crops.has(cell) \
			and _thought.think(&"sembrar"):
		return
	if Toolkit.can_pay(_carried, House.STAGES[House.FLOOR]["costs"]) \
			and _thought.think(&"refugio"):
		return


## What to think about a prop within arm's reach: how to work it if he has never
## worked one, how to work it *better* once he owns the tool for it.
func _notice_prop(kind: int) -> bool:
	if kind == Harvestable.TREE:
		return _thought.think(&"con_hacha") if _tools.has(Toolkit.AXE) \
			else _thought.think(&"talar")
	if kind == Harvestable.ORE:
		return _thought.think(&"con_pico") if _tools.has(Toolkit.PICK) \
			else _thought.think(&"mena")
	return _thought.think(&"recoger")


func _notice_water(cell: Vector2i) -> bool:
	var sea := false
	var fresh := false
	for step: Vector2i in _around(1):
		var zone := World.zone_at(cell + step)
		if zone == World.MAR:
			sea = true
		elif zone == World.RIO or zone == World.POZA:
			fresh = true
	if not sea and not fresh:
		return false
	if _tools.has(Toolkit.ROD) and _thought.think(&"con_cana"):
		return true
	if sea and _thought.think(&"mar"):
		return true
	if fresh and _thought.think(&"rio"):
		return true
	# Only once he knows what a river is for is a bridge worth thinking about.
	return fresh and _thought.known(&"rio") and _thought.think(&"puente")


## The offsets within `reach` cells, the cell itself included. Built rather than
## listed because the two callers want different reaches.
func _around(reach: int) -> Array:
	var steps := []
	for y in range(-reach, reach + 1):
		for x in range(-reach, reach + 1):
			steps.append(Vector2i(x, y))
	return steps


# --------------------------------------------------------------------------
# Working the land
# --------------------------------------------------------------------------

## Breaks the ground and puts a seed in it. Three things have to be true, and each
## of them is refused somewhere that can say why.
func _on_plant_requested() -> void:
	var cell := _player_cell()
	# Seed only takes where the table says it does, which is the plain and the
	# marsh. The world got fifty times bigger; the farm did not.
	if not World.sowable(cell) or _crops.has(cell) or _props.has(cell) \
			or _fires.has(cell):
		return
	# The house's floor is a floor. Nothing grows on it.
	if _house and _house.covers(cell):
		return
	# Bare hands do not break ground. The hoe has to be *in them*, like the rod
	# for a cast, because a tool you own but have not reached for is a tool you
	# are not using - and it wears, so a field costs more than the seed.
	if _held != Toolkit.HOE:
		_hud.deny_tool()
		_thought.think(&"azada")
		return
	if _seeds.get(_sowing, 0) <= 0:
		_hud.deny_seed()
		_thought.think(&"semillas")
		return
	if not _has_energy(PLANT_ENERGY) or not _player.act(Player.PLANT):
		return
	_spend(PLANT_ENERGY)
	_wear(Toolkit.HOE)
	var sown := _sowing
	_take_seed(sown)

	await _player.action_hit

	_ground.till(cell)

	var crop := CropScene.instantiate()
	crop.kind = sown
	crop.position = Grid.cell_to_world(cell)
	_entities.add_child(crop)
	_stand_in_front()
	_crops[cell] = crop


func _on_gather_requested() -> void:
	var cell := _player_cell()
	# A ripe plant comes first: it is standing on a cell nothing else can be on,
	# so there is nothing to be ambiguous about.
	var crop: Crop = _crops.get(cell)
	if crop and crop.ripe():
		_harvest(cell, crop)
		return

	var prop: Harvestable = _props.get(cell)
	# Asked before paying: a stripped bush must not cost anything to poke at.
	if not prop or not prop.workable():
		# Nothing to work underfoot, so what is in your hands decides what that
		# key means. The rod casts a line and the hoguera goes in the ground -
		# which is why neither fishing nor lighting a fire needed a key of its
		# own.
		if _held == Toolkit.FIRE:
			_light_fire(cell)
		elif _held == Toolkit.ROD and _water_near(cell):
			_cast(cell)
		return

	var recipe: Dictionary = Harvestable.KINDS[prop.kind]
	# Too worn out to swing at anything. Picking things up, planting and fishing
	# still work, which is what stops being tired from being a dead end.
	if recipe["action"] == Player.SWING and _tired():
		_hud.deny_energy()
		return
	# Priced with whatever is in your hands, and the tool wears the moment the
	# swing is paid for rather than when it lands - the same instant the energy
	# goes, so one refusal covers both. The right tool also changes how he goes
	# about it, so what you are holding is finally something you can see rather
	# than a number you have to remember.
	var helping := _helping_tool(prop.kind)
	var cost: int = recipe["energy"]
	var action: int = recipe["action"]
	if helping != Toolkit.NONE:
		cost = maxi(1, roundi(cost * Toolkit.DISCOUNT))
		action = Toolkit.KINDS[helping]["acts"]
	if not _has_energy(cost) or not _player.act(action):
		return
	_spend(cost)
	if helping != Toolkit.NONE:
		_wear(helping)
	var bare := prop.kind

	# Wait for the hands to actually arrive. `act` refused a second action, so
	# exactly one `action_hit` is coming and this cannot be left waiting.
	await _player.action_hit

	# Look the prop up again rather than trusting the one from before the wait:
	# a tree that ran out of hits freed itself while the arms were in the air.
	var still: Harvestable = _props.get(cell)
	if still:
		still.hit()

	# Having done it the hard way is the moment to think about the easy way, and
	# only then: an axe suggested before the first tree is a manual. The test is
	# that the thing you were hitting is no longer what it was - a felled tree is
	# still a prop on that cell, it is a log now, so "is it gone" would never
	# fire for the one case this is for.
	var after: Harvestable = _props.get(cell)
	if helping == Toolkit.NONE and (not after or after.kind != bare):
		if bare == Harvestable.TREE:
			_thought.think(&"hacha")
		elif bare == Harvestable.ORE:
			_thought.think(&"pico")


## Pulls a ripe plant up. It hands back several grains of itself, which is where
## every seed after the first comes from, and it leaves the soil tilled - a field
## you cleared once stays a field.
func _harvest(cell: Vector2i, crop: Crop) -> void:
	if not _has_energy(HARVEST_ENERGY) or not _player.act(Player.PICK):
		return
	_spend(HARVEST_ENERGY)

	await _player.action_hit

	# Looked up again rather than trusted, like the props: an await is long enough
	# for the world to have moved on.
	var still: Crop = _crops.get(cell)
	if not still:
		return
	_crops.erase(cell)
	_give_seed(still.kind, still.harvest())
	still.queue_free()
	_thought.think(&"cosecha")


## Takes one grain out of the bag, and forgets the crop entirely when that was the
## last one - `_seeds` holds only what you have, like every other dictionary here.
func _take_seed(kind: int) -> void:
	_seeds[kind] -= 1
	if _seeds[kind] <= 0:
		_seeds.erase(kind)
		_sowing = _first_seed()
	_show_seeds()


func _give_seed(kind: int, amount: int) -> void:
	_seeds[kind] = _seeds.get(kind, 0) + amount
	# The first seed you ever see is the one the hoe is set to, so that finding
	# one and sowing it is two actions rather than three.
	if _sowing == Crop.NONE:
		_sowing = kind
	_show_seeds()


## Whichever crop you still have grain of, in table order, or `Crop.NONE`.
func _first_seed() -> int:
	for kind in Crop.KINDS:
		if _seeds.has(kind):
			return kind
	return Crop.NONE


## Sets the hoe to a crop, if there is any of it left to sow.
func _sow_with(kind: int) -> void:
	if not _seeds.has(kind):
		return
	_sowing = kind
	_show_seeds()
	_refresh_craft()


func _show_seeds() -> void:
	_hud.show_seeds(_seeds, _sowing)


## Whether there is enough left for an action. Flashes the bar when there is
## not, because otherwise nothing on screen would explain the silence.
func _has_energy(amount: int) -> bool:
	if amount <= _energy:
		return true
	_hud.deny_energy()
	return false


func _spend(amount: int) -> void:
	_energy -= amount
	_hud.show_energy(_energy, MAX_ENERGY)
	# The one place energy leaves is the one place that can notice you are spent,
	# and the first time it does is the one moment "you need a fire" is useful.
	_player.tired = _tired()
	if _tired():
		_thought.think(&"cansado")


## Whether the day has caught up with you.
func _tired() -> bool:
	return float(_energy) / MAX_ENERGY <= TIRED_BELOW


# --------------------------------------------------------------------------
# Fishing
# --------------------------------------------------------------------------

## Whether there is any water at all within casting distance - the test for
## whether pressing the key with a rod out was even an attempt at fishing.
func _water_near(cell: Vector2i) -> bool:
	for step: Vector2i in _around(SHOAL_REACH):
		if World.watery(cell + step):
			return true
	return false


## Whether any shoal is within casting distance. Asks the world cell by cell
## rather than keeping a list, which is what lets the sea be the size it is.
func _shoal_near(cell: Vector2i) -> bool:
	for step: Vector2i in _around(SHOAL_REACH):
		if not _decks.has(cell + step) and World.has_shoal(cell + step):
			return true
	return false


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
	if not _shoal_near(cell):
		_hud.deny_catch()
		return
	if not _has_energy(CAST_ENERGY) \
			or not _player.act(Toolkit.KINDS[Toolkit.ROD]["acts"]):
		return
	_spend(CAST_ENERGY)
	_wear(Toolkit.ROD)

	await _player.action_hit

	if randi() % 100 < CATCH_CHANCE:
		_on_gathered(&"fish", 1)
	else:
		_hud.deny_catch()


# --------------------------------------------------------------------------
# Fire, shelter and sleep
# --------------------------------------------------------------------------

## Puts the fire you are carrying on the ground and lights it.
func _light_fire(cell: Vector2i) -> void:
	if not _walkable(cell) or _props.has(cell) or _crops.has(cell) \
			or _fires.has(cell):
		_hud.deny_materials()
		return
	if not _has_energy(FIRE_ENERGY) \
			or not _player.act(Toolkit.KINDS[Toolkit.FIRE]["acts"]):
		return
	_spend(FIRE_ENERGY)
	# Spent when the crouch is paid for, like every other tool: what you are
	# carrying is a hearth's worth of wood, and it stops being yours here.
	_wear(Toolkit.FIRE)

	await _player.action_hit

	var fire := Campfire.new()
	fire.cell = cell
	fire.position = Grid.cell_to_world(cell)
	fire.died.connect(func() -> void: _fires.erase(cell))
	_entities.add_child(fire)
	_stand_in_front()
	_fires[cell] = fire
	_thought.think(&"hoguera_puesta")


## The fire you could lie down beside, or null.
func _fire_near(cell: Vector2i) -> Campfire:
	for step: Vector2i in _around(FIRE_REACH):
		var fire: Campfire = _fires.get(cell + step)
		if fire:
			return fire
	return null


## Sleeps until dawn, beside a fire, because there is nowhere else to sleep.
##
## This is the one rule the night got: time no longer hands your energy back and
## neither does lying down on bare ground. A fire has to be burning next to you,
## it burns one of its nights for the trouble, and a roof over the two of you is
## what makes the difference between waking up whole and waking up most of the
## way there.
func _on_rest_requested() -> void:
	# The animation and the blink are both awaited, so guard against lying down
	# twice while they play.
	if _resting:
		return
	var fire := _fire_near(_player_cell())
	if not fire:
		_hud.deny_energy()
		_thought.think(&"sin_hoguera")
		return
	if not _player.act(Player.REST):
		return
	_resting = true

	var indoors := _house != null and _house.finished() \
		and _house.covers(_player_cell())

	# He sits down, settles, and falls asleep. Only then does the screen go: the
	# old cut came a third of a second after the key, which read as a teleport.
	await _player.action_hit
	fire.burn()
	await _hud.blink()

	_clock.skip_to_dawn()
	_energy = MAX_ENERGY if indoors else int(MAX_ENERGY * ROUGH_SLEEP)
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	_resting = false
	if not indoors:
		_thought.think(&"al_raso")


## Puts up the next stage of the shelter, founding one under your feet if there is
## not one yet - or lays a bridge, if you are standing on a bank with water in
## front of you. One key, because they are the same intention: make this place
## somewhere you can be.
func _on_build_requested() -> void:
	var cell := _player_cell()

	# The bank goes first. A house on the water's edge was never going to happen,
	# and a bridge from anywhere else cannot, so there is nothing to be ambiguous
	# about.
	if not (_house and _house.covers(cell)) and _lay_bridge(cell):
		return

	if not _house:
		if not _room_for_house(cell):
			_hud.deny_materials()
			return
		if not _pay_for(House.STAGES[House.FLOOR]):
			return
		_found_house(cell)
		_refresh_craft()
		return

	var stage: int = _house.next_stage()
	# You have to be standing in it. A house you can finish from across the field
	# is a menu entry, not a place.
	if stage == House.DONE or not _house.covers(cell):
		_hud.deny_materials()
		return
	if not _pay_for(House.STAGES[stage]):
		return
	_house.advance()
	_refresh_craft()


## Lays planks over the water in front of you, and says whether that is what the
## key was for. Whichever of the four sides has water with land beyond it wins;
## on a bank there is only ever one.
func _lay_bridge(cell: Vector2i) -> bool:
	for step: Vector2i in World.AROUND:
		var span := Bridge.span(cell, step)
		if span.is_empty():
			continue
		if not _pay_for(Bridge.price(span)):
			# It was a bridge you were asking for, and you could not afford it.
			# Saying so is the answer; falling through to found a house on the
			# bank would not be.
			return true
		var bridge := Bridge.new()
		bridge.cells = span
		bridge.step = step
		# Under the entities and over the ground, which is exactly where a deck
		# belongs: you walk on it, and it never hides you.
		_ground.add_child(bridge)
		for deck: Vector2i in span:
			_decks[deck] = true
		# The walls were built when those cells were still water.
		_stream()
		return true
	return false


## Whether a house centred here would fit: on ground you can stand on, with
## nothing already standing, growing or burning on it.
func _room_for_house(centre: Vector2i) -> bool:
	for cell in House.footprint(centre):
		if not World.walkable(cell) or _props.has(cell) or _crops.has(cell) \
				or _fires.has(cell):
			return false
	return true


func _found_house(centre: Vector2i) -> void:
	_house = House.new()
	_house.origin = centre
	_house.position = Grid.cell_to_world(centre)
	# In `Entities` so the Y sort puts the walls in front of you when you are
	# behind them, the same way it already does with the trees.
	_entities.add_child(_house)
	_stand_in_front()
	_ground.lay_floor(House.footprint(centre))


## Charges a building stage, in materials and in effort, or refuses without taking
## anything. Both halves are checked before either is spent, so a stage can never
## half-happen and leave you paying twice for it.
func _pay_for(stage: Dictionary) -> bool:
	var costs: Dictionary = stage["costs"]
	if not Toolkit.can_pay(_carried, costs):
		_hud.deny_materials()
		return false
	if not _has_energy(stage["energy"]):
		return false
	for resource in costs:
		_carried[resource] -= costs[resource]
		_hud.show_amount(resource, _carried[resource])
	_spend(stage["energy"])
	return true


# --------------------------------------------------------------------------
# What you carry and what you have made
# --------------------------------------------------------------------------

## The tool in your hands, if it is the one this job wants and has anything left
## in it. Anything else - empty hands, the wrong tool, a broken one - is
## `Toolkit.NONE`, so the caller has one thing to test.
func _helping_tool(prop_kind: int) -> int:
	if _tools.get(_held, 0) <= 0:
		return Toolkit.NONE
	return _held if Toolkit.KINDS[_held]["helps"] == prop_kind else Toolkit.NONE


## Puts a tool in your hands, or back down if it was already there. Reaching for
## a slot you have made nothing for does nothing at all.
func _hold(kind: int) -> void:
	if not _tools.has(kind):
		return
	_held = Toolkit.NONE if _held == kind else kind
	if _held == Toolkit.FIRE:
		_thought.think(&"hoguera_mano")
	_show_tools()
	_refresh_craft()


## Uses a tool up by one job, and drops it out of the bag when there is nothing
## left of it.
func _wear(kind: int) -> void:
	_tools[kind] -= 1
	if _tools[kind] <= 0:
		_tools.erase(kind)
		if _held == kind:
			_held = Toolkit.NONE
	_show_tools()


func _on_craft_requested(kind: int) -> void:
	# Asked again here rather than trusting the greyed-out button: the workshop
	# decides what to draw, this decides what happens.
	if not Toolkit.affordable(_carried, kind):
		return

	var costs: Dictionary = Toolkit.KINDS[kind]["costs"]
	for resource in costs:
		_carried[resource] -= costs[resource]
		_hud.show_amount(resource, _carried[resource])

	# Making one you already carry leaves it as good as new instead of handing
	# you a second: two axes of different wear in the same pair of hands is not a
	# decision worth having.
	_tools[kind] = Toolkit.KINDS[kind]["uses"]
	# Straight into empty hands, so the first thing you make is ready to use.
	if _held == Toolkit.NONE:
		_hold(kind)

	_show_tools()
	_refresh_craft()


func _show_tools() -> void:
	_hud.show_tools(_tools, _held)


func _refresh_craft() -> void:
	_craft.show_state(_carried, _tools, _held, _energy, MAX_ENERGY, _day, _house,
		_seeds, _sowing)


## Dawn no longer hands your energy back - sleeping does, and where you sleep is
## what decides how much. Time passing is not rest.
func _on_day_changed(day: int) -> void:
	_day = day
	_hud.show_day(day)


func _on_gathered(resource: StringName, amount: int) -> void:
	_carried[resource] += amount
	_hud.show_amount(resource, _carried[resource])
	# Half the bushes are carrying a seed as well as their herbs, and which seed
	# is a roll rather than a rule: the four crops arrive in the order the field
	# happens to hand them to you.
	if resource == &"herb" and randi() % 100 < SEED_CHANCE:
		_give_seed(randi() % Crop.KINDS.size(), 1)
		_thought.think(&"semilla_hallada")
	# The moment the bag is worth opening is the moment something in it is worth
	# making, and this is the one function that watches the bag fill up.
	for kind in Toolkit.KINDS:
		if Toolkit.affordable(_carried, kind):
			_thought.think(&"taller")
			return
```

**`scenes/menu.tscn`**

```
[gd_scene load_steps=6 format=3]

[ext_resource type="Script" path="res://scripts/menu.gd" id="1_menu"]
[ext_resource type="PackedScene" path="res://scenes/quit_dialog.tscn" id="2_quit"]
[ext_resource type="Texture2D" path="res://assets/ui/menu_bg.png" id="3_bg"]
[ext_resource type="Texture2D" path="res://assets/ui/emblem.png" id="4_emblem"]
[ext_resource type="PackedScene" path="res://scenes/instructions.tscn" id="5_help"]
[ext_resource type="Script" path="res://scripts/jukebox.gd" id="6_jukebox"]

[node name="Menu" type="Control"]
layout_mode = 3
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
script = ExtResource("1_menu")

[node name="Background" type="TextureRect" parent="."]
layout_mode = 1
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
texture = ExtResource("3_bg")
expand_mode = 1
stretch_mode = 6

[node name="Center" type="CenterContainer" parent="."]
layout_mode = 1
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2

[node name="Box" type="VBoxContainer" parent="Center"]
layout_mode = 2
theme_override_constants/separation = 6

[node name="Emblem" type="TextureRect" parent="Center/Box"]
layout_mode = 2
texture = ExtResource("4_emblem")
stretch_mode = 3

[node name="Card" type="PanelContainer" parent="Center/Box"]
layout_mode = 2

[node name="Inner" type="VBoxContainer" parent="Center/Box/Card"]
layout_mode = 2
theme_override_constants/separation = 8

[node name="Title" type="Label" parent="Center/Box/Card/Inner"]
layout_mode = 2
theme_override_font_sizes/font_size = 18
text = "Caveman Farmer"
horizontal_alignment = 1

[node name="Play" type="Button" parent="Center/Box/Card/Inner"]
custom_minimum_size = Vector2(96, 0)
layout_mode = 2
text = "Jugar"

[node name="Help" type="Button" parent="Center/Box/Card/Inner"]
custom_minimum_size = Vector2(96, 0)
layout_mode = 2
text = "Instrucciones"

[node name="Quit" type="Button" parent="Center/Box/Card/Inner"]
custom_minimum_size = Vector2(96, 0)
layout_mode = 2
text = "Salir"

[node name="QuitDialog" parent="." instance=ExtResource("2_quit")]

[node name="Instructions" parent="." instance=ExtResource("5_help")]

[node name="Jukebox" type="Node" parent="."]
script = ExtResource("6_jukebox")
```

**`scenes/main.tscn`**

```
[gd_scene format=3 uid="uid://cunr3b5g8jare"]

[ext_resource type="Script" uid="uid://hexjxobnbboy" path="res://scripts/main.gd" id="1_main"]
[ext_resource type="Script" uid="uid://br8dkad2hgwt0" path="res://scripts/highlight.gd" id="2_highlight"]
[ext_resource type="PackedScene" path="res://scenes/player.tscn" id="3_player"]
[ext_resource type="PackedScene" path="res://scenes/quit_dialog.tscn" id="4_quit"]
[ext_resource type="PackedScene" path="res://scenes/hud.tscn" id="5_hud"]
[ext_resource type="Script" uid="uid://bg6t0pes637td" path="res://scripts/clock.gd" id="6_clock"]
[ext_resource type="PackedScene" path="res://scenes/craft_menu.tscn" id="7_craft"]
[ext_resource type="Script" uid="uid://ccjeygbke682l" path="res://scripts/shoals.gd" id="8_shoals"]
[ext_resource type="Script" path="res://scripts/ground.gd" id="9_ground"]
[ext_resource type="PackedScene" path="res://scenes/thought.tscn" id="10_thought"]
[ext_resource type="PackedScene" path="res://scenes/map_screen.tscn" id="11_map"]
[ext_resource type="Script" path="res://scripts/jukebox.gd" id="12_jukebox"]

[node name="Main" type="Node2D" unique_id=2028791780]
script = ExtResource("1_main")

[node name="Jukebox" type="Node" parent="."]
script = ExtResource("12_jukebox")

[node name="Clock" type="CanvasModulate" parent="." unique_id=1399128379]
script = ExtResource("6_clock")

[node name="Ground" type="Node2D" parent="." unique_id=530614623]
script = ExtResource("9_ground")

[node name="Shoals" type="Node2D" parent="." unique_id=1485892007]
script = ExtResource("8_shoals")

[node name="Highlight" type="Node2D" parent="." unique_id=1404450633]
script = ExtResource("2_highlight")

[node name="Walls" type="StaticBody2D" parent="."]

[node name="Entities" type="Node2D" parent="." unique_id=1318997843]
y_sort_enabled = true

[node name="Player" parent="Entities" unique_id=1660768600 instance=ExtResource("3_player")]

[node name="HUD" parent="." unique_id=918535596 instance=ExtResource("5_hud")]

[node name="QuitDialog" parent="." unique_id=250188503 instance=ExtResource("4_quit")]
leaves_to = "res://scenes/menu.tscn"

[node name="CraftMenu" parent="." unique_id=2044189491 instance=ExtResource("7_craft")]

[node name="MapScreen" parent="." instance=ExtResource("11_map")]

[node name="Thought" parent="." instance=ExtResource("10_thought")]
```

## Y ahora qué

Hay música pero el mundo sigue mudo: el hacha no hace ruido al morder el tronco y
el sedal entra en el agua en silencio. Eso son los efectos, y es un problema
distinto — no una cama que se cruza con otra, sino un sonido que tiene que sonar
**en el fotograma exacto** en que las manos llegan.
