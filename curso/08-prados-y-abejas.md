# 8. Prados y abejas

Al terminar esta lección la llanura tendrá flores: margaritas, dientes de león y
flores moradas, agrupadas en prados de una sola especie y con alguna suelta en
campo abierto. Se mecen cuando pasa una racha de viento, que cruza el prado de
oeste a este como una ola, y durante el día algunas reciben la visita de una o dos
abejas.

El dibujo es `assets/decor.png`: una fila por cada dibujo de flor, y en cada fila
nueve fotogramas de PixelLab de esa flor meciéndose, el primero en reposo.

## Dónde crecen

Las flores no son accesorios. Un accesorio es un nodo que se puede trabajar y que
el `Streamer` mantiene vivo en un cuadrado de cincuenta casillas; una flor sólo
está para pasar por encima. Así que la pregunta «¿hay una flor aquí?» va a `World`,
como todas, y la responde `adorn_at`.

Primero la tabla y el ruido. `ADORNS` es otra tabla por zona: de momento sólo la
llanura tiene flores. `from` es la primera fila de `decor.png` que usa, y `kinds`
cuántas filas tiene cada especie, en orden: cuatro dibujos de margarita, tres de
diente de león y tres de flor morada. `DECOR_CELL` y `DECOR_BASE` dicen el tamaño
de cada dibujo y a qué altura tiene el pie, como los imprime `pixellab.py`.

(El comentario de `ADORNS` dice que las flores se dibujan con el suelo, debajo de
todo. Era así; ahora son sprites ordenados por su pie, como verás en `ground.gd`.)

<!-- código: scripts/world.gd DECOR DECOR_CELL DECOR_BASE DECOR_FRAMES ADORNS MEADOWS MIXED -->
**`scripts/world.gd`** (cambios)

```gdscript
## The small things that grow on the ground and are only there to be walked over:
## flowers on the plain, for now, and in time a few for every zone.
##
## They are not props. A prop is a node you can work and the streamer keeps fifty
## cells of them alive round you; these are a bare `Sprite2D` each, which `ground.gd`
## makes and frees for exactly the cells it draws, with no body and nothing to
## work. They are Y-sorted in `Entities/Flowers` with everyone else, so a flower
## below his feet stands in front of them, as a real one would.
##
## `ADORNS` is by zone: the first picture of `decor.png` it draws from (`from`),
## and how the pictures after it split into species (`kinds`, a count of pictures
## per species, in order). A picture is a row of the sheet, and its columns are
## `DECOR_FRAMES` frames of it swaying in the breeze, frame 0 at rest - PixelLab
## `animate_object`s of each flower, the same as the grass. The cell is
## `DECOR_CELL`, and every picture stands on its base `DECOR_BASE` pixels down it,
## as `pixellab.py objects` prints them. A zone that is not here has none.
##
## Flowers do not grow evenly, and a roll per cell spread them as if they did: a
## plain sprinkled the same everywhere reads as wallpaper. So how thick they grow
## is a smooth field over the world, the same value noise that lays the rich
## ground (`MEADOWS`, two octaves): where it is over `meadow` they grow at up to
## `thick` percent, thinning to nothing across `edge`, and everywhere else only
## `stray` percent - the odd flower in the open. Each meadow is one species, because
## a field of daisies is a field of daisies: see `_species`. And none grow on
## bare earth - the poor face of the zone's ground, where the grass has worn
## through - which is also where you would least expect one.
const DECOR := preload("res://assets/decor.png")
const DECOR_CELL := Vector2(30.0, 30.0)
const DECOR_BASE := 30.0
const DECOR_FRAMES := 9
const ADORNS := {
	LLANADA: {"from": 0, "kinds": [4, 3, 3], "thick": 55, "stray": 1,
		"meadow": 0.58, "edge": 0.08},
}

## The density field: size in cells, weight, salt - as `LUMPS`, but over cells,
## and coarse enough that a meadow is a place and not a smudge.
const MEADOWS := [Vector3(11.0, 0.7, 7919.0), Vector3(4.0, 0.3, 6007.0)]
## How often a flower is not of its meadow's species, as a percentage: the odd
## one that seeded in from the next field, and no more.
const MIXED := 4


static var _roads := {}
```
<!-- /código -->

