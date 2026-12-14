# 23. Pescar

Ameka, la pescadora, ya vive en el pueblo desde la lección 18, pero hasta ahora
sólo pasea. En esta lección se convierte en maestra: llega cuando Tarsa te ha
enseñado el pico, te enseña la caña y te pide un pesquero. Y con la
caña en las manos se pesca de verdad: el agua burbujea donde hay peces, la caña
se dibuja en sus puños, el sedal vuela hasta el banco y, al rato, pican o no.
Desde cada trozo de orilla hay un solo banco al que lanzar, y el banco que
pescas se va a otro sitio del agua. Cuando su pesquero está levantado, Ameka
pesca también, y se la ve volver a casa con un pez.

## Dónde hay peces

Igual que cada zona del mundo dice qué crece en ella (`finds`), ahora dice
también cuántos peces tiene. La columna nueva de `World.ZONES` es `fish`: el
porcentaje de casillas de esa zona que tienen un banco de peces. Vale cero en
toda la tierra firme y algo más en el río, el mar, la poza, el lago y el
arroyo.

Dos funciones nuevas lo preguntan casilla a casilla. `watery` dice si en una
casilla hay peces en absoluto, y `has_shoal` si esa casilla concreta tiene un
banco. Ésta no tira un dado cada vez: usa `roll`, el mismo azar fijo por casilla
que decide dónde hay un árbol, así que un trozo de orilla que descubres bueno
sigue siéndolo mañana. Y como se calcula en el momento en vez de guardarse en una
lista, el mar puede ser tan grande como es sin costar nada.

Pero un dado por casilla no basta: dejaría bancos de tres en tres, y desde la
orilla tendrías que elegir sin saber a cuál iría el sedal. Así que el dado sólo
dice si una casilla **se presenta** (`_in_the_running`, `SHOAL_THICK` veces más a
menudo que el `fish` de su zona), y de las que se presentan, gana la de mejor
puesto (`_shoal_rank`) en `SHOAL_APART` casillas a la redonda. Dos bancos nunca
están más cerca que eso, que es más del doble de lo que alcanza la caña: desde
cualquier sitio de la orilla hay uno, nunca tres.

Y sólo se presenta una casilla de la **línea** donde se ponen los bancos
(`on_shoal_line`): a `SHOAL_OUT` casillas de la orilla, dos, o, en un agua
demasiado estrecha para tenerlas, como un arroyo, en su centro. Así todos los
bancos están más o menos a la misma distancia de donde te pones a pescar, y el
lance que dibujó PixelLab es el lance que llega; un banco a tus pies o en medio
del lago haría que el sedal volara a donde la caña no apunta. `_out` mide esa
distancia (hasta la casilla sin peces más cercana) y la recuerda en `_offshore`,
porque `has_shoal` la pregunta muchas veces por las mismas casillas.

El argumento `moved` es para cuando pesques uno: lo que `main.gd` apunta de
adónde se han ido los peces, casilla → `[aquí, cuándo]`. Una casilla con `false`
deja de presentarse, y una con `true` se presenta y pasa delante de todas. Con
eso basta para que los peces se muevan en vez de acabarse.

En `scripts/world.gd` sustituye `ZONES` y añade las funciones al final:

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
## you cannot fell.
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
const ZONES := {
	LLANADA: {
		"name": "la llanada", "ground": PLAIN, "lush": 58, "edge": 22, "walk": true,
		"fish": 0, "finds": {Harvestable.TREE: 2, Harvestable.ORE: 1,
			Harvestable.BUSH: 2, Harvestable.WOOD: 1, Harvestable.STONE: 1},
		"step": &"paso_hierba",
	},
	BOSQUE: {
		"name": "el bosque", "ground": FOREST, "lush": 50, "edge": 20, "walk": true,
		"fish": 0, "finds": {Harvestable.TREE: 6, Harvestable.WOOD: 3,
			Harvestable.BUSH: 2},
		"step": &"paso_hierba",
	},
	CANTERA: {
		"name": "la cantera", "ground": QUARRY, "lush": 45, "edge": 72, "walk": true,
		"fish": 0, "finds": {Harvestable.ORE: 10, Harvestable.STONE: 6},
		"step": &"paso_piedra",
	},
	CUMBRES: {
		"name": "las cumbres", "ground": SNOWS, "lush": 62, "walk": true,
		"fish": 0, "finds": {Harvestable.ORE: 5, Harvestable.STONE: 3},
		"step": &"paso_piedra",
	},
	PARAMO: {
		"name": "el páramo", "ground": BADLAND, "lush": 42, "edge": 78, "walk": true,
		"fish": 0, "finds": {Harvestable.ORE: 3, Harvestable.STONE: 1,
			Harvestable.BUSH: 1},
		"step": &"paso_piedra",
	},
	MARISMA: {
		"name": "la marisma", "ground": MARSHES, "lush": 52, "walk": true,
		"fish": 0, "finds": {Harvestable.BUSH: 7, Harvestable.WOOD: 2},
		"step": &"paso_hierba",
	},
	CIENAGA: {
		"name": "la ciénaga", "ground": BOGS, "lush": 50, "walk": true,
		"fish": 0, "finds": {Harvestable.BUSH: 6},
		"step": &"paso_hierba",
	},
	PLAYA: {
		"name": "la playa", "ground": BEACH_SAND, "lush": 60, "walk": true,
		"fish": 0, "finds": {Harvestable.STONE: 1},
		"step": &"paso_arena",
	},
	VADO: {
		"name": "el vado", "ground": BEACH_SAND, "lush": 40, "walk": true,
		"fish": 0, "finds": {},
		"step": &"paso_arena",
	},
	RIO: {
		"name": "el río", "ground": SHORE, "lush": 0, "walk": false,
		"fish": 6, "finds": {}, "step": &"paso_arena",
	},
	MAR: {
		"name": "el mar", "ground": SHORE, "lush": 0, "walk": false,
		"fish": 5, "finds": {}, "step": &"paso_arena",
	},
	POZA: {
		"name": "la poza", "ground": SHORE, "lush": 0, "walk": false,
		"fish": 9, "finds": {}, "step": &"paso_arena",
	},
	FRONDA: {
		"name": "la fronda", "ground": CANOPY, "lush": 0, "walk": false,
		"fish": 0, "finds": {Harvestable.TREE: 55}, "step": &"paso_hierba",
	},
	LAGO: {
		"name": "el lago", "ground": SHORE, "lush": 0, "walk": false,
		"fish": 8, "finds": {}, "step": &"paso_arena",
	},
	# A brook: shallow enough to wade, so a line of water across the plain is
	# not a wall.
	ARROYO: {
		"name": "el arroyo", "ground": SHORE, "lush": 0, "walk": true,
		"fish": 3, "finds": {}, "step": &"paso_arena",
	},
	RISCOS: {
		"name": "los riscos", "ground": CRAG, "lush": 75, "walk": false,
		"fish": 0, "finds": {Harvestable.ORE: 70}, "step": &"paso_piedra",
	},
}


static func walkable(cell: Vector2i) -> bool:
	...


## Whether there are fish under it, shoal or no shoal.
static func watery(cell: Vector2i) -> bool:
	return ZONES[zone_at(cell)]["fish"] > 0


## Whether this particular cell of water has a shoal in it, given where fish
## have `moved` lately: cell -> `[here, when]`, true for where a fished-out shoal
## went and false for where it was.
##
## Fixed per cell rather than rolled, so a stretch of bank you learn is a good
## spot stays a good spot - and worked out on the spot rather than listed, which
## is what lets the sea be as big as it is.
##
## A cell of water is in the running `SHOAL_THICK` times as often as its zone's
## `fish`, and only out on the line where shoals sit (`on_shoal_line`); it has
## the shoal only if no cell in the running within `SHOAL_APART` outranks it
## (`_shoal_rank`). So no two shoals are ever nearer than that: from anywhere on
## the bank there is one to cast at, never a choice of three, and the rod goes
## to the one the ring is round - always about as far out, so the cast PixelLab
## drew is the cast that reaches it. Fish one out and it drops out of
## the running, and the place it moved to jumps the queue - which is all it
## takes for fish to move rather than run out.
static func has_shoal(cell: Vector2i, moved := {}) -> bool:
	if not _in_the_running(cell, moved):
		return false
	var rank := _shoal_rank(cell, moved)
	for dy in range(-SHOAL_APART, SHOAL_APART + 1):
		for dx in range(-SHOAL_APART, SHOAL_APART + 1):
			var other := cell + Vector2i(dx, dy)
			if other != cell and _in_the_running(other, moved) \
					and _shoal_rank(other, moved) < rank:
				return false
	return true


## How much likelier than its `fish` a cell is to be in the running for a shoal,
## and how far apart, in cells either way, two shoals always are: past twice
## `main.gd`'s `SHOAL_REACH`, so a cast never has two to choose from.
const SHOAL_THICK := 10
const SHOAL_APART := 4


