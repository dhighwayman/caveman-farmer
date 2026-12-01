# 4. El agua

Hasta ahora el río y el mar son sólo un dibujo: se puede andar por encima. Al
terminar esta lección tendrán una orilla de arena allí donde tocan tierra, y unos
muros invisibles que no dejan entrar en ellos. Esos muros no se levantan para todo
el mundo, sino sólo en un cuadrado alrededor del cavernícola, que se rehace a
medida que anda.

## Orillas de arena

`tileset_shore.png` es distinto de los demás tilesets: no son las dos caras de una
zona, sino agua (la cara pobre, por eso el `lush` del río y del mar es 0) y arena
(la rica). Con él, cualquier casilla de tierra que tenga agua alrededor se dibuja
como un trozo de orilla.

La orilla no puede ir por parches de 2×2 como el resto del suelo: el río se decide
casilla a casilla, y una orilla dibujada de dos en dos pondría agua sobre casillas
que se pisan. Así que `_bank` trabaja por casilla:

- `_water_ring` (que ya existía) da una máscara de cuáles de los ocho vecinos son
  agua honda: río, mar o lago, no las pozas de la marisma, que son charcos en el
  barro y no merecen una playita.
- Un cuarto de baldosa sólo enseña su esquina y los dos lados que la tocan
  (`QUARTER_BITS`). `_bank` elige el cuarto que cubre más agua de la que hay
  alrededor (`_bits` cuenta los bits), y la baldosa que tiene justo esa agua en
  esa esquina y arena en el resto.
- Una franja de tierra con agua a los dos lados opuestos es lo único que un cuarto
  no puede dibujar: enseña uno de los lados y el otro toca el agua sin borde.

`ground_of` mira eso antes que nada. Y como una casilla de orilla no se parece a
ninguna zona, `look_of` devuelve para ella `BANKED`, un valor que no es ninguna
zona. Recuerda que en un bloque **(cambios)** cada miembro que aparece se sustituye
entero, y que lo nuevo va pegado al que tiene encima.

<!-- código: scripts/world.gd -->
**`scripts/world.gd`** (cambios)

```gdscript
## What a cell is drawn with, as `[texture, region]`: the 32 pixels of which
## picture go there.
##
## Two things happen here. A cell with water against it is drawn as a piece of
## sand bank cut to face the water, which is what gives the river its shore and
## the sea its beach for free. Everywhere else, the cell is its quarter of its
## patch's tile. Where two zones meet the cell is still all its own zone: the
## ragged line between them is drawn on top, by `ground.gd`, from `look_of` and
## `ground_as`.
static func ground_of(cell: Vector2i) -> Array:
	var zone := zone_at(cell)
	if zone == FRONDA:
		var mask := _water_around(cell)
		if mask != 0:
			var frame: int = EDGE_FRAME[mask] * EDGE_VARIANTS \
				+ roll(cell, 15485863) % EDGE_VARIANTS
			return [FOREST_EDGE, Rect2(Vector2(frame, 0) * Grid.TILE_SIZE, Grid.TILE_SIZE)]
	if ZONES[zone]["walk"]:
		var wet := _water_ring(cell)
		if wet != 0:
			return _bank(cell, wet)
	return ground_as(cell, ground_zone(cell))


static func ground_as(cell: Vector2i, zone: int) -> Array:
	...


## What a cell looks like, for the purpose of deciding where a frontier is
## drawn: its zone, or `BANKED` for a cell of sand bank, which looks like none of
## them.
const BANKED := -1


static func look_of(cell: Vector2i) -> int:
	var zone := zone_at(cell)
	if ZONES[zone]["walk"] and _water_ring(cell) != 0:
		return BANKED
	return ground_zone(cell)


static func _smooth(patch: Vector2i, size: float, salt: int) -> float:
	...


## A cell of bank: one quarter of a shore tile, chosen so that its corner faces
## the water.
##
## The shore tileset is drawn at 64 pixels like the others, but the river is
## decided cell by cell, so a bank cannot wait for a patch: it is one cell wide
## and it has to face the water that is actually there. A quarter of a tile only
## shows its own corner and the two sides beside it, so the quarter picked is the
## one that covers the most of the water round this cell, and the tile is the one
## with exactly that water against that corner and sand everywhere else. A strip
## of land with water on two opposite sides is the one thing a quarter cannot
## draw; it shows the side it can, and the other meets the water with no edge.
static func _bank(cell: Vector2i, wet: int) -> Array:
	var best: Array[Vector2i] = []
	var most := 0
	for quarter: Vector2i in QUARTER_BITS:
		var covers := _bits(wet & QUARTER_BITS[quarter])
		if covers > most:
			most = covers
			best = [quarter]
		elif covers == most:
			best.append(quarter)
	var quarter: Vector2i = best[roll(cell, 15485863) % best.size()]
	var mask := _blob(255 & ~(wet & QUARTER_BITS[quarter]))
	var slot: int = BLOB[mask]
	var at := Vector2(slot % BLOB_ROW, slot / BLOB_ROW) * BLOB_TILE \
		+ Vector2(quarter) * Grid.TILE_SIZE
	return [SHORE, Rect2(at, Grid.TILE_SIZE)]


static func _bits(mask: int) -> int:
	var count := 0
	while mask:
		count += mask & 1
		mask >>= 1
	return count
```
<!-- /código -->