Unas flores repartidas con una tirada por casilla salían igual de espesas en todas
partes, y una llanura salpicada por igual parece papel pintado. Por eso la
densidad es un campo suave sobre el mundo, el mismo ruido de valor que reparte la
cara rica del suelo, con dos octavas (`MEADOWS`). Donde ese campo pasa de `meadow`
las flores crecen hasta un `thick` por ciento; se aclaran a lo largo de `edge`; y
fuera de los prados sólo un `stray` por ciento, la flor suelta. Eso es `_chance`.

`adorn_at` va descartando de lo más barato a lo más caro:

1. La tirada de la casilla contra el `thick` más alto de toda la tabla
   (`_likeliest`, calculado una vez). Eso dice que no a más de la mitad de las
   casillas antes de calcular ningún ruido.
2. La zona, y luego el campo de densidad. Salvo en el claro: el pueblo no es un
   prado, así que dentro de él sólo crece la flor suelta, a la tasa `stray`, y
   ninguna sobre una parcela del pueblo ni en la casilla de alrededor (`_on_plot`:
   a `PLOT_CLEAR` casillas o menos del centro de alguna de `VILLAGE`, que es el
   cuadrado de cinco casillas y una más). Donde va a levantarse un edificio no
   tiene que haber flores que quitar.
3. Nada donde ya hay un accesorio, en la arena de una orilla ni en un camino.
4. Nada en tierra pelada (`_on_earth`): la casilla no puede ser cara pobre ni tocar
   cara pobre por su esquina, que es donde menos esperarías una flor.
5. La especie: cada prado es de una sola. Un prado es un bulto del campo de
   densidad alrededor de uno de los puntos de su retícula, así que `_species` coge,
   de las cuatro esquinas que rodean la casilla, la que más pesa en el campo ahí, y
   la especie es la de esa esquina. Así la frontera entre especies cae donde un
   prado da paso al siguiente. Un `MIXED` por ciento de flores son de otra especie:
   la que llegó volando del prado de al lado.

<!-- código: scripts/world.gd -->
**`scripts/world.gd`** (cambios)

```gdscript
const PLOT := START + Vector2i(0, -7)
## How many cells either side of a plot's middle are kept clear of flowers: its
## five-cell square and one more.
const PLOT_CLEAR := 3


static func _near_line(cell: Vector2i, lines: Array, half: float) -> bool:
	...


## The picture growing on a cell, as a row of `decor.png`, or -1 for none.
##
## Never where something else stands - a prop, or the sand of a bank, which is
## the one place in the plain no flower grows - and the same every time, like
## everything else here: a clump of daisies you noticed is still there tomorrow.
##
## The roll comes before the zone and the field, because it is the cheap question
## and it says no to more than half the cells before anything is eased.
static func adorn_at(cell: Vector2i) -> int:
	var dice := roll(cell, 86028121)
	if dice >= _likeliest():
		return -1
	var zone := zone_at(cell)
	if not ADORNS.has(zone):
		return -1
	var adorn: Dictionary = ADORNS[zone]
	# The village is not a meadow: the odd flower, and none where a building is
	# to go.
	if in_clearing(cell):
		if dice >= adorn["stray"] or _on_plot(cell):
			return -1
	elif dice >= _chance(cell, adorn):
		return -1
	if prop_at(cell) != Harvestable.GONE or _water_ring(cell) != 0 or on_road(cell):
		return -1
	if _on_earth(cell, ZONES[zone]["lush"]):
		return -1
	var kinds: Array = adorn["kinds"]
	var species := _species(cell, kinds.size())
	if roll(cell, 50331653) < MIXED:
		species = roll(cell, 25165843) % kinds.size()
	var first := 0
	for i in species:
		first += kinds[i]
	return int(adorn["from"]) + first + roll(cell, 104729) % int(kinds[species])


## Whether a cell is on one of the village's plots, or a cell round it.
static func _on_plot(cell: Vector2i) -> bool:
	for plot: Vector2i in VILLAGE.values():
		var off := (cell - plot).abs()
		if maxi(off.x, off.y) <= PLOT_CLEAR:
			return true
	return false


## The percentage of cells that flower here: `thick` inside a meadow, `stray`
## out in the open, and a ramp between so a meadow thins out rather than stops.
static func _chance(cell: Vector2i, adorn: Dictionary) -> float:
	var field := 0.0
	for octave: Vector3 in MEADOWS:
		field += _smooth(cell, octave.x, int(octave.z)) * octave.y
	var inside := clampf((field - adorn["meadow"]) / adorn["edge"], 0.0, 1.0)
	return lerpf(adorn["stray"], adorn["thick"], inside)


## Which species a meadow is, for a cell of it.
##
## A meadow is a bump in the density field round one of its lattice points - one
## whose roll came out high - so the meadow's species is that point's: of the four
## corners round the cell, the one that weighs most in the field here, its roll
## times how near it is. A field of its own for the species, as there was, drew
## its frontiers wherever its own noise crossed a third, which was straight
## through the middle of meadows; this draws them where one meadow gives way to
## the next, which is where a field of daisies stops.
static func _species(cell: Vector2i, count: int) -> int:
	var lattice: Vector3 = MEADOWS[0]
	var at := Vector2(cell) / lattice.x
	var low := Vector2i(floori(at.x), floori(at.y))
	var t := at - Vector2(low)
	var best := low
	var most := -1.0
	for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		var near := (t.x if corner.x == 1 else 1.0 - t.x) * (t.y if corner.y == 1 else 1.0 - t.y)
		var weight := roll(low + corner, int(lattice.z)) * near
		if weight > most:
			most = weight
			best = low + corner
	return roll(best, 3011) % count


## Whether a cell's ground is bare earth, or touches it at its own corner: the
## patch it is a quarter of, and the three patches that corner looks onto, any of
## them on the poor face. Those are the patches its tile is drawn from, so a
## flower on a cell that passes this is on grass and not on the edge of a bald
## spot.
static func _on_earth(cell: Vector2i, lush: int) -> bool:
	var cut := lush / 100.0
	var patch := Vector2i(floori(cell.x / 2.0), floori(cell.y / 2.0))
	var out := (cell - patch * 2) * 2 - Vector2i.ONE
	for step: Vector2i in [Vector2i.ZERO, Vector2i(out.x, 0), Vector2i(0, out.y), out]:
		if _bareness(patch + step) >= cut:
			return true
	return false


## The highest `thick` in `ADORNS`, worked out once.
static var _most := -1


static func _likeliest() -> int:
	if _most < 0:
		for adorn: Dictionary in ADORNS.values():
			_most = maxi(_most, adorn["thick"])
	return _most
```
<!-- /código -->