static func _in_the_running(cell: Vector2i, moved: Dictionary) -> bool:
	if moved.has(cell):
		return moved[cell][0]
	var chance: int = ZONES[zone_at(cell)]["fish"]
	return chance > 0 and roll(cell, 45589) < chance * SHOAL_THICK and on_shoal_line(cell)


## How far out from the bank a shoal sits, in cells: two, the far row of a
## narrow river and a cast's length off any other shore, so every shoal is
## fished with the same throw.
const SHOAL_OUT := 2

## Cell -> how far it is from the nearest cell without fish, up to one past
## `SHOAL_OUT`; asked many times over for the same few cells by `has_shoal`.
static var _offshore := {}


## Whether a cell of water is where shoals sit: `SHOAL_OUT` cells from the bank,
## or, in water too narrow to have such a cell - a brook - its middle, where
## nothing beside it is further out. Never in the shallows of a wide water,
## where the float would land at your feet.
static func on_shoal_line(cell: Vector2i) -> bool:
	if not watery(cell):
		return false
	var out := _out(cell)
	if out != SHOAL_OUT:
		if out > SHOAL_OUT:
			return false
		for side: Vector2i in SIDES:
			if _out(cell + side) > out:
				return false
	return true


static func _out(cell: Vector2i) -> int:
	if _offshore.has(cell):
		return _offshore[cell]
	var out := SHOAL_OUT + 1
	if not watery(cell):
		out = 0
	else:
		for ring in range(1, SHOAL_OUT + 1):
			for dy in range(-ring, ring + 1):
				for dx in range(-ring, ring + 1):
					if maxi(absi(dx), absi(dy)) == ring and out > ring \
							and not watery(cell + Vector2i(dx, dy)):
						out = ring
			if out <= ring:
				break
	_offshore[cell] = out
	return out


## A cell's place in the queue for a shoal: a hash, with the cell itself to
## break ties, so two neighbours never both win - and first of all for where
## fish have just moved to.
static func _shoal_rank(cell: Vector2i, moved: Dictionary) -> int:
	if moved.has(cell):
		return -1
	return roll(cell, 7919) * 1000000 + (cell.x + SHIFT) % 1000 * 1000 + (cell.y + SHIFT) % 1000
```
<!-- /código -->

## Las burbujas

Un banco de peces es lo único en pantalla que tiene que decir «aquí debajo hay
algo vivo» sin enseñar nunca un pez. Además es lo que evita que pescar sea pulsar
una tecla en cualquier punto de la orilla: el río te dice dónde. Lo dibuja un
único nodo para todos los bancos a la vista, porque puede haber docenas: las
burbujas son la última fila de `fx.png`, la misma hoja que usa `Puff`, pero en
bucle en vez de una sola vez, y cada banco empieza en un fotograma distinto para
que el río entero no burbujee al compás.

El mismo nodo dibuja algo más: un anillo, una elipse que respira, alrededor de los
bancos que alcanzarías lanzando desde donde estás. Sólo con la caña en la mano,
porque sin ella no hay con qué alcanzarlos. Es la respuesta a «¿puedo pescar
desde aquí?», puesta sobre el agua y no en una esquina de la pantalla, porque es
al agua adonde estás mirando. Es una elipse y no un círculo porque el agua se ve
desde arriba en escorzo.

Crea `scripts/shoals.gd`:

<!-- código: scripts/shoals.gd -->
**`scripts/shoals.gd`**

```gdscript
extends Node2D

## Where the fish are, as bubbles coming up through the water.
##
## This is the one thing on screen that has to say "something is alive under
## there" without ever showing a fish, and it is also what stops fishing from
## being a key you press anywhere along the bank: the river tells you where. It
## used to be rings drawn spreading on the water; it is PixelLab's bubbles now,
## the last row of `fx.png`, looped rather than played once - one node drawing
## every shoal in sight, because there can be dozens. Under the bubbles are the
## fish themselves, as shadows that now and then leap (`School`).

## How fast the bubbles come up. Slow, because a shoal is a fish idling.
const FPS := 7.0

var _spots: Array[Vector2] = []
var _time := 0.0
## The shoals a cast from where you stand would reach, ringed. Empty unless the
## rod is in your hands: without it there is nothing to reach with.
var _reach: Array[Vector2] = []

## The ring round a shoal you can reach: how wide, and how it breathes. Wider than
## the bubbles, so it reads as "this one" around them rather than on top of them.
const RING := Vector2(13.0, 6.0)
const RING_TONE := Color(1.0, 0.95, 0.70)


## Rings the shoals in reach, or none. The answer to "can I fish from here", put on
## the water rather than in a corner, because the water is where you are looking.
func show_reach(spots: Array) -> void:
	_reach.assign(spots)
	queue_redraw()


func show_spots(spots: Array) -> void:
	_spots.assign(spots)
	set_process(not _spots.is_empty())
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var breath := 0.6 + 0.4 * sin(_time * 4.0)
	for at: Vector2 in _reach:
		_ring(at + Vector2(0.0, 4.0), Color(RING_TONE, 0.85 * breath))
	for i in _spots.size():
		# Staggered by shoal so the whole river does not bubble in time.
		var frame := int(_time * FPS + i * 3.7) % Puff.FRAMES
		Puff.draw_frame(self, Puff.BUBBLES, frame,
			_spots[i] + Vector2(0.0, Puff.BASE * 0.5))


## An ellipse, because the water is seen from above at a slant and a circle on it
## would stand up off the surface.
func _ring(centre: Vector2, tone: Color) -> void:
	var points := PackedVector2Array()
	for i in 25:
		var a := TAU * i / 24.0
		points.append(centre + Vector2(cos(a) * RING.x, sin(a) * RING.y))
	draw_polyline(points, tone, 1.0)
```
<!-- /código -->

En `scenes/main.tscn`, añade un `Node2D` llamado **`Shoals`** como hijo de `Main`,
justo debajo de `Ground` (encima del agua y por debajo de todo lo demás), y
asígnale `scripts/shoals.gd`. La escena queda así:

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
[ext_resource type="Script" path="res://scripts/sound.gd" id="13_sound"]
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

[node name="Walls" type="StaticBody2D" parent="."]

[node name="Entities" type="Node2D" parent="." unique_id=1318997843]
y_sort_enabled = true

[node name="Player" parent="Entities" unique_id=1660768600 instance=ExtResource("3_player")]

[node name="HUD" parent="." unique_id=918535596 instance=ExtResource("5_hud")]

[node name="CraftMenu" parent="." unique_id=2044189491 instance=ExtResource("7_craft")]

[node name="Bench" parent="." instance=ExtResource("15_bench")]

[node name="Thought" parent="." instance=ExtResource("10_thought")]
```
<!-- /código -->

Quién le dice a `Shoals` qué bancos hay es el `Streamer`, que ya recorre cada fila
del cuadrado vivo buscando props y animales. En la misma pasada apunta las casillas
con banco y al final se las pasa a `shoals.show_spots`. Así los bancos aparecen y
desaparecen con el cuadrado vivo, como todo lo demás, sin un bucle propio. Le
pregunta a `moved` adónde se han ido los peces, y `reshoal` vuelve a buscar sólo
los bancos, sin tocar nada más, para cuando uno se mueve delante de ti.

<!-- código: scripts/streamer.gd -->
**`scripts/streamer.gd`** (cambios)

```gdscript
var walls: StaticBody2D
var shoals: Node2D


var fires: Callable
## Where fish have moved lately (`World.has_shoal`).
var moved: Callable


## Lets go of what has left the square and brings in what has come into it, in
## one pass: walls a row of runs at a time, and in the same row every prop,
## animal and shoal.
func stream(live: Rect2i) -> void:
	for cell: Vector2i in props.keys():
		if not live.has_point(cell):
			props[cell].queue_free()
			props.erase(cell)
	for home: Vector2i in critters.keys():
		if not live.has_point(home):
			critters[home].queue_free()
			critters.erase(home)
	for old in walls.get_children():
		walls.remove_child(old)
		old.free()
	trunks.clear()

	var spots := []
	var homes := []
	var now := clock.now()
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
			if not inside:
				continue
			if not props.has(cell) and not taken.call(cell):
				var kind: int = kind_at.call(cell)
				if kind != Harvestable.GONE:
					_add_prop(cell, kind)
			if not critters.has(cell):
				var animal := World.critter_at(cell)
				if animal != Critter.NONE \
						and now - fled.get(cell, -Critter.HIDES) >= Critter.HIDES \
						and untouched.call(cell):
					homes.append([cell, animal])
			if World.has_shoal(cell, moved.call()):
				spots.append(Grid.cell_to_world(cell))

	# Animals after props, because a squirrel's tree may be further down the
	# square than its home.
	for home: Array in homes:
		_add_critter(home[0], home[1])
	for cell: Vector2i in props:
		_add_trunk(cell)
	# Fires too, lit or cold: a ring of stones is something you walk round.
	for fire: Campfire in fires.call():
		if live.has_point(fire.cell):
			add_fire_wall(fire)
	shoals.show_spots(spots)
	entities.move_child(player, -1)


## The bubbles again, for the square: a shoal fished out has moved.
func reshoal(live: Rect2i) -> void:
	var spots := []
	var fished: Dictionary = moved.call()
	for y in range(live.position.y, live.end.y):
		for x in range(live.position.x, live.end.x):
			var cell := Vector2i(x, y)
			if World.watery(cell) and World.has_shoal(cell, fished):
				spots.append(Grid.cell_to_world(cell))
	shoals.show_spots(spots)
```
<!-- /código -->