En `ground.gd`, la orilla también cambia lo que entra en qué. Una orilla nunca
entra en una casilla vecina (la arena se dibuja contra el agua a la que mira, y no
tiene nada que decirle a la casilla de al lado); en cambio, la tierra sí entra en
la orilla, pero la mitad de lejos, porque la arena sólo tiene unos píxeles antes
del agua y la hierba sobre el agua queda peor que una línea recta.

Y donde la hierba entra en la arena, el borde dentado lleva una raya oscura: el
filo del césped donde cae a la orilla. Sin ella, la orilla parecía una mancha más
del suelo; con ella se lee como un borde. Por eso `_frontier` devuelve ahora cinco
cosas por trozo, `[texture, points, uvs, lip, line]`: además del polígono, el
color de la raya (`BANK_LIP` si la casilla es orilla, transparente si no) y la
línea dentada que dibujarla. Esa línea son sólo los puntos que de verdad se han
metido en la casilla: los que quedan sobre el lado compartido se quitan, porque
una raya que volviese por ese lado haría un gancho en la esquina. `_draw` la traza
con `draw_polyline`, `LIP` píxeles de gruesa, justo después del polígono. En el
mismo grupo de constantes llega `PATH_LIP`, la raya de los caminos, que no se usa
hasta la lección siguiente. (El comentario de `_frontier` todavía habla de
`[texture, points, uvs]`: los dos últimos son la raya.)

<!-- código: scripts/ground.gd -->
**`scripts/ground.gd`** (cambios)