## Abejas

Las abejas se dibujan, como el resto de cosas pequeñas: a esta escala una abeja
son cuatro píxeles de cuerpo y un parpadeo de alas, y un sprite de PixelLab sería
un dibujo de una docena de píxeles. Crea `scripts/bees.gd`:

<!-- código: scripts/bees.gd -->
**`scripts/bees.gd`**

```gdscript
class_name Bees
extends Node2D

## A bee or two round a flower, now and then.
##
## Drawn, not imported, like the rest of the small things: a bee on this screen
## is a few pixels of body and a flicker of wing, and a PixelLab sprite of that
## would be a picture of a dozen pixels. It is a child of the flower it visits, so
## it is made and freed with the flower (`ground.gd`'s `_show_flowers`) and costs
## nothing anywhere you are not looking.
##
## Only some flowers ever get one (`SHARE`), and those only for part of a visit
## (`STAY` of every `VISIT`): the bees fly in from off to one side, wander round
## the flower head and fly off again. Each flower is at its own point in that
## cycle (`salt`), so a meadow has a bee here and a bee there and never all at
## once.

## How many flowers in a hundred have bees at all.
const SHARE := 10
## Seconds from one visit to the next, and the part of it they are there for.
const VISIT := 16.0
const STAY := 0.4
## How long, as a share of the stay, coming in and going off take.
const FLIGHT := 0.18
## How far round the flower a bee wanders, and how high over its base it
## hovers: over the flower heads rather than on them, because an amber bee on a
## dandelion is a bee nobody sees.
const ORBIT := Vector2(10.0, 4.0)
const HOVER := 33.0
## How far away it comes in from.
const AWAY := Vector2(70.0, -40.0)

const BODY := Color(0.86, 0.55, 0.10)
const STRIPE := Color(0.10, 0.07, 0.05)
const WING := Color(0.96, 0.98, 1.0, 0.95)

## No bees at night. Written by `main.gd` when the phase changes, because it is
## the clock's to know and there may be hundreds of these.
static var out := true

## Where this flower's visit is in the cycle, 0 to 1, and how many come.
var salt := 0.0
var count := 1

var _time := 0.0
var _was_showing := true


func _process(delta: float) -> void:
	_time += delta
	# Redrawn only while there is a bee to draw, or on the frame the last one
	# leaves: most of a visit, and all night, there is nothing here.
	var showing := out and fmod(_time / VISIT + salt, 1.0) <= STAY
	if showing or _was_showing:
		queue_redraw()
	_was_showing = showing


func _draw() -> void:
	if not out:
		return
	var cycle := fmod(_time / VISIT + salt, 1.0)
	if cycle > STAY:
		return
	# 0 while flying in or off, 1 once there: the swirl round the flower is the
	# same throughout and the distance is laid on top of it.
	var there := clampf(minf(cycle, STAY - cycle) / (STAY * FLIGHT), 0.0, 1.0)
	var coming := cycle < STAY * 0.5
	for i in count:
		var turn := _time * (2.6 + i * 0.9) + i * 2.4 + salt * 40.0
		var at := Vector2(cos(turn), sin(turn * 1.7)) * ORBIT + Vector2(0.0, -HOVER)
		var off := AWAY * Vector2(-1.0 if coming else 1.0, 1.0)
		at += off * (1.0 - there) * (1.0 - there)
		at = at.round()
		# Four pixels by three, head to one side: amber with two dark bands, and
		# the head the way it is going, roughly.
		var left := sin(turn) > 0.0
		draw_rect(Rect2(at, Vector2(4.0, 3.0)), BODY)
		draw_rect(Rect2(at + Vector2(1.0, 0.0), Vector2(1.0, 3.0)), STRIPE)
		draw_rect(Rect2(at + Vector2(3.0, 0.0), Vector2(1.0, 3.0)), STRIPE)
		draw_rect(Rect2(at + Vector2(0.0 if left else 3.0, 1.0), Vector2(1.0, 1.0)),
			STRIPE)
		# The wings beat too fast to see, so they are drawn as a blur that is up
		# one frame and spread the next.
		if int(_time * 24.0 + i) % 2 == 0:
			draw_rect(Rect2(at + Vector2(0.0, -2.0), Vector2(2.0, 2.0)), WING)
			draw_rect(Rect2(at + Vector2(2.0, -2.0), Vector2(2.0, 2.0)), WING)
		else:
			draw_rect(Rect2(at + Vector2(1.0, -1.0), Vector2(2.0, 1.0)), WING)
```
<!-- /código -->