## La caña, dibujada

PixelLab no fue capaz de dibujar una caña de forma fiable: un palo largo y fino es
justo lo que peor dibuja. Y aunque lo hubiera hecho, una caña dibujada no podría
hacer la otra mitad del trabajo, que es que el sedal acabe en el agua a la que
lanzas, que se mueve contigo y no está en ningún dibujo. Así que las filas
`grip_cast` y `grip_wait` de `player_actions.png` (las de las acciones `CAST` y
`WAIT` de la lección 10) son un hombre que agarra nada, y `Rod` le pone el palo en
los puños.

`HANDS` es dónde están sus puños en esa postura, uno por dirección, leídos de los
fotogramas a ojo. `cast` va de 0 (caña sobre el hombro) a 1 (caña fuera y
flotador en el agua): hasta `LET_GO` es el giro del palo de atrás hacia delante,
y a partir de ahí el flotador vuela de la punta al agua en un pequeño arco y luego
cabecea. El sedal es una curva que cuelga, hecha de tramos rectos cortos. `Rod` no
sabe nada de peces: sólo dibuja lo que le dice `Player`.

Crea `scripts/rod.gd`:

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

var heading := Player.SOUTH
## Where the float goes, relative to his feet.
var target := Vector2.ZERO
## 0 with the rod over his shoulder, 1 with it out and the float on the water.
var cast := 0.0

var _time := 0.0


func _process(delta: float) -> void:
	if visible:
		_time += delta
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
	var tip := (hand + aim * LENGTH).round()

	draw_line(hand, tip, WOOD_EDGE, 3.0)
	draw_line(hand, tip, WOOD, 1.0)

	if cast <= LET_GO:
		return
	# The float flies from the tip to the water on a little arc, then bobs.
	var flight := clampf((cast - LET_GO) / (1.0 - LET_GO), 0.0, 1.0)
	var bob := roundf(sin(_time * 3.0)) if flight >= 1.0 else 0.0
	var lands := target + Vector2(0.0, bob)
	var float_at := tip.lerp(lands, flight) + Vector2(0.0, -10.0 * sin(flight * PI))
	_line(tip, float_at, SAG * flight)
	draw_rect(Rect2(float_at.round() + Vector2(-1, -2), Vector2(3, 2)), FLOAT_TOP)
	draw_rect(Rect2(float_at.round() + Vector2(-1, 0), Vector2(3, 1)), FLOAT_BOTTOM)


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

En `scenes/player.tscn`, añade un `Node2D` llamado **`Rod`** como hijo de
`Player`, debajo de `Act`, con `scripts/rod.gd` y **Visible** desmarcado:

<!-- código: scenes/player.tscn -->
**`scenes/player.tscn`**

```ini
[gd_scene load_steps=6 format=3]

[ext_resource type="Script" path="res://scripts/player.gd" id="1_player"]
[ext_resource type="Texture2D" path="res://assets/player_walk.png" id="2_player_tex"]
[ext_resource type="Texture2D" path="res://assets/player_actions.png" id="3_player_actions"]
[ext_resource type="Script" path="res://scripts/rod.gd" id="4_rod"]

[sub_resource type="CircleShape2D" id="CircleShape2D_1"]
radius = 4.0

[node name="Player" type="CharacterBody2D"]
y_sort_enabled = true
motion_mode = 1
script = ExtResource("1_player")

[node name="Walk" type="Sprite2D" parent="."]
texture = ExtResource("2_player_tex")
hframes = 9
vframes = 56
frame = 18
offset = Vector2(0, -26)

[node name="Act" type="Sprite2D" parent="."]
visible = false
texture = ExtResource("3_player_actions")
hframes = 9
vframes = 96
offset = Vector2(0, -21)

[node name="Rod" type="Node2D" parent="."]
visible = false
script = ExtResource("4_rod")

[node name="CollisionShape2D" type="CollisionShape2D" parent="."]
shape = SubResource("CircleShape2D_1")

[node name="Camera2D" type="Camera2D" parent="."]
zoom = Vector2(1, 1)
position_smoothing_enabled = true
position_smoothing_speed = 8.0
```
<!-- /código -->

`Player` la maneja. Al empezar una acción (`_begin`) la caña se ve sólo si la
acción es `CAST` o `WAIT`, las dos mitades de pescar; mira hacia donde mira él, y
cuando él da la espalda a la cámara (`Rod.AWAY`) se mueve detrás de su dibujo con
`move_child`, porque entonces la caña está delante de él y, vista desde arriba,
queda tapada. En `_animate_action` el lanzamiento avanza `cast` con el tiempo de
la acción, y al acabar se esconde. `fish_at` es cómo `main.gd` le dice dónde caerá
el flotador: dónde está el agua lo sabe `main.gd`, no el jugador.

<!-- código: scripts/player.gd -->
**`scripts/player.gd`** (cambios)

```gdscript
@onready var _act: Sprite2D = $Act
@onready var _rod: Rod = $Rod


func _begin(action: int) -> void:
	_action = action
	_breath_time = 0.0
	_walk.position.y = 0.0
	_action_time = 0.0
	_landed = false
	_walk.visible = false
	_act.visible = true
	_act.frame = _frame_of(action, int(ACTIONS[action]["from"]))
	# The rod is in his hands for the two halves of fishing and nowhere else.
	# Behind him when he faces away, because then it is in front of him.
	_rod.visible = action == CAST or action == WAIT
	_rod.heading = _heading
	_rod.cast = 0.0 if action == CAST else 1.0
	move_child(_rod, 0 if _heading in Rod.AWAY else -1)


func _animate_action(delta: float) -> void:
	var step: Dictionary = ACTIONS[_action]
	_action_time += delta * step["fps"]
	var frame := maxi(0, int(_action_time) - int(step.get("lead", 0)))
	var first: int = step["from"]
	var length: int = FRAMES - first
	var playing: int = length * step["loops"]
	var total: int = playing + int(step["holds"])

	# The frame that counts, measured from the start of the last loop - so it is
	# the moment the row ends and the hold begins, not the end of the hold. He
	# falls asleep and *then* the night passes. Only the end of a chain lands: a
	# cast is not the moment anything is caught.
	if step["then"] == NONE and not _landed \
			and frame >= playing - length + int(step["lands"]) - first:
		_landed = true
		action_hit.emit()

	if frame >= total:
		if step["then"] != NONE:
			_begin(step["then"])
			return
		_action = NONE
		_act.visible = false
		_rod.visible = false
		_walk.visible = true
		_walk.frame = _walk_row() * _walk.hframes + STANDING
		return

	if _action == CAST:
		_rod.cast = minf(_action_time / (FRAMES - first), 1.0)

	# Clamped first, or the hold would wrap round to the start of the row and he
	# would stand back up to sleep.
	_act.frame = _frame_of(_action, first + mini(frame, playing - 1) % length)


func heading() -> int:
	...


## Where the float should land, in the world. Asked for before a cast, because
## where the water is is `main.gd`'s to know.
func fish_at(point: Vector2) -> void:
	_rod.target = (point - global_position).round()
```
<!-- /código -->

## Lanzar

Todo lo que cuesta energía pasa por `main.gd`, y pescar no es una excepción.
Recuerda que los bloques de cambios sólo traen lo que cambia: cada función que ya
existe se sustituye entera, y lo nuevo va donde indica lo que tiene alrededor.

Primero las constantes y el anillo. `CAST_ENERGY` es lo que cuesta lanzar y
`CATCH_CHANCE` la probabilidad de que piquen. `SHOAL_REACH` es a cuántas casillas
puede estar un banco: dos, contadas desde la orilla, es la fila del fondo de un río
estrecho, así que alcanzas las dos filas y nada más allá. `_mark_reach`, llamada
desde `_process`, marca los bancos a tu alcance con la caña en la mano; usa el
mismo cuadrado que buscará el lanzamiento, de modo que un anillo es una promesa que
la tecla cumple. Sólo vuelve a calcular cuando cambia tu casilla o lo que tienes en
la mano (`_reach_key`): son dos docenas de preguntas al mundo y la respuesta no se
mueve mientras estás quieto.