```gdscript
const STEP := 2
## The line drawn along a ragged edge where it is a border and not just a change
## of ground: the trodden lip of a path, and the turf's edge where it drops to a
## river's or a lake's sand. Without it a path was a lighter patch of the plain
## and a bank a smudge; with it both read as edges. Nowhere else - two meadows
## meeting have no line between them.
const PATH_LIP := Color(0.27, 0.16, 0.07, 0.75)
const BANK_LIP := Color(0.13, 0.20, 0.07, 0.80)
const LIP := 2.0


func _draw() -> void:
	var half := Grid.TILE_SIZE * 0.5
	for y in range(_shown.position.y, _shown.end.y):
		for x in range(_shown.position.x, _shown.end.x):
			var cell := Vector2i(x, y)
			var at := Grid.cell_to_world(cell) - half
			var ground: Array = _tiles.get(cell, [])
			if ground.is_empty():
				ground = World.ground_of(cell)
				_tiles[cell] = ground
			draw_texture_rect_region(ground[0],
				Rect2(at, Grid.TILE_SIZE), ground[1])

	# The frontiers, in a pass of their own for the same reason as the flowers:
	# a neighbour's ground reaching into this cell would be drawn over by the
	# cell's own tile if it came first.
	for y in range(_shown.position.y, _shown.end.y):
		for x in range(_shown.position.x, _shown.end.x):
			var cell := Vector2i(x, y)
			var edges: Array = _edges.get(cell, [])
			if not _edges.has(cell):
				edges = _frontier(cell)
				_edges[cell] = edges
			for edge: Array in edges:
				draw_polygon(edge[1], [Color.WHITE], edge[2], edge[0])
				if edge[3].a > 0.0 and edge[4].size() > 1:
					draw_polyline(edge[4], edge[3], LIP)


## The pieces of neighbouring ground that reach into a cell, each as
## `[texture, points, uvs, lip, line]`, ready to draw: the polygon, and the
## colour of the lip to draw along its ragged `line`, clear if it has none.
##
## A frontier used to be a dither: cells near the line swapped their whole tile
## for the neighbour's, and a field of 32-pixel squares is a frontier drawn in
## squares. Now each zone stays inside its own cells and the line is drawn: where
## a cell meets a different ground on one of its four sides, that ground reaches
## a few pixels into it along a ragged edge. Which one reaches into which is the
## zone with the higher number into the lower - any order would do, so long as
## it is always the same - and land always into water and into sand bank, which
## rounds the ponds and roughens the line where the grass meets the beach. A
## path reaches into everything it runs through.
func _frontier(cell: Vector2i) -> Array:
	var mine := World.look_of(cell)
	var out := []
	for side: Vector2i in World.SIDES:
		var theirs := World.look_of(cell + side)
		if not _reaches(theirs, mine):
			continue
		var reach := REACH * (0.5 if mine == World.BANKED else 1.0)
		var points := _ragged(cell, side, reach)
		# The neighbour's own tile, folded back over the edge the two cells
		# share: the pixel just inside this cell is the one just inside that
		# one. Asking what this cell would be as that zone was the first try,
		# and the tile that comes back can be one with the tileset's dark
		# rim on it, which drew a black line round every pond.
		var tile: Array = World.ground_of(cell + side)
		var texture: Texture2D = tile[0]
		var region: Rect2 = tile[1]
		var corner := Grid.cell_to_world(cell + side) - Grid.TILE_SIZE * 0.5
		var uvs := PackedVector2Array()
		for point in points:
			var at := point - corner
			uvs.append((region.position + Vector2(_fold(at.x), _fold(at.y))) \
				/ texture.get_size())
		var lip := Color.TRANSPARENT
		if mine == World.BANKED:
			lip = BANK_LIP
		# Only where it has reached in: a lip run back onto the shared edge where
		# the piece tapers away is a hook at the cell's corner.
		var axis := Vector2(absi(side.x), absi(side.y))
		var edge := points[0].dot(axis)
		var line := PackedVector2Array()
		for point in points:
			if point.dot(axis) != edge:
				line.append(point)
		out.append([texture, points, uvs, lip, line])
	return out


## Whether ground that looks like `theirs` reaches into a cell that looks like
## `mine`. Only land reaches, and never a bank: sand is drawn against the water
## it faces and has nothing to say to the cell beside it.
func _reaches(theirs: int, mine: int) -> bool:
	if theirs == mine or theirs == World.BANKED:
		return false
	if not World.ZONES[theirs]["walk"]:
		return false
	if mine == World.BANKED or not World.ZONES[mine]["walk"]:
		return true
	return theirs > mine
```
<!-- /código -->

## Muros sólo alrededor

Para que el agua pare al cavernícola hacen falta colisiones. Ponerlas en todo el
río serían miles de formas; y el juego tiene un principio que ya has visto con el
suelo: sólo existe lo que está cerca.

Primero el nodo. En `scenes/main.tscn`, añade a `Main` un hijo `StaticBody2D`
llamado `Walls`, entre `Ground` y `Entities`. Un `StaticBody2D` es un cuerpo que
no se mueve y contra el que chocan los `CharacterBody2D`; sus formas se le
añadirán desde código.

<!-- código: scenes/main.tscn -->
**`scenes/main.tscn`**

```ini
[gd_scene format=3 uid="uid://cunr3b5g8jare"]

[ext_resource type="Script" uid="uid://hexjxobnbboy" path="res://scripts/main.gd" id="1_main"]
[ext_resource type="PackedScene" path="res://scenes/player.tscn" id="3_player"]
[ext_resource type="Script" path="res://scripts/ground.gd" id="9_ground"]

[node name="Main" type="Node2D" unique_id=2028791780]
script = ExtResource("1_main")

[node name="Ground" type="Node2D" parent="." unique_id=530614623]
script = ExtResource("9_ground")

[node name="Walls" type="StaticBody2D" parent="."]

[node name="Entities" type="Node2D" parent="." unique_id=1318997843]
y_sort_enabled = true

[node name="Player" parent="Entities" unique_id=1660768600 instance=ExtResource("3_player")]
```
<!-- /código -->