Cada nodo `Bees` es hijo de la flor que visita, así que nace y muere con ella y no
cuesta nada donde no estás mirando. Sólo algunas flores tienen (`SHARE`, una de
cada diez), y sólo durante una parte de cada visita (`STAY` de cada `VISIT`
segundos): llegan volando desde un lado, revolotean sobre la flor y se van. Cada
flor está en su propio punto del ciclo (`salt`), así que en un prado hay una abeja
aquí y otra allá, nunca todas a la vez. Vuelan un poco por encima de las flores
(`HOVER`), porque una abeja ámbar sobre un diente de león no la ve nadie.

`out` es una variable estática: una para todas las abejas, que `main.gd` cambia al
anochecer. Cuando no hay abeja que dibujar, el nodo ni siquiera pide redibujarse.

## Las flores en pantalla

`scripts/ground.gd` cambia entero:

<!-- código: scripts/ground.gd -->
**`scripts/ground.gd`**

```gdscript
extends Node2D

## The ground, drawn one screenful at a time.
##
## There used to be a `Sprite2D` for every cell, built in `_ready()`. At 40x40
## that is 3136 nodes and nobody notices; at 280x280 it is ninety-six thousand,
## and the game never gets as far as the first frame.
##
## So the ground is not nodes any more, it is a `_draw`. `World.ground_of` can
## answer what any cell looks like without being asked first, so there is nothing
## to build and nothing to keep: this walks the cells the camera can actually see
## - about six hundred of them - and draws those. Which is the same reasoning the
## highlight, the energy bar and the hut were already drawn under, applied to the
## one thing in the game there is far too much of.
##
## It redraws when the visible rectangle changes and not otherwise, so standing
## still costs nothing and walking costs one redraw every 32 pixels. A redraw used
## to ask `World` about every cell on screen again, which is 25 milliseconds of
## patches and noise - a dropped frame every time you crossed a cell, and with the
## camera easing after you, the whole screen jumped. So each cell's answer is kept
## the first time it is asked (`_tiles`, `_adorns`), and a redraw is only drawing:
## walking a row along asks about the one new row. That is not storing the world -
## it is remembering what you have looked at, and the world is a function, so the
## answer kept is the answer it would give again.

## How many cells beyond the view to draw. One would do; two means a redraw can
## land a frame late without a bare stripe appearing at the edge of the screen.
const MARGIN := 2

var _shown := Rect2i()
## Cell -> `World.ground_of(cell)`, for every cell that has been on screen.
var _tiles := {}
## Cell -> `World.adorn_at(cell)`, the same way.
var _adorns := {}

## Where the flowers go, handed in by `main.gd`: a Y-sorted node among the
## entities. A flower is not ground. Drawn here, under everything, it was a
## picture of a flower printed on the grass, and he walked over its head; as a
## sprite sorted by its base, it stands in front of his feet when he is behind
## it, the way a tree does. It has no body - you walk through flowers - and only
## the ones in view exist, the same cells this draws, so a meadow is a few
## hundred sprites at most and they come and go as the view moves.
var flowers: Node2D

## How fast a flower sways, in frames a second; how often a gust comes, in those
## frames; and how many frames later it reaches the next cell to the east.
const BREEZE_FPS := 9.0
const GUST := 54
const LAG := 2
var _wind := 0.0
var _beat := -1
## Cell -> the flower's `Sprite2D`, for the cells in view that have one.
var _blooms := {}
## Cell -> the pieces of neighbouring ground drawn over its edges, the same way.
var _edges := {}

## How far a neighbour's ground reaches into a cell, in pixels: at least `REACH.x`,
## at most `REACH.y`, wandering between along the edge. Into a strip of sand bank
## it reaches half as far, because the sand is only a few pixels wide before the
## water starts and grass on the water is worse than a straight line.
const REACH := Vector2(3.0, 13.0)
## How often the edge changes its mind about how far it reaches, in pixels. A
## point every `STEP` pixels and a straight line between, so the edge is a line
## drawn in pixels rather than a curve smoothed by the GPU.
const STEP := 2
## The line drawn along a ragged edge where it is a border and not just a change
## of ground: the trodden lip of a path, and the turf's edge where it drops to a
## river's or a lake's sand. Without it a path was a lighter patch of the plain
## and a bank a smudge; with it both read as edges. Nowhere else - two meadows
## meeting have no line between them.
const PATH_LIP := Color(0.27, 0.16, 0.07, 0.75)
const BANK_LIP := Color(0.13, 0.20, 0.07, 0.80)
const LIP := 2.0
const WOBBLE := 6


## How many cells the caches may hold before the ones far from the view are
## dropped, and how far is far, in cells. A screen is about six hundred cells,
## and the caches are only worth having for the ones you might walk back over;
## without a bound they held every cell ever seen, polygons and all.
const KEEP := 6000
const KEEP_NEAR := 24


func _process(delta: float) -> void:
	var wanted := _in_view()
	if wanted != _shown:
		_shown = wanted
		queue_redraw()
		_show_flowers()
		if _tiles.size() > KEEP:
			_forget_far()
	_breeze(delta)


## Lets go of what the caches hold for cells well out of view. Asking again gives
## the same answer, which is what makes them caches.
func _forget_far() -> void:
	var near := _shown.grow(KEEP_NEAR)
	for cache: Dictionary in [_tiles, _adorns, _edges]:
		for cell: Vector2i in cache.keys():
			if not near.has_point(cell):
				cache.erase(cell)


## The breeze through the flowers: a gust every `GUST` beats, blowing from the
## west, so it reaches each flower `LAG` beats per cell later than the one to its
## left and crosses a meadow as a wave. A flower sways through its frames as the
## gust passes and stands still at rest the rest of the time - a meadow that
## swayed all the time, every flower on its own beat, was a meadow shivering.
## Only on a new beat, and only the flowers in view.
func _breeze(delta: float) -> void:
	_wind += delta * BREEZE_FPS
	var beat := int(_wind)
	if beat == _beat:
		return
	_beat = beat
	for cell: Vector2i in _blooms:
		var through := posmod(beat - cell.x * LAG - World.roll(cell, 3571) % 3, GUST)
		var bloom: Sprite2D = _blooms[cell]
		bloom.frame_coords.x = through if through < World.DECOR_FRAMES else 0


## Which cells the camera can see, in cells. The canvas transform is what the
## camera does to the world, so undoing it turns the screen back into a rectangle
## of world - and this node sits at the world origin, so that is the whole sum.
func _in_view() -> Rect2i:
	var seen: Rect2 = get_viewport().get_canvas_transform().affine_inverse() \
		* get_viewport_rect()
	var from := Grid.world_to_cell(seen.position) - Vector2i.ONE * MARGIN
	var to := Grid.world_to_cell(seen.end) + Vector2i.ONE * MARGIN
	return Rect2i(from, to - from)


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
			if _blooms.has(cell):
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


## Takes away the flower on a cell, if there is one: it has just been dug up or
## built over.
func _pick(cell: Vector2i) -> void:
	if _blooms.has(cell):
		_blooms[cell].queue_free()
		_blooms.erase(cell)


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
		if theirs == World.ROADED:
			lip = PATH_LIP
		elif mine == World.BANKED:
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
	if theirs == mine or theirs == World.BANKED or mine == World.ROADED:
		return false
	# A path is trodden into whatever it runs through, and nothing grows back
	# over its edge: it reaches into the land beside it and nothing reaches into
	# it.
	if theirs == World.ROADED:
		return mine != World.BANKED and World.ZONES[mine]["walk"]
	# A brook is water you can wade, but it is still water: the banks reach
	# into it, not it into them, or it would spread into a marsh.
	if theirs == World.ARROYO:
		return false
	if mine == World.ARROYO:
		return World.ZONES[theirs]["walk"]
	if not World.ZONES[theirs]["walk"]:
		return false
	if mine == World.BANKED or not World.ZONES[mine]["walk"]:
		return true
	return theirs > mine


## The outline of the piece that reaches in from `side`: the shared edge, then
## back along it at a depth that wanders.
##
## The depth is a function of where on the map the point is, not of the cell, so
## the next cell along the same frontier picks up the edge exactly where this one
## leaves it. Where the frontier turns a corner and stops, the depth runs down to
## nothing over the last few pixels, so a point of one ground sticking into
## another comes to a point rather than ending in a square.
func _ragged(cell: Vector2i, side: Vector2i, reach: Vector2) -> PackedVector2Array:
	var size := Grid.TILE_SIZE.x
	var corner := Grid.cell_to_world(cell) - Grid.TILE_SIZE * 0.5
	var along := Vector2(absi(side.y), absi(side.x))
	var inward := -Vector2(side)
	var start := corner + (Vector2(side).clamp(Vector2.ZERO, Vector2.ONE) * size)
	var mine := World.look_of(cell)
	var theirs := World.look_of(cell + side)
	var step := Vector2i(along)
	# Whether the frontier carries on past each end of this edge. It does if the
	# cell along is the same and so is its neighbour across, or if the cell along
	# is already the other ground, which is a corner going the other way.
	var goes_back := _continues(cell - step, side, mine, theirs)
	var goes_on := _continues(cell + step, side, mine, theirs)
	var points := PackedVector2Array([start])
	for t in range(0, int(size) + 1, STEP):
		var at := start + along * t
		var depth := _depth(at.dot(along), at.dot(Vector2(absi(side.x), absi(side.y))),
			reach)
		if not goes_back:
			depth *= clampf(t / (size * 0.5), 0.0, 1.0)
		if not goes_on:
			depth *= clampf((size - t) / (size * 0.5), 0.0, 1.0)
		var point := at + inward * roundf(depth)
		# A tapered end puts a point on the corner it starts from, and a polygon
		# with the same point twice is one Godot cannot cut into triangles - it
		# draws nothing at all, without a word.
		if point != points[points.size() - 1]:
			points.append(point)
	if points[points.size() - 1] != start + along * size:
		points.append(start + along * size)
	return points


## A coordinate outside a 32-pixel tile, mirrored back into it, in pixels of the
## tile. The caller divides by the texture's size, because `draw_polygon`'s uvs
## are normalised - pixels draw nothing recognisable.
func _fold(v: float) -> float:
	var size := Grid.TILE_SIZE.x
	if v < 0.0:
		return -v
	if v > size:
		return size * 2.0 - v
	return v


func _continues(next: Vector2i, side: Vector2i, mine: int, theirs: int) -> bool:
	var there := World.look_of(next)
	return there == theirs or (there == mine and World.look_of(next + side) == theirs)


## How far in the edge is at a point `u` along a frontier line at `line`: value
## noise, a roll every `WOBBLE` pixels eased between, scaled into `reach`.
func _depth(u: float, line: float, reach: Vector2) -> float:
	var k := floori(u / WOBBLE)
	var t := u / WOBBLE - k
	t = t * t * (3.0 - 2.0 * t)
	var row := int(line)
	var a := World.roll(Vector2i(k, row), 2654435) / 100.0
	var b := World.roll(Vector2i(k + 1, row), 2654435) / 100.0
	return lerpf(reach.x, reach.y, lerpf(a, b, t))
```
<!-- /código -->