<!-- código: scripts/main.gd CAST_ENERGY CATCH_CHANCE SHOAL_REACH _shoals _reach_key _fished _ready _process _mark_reach -->
**`scripts/main.gd`** (cambios)

```gdscript
const TIRED_BELOW := EnergyBar.WARN

## What a cast takes out of you, and how often the line comes back with something.
const CAST_ENERGY := 2
const CATCH_CHANCE := 70

## How near a shoal has to be, in cells, to cast at it. Two, measured from the
## bank, is the far row of a narrow river - so both rows are within reach and
## nothing beyond them is.
const SHOAL_REACH := 2


@onready var _thought: CanvasLayer = $Thought
@onready var _shoals: Node2D = $Shoals


var _veiled := {}
## Where the shoal rings were last worked out for, and whether the rod was in hand.
var _reach_key := []
## Where fish have moved lately: cell -> `[here, when]` (`Clock.now`), false
## for a shoal fished out and true for where it went (`World.has_shoal`). Both
## go back after `FISH_BACK`. Not saved - a loaded game finds the water as it
## was, which nobody could tell apart from fish that went home.
var _fished := {}


func _ready() -> void:
	# A faint light of his own, for the night: see `NightLight`.
	_player.add_child(NightLight.aura())
	_player.position = Grid.cell_to_world(World.START)
	_player.gather_requested.connect(_on_gather_requested)
	# He knows when a foot lands; this knows what it lands on.
	_player.stepped.connect(_on_stepped)
	_hud.use_sound(_sound)
	_thought.use_sound(_sound)
	_limit_camera()
	# Footprints go on the ground, over the grass and under whatever stands on it.
	_tracks = Tracks.new()
	_ground.add_child(_tracks)
	_says = Speech.new()
	_player.add_child(_says)
	# What he says out loud the first time.
	_thought.use_voice(_says)
	# The flowers stand among everything else, sorted by their base; the ground
	# decides which there are, and puts them here.
	var flowers := Node2D.new()
	flowers.name = "Flowers"
	flowers.y_sort_enabled = true
	_entities.add_child(flowers)
	_ground.flowers = flowers
	_stand_in_front()
	# The hearth is there before anything else, saved game or not: it is part of
	# the place, not something you made. So is the plot the house goes on, staked
	# out and waiting: a house with nothing built is that.
	_place_fire(World.HEARTH)
	_found_house(World.PLOT)
	# Told what it may not work out for itself, and kept as a child so it goes
	# with the scene.
	_village.entities = _entities
	_village.player = _player
	_village.clock = _clock
	_village.tracks = _tracks
	_village.room_for = _room_for_folk
	_village.open = func(cell: Vector2i) -> bool: return _walkable(cell) and not _blocked(cell)
	_village.footprint = _footprint
	_village.kind_at = _prop_kind
	_village.door = Grid.world_to_cell(_house.position + House.OUTSIDE)
	add_child(_village)
	_streamer.entities = _entities
	_streamer.player = _player
	_streamer.clock = _clock
	_streamer.walls = _walls
	_streamer.shoals = _shoals
	_streamer.kind_at = _prop_kind
	_streamer.taken = func(cell: Vector2i) -> bool:
		return _fires.has(cell) or _covered(cell)
	_streamer.untouched = func(cell: Vector2i) -> bool:
		return not (_worked.has(cell) or _fires.has(cell) or _covered(cell))
	_streamer.fires = func() -> Array: return _fires.values()
	_streamer.moved = func() -> Dictionary: return _fished
	_streamer.wire = _wire_prop
	add_child(_streamer)
	# Under the entities, so he is drawn over the floor.
	_rooms = Interior.build_all()
	for kind: int in _rooms:
		add_child(_rooms[kind])
		move_child(_rooms[kind], _entities.get_index())
	_clock.phase_changed.connect(_hud.show_phase)
	# Every two minutes, and at dawn after a night slept through, which is often
	# enough for something that takes a day.
	_clock.phase_changed.connect(func(_phase: int) -> void: _regrow())
	_clock.phase_changed.connect(_village.send)
	# Bees are out in the day only. Theirs is a flag rather than a question,
	# because there are as many of them as there are flowers with bees in view.
	_clock.phase_changed.connect(func(phase: int) -> void:
		Bees.out = not Clock.PHASES[phase]["night"])
	_clock.day_changed.connect(_on_day_changed)
	_clock.announce()
	_hud.tool_picked.connect(_hold)
	_craft.tool_picked.connect(_hold)
	_bench.craft_requested.connect(_on_craft_requested)
	_craft.mission_tracked.connect(func(id: int) -> void:
		_tracking = id
		_refresh_craft())
	_show_tools()
	_refresh_craft()
	_wake()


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
	_mark_reach(cell)
	# A burning fire, the first time you come back to one, says over itself what
	# a night beside it is worth - the fire's to explain, not his to think.
	var beside: Campfire = null
	for fire: Campfire in _fires.values():
		if fire.position.distance_to(_player.position) < FIRE_ASKS:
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
	_cell = cell
	_look = look
	var chunk := _chunk_of(cell)
	if chunk != _chunk:
		_chunk = chunk
		_stream()
	_notice(cell)


func _aim(cell: Vector2i) -> void:
	...


## With the rod in your hands, rings every shoal a cast from here would reach -
## the same `SHOAL_REACH` square `_cast` searches, so a ring is a promise the key
## keeps. Asked again only when the cell or what you hold changes: it is two dozen
## questions to the world, and the answer does not move while you stand still.
func _mark_reach(cell: Vector2i) -> void:
	var rod: bool = _bag.held == Toolkit.ROD and _bag.tools.get(Toolkit.ROD, 0) > 0
	var key := [cell, rod]
	if key == _reach_key:
		return
	_reach_key = key
	var spots := []
	if rod:
		for step: Vector2i in _around(SHOAL_REACH):
			if World.has_shoal(cell + step, _fished):
				spots.append(Grid.cell_to_world(cell + step))
	_shoals.show_reach(spots)
```
<!-- /código -->

`_fished` es lo que se le pasa al mundo como `moved`, y el `Streamer` lo recibe
en `_ready`.

Ahora la tecla. Pescar no tiene tecla propia, como no la tiene dormir: es `gather`
(E). En `_intent`, cuando no hay nada que trabajar bajo tus pies, dónde estás y lo
que tienes en las manos deciden qué significa la tecla. Junto a un fuego encendido
sigue siendo dormir, y eso va primero; si no, con la caña y agua cerca
(`_water_near`) es «Pescar», la palabra de la caña en `Toolkit.KINDS`. `held` es
lo que llevas en las manos si te queda algo de ello. Quien quiera pescar en la orilla de al lado de su hoguera tiene que
apartarse un paso del fuego.

`_cast` busca el banco más cercano a tu alcance (`_shoal_by`), para que el sedal
vaya a las burbujas que tienes delante y no al primero que encontró el recorrido.
Si no hay ninguno, lanzar al agua vacía se rechaza antes de gastar nada, pero con
un destello (`deny_catch`), porque si no un rechazo y una tecla muerta se verían
igual. Si lo hay, se gira hacia él, le dice a la caña dónde caer, comprueba que el
pescado no te llena la bolsa (`_full`, de la lección 12) y que tienes energía, y
lanza: gasta, desgasta la caña y suena `lanzar`.

La acción `CAST` encadena con `WAIT` (la columna `then` de `Player.ACTIONS`), y
`action_hit` sólo sale al final de la cadena. Por eso la respuesta llega cuando la
caña se mueve, no en el instante en que el sedal toca el agua. Entonces salpica,
y con `CATCH_CHANCE` pica un pez y va a la bolsa; si no, el contador de peces
destella en frío. Es lo único del juego que cuesta energía y puede no dar nada, y
ese fallo también tiene que decir algo.

Piquen o no, ese banco se ha acabado: `_move_shoal` lo apunta como ido y busca
otra casilla de la línea de los bancos a entre `FISH_MOVE` casillas (fuera del alcance de donde
estás, pero no tan lejos que haya que ir a buscarla) donde no haya otro banco
cerca, y lo apunta allí. `reshoal` lo enseña en el momento. Y `_regrow`, al
cambiar el momento del día, olvida lo apuntado hace más de `FISH_BACK`: el banco
vuelve a su sitio de siempre.

<!-- código: scripts/main.gd _intent _water_near NO_SHOAL _shoal_by _cast FISH_BACK FISH_MOVE _move_shoal _regrow -->
**`scripts/main.gd`** (cambios)