Ahora quien lo llena. Crea `scripts/streamer.gd`:

<!-- código: scripts/streamer.gd -->
**`scripts/streamer.gd`**

```gdscript
class_name Streamer
extends Node

## The square of the world round him that is real: the props he could walk up
## to, the animals living among them, the walls that make water water and the
## ripples that say where the fish are.
##
## None of it is saved, because `World` can always say what belongs there and
## `main.gd` says what you did to it - which is why everything this needs to know
## about your work is asked of `main.gd` through the Callables below rather than
## kept here. `main.gd` owns it and is the only thing that calls it, and it
## changes nothing you own: a prop it brings in is handed to `wire`, and
## `main.gd` listens to it.
##
## It is one sweep of the square. It used to be four - props, animals, walls,
## ripples - each walking the same two and a half thousand cells.

## How far a wall reaches out past its own cell, in pixels.
##
## It exists because of where the bank is *drawn*. A cell of dry land with the
## river beside it wears a bank tile, and that tile has water lapping into the
## outer few pixels of the cell - so standing right up against the boundary put
## him ankle deep in painted river. Growing the wall is the right half of that
## argument: the water in the picture is where the water is. Kept small enough
## that a one-cell gap is still a gap - 32 less twice this is 20 pixels, and he is
## 8 across - because the fords are one and two cells wide.
const BANK := 6.0

var entities: Node2D
var player: Player
var walls: StaticBody2D


## Lets go of the old walls and builds the square's, a row of runs at a time.
func stream(live: Rect2i) -> void:
	for old in walls.get_children():
		walls.remove_child(old)
		old.free()

	for y in range(live.position.y, live.end.y):
		var open := false
		var run := 0
		for x in range(live.position.x, live.end.x + 1):
			var cell := Vector2i(x, y)
			# One past the edge always counts as walkable, which is what closes
			# a run that reaches the far side.
			var inside := x < live.end.x
			var solid: bool = inside and not World.walkable(cell)
			if solid and not open:
				open = true
				run = x
			elif not solid and open:
				open = false
				_add_wall(run, x, y)
	entities.move_child(player, -1)


## One run of water along a row: one box, not a box a cell.
func _add_wall(from_x: int, to_x: int, y: int) -> void:
	var half := Grid.TILE_SIZE * 0.5
	var rect := Rect2(Grid.cell_to_world(Vector2i(from_x, y)) - half,
		Vector2((to_x - from_x) * Grid.TILE_SIZE.x, Grid.TILE_SIZE.y))
	walls.add_child(Grid.box(rect.grow(BANK)))
```
<!-- /código -->

`Streamer` es el encargado de hacer real el trozo de mundo que rodea al jugador. A
la larga traerá también los árboles, los animales y los peces (la cabecera ya lo
dice); hoy sólo levanta muros. `stream(live)` tira los muros viejos y recorre el
cuadrado fila a fila buscando **tramos** de casillas que no se pisan. Cada tramo es
una sola caja (`Grid.box`), así que el río es un puñado de rectángulos largos en
vez de mil cuadraditos.

Cada caja crece `BANK` píxeles por todos lados. La orilla dibujada tiene agua
lamiendo los últimos píxeles de la casilla de tierra, y sin eso el cavernícola se
quedaba con los tobillos metidos en el río pintado. Seis píxeles y no más, porque
los vados tienen una o dos casillas de ancho y tienen que seguir siendo pasables.

Al final mueve al jugador al último lugar de `Entities` (`move_child(player, -1)`);
importará cuando haya más cosas ahí dentro.

## Trozos de diez casillas

Queda decidir cuándo rehacer el cuadrado. En `scripts/main.gd`, primero las
constantes y variables nuevas. Las constantes van encima de los `@onready`,
`_walls` justo debajo de `_player`, y `_streamer`, `_chunk` y `_cell` a
continuación; `_ground`, `_player` y `_ready` sólo marcan el sitio:

<!-- código: scripts/main.gd CHUNK CHUNKS NOWHERE _walls _streamer _chunk _cell -->
**`scripts/main.gd`** (cambios)

```gdscript
## How much of the world is real at once, in cells to a chunk and chunks each way
## from the one you are standing in. Fifty by fifty cells, against a view of
## thirty by seventeen, so nothing is ever created or destroyed within sight.
##
## Keyed on the chunk rather than the cell on purpose: rebuilding every time you
## cross a cell is four times a second, and there is nothing to do most of those
## times. This way it happens once every ten cells and the work between is none.
const CHUNK := 10
const CHUNKS := 2

## A cell nobody is ever standing in, so that the first comparison against it
## always differs.
const NOWHERE := Vector2i(1 << 30, 1 << 30)

@onready var _ground: Node2D = $Ground


@onready var _player: Player = $Entities/Player
@onready var _walls: StaticBody2D = $Walls

## What is real round him: props, animals, walls and ripples.
var _streamer := Streamer.new()

## Where the streaming last ran, and where the hints last looked. Both start
## nowhere, so that the first frame counts as arriving somewhere.
var _chunk := NOWHERE
var _cell := NOWHERE


func _ready() -> void:
	...
```
<!-- /código -->

El cuadrado vivo son cinco **trozos** de diez casillas por lado (`CHUNK`,
`CHUNKS` a cada lado del trozo en el que estás): cincuenta por cincuenta casillas,
contra una vista de treinta por diecisiete. Nada aparece ni desaparece a la vista.

Va por trozos y no por casillas a propósito. Cruzas una casilla cuatro veces por
segundo y casi nunca hay nada que hacer; así, el trabajo se hace una vez cada diez
casillas. `NOWHERE` es una casilla en la que nunca está nadie, para que la primera
comparación siempre dé distinto y el primer fotograma cuente como «acabo de
llegar».

`_ready` crea el `Streamer` y le pasa lo que necesita:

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
	_wake()
```
<!-- /código -->

Y el resto: `_process` mira en qué casilla estás y, sólo si has cambiado de trozo,
llama a `_stream`, que le pide al `Streamer` el cuadrado `_live`.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
func _wake() -> void:
	...


func _process(_delta: float) -> void:
	var cell := _player_cell()

	if cell == _cell:
		return
	_cell = cell
	var chunk := _chunk_of(cell)
	if chunk != _chunk:
		_chunk = chunk
		_stream()


func _limit_camera() -> void:
	...


func _chunk_of(cell: Vector2i) -> Vector2i:
	return Vector2i(floori(float(cell.x) / CHUNK), floori(float(cell.y) / CHUNK))


## Brings the square of world around you into being, and lets the rest go: the
## props you could reach, the animals among them, the walls that make water
## water, the ripples that say where the fish are (`Streamer`). None of them is
## saved, because `World` can always say what belongs there and `_worked` says
## what you did to it.
func _stream() -> void:
	var live := _live()
	_streamer.stream(live)


## The square of the world that is real right now.
func _live() -> Rect2i:
	var span := (CHUNKS * 2 + 1) * CHUNK
	return Rect2i((_chunk - Vector2i.ONE * CHUNKS) * CHUNK, Vector2i(span, span))


# --------------------------------------------------------------------------
# The world round him
# --------------------------------------------------------------------------

func _player_cell() -> Vector2i:
	return Grid.world_to_cell(_player.position)
```
<!-- /código -->

`Streamer` es un `Node` sin escena: `main.gd` lo crea con `Streamer.new()` y lo
añade como hijo. Es el único que lo llama, y el `Streamer` no decide nada que te
cueste: sólo pone en el mundo lo que el mundo dice que hay.

## Pruébalo

Pulsa **F5** y camina hacia el norte. El río tiene ahora una orilla de arena a
ambos lados, separada de la hierba por una raya oscura, y ya no puedes entrar en él: te frenas un poco antes del agua
dibujada. El vado que queda justo al norte de donde empiezas sí se cruza. Lo mismo
con los lagos y el mar, al este. Las pozas de la marisma también son muros, pero
sin arena alrededor.