Una flor no es suelo. Dibujada en el `_draw` del suelo, debajo de todo, era una
flor impresa en la hierba y el cavernícola le pisaba la cabeza. Como `Sprite2D`
ordenado por su pie dentro de `Entities`, se dibuja delante de sus pies cuando él
está detrás, igual que un árbol. No tiene cuerpo: las flores se atraviesan.

- `_show_flowers` se llama cuando cambia el rectángulo visible, el mismo que se
  dibuja: suelta las flores que han salido de la vista y crea las que han entrado.
  Así un prado son unos cientos de sprites como mucho. `_adorns` memoriza la
  respuesta de `World.adorn_at` como `_tiles` la de `ground_of`, y `_forget_far` la
  limpia con las otras dos.
- La posición de cada flor es la mitad del desplazamiento de un accesorio, en la
  mitad inferior de la casilla, para que un prado no esté plantado en filas. Ahí
  mismo se decide si tiene abejas y cuántas.
- `_breeze` mueve todas las flores con un solo reloj. Cada `GUST` pulsos llega una
  racha del oeste, y llega a cada casilla `LAG` pulsos más tarde que a la de su
  izquierda: el viento cruza el prado como una ola. Fuera de la racha, la flor
  está quieta en el fotograma 0. Un prado en el que cada flor se meciera todo el
  rato a su ritmo parecía un prado tiritando.