```gdscript
const SHOAL_REACH := 2

## How long a shoal you fished out stays gone, in clock seconds, and how far
## along the water it goes, in cells: out of the reach of where you stood, and
## not so far you have to go looking.
const FISH_BACK := Clock.DAY * 0.5
const FISH_MOVE := Vector2i(3, 7)


## Grows back whatever has waited long enough. Through the prop when it is
## standing near you, so it is seen to change and `became` writes it down; straight
## into `_worked` when it is not, and the stream finds it grown when you return.
## Fish come back to a shoal fished out long enough ago, too, seen next time the
## water is streamed.
func _regrow() -> void:
	var now := _clock.now()
	for cell: Vector2i in _fished.keys():
		if now - _fished[cell][1] >= FISH_BACK:
			_fished.erase(cell)
	for cell: Vector2i in _regrows.keys():
		if _regrows[cell] > now:
			continue
		_regrows.erase(cell)
		var prop: Harvestable = _streamer.props.get(cell)
		if prop:
			prop.grow_back()
		else:
			_worked[cell] = Harvestable.KINDS[_worked[cell]]["becomes"]


## What the action key would do right now, and the word for it: `[verb,
## Callable]`, or empty for nothing. The one place that decides, read by the key
## (`_on_gather_requested`) and by the button that names it (`_name_action`), so
## the word on the button is never a guess at what the key will do - it is the
## same answer, asked twice. The questions are asked in the order things win:
## whoever is in front of you before anything on the ground, because you would
## not pick a pebble up while somebody is talking to you.
func _intent() -> Array:
	if _indoors:
		return _intent_indoors()
	var person := _village.ahead(false)
	if person:
		return ["Hablar con %s" % Folk.KINDS[person.who]["name"], _talk.bind(person)]
	var cell := _player_cell()
	# A building at hand that still has something to put up: the same key that
	# works the land builds on it - handing over what it wants, or, with
	# nothing missing, putting it up.
	var site := _site_at_hand()
	if site:
		var giving := site.needs().keys().any(func(resource: StringName) -> bool:
			return _bag.stock().get(resource, 0) > 0)
		return ["Entregar" if giving else "Construir", _build.bind(site)]
	var at := _target(cell)
	var prop: Harvestable = _streamer.props.get(at)
	if prop and prop.workable():
		# A tree or a rock without the tool for it is not felled or quarried but
		# beaten at with your fists, and the key says so.
		if Harvestable.KINDS[prop.kind]["action"] == Player.SWING \
				and _bag.helping(prop.kind) == Toolkit.NONE:
			return ["Golpear", _work.bind(at)]
		return [Harvestable.KINDS[prop.kind]["verb"], _work.bind(at)]
	# Nothing to work, so where you are and what is in your hands decide what
	# the key means. One key for all of it, because what he can do is always
	# plain from where he is.
	# Beside a burning fire, you lie down to sleep.
	if _fire_near(cell):
		return ["Dormir", _sleep]
	var held := _bag.held if _bag.tools.get(_bag.held, 0) > 0 else Toolkit.NONE
	# The rod casts a line.
	if held == Toolkit.ROD and _water_near(cell):
		return [Toolkit.KINDS[held]["verb"], _cast.bind(cell)]
	return []


func _tired() -> bool:
	...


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


## Which shoal a cast from here would land on, or `NO_SHOAL`: the nearest within
## casting distance. Asks the world cell by cell rather than keeping a list,
## which is what lets the sea be the size it is.
const NO_SHOAL := Vector2i(-1048576, -1048576)


func _shoal_by(cell: Vector2i) -> Vector2i:
	# The nearest, so the line goes to the bubbles right in front of you rather
	# than to whichever the scan happened to reach first.
	var best := NO_SHOAL
	var near := 1 << 30
	for step: Vector2i in _around(SHOAL_REACH):
		if World.has_shoal(cell + step, _fished) and step.length_squared() < near:
			best = cell + step
			near = step.length_squared()
	return best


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

	await _player.action_hit

	var splash := Puff.of(Puff.SPLASH)
	splash.position = Grid.cell_to_world(shoal) + Vector2(0.0, Puff.BASE * 0.5)
	_entities.add_child(splash)
	if randi() % 100 < CATCH_CHANCE:
		_sound.play(&"pica")
		_on_gathered(&"fish", 1)
		# Those fish are caught or scared off: the shoal moves along the water.
		_move_shoal(shoal)
		_streamer.reshoal(_live())
		_reach_key = []
	else:
		_hud.deny_catch()


## The shoal at `from` is gone, and comes up somewhere along the water a few
## cells off, where no shoal is near enough to make two to choose between - or
## nowhere, if the water is too small for that.
func _move_shoal(from: Vector2i) -> void:
	var now := _clock.now()
	_fished[from] = [false, now]
	var far := FISH_MOVE.y + World.SHOAL_APART
	var shoals := []
	for step: Vector2i in _around(far):
		if World.has_shoal(from + step, _fished):
			shoals.append(from + step)
	var options := []
	for step: Vector2i in _around(FISH_MOVE.y):
		var cell := from + step
		if maxi(absi(step.x), absi(step.y)) < FISH_MOVE.x or not World.on_shoal_line(cell):
			continue
		if shoals.all(func(other: Vector2i) -> bool:
				var off: Vector2i = (other - cell).abs()
				return maxi(off.x, off.y) > World.SHOAL_APART):
			options.append(cell)
	if not options.is_empty():
		_fished[options.pick_random()] = [true, now]
```
<!-- /código -->

El destello de fallo está en el HUD, junto al de ganancia: `MISS` es un azul frío
y `deny_catch` hace sonar `negar` y destella el contador de peces. El mismo sitio
de la pantalla responde «¿ha funcionado?» en los dos sentidos.

<!-- código: scripts/hud.gd -->
**`scripts/hud.gd`** (cambios)

```gdscript
## What a counter flashes when it goes up, and what the fish counter flashes when
## the line comes back empty. Bright for a gain, cold for a miss - the same place
## on screen answering "did that work" either way.
const GAIN := Color(2.0, 1.8, 0.6)
const MISS := Color(0.45, 0.60, 0.85)


func deny_materials(missing := {}) -> void:
	...


## The line came back empty. Nothing changed, so the flash *is* the news.
func deny_catch() -> void:
	if _sound:
		_sound.play(&"negar")
	_flash(_bag[&"fish"], MISS)
```
<!-- /código -->

## Ameka enseña la caña

Hacer de Ameka una maestra es rellenar su fila de `Folk.KINDS` con las columnas que
ya usan Urko y Tarsa: `teaches` (la caña), `builds` (el pesquero), `site` (dónde
lo quiere, `World.VILLAGE[&"pesquero"]`), `after: MASON`, que la hace venir cuando
Tarsa ya te ha enseñado, y su oficio (`works`): `water`, porque trabaja en el agua
y no en un objeto, salpicaduras (`Puff.SPLASH`), pescado, y `rod`, para que se le
vea la caña. No hace falta ni una línea de código nuevo: toda la cadena
de maestros de las lecciones 21 y 22 funciona leyendo estas columnas.

<!-- código: scripts/folk.gd -->
**`scripts/folk.gd`**

```gdscript
class_name Folk
extends RefCounted

## The people who live here, one row each.
##
## The tenth table, and it follows the same rule as the other nine: a person is
## a row, not a branch. A villager's *number* is also its sheet - villager 7 is
## `assets/villager_07.png` - which is the same correspondence a tool's number
## has with its place in the quick bar, so there is nothing to keep in sync
## between this table and a directory listing.
##
## There are six rows, every one of them a teacher, and that is on purpose:
## the sheets are commissioned one at a time, from PixelLab at the player's own
## 48-pixel canvas so that a grown villager stands as tall as he does, and a
## villager joins the table when the art for that villager exists. Eighteen more
## are written out below, waiting, because the one column that had to be
## *measured* is already right in them.
##
## `home` is that column. A cell picked off the map by eye is a cell that turns
## out to be in the river, or inside a tree, or on top of a neighbour: each of
## the cells below was searched outwards from where the person was wanted until
## `World` agreed it was somewhere a person can stand, nothing is growing on it,
## and no one else is already there. They are written down rather than searched
## for at load because the answer cannot change while the world's numbers do not
## - which is the same bargain `World.FORDS` makes.
##
## `roam` is how far from home they will wander, and it is a column because it
## is genuinely different per person rather than a constant somebody would have
## to remember to special-case: a child does not leave the village, a hunter
## covers ground.
##
## `focus` is what they are for, and it is the one column nothing reads yet
## beyond the colour of the band they wear. The roles come later; this is where
## they will hang, and it is already what decided who lives where.
##
## Waiting on their art, with the cells already measured. Ten of them live
## within half a minute's walk of where you wake up and ten are out where their
## trade is - the quarry, the deep forest, the marsh - which is the split to
## keep as they come back: a village you can see all of at once is a village
## with nothing behind it.
##
##	2: {"name": "Cira", "home": Vector2i(199, 139), "focus": &"hierbas", "roam": 6},
##	3: {"name": "Dorn", "home": Vector2i(72, 84), "focus": &"madera", "roam": 4},
##	4: {"name": "Enna", "home": Vector2i(104, 164), "focus": &"campo", "roam": 5},
##	5: {"name": "Fesk", "home": Vector2i(98, 170), "focus": &"", "roam": 3},
##	6: {"name": "Gala", "home": Vector2i(101, 167), "focus": &"fuego", "roam": 2},
##	7: {"name": "Hurn", "home": Vector2i(112, 132), "focus": &"caza", "roam": 8},
##	8: {"name": "Ika", "home": Vector2i(96, 166), "focus": &"cuero", "roam": 4},
##	9: {"name": "Juno", "home": Vector2i(60, 72), "focus": &"madera", "roam": 5},
##	10: {"name": "Kesh", "home": Vector2i(103, 172), "focus": &"", "roam": 3},
##	11: {"name": "Lira", "home": Vector2i(175, 75), "focus": &"piedra", "roam": 5},
##	12: {"name": "Mok", "home": Vector2i(94, 170), "focus": &"cuero", "roam": 2},
##	13: {"name": "Nara", "home": Vector2i(106, 169), "focus": &"campo", "roam": 5},
##	14: {"name": "Odro", "home": Vector2i(99, 163), "focus": &"fuego", "roam": 3},
##	15: {"name": "Pila", "home": Vector2i(212, 159), "focus": &"hierbas", "roam": 6},
##	16: {"name": "Quel", "home": Vector2i(120, 150), "focus": &"caza", "roam": 8},
##	17: {"name": "Rhea", "home": Vector2i(93, 165), "focus": &"hierbas", "roam": 3},
##	18: {"name": "Suna", "home": Vector2i(100, 174), "focus": &"", "roam": 3},
##	19: {"name": "Turok", "home": Vector2i(207, 149), "focus": &"pesca", "roam": 4},
##
## `says` is what they tell you when you go up to them and press the action
## key: a row of pictograms (`Bubble.GLYPHS`) - what they are about, more or
## less - under `tells`, the same in words. `meets` is how they introduce
## themselves the first time, over the tool they have come to teach.
##
## `teaches` is the one column that makes a villager more than scenery: a tool
## from `Toolkit.KINDS` that this person knows how to make and you do not. Such a
## person is not about until they come to you (`Village.lessons`, which is
## also where you can read when), and when you talk to them they draw what the
## tool is made of. Talk to them again with that in your bag and you hand it
## over; they make the tool in front of you, and after that you know how.
##
## `comes` and `after` say when a teacher sets off to find you: `&"casa"` a
## little while after your house is finished, or `after` another teacher has
## taught you their tool, a little while after.
##
## `builds` is what they ask of you after that: help putting up a building of
## theirs, a `House` kind, on the cells centred on `site`. `home` is its
## doorstep, which is where they have been living rough all along.
##
## `works` is their trade, plied once that building is up (or, for one who
## builds nothing, once they have taught you): what their routine's `trabajar`
## goes out to do. `props` is what they work at - `Harvestable` kinds, the
## nearest few to the routine's place - or `water` for somewhere to fish, and
## neither for a hunter, who works the open ground; `chips` is what flies off
## each blow (a `Puff` row), `carries` the material they take home (hugged on
## the way, `laden_of`, and its HUD icon flying in at the door), and `rod` and
## `spear` what they are seen to work with.
## Nothing they make is yours: it is a village going about its life.
const KINDS := {
	FISHER: {"name": "Ameka", "home": World.VILLAGE[&"pesquero"] + DOORSTEP,
		"focus": &"pesca", "roam": 4, "says": [&"rod"], "teaches": Toolkit.ROD,
		"meets": "Soy Ameka. En el agua hay peces, y con una caña puedes sacarlos. Yo sé hacerlas.",
		"tells": "Los peces se mueven: si dejan de picar, prueba más allá en la orilla.",
		"thanks": "¡Gracias por tu esfuerzo! Ya tengo mi pesquero. Entra siempre que quieras: allí te hago cañas, y puedes guardar tu pescado.",
		"bench": "Aquí te hago una caña cuando la necesites. Háblame {gather} y elige qué fabricar.",
		"heap": "Y en esas rejillas puedes dejar tu pescado. Acércate con él y déjalo {gather}: lo guardado lo puedes gastar en cualquier sitio.",
		"builds": House.FISHERY, "site": World.VILLAGE[&"pesquero"], "after": MASON,
		"works": {"water": true, "chips": Puff.SPLASH, "carries": &"fish", "rod": true}},
	ELDER: {"name": "Urko", "home": World.VILLAGE[&"carpintería"] + DOORSTEP,
		"focus": &"herramientas", "roam": 3, "says": [&"wood", &"arrow", &"axe"],
		"meets": "Soy Urko. He visto tu casa nueva. Con un hacha talarías árboles mucho más rápido, y yo sé hacerlas.",
		"tells": "Con madera y piedra hago hachas. Si se te rompe la tuya, ven a mi carpintería.",
		"thanks": "¡Gracias por tu esfuerzo! Ya tengo mi carpintería. Entra siempre que quieras: allí te hago hachas, y puedes guardar tu madera.",
		"bench": "Aquí, en mi banco, te hago un hacha cuando la necesites. Háblame {gather} y elige qué fabricar.",
		"heap": "Y esa pila es para tu madera. Acércate con ella y déjala {gather}: la guardada la puedes gastar en cualquier sitio.",
		"teaches": Toolkit.AXE, "builds": House.WORKSHOP,
		"site": World.VILLAGE[&"carpintería"], "comes": &"casa",
		"works": {"props": [Harvestable.TREE], "chips": Puff.WOOD, "carries": &"wood"}},
	MASON: {"name": "Tarsa", "home": World.VILLAGE[&"cantería"] + DOORSTEP,
		"focus": &"piedra", "roam": 3, "says": [&"stone", &"arrow", &"pick"],
		"meets": "Soy Tarsa. Urko me ha hablado de ti. Con un pico sacarás piedra de las rocas sin dejarte las manos.",
		"tells": "Trabajo la piedra. Si necesitas otro pico, búscame en la cantería.",
		"thanks": "¡Gracias por tu esfuerzo! Ya tengo mi cantería. Entra siempre que quieras: allí te hago picos, y puedes guardar tu piedra.",
		"bench": "Aquí te hago un pico cuando lo necesites. Háblame {gather} y elige qué fabricar.",
		"heap": "Y ese montón es para tu piedra. Acércate con ella y déjala {gather}: la guardada la puedes gastar en cualquier sitio.",
		"teaches": Toolkit.PICK, "builds": House.STONEYARD,
		"site": World.VILLAGE[&"cantería"], "after": ELDER,
		"works": {"props": [Harvestable.ORE], "chips": Puff.STONE, "carries": &"stone"}},
}

## Where somebody who builds lives before their building is up: on the doorstep
## of its plot, three cells in front of its middle.
const DOORSTEP := Vector2i(0, 3)

## The fisherwoman, who teaches the rod once Tarsa has taught the pick and wants
## a fishing hut by the pond.
const FISHER := 0

## The old man who lives at the edge of the clearing. Twenty, past the numbers
## kept for those waiting on their art, so his sheet (`villager_20.png`) takes
## nobody's.
const ELDER := 20
## The stonemason, who comes once Urko has taught you the axe, teaches the pick
## and wants a stoneyard: a workshop and a store for cut stone.
const MASON := 21

## How far a lesson has got, per teacher. Nothing at all is "not yet": they have
## not come. `COMING` is on the way to you, `ASKING` has told you what they want,
## `TAUGHT` is done. After it, for one who `builds`: `BUILDING` while their house
## is going up, `HOUSED` once it is. Ordered, so "has taught" is `>= TAUGHT`.
const COMING := 0
const ASKING := 1
const TAUGHT := 2
const BUILDING := 3
const HOUSED := 4


## What a teacher says when you first talk to them: who they are over the tool,
## and then what it is made of making it. The bill is the tool's own row, so
## the words, the pictures and the price cannot disagree.
static func asking(who: int) -> Array:
	var kind: int = KINDS[who]["teaches"]
	var tool: StringName = Toolkit.KINDS[kind]["sign"]
	var costs: Dictionary = Toolkit.KINDS[kind]["costs"]
	return [[KINDS[who]["meets"], tool],
		[KeyPad.keyed("Tráeme %s, dámelo {gather} y te enseño.") % Bag.listed(costs)] + Speech.signs(costs) + [&"arrow", tool]]


## What they are about, in words and pictures.
static func telling(who: int) -> Array:
	return [KeyPad.keyed(KINDS[who]["tells"])] + KINDS[who]["says"]


## The sheet a villager is drawn from. Built from the number rather than stored,
## for the same reason a crop's kind is its row in `crop.png`: a column
## holding a path that is always the number with a prefix on it is a column that
## can disagree with the number.
static func sheet_of(who: int) -> Texture2D:
	return load("res://assets/villager_%02d.png" % who)


## The same walk with what they take home from work in their arms, for the way
## back (`Villager._carry`): a PixelLab state of the same person, walked with the
## same template, in the same rows.
static func laden_of(who: int) -> Texture2D:
	return load("res://assets/villager_%02d_carry.png" % who)
```
<!-- /código -->

Para que pesque, `_work_spot` en `scripts/village.gd` aprende a buscar agua: con
`water` en el oficio vale cualquier casilla con peces (`World.watery`), y el
sitio desde el que trabajar tiene que ser tierra.

<!-- código: scripts/village.gd -->
**`scripts/village.gd`** (cambios)

```gdscript
## Where to stand to work, near `place`: beside one of the nearest few things
## of their trade, picked at random so it is not always the same tree - `[stand,
## face]` - or empty if there is nothing of it there.
func _work_spot(place: Vector2i, who: int) -> Array:
	var found := []
	for y in range(-WORK_LOOKS, WORK_LOOKS + 1):
		for x in range(-WORK_LOOKS, WORK_LOOKS + 1):
			var cell := place + Vector2i(x, y)
			if not _works_at(cell, who):
				continue
			for side: Vector2i in World.SIDES:
				if open.call(cell + side) and not World.watery(cell + side):
					found.append([cell + side, cell])
					break
	if found.is_empty():
		return []
	found.sort_custom(func(a: Array, b: Array) -> bool:
		return a[0].distance_squared_to(place) < b[0].distance_squared_to(place))
	return found[randi() % mini(found.size(), 4)]


## Whether `cell` is something of `who`'s trade to work at: water for a fisher,
## one of their `props` for the rest - still, since a rock you picked clean is
## gone from under the blows of someone who set out for it.
func _works_at(cell: Vector2i, who: int) -> bool:
	var trade: Dictionary = Folk.KINDS[who]["works"]
	return World.watery(cell) if trade.get("water", false) \
		else kind_at.call(cell) in trade.get("props", [])
```
<!-- /código -->

Y en `scripts/villager.gd`, quien tiene `rod` en el oficio lleva una caña, la
misma `Rod` que dibuja la del cavernícola: `_show_tool` la saca con el sedal
tendido hasta la casilla de agua en la que trabaja mientras da sus golpes, y la
guarda al volver.

<!-- código: scripts/villager.gd -->
**`scripts/villager.gd`** (cambios)

```gdscript
var _facing_cell := Vector2i.ZERO
var _tool: Rod


func _ready() -> void:
	_sprite.texture = Folk.sheet_of(who)
	# Feet on the node. Measured from the sheet rather than written in the scene,
	# because PixelLab cuts each person's cell to what they reach - a broad man is
	# a taller cell than a slight woman - and the cell's bottom edge is the floor.
	_sprite.offset.y = -_sprite.texture.get_height() / float(_sprite.vframes) / 2.0
	_cell = Grid.world_to_cell(position)
	if reach == 0 and anchor == Vector2i.ZERO:
		anchor = home
		reach = Folk.KINDS[who]["roam"]
	_rest = randf_range(rest_min, rest_max)
	# Staggered on purpose: without it every villager in a village starts its
	# first step on the same frame and the place looks mechanical for as long as
	# it takes them to drift apart.
	_walk_time = randf() * _sprite.hframes
	_face(Player.SOUTH)
	_speech = Speech.new()
	_speech.finished.connect(finished_speaking.emit)
	add_child(_speech)
	if trade.get("rod", false):
		_tool = Rod.new()
		_tool.visible = false
		add_child(_tool)


## Takes up a part of the day's plan (`Routine.at`): where to be and what to do
## there. `working` is whether they have a trade to ply yet - until then a trip
## to work is a walk there and back, a round of two.
func follow(plan: Dictionary, working: bool) -> void:
	_carry(false)
	_show_tool(false)
	_job = IDLE
	_paused = false
	_indoors(false)
	_does = plan["does"]
	_tries = 0
	_looks_at = plan.get("face", _cell)
	_stops.assign(plan["stops"])
	_stop = 0
	if _does == "trabajar" and not (working and not trade.is_empty()):
		_does = "ronda"
		_stops.assign([home, plan["at"]])
	match _does:
		"ronda":
			_head_to(_stops[0])
		"trabajar":
			_to_work()
		_:
			go(plan["at"], plan["reach"])
			_does = plan["does"]


## A trip to work, one leg at a time.
func _work() -> void:
	match _job:
		GOING:
			if not _at_work():
				_to_work()
				return
			_tries = 0
			_face(Player.heading_of(Vector2(_facing_cell - _cell)))
			_job = WORKING
			_beats = BEATS
			_show_tool(true)
			_rest = BEAT
		WORKING:
			if _beats > 0 and not _at_work():
				# Gone from under them: off to the next, as if they had not set out.
				_job = IDLE
				_rest = BEAT
				return
			if _beats > 0:
				_beats -= 1
				_blow(_beats == 0)
				_rest = BEAT
				return
			_show_tool(false)
			_carry(true)
			_job = HOMING
			_head_to(home)
		HOMING:
			_face(Player.NORTH)
			if visible and is_inside_tree():
				Handover.throw(get_parent(), Handover.ICONS[trade["carries"]], position,
					drop_at - Handover.HANDS)
			_carry(false)
			_job = RESTING
			_rest = DOOR_PAUSE
		_:
			_to_work()


func _blow(last: bool) -> void:
	...


## The rod out over the water while they fish, and put away after.
func _show_tool(on: bool) -> void:
	if not _tool:
		return
	_tool.visible = on
	_tool.heading = _row
	_tool.target = (Grid.cell_to_world(_facing_cell) - position).round()
	_tool.cast = 1.0
	_tool.position.y = -1.0 if _row in AWAY else 1.0


## Sends them somewhere for the next part of the day, to wander `stray` cells
## round it once they get there. Walked, cell by cell, along a path found now; if
## there is none they stay where they are, which is better than walking into the
## river.
func go(to: Vector2i, stray: int) -> void:
	_indoors(false)
	_carry(false)
	_show_tool(false)
	_job = IDLE
	_does = "pasear" if stray > 0 else "quieto"
	anchor = to
	reach = stray
	_path = _find(_cell, to)
```
<!-- /código -->

Su rutina la lleva desde el amanecer a la laguna, a pescar, y al atardecer al
corro del fuego, como a todos; al anochecer, a dormir. El sitio es nuevo en
`data/lugares.txt`:

<!-- código: data/lugares.txt -->
**`data/lugares.txt`**

```text
# Lugares con nombre para las rutinas de los aldeanos.
#
# Una línea por lugar: un nombre sin espacios y una casilla x,y del mundo.
# Lo que va detrás de # no cuenta.
#
# Las rutinas entienden además «casa», que es la casa de cada aldeano, y una
# casilla escrita tal cual, como 96,126. Donde despiertas es 89,178, y la
# hoguera del claro está en 90,178.

hoguera      90,180     # dos pasos al sur del fuego, para no pisarlo
fuego        90,178     # el fuego mismo: para un corro a su alrededor
laguna       81,195     # la orilla este del lago del pueblo, donde se pesca

# Donde trabaja cada uno una vez tiene su casa (ver «trabajar» en
# data/rutinas/ameka.txt): un sitio con lo suyo a menos de cinco pasos.
arboleda     95,160     # árboles al norte de la carpintería, para Urko
pedregal     81,163     # rocas al norte de la cantería, para Tarsa
```
<!-- /código -->

<!-- código: data/rutinas/ameka.txt -->
**`data/rutinas/ameka.txt`**

```text
# La rutina de Ameka: adónde va en cada momento del día y qué hace allí.
#
#     Momento:   lugar   qué-hace
#
# Los momentos son los del reloj: Amanecer, Mediodía, Tarde, Atardecer,
# Anochecer, Noche, Medianoche, Madrugada (da igual mayúsculas o tildes).
# Un momento que no aparece sigue con lo del anterior.
#
# El lugar es «casa», un nombre de data/lugares.txt o una casilla x,y. Una
# ronda nombra varios, uno detrás de otro: casa>hoguera>laguna.
#
# Qué hace:
#   pasear     da vueltas por allí, tan lejos como su «roam» en scripts/folk.gd
#   quieto     se queda en el sitio
#   ronda      va de un lugar al siguiente, se para un rato, y vuelta a empezar
#   trabajar   va al lugar, hace su oficio («works» en scripts/folk.gd) y lleva
#              lo que saca a su casa, una y otra vez; mientras no tiene casa,
#              solo va y vuelve
#   corro      se sienta en corro alrededor del lugar, cada uno en su sitio
#              (SEATS en scripts/routine.gd), mirando al centro
#   dormir     va a su casa y entra: no se le ve hasta el siguiente momento
#
# Si no pones qué hace, pasea. Un aldeano sin fichero pasea por su casa todo
# el día.

Amanecer:   laguna     trabajar
Atardecer:  fuego      corro
Anochecer:  casa       dormir
```
<!-- /código -->

## El pesquero

El pesquero es una fila más de `House.KINDS`. Tiene tres etapas
(`FISHERY_STAGES`): postes, armazón y techo, de madera y hierba. A diferencia de
la carpintería y la cantería, que tienen dos dibujos por etapa, éste tiene uno por
etapa (`blows: 1`) y cuatro en total (`fishery.png`): el solar, el pie, el armazón
y el pesquero terminado. Es un cobertizo abierto como la cantería (`SHED_WALLS`,
`SHED_DOOR`) y lo que guarda (`stores`) es el pescado, en las rejillas de secado.

<!-- código: scripts/house.gd -->
**`scripts/house.gd`** (cambios)

```gdscript
const STONEYARD_STAGES := [
	...

## The store the fisherwoman wants, a picture a stage (`blows` 1): the first
## teachers' buildings have two pictures a stage, and this one - asked for when
## every picture was ten of PixelLab's generations - has the footing, the frame
## and the finished thing. Ameka's fishing hut with its drying racks.
const FISHERY_STAGES := [
	{"name": "Postes", "costs": {&"wood": 8}, "energy": 10,
		"acts": Player.SWING, "chips": Puff.WOOD},
	{"name": "Armazón", "costs": {&"wood": 8, &"herb": 2}, "energy": 10,
		"acts": Player.SWING, "chips": Puff.WOOD},
	{"name": "Techo", "costs": {&"herb": 10, &"wood": 2}, "energy": 10,
		"acts": Player.PICK, "chips": Puff.LEAVES},
]


const STONEYARD := 2
const FISHERY := 4
```

**`scripts/house.gd`** (cambios)

```gdscript
## Everything the buildings differ in. `stages` what each go costs, `sheet` the
## row of pictures (`pictures` of them, `blows` per stage, standing `base`
## pixels down the cell); `walled` the first picture he can hide behind, and
## `solid_after` the stage after which its walls stop you; `walls` those walls,
## `door` the way in (an empty rect for none) and `inside` the room;
## `chimney` where smoke comes out, or nowhere; `stores` what its room keeps
## (`Interior.ROOMS`' `store`): its materials, or none.
##
## The sheds have no front wall, so their `door` is not a gap in one: it is
## their whole open front, under the roof, and walking in anywhere is going in.
## The stoneyard's front is stone wall on one side and block heap on the other,
## so it is walled at the corners and entered by the gap between
## (`STONEYARD_WALLS`, `STONEYARD_DOOR`). `OUTSIDE` is where he comes out of
## every one.
const KINDS := {
	HOME: {"name": "casa", "stages": STAGES, "sheet": SHEET, "pictures": PICTURES,
		"blows": BLOWS, "base": BASE, "walled": WALLED, "solid_after": WALLS,
		"walls": WALLED_IN, "door": DOOR, "inside": INSIDE, "chimney": CHIMNEY,
		"stores": []},
	WORKSHOP: {"name": "carpintería", "stages": WORKSHOP_STAGES,
		"sheet": preload("res://assets/workshop.png"), "pictures": 7, "blows": 2,
		"base": BASE, "walled": 2, "solid_after": 0,
		"walls": SHED_WALLS,
		"door": SHED_DOOR, "inside": Rect2(), "chimney": null, "stores": [&"wood"]},
	STONEYARD: {"name": "cantería", "stages": STONEYARD_STAGES,
		"sheet": preload("res://assets/stoneyard.png"), "pictures": 7, "blows": 2,
		"base": 174.0, "walled": 2, "solid_after": 0,
		"walls": STONEYARD_WALLS,
		"door": STONEYARD_DOOR, "inside": Rect2(), "chimney": null, "stores": [&"stone"]},
	FISHERY: {"name": "pesquero", "stages": FISHERY_STAGES,
		"sheet": preload("res://assets/fishery.png"), "pictures": 4, "blows": 1,
		"base": 167.0, "walled": 2, "solid_after": 0, "walls": SHED_WALLS,
		"door": SHED_DOOR, "inside": Rect2(), "chimney": null, "stores": [&"fish"]},
}
```
<!-- /código -->

Dentro, su habitación es otra fila de `Interior.ROOMS` con el dibujo
`assets/interior/fishery.png`: los cestos de pescado (el almacén), las rejillas,
el fuego, una olla, las redes, un tocón y un cubo, y dónde se pone Ameka. No tiene
hogar que encender.

<!-- código: scripts/interior.gd -->
**`scripts/interior.gd`** (cambios)

```gdscript
## Everything the rooms differ in, in the picture's pixels. `blocks` are the
## feet of the furniture - only their feet, so you can stand a little behind
## them; `store` the heap you put things in, or an empty rect; `master` where
## the one who works there stands (a whole cell, so they do not walk off to the
## middle of one). The doorway and where you appear are PixelLab's own (its
## door's `trigger` and `arrive`), and the same in every room.
##
## The hut: the pots, the baskets, the ring of stones and the woodpile; the
## straw bed is left out, it is for lying on. The carpentry: the workbench, the
## sawhorse, the chopping stump and the log stack, which is its store. The
## stoneyard: the stone table, the water trough, a block to sit on, a boulder
## waiting to be split, and the stacked cut blocks, its store. The fishing hut:
## the baskets of fish (the store), the drying racks, the fire pit, a pot, the
## nets, a stump and a bucket.
const ROOMS := {
	House.HOME: {"picture": preload("res://assets/interior/hut.png"),
		"blocks": [Rect2(144, 56, 40, 18), Rect2(18, 120, 22, 38),
			Rect2(98, 118, 60, 34), Rect2(212, 122, 28, 30)],
		"store": Rect2(), "master": Vector2.ZERO, "hearth": Vector2(128, 145)},
	House.WORKSHOP: {"picture": preload("res://assets/interior/carpentry.png"),
		"blocks": [Rect2(90, 64, 76, 24), Rect2(16, 96, 40, 68),
			Rect2(188, 100, 46, 26), Rect2(26, 204, 46, 22)],
		"store": Rect2(16, 88, 40, 78), "master": Vector2(128, 96), "hearth": Vector2.INF},
	House.STONEYARD: {"picture": preload("res://assets/interior/stoneyard.png"),
		"blocks": [Rect2(178, 48, 62, 80), Rect2(112, 128, 64, 25),
			Rect2(16, 98, 28, 76), Rect2(66, 124, 28, 20), Rect2(212, 190, 26, 22)],
		"store": Rect2(178, 40, 62, 88), "master": Vector2(128, 160), "hearth": Vector2.INF},
	House.FISHERY: {"picture": preload("res://assets/interior/fishery.png"),
		"blocks": [Rect2(16, 110, 32, 84), Rect2(102, 140, 56, 26), Rect2(20, 80, 64, 10),
			Rect2(100, 80, 70, 10), Rect2(214, 100, 26, 22), Rect2(196, 150, 44, 46),
			Rect2(44, 200, 32, 24), Rect2(78, 210, 20, 14)],
		"store": Rect2(16, 96, 34, 98), "master": Vector2(176, 112), "hearth": Vector2.INF},
}
```
<!-- /código -->

En la bolsa sólo cambia el comentario de `stored`, que ahora cuenta también el
pescado de las rejillas: el almacén del pesquero funciona con lo que ya había.

<!-- código: scripts/bag.gd -->
**`scripts/bag.gd`** (cambios)

```gdscript
## Material -> how many put away in a store: the carpentry's log stack, the
## stoneyard's blocks and the fish on the racks.
var stored := {}
```
<!-- /código -->

## Pruébalo

Pulsa **F5**. Ameka sólo viene cuando Tarsa te ha enseñado el pico, así que hay que
llegar hasta ahí (o empezar una partida en la que ya lo hayas hecho). Cuando
llegue, habla con ella con **E**: te pedirá madera y hierba. Vuelve con ellas, te
hace la caña y la cámara te enseña el sitio del pesquero, en la fila sur del
pueblo.

Con la caña en la barra (tecla **4**), acércate al agua. Verás burbujas en algunos
puntos, y con la caña en la mano un anillo alrededor de las que alcanzas. Pulsa
**E**: se gira hacia el banco, la caña sale de detrás del hombro, el flotador vuela
y cabecea, y al rato el contador de peces sube o destella en azul. Lanzar donde no
hay burbujas sólo da el destello, sin gastar energía. Muévete por la orilla: el
anillo rodea siempre una sola burbuja, la que el sedal va a buscar.

Pesca en un banco: piquen o no, las burbujas se van de allí y aparecen unos pasos
más allá por el agua. Medio día después, el banco de siempre vuelve.

Levanta el pesquero. A partir de entonces, por la mañana, Ameka está en la orilla
de la laguna con la caña tendida, salpicando, y vuelve a casa con un pez en los
brazos.