- `_pick` quita la flor de una casilla. Todavía nadie la llama; servirá cuando
  caves o construyas encima.

## Dónde van

En `scripts/main.gd`, `_ready` crea el nodo que las contiene: un `Node2D` llamado
`Flowers`, con el orden en Y activado, dentro de `Entities`, y se lo pasa al suelo
(`_ground.flowers`). Y conecta el cambio de momento del reloj con `Bees.out`: de
noche no hay abejas. Es un valor y no una pregunta que cada abeja le haga al
reloj, porque hay tantas abejas como flores con abejas a la vista.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
func _ready() -> void:
	_player.position = Grid.cell_to_world(World.START)
	_limit_camera()
	# The flowers stand among everything else, sorted by their base; the ground
	# decides which there are, and puts them here.
	var flowers := Node2D.new()
	flowers.name = "Flowers"
	flowers.y_sort_enabled = true
	_entities.add_child(flowers)
	_ground.flowers = flowers
	_stand_in_front()
	_streamer.entities = _entities
	_streamer.player = _player
	_streamer.walls = _walls
	_streamer.kind_at = World.prop_at
	_streamer.taken = func(_cell: Vector2i) -> bool:
		return false
	add_child(_streamer)
	_clock.phase_changed.connect(_hud.show_phase)
	# Bees are out in the day only. Theirs is a flag rather than a question,
	# because there are as many of them as there are flowers with bees in view.
	_clock.phase_changed.connect(func(phase: int) -> void:
		Bees.out = not Clock.PHASES[phase]["night"])
	_clock.day_changed.connect(_on_day_changed)
	_clock.announce()
	_wake()
```
<!-- /código -->

## Pruébalo

Pulsa **F5**. En el claro hay pocas flores, sueltas, y ninguna en el cuadrado de
la parcela de tu casa, al norte. Sal del claro por la llanura. Aparecen manchas de flores: un prado
de margaritas, más allá uno de dientes de león, con alguna flor suelta entre medias
y ninguna en las calvas de tierra ni en los caminos. Quédate quieto mirando un
prado: cada pocos segundos pasa una racha que lo cruza de izquierda a derecha.
Busca las abejas sobre alguna flor. Camina por encima de un prado: las flores que
quedan por debajo de ti te tapan los pies.

Espera a la noche (o baja `SECONDS_PER_PHASE` como en la lección 6): las abejas
desaparecen.
