# 81. Alturas y cascadas

El mapa era una llanura: un prado en la cumbre estaba a la misma altura que el
pueblo. Ahora la tierra sube en bancales. Cada escalón se ve como una cara de
roca, y donde un arroyo baja un escalón cae en cascada.

**Por la tierra se anda igual que antes.** Quien cruza un escalón hace el
gesto: trepa o salta. Cambiar por dónde se puede pasar en tierra sería otro
mapa, y los caminos, los encargos y las rutas de los vecinos están trazados
sobre este. Lo que sí cambia es el agua: una cascada no se sube ni se baja
vadeando, hay que rodearla por la orilla.

## La altura es una función más

Como todo en `World`, la altura no se guarda: se calcula.

- `tier_at(at)` dice en qué escalón está cualquier punto del mapa, contado en
  casillas. Mezcla dos ruidos: uno ancho cada `HILLS` casillas para las lomas, y
  otro fino (`CRUMPLE`) para que el borde de un bancal serpentee en vez de ir
  recto como un muro.
- El ruido se corta en escalones de `STEP`, de 0 a `TIERS`. Son sólo dos
  escalones y lomas anchas (`HILLS` 20): con tres escalones y lomas de 13
  casillas había un acantilado cada pocos pasos.
- Cerca del pueblo se hunde (`LOWLAND` casillas más allá del claro), así que la
  plaza es llana y las lomas empiezan en el campo.
- `height(cell)` es el escalón del centro de una casilla, memorizado.

`_smooth` se parte en dos para esto: `_smooth_at` hace el ruido en cualquier
punto, no sólo en las esquinas de una mancha.

<!-- código: scripts/world.gd -->
**`scripts/world.gd`** (cambios)

```gdscript
## Whether your feet can be there.
static func walkable(cell: Vector2i) -> bool:
	return ZONES[zone_at(cell)]["walk"] and not falls_at(cell)


static func in_clearing(cell: Vector2i) -> bool:
	...


## How many steps up the land stands, from 0 (the clearing's level) to
## `TIERS`: value noise every `HILLS` cells cut into steps `STEP` apart from
## `STEP_FROM`, held down near the village (`LOWLAND` cells past the clearing),
## so the hills start out in the country and the square is flat. Only drawn:
## a step is a cliff's face (`ground.gd`'s `_cliffs`), and every land cell is
## exactly as walkable as before, since every path, errand and villager's walk
## was laid out over this map. Where a brook steps down it falls (`falls_at`),
## and that water is a wall. Two steps, broad hills: three on a 13-cell noise
## put a cliff across every other walk.
const TIERS := 2
const HILLS := 20.0
const STEP_FROM := 0.5
const STEP := 0.16
const LOWLAND := 22.0
## And a finer octave, so a step wanders like a hillside instead of running
## as straight as a wall.
const CRUMPLE := 2.5
const CRUMPLE_BY := 0.10
static var _heights := {}


static func height(cell: Vector2i) -> int:
	if _heights.has(cell):
		return _heights[cell]
	var steps := tier_at(Vector2(cell))
	_heights[cell] = steps
	return steps


## A brook's level on a row: the highest step under the cells of its run
## across that row (`cell` is any of them), and the run itself, west to east. A
## brook runs across the steps at a slant, so its own cells straddle one; the
## water on a row is one level, and it falls where that level drops.
static func brook_row(cell: Vector2i) -> Array:
	while zone_at(cell + Vector2i.LEFT) == ARROYO:
		cell += Vector2i.LEFT
	var run: Array[Vector2i] = []
	var level := 0
	while zone_at(cell) == ARROYO and run.size() < 5:
		run.append(cell)
		level = maxi(level, height(cell))
		cell += Vector2i.RIGHT
	return [run, level]


## Whether a cell is brook falling from the row above: its row's run is a step
## below the run it touches above. The whole run of a fall is a wall (`walkable`):
## you cannot wade up or down a waterfall, you go round it on the bank.
static func falls_at(cell: Vector2i) -> bool:
	if _falling.has(cell):
		return _falling[cell]
	var falls := false
	if zone_at(cell) == ARROYO:
		var row := brook_row(cell)
		for under: Vector2i in row[0]:
			if zone_at(under + Vector2i.UP) == ARROYO:
				falls = brook_row(under + Vector2i.UP)[1] > row[1]
				break
		for at: Vector2i in row[0]:
			_falling[at] = falls
	_falling[cell] = falls
	return falls
static var _falling := {}


## The step the land is on at any point, in cells (a cell's centre is the cell
## itself): what draws a step as a line that curves across cells instead of
## round them, since a cell's height alone made every slope a staircase.
static func tier_at(at: Vector2) -> int:
	var rise := _smooth_at(at / HILLS, 40127) \
		+ (_smooth_at(at / CRUMPLE, 52361) - 0.5) * CRUMPLE_BY
	var away := (at - Vector2(START)).length() - CLEARING
	rise -= (1.0 - clampf(away / LOWLAND, 0.0, 1.0)) * 0.5
	return clampi(floori((rise - STEP_FROM) / STEP) + 1, 0, TIERS)


## Value noise: a roll at every `size` patches, eased between in both directions.
static func _smooth(patch: Vector2i, size: float, salt: int) -> float:
	return _smooth_at(Vector2(patch) / size, salt)


## The same at any point, in rolls.
static func _smooth_at(at: Vector2, salt: int) -> float:
	var low := Vector2i(floori(at.x), floori(at.y))
	var t := at - Vector2(low)
	t = t * t * (Vector2(3.0, 3.0) - 2.0 * t)
	var top := lerpf(roll(low, salt), roll(low + Vector2i(1, 0), salt), t.x)
	var bottom := lerpf(roll(low + Vector2i(0, 1), salt),
		roll(low + Vector2i(1, 1), salt), t.x)
	return lerpf(top, bottom, t.y) / 100.0
```
<!-- /código -->

## Las caras

Primero se probó con la altura de cada casilla. Una ladera en diagonal salía
como una escalera de peldaños de una casilla, cada uno con su trocito de roca
colgando. Por eso `ground.gd` busca el escalón dentro de la casilla, con el
ruido continuo.

`_cliffs` hace esto con cada casilla:

1. Mira el escalón en las cuatro esquinas y el centro. Si todos coinciden, el
   borde no pasa por ella (así es casi siempre) y no cuesta más que eso.
2. Si no, recorre la casilla cada `STEP` píxeles de ancho.
3. En cada columna, si la tierra baja hacia el sur, `_crossing` busca el borde
   al píxel: parte el tramo por la mitad cinco veces.
4. De ese borde cuelga la cara (`_face`). Es un polígono con la roca de la
   cantera, claro arriba (`FACE_TOP`) y oscuro al pie (`FACE_FOOT`). Mide
   `FACE` píxeles por escalón, como mucho `FACE_MOST`. Lleva su sombra en el
   suelo (`CAST`), un pie oscuro y el labio de hierba arriba, como las orillas.
5. Donde la tierra baja hacia el este o el oeste, la cara no se ve desde
   arriba. Sólo se pinta la sombra en el lado bajo (`SIDE_SHADE`).

`_terraced` deja fuera el agua, las orillas, los arroyos y los caminos. Un
camino es por donde subirías la loma, así que es la rampa donde paran las
caras. Todo se guarda en `_steps`, como las fronteras en `_edges`, y se pinta en
una tercera pasada, encima de ellas.

## Las cascadas

La cascada es una cortina de agua de PixelLab, baja y ancha, sin nada a los
lados: una imagen `pro` de 64x32 ("a low wide waterfall... fills the full
width... no rocks, no pillars, no pool"), animada con `animate_image` en nueve
fotogramas. Cabe en el ancho de un arroyo de dos casillas y mide lo que una
cara de roca más la espuma:

```bash
python3 tools/pixellab.py objects art_src/pixellab/objects waterfall.png "waterfall_curtain@flowing"
```

La primera era un cuadro de 62 píxeles con dos pilares de roca y una poza
cuadrada. Sobre un arroyo de una casilla sobresalía por la hierba, sobre uno de
tres se quedaba corta, y la poza acababa en un borde recto del que salía un
arroyo más estrecho: parecía un parche pegado.

Dónde cae el agua lo dice `World`, porque ahora también decide por dónde se
pasa:

- Un arroyo cruza los escalones en diagonal, así que sus propias casillas
  suelen quedar a dos alturas. Por eso cada fila del arroyo tiene un único
  nivel, el más alto de sus casillas (`brook_row`).
- `falls_at(cell)` dice si esa fila está un escalón por debajo de la fila de
  arriba. Se memoriza en `_falling`, para todo el tramo a la vez.
- `walkable` lo consulta: las casillas de una cascada son un muro. El
  `Streamer` ya barre las casillas por las que no se anda y les pone
  colisión, así que no hace falta nada más para que haya que rodearla.

`_show_falls` hace con las cascadas lo mismo que con las flores: las crea al
entrar en la vista y las suelta al salir, y `_pour` las mueve todas con un
mismo reloj. Cada cascada son uno o varios `Sprite2D` hijos del suelo, que
cubren todo el tramo de arroyo menos `FALL_INSET` por cada lado, donde entran
los labios de las orillas:

- Un tramo de dos casillas es una pieza entera.
- Uno de una casilla es una pieza recortada por el centro (`region_rect`):
  como la cortina es igual de lado a lado, recortarla no rompe nada.
- Uno de tres son dos piezas.

La cortina empieza justo en el escalón (`_crossing`, mirando la tierra de los
lados), la misma línea de la que cuelgan las caras de roca, así que cascada y
acantilado son uno. `FALL_TINT` la aclara un poco hacia el agua de los arroyos.
Al ser hijas del suelo, se pintan encima de él pero debajo de todos.

<!-- código: scripts/ground.gd -->
**`scripts/ground.gd`** (cambios)

```gdscript
const RIPPLE_SHARE := 40


## A step up in the land (`World.height`), drawn in the lower cell under it:
## a face of the quarry's rock `FACE` pixels tall a step (at most `FACE_MOST`),
## its foot wandering by `FACE_WOBBLE`, lit at the top and in shadow at the
## foot (`FACE_TOP`, `FACE_FOOT`), the turf's lip along its top, a dark foot
## and the shadow it casts (`CAST`, `CAST_WIDTH`). A step seen from the side
## is only a shadow `SIDE_SHADE` wide. Nothing about it is in the
## way: you walk up a face as you walk over a frontier.
const FACE := 12.0
const FACE_MOST := 24.0
const FACE_WOBBLE := Vector2(-2.0, 3.0)
const FACE_TOP := Color(0.92, 0.90, 0.86)
const FACE_FOOT := Color(0.50, 0.48, 0.50)
const FOOT := Color(0.07, 0.06, 0.05, 0.70)
const CAST := Color(0.02, 0.04, 0.02, 0.22)
const CAST_WIDTH := 5.0
const SIDE_SHADE := 7.0
const SIDE_DARK := Color(0.02, 0.04, 0.02, 0.30)
## Cell -> what `_cliffs` draws there, like `_edges`.
var _steps := {}
## Where a brook steps down (`World.falls_at`): a PixelLab sheet of falling
## water (`waterfall.png`, nine frames, `FALL_FPS`), a band with foam along its
## foot and nothing either side, so it is laid across the brook's whole run,
## `FALL_INSET` in from each side where the banks' lips reach into it: one
## piece for a run of two cells, a piece cut down for one, two for three. Its
## top is the step where the land beside drops (`_crossing`), the line the
## rock faces hang from, and the cells it falls into are a wall
## (`World.walkable`): you go round a fall, not through it. Made and freed with the view like the flowers, over the ground but
## under everyone. The first one, a 62-pixel picture between two pillars of
## rock with a square pool, stood on the brook like a patch, wider than a
## one-cell brook and narrower than a three-cell one.
const FALLS := preload("res://assets/waterfall.png")
const FALL_FRAMES := 9
const FALL_FPS := 9.0
const FALL_INSET := 3.0
## Lighter than drawn, towards the brooks' own water: PixelLab's is a deep
## navy beside them.
const FALL_TINT := Color(1.1, 1.15, 1.15)
var _falls := {}
var _fall_time := 0.0


func _process(delta: float) -> void:
	var wanted := _in_view()
	if wanted != _shown:
		_shown = wanted
		queue_redraw()
		_show_flowers()
		_show_falls()
		if _tiles.size() > KEEP:
			_forget_far()
	_breeze(delta)
	_sway_back(delta)
	_pour(delta)


## Lets go of what the caches hold for cells well out of view. Asking again gives
## the same answer, which is what makes them caches.
func _forget_far() -> void:
	var near := _shown.grow(KEEP_NEAR)
	for cache: Dictionary in [_tiles, _adorns, _edges, _steps]:
		for cell: Vector2i in cache.keys():
			if not near.has_point(cell):
				cache.erase(cell)


func _draw() -> void:
	var half := Grid.TILE_SIZE * 0.5
	for y in range(_shown.position.y, _shown.end.y):
		for x in range(_shown.position.x, _shown.end.x):
			var cell := Vector2i(x, y)
			var at := Grid.cell_to_world(cell) - half
			var tile: Texture2D = _changed.get(cell)
			if tile:
				draw_texture(tile, at)
				continue
			var ground: Array = _tiles.get(cell, [])
			if ground.is_empty():
				ground = World.ground_of(cell) \
					+ [POOL if World.zone_at(cell) == World.POZA and World._water_ring(cell) == 0
						else Color.WHITE]
				_tiles[cell] = ground
			draw_texture_rect_region(ground[0],
				Rect2(at, Grid.TILE_SIZE), ground[1], ground[2])

	# The frontiers, in a pass of their own for the same reason as the flowers:
	# a neighbour's ground reaching into this cell would be drawn over by the
	# cell's own tile if it came first.
	for y in range(_shown.position.y, _shown.end.y):
		for x in range(_shown.position.x, _shown.end.x):
			var cell := Vector2i(x, y)
			if _changed.has(cell):
				continue
			var edges: Array = _edges.get(cell, [])
			if not _edges.has(cell):
				edges = _frontier(cell)
				_edges[cell] = edges
			for edge: Array in edges:
				if not edge[5].is_empty():
					draw_polygon(edge[5][0], edge[5][1], edge[5][2], edge[0])
				draw_polygon(edge[1], [Color.WHITE], edge[2], edge[0])
				for lip: Array in edge[3]:
					draw_polyline_colors(lip[0], lip[1], lip[2])
				for speck: Array in edge[4]:
					draw_rect(speck[0], speck[1])
			# A path over a brook: its stepping stones, on top of the water and
			# its edges.
			var stones := World.stones_at(cell)
			if stones >= 0:
				draw_texture_rect_region(World.FORDS_SHEET,
					Rect2((Grid.cell_to_world(cell) - World.FORD_CELL * 0.5).round(), World.FORD_CELL),
					Rect2(Vector2(0.0, stones * World.FORD_CELL.y), World.FORD_CELL))

	# The steps, last: a face is drawn over the frontiers of the cell it is in.
	for y in range(_shown.position.y, _shown.end.y):
		for x in range(_shown.position.x, _shown.end.x):
			var cell := Vector2i(x, y)
			var steps: Array = _steps.get(cell, [])
			if not _steps.has(cell):
				steps = _cliffs(cell)
				_steps[cell] = steps
			for piece: Array in steps:
				if piece.size() == 4:
					draw_polygon(piece[0], piece[1], piece[2], piece[3])
				else:
					draw_polyline_colors(piece[0], piece[1], piece[2])


func _show_flowers() -> void:
	...


## Whether a cell shows a step in the land: open land that is none of water,
## bank, brook or path. A path is how you would walk up a hill, so it is the
## ramp the faces stop at.
func _terraced(cell: Vector2i) -> bool:
	var look := World.look_of(cell)
	return World.walkable(cell) and look >= 0 and look != World.ARROYO


## The step under a point of the world, for a walk's hop (`Climb`), or -1
## where none shows: a path is the ramp, and water and banks have none.
func step_at(at: Vector2) -> int:
	return _tier(at) if _terraced(Grid.world_to_cell(at)) else -1


## The step the land is on at a point of the world, in pixels.
func _tier(at: Vector2) -> int:
	return World.tier_at(at / Grid.TILE_SIZE.x)


## Where between `from` and `to` (a step up or down lies between them) the
## step is, to the pixel.
func _crossing(from: Vector2, to: Vector2) -> Vector2:
	var start := _tier(from)
	for i in 5:
		var middle := (from + to) * 0.5
		if _tier(middle) == start:
			from = middle
		else:
			to = middle
	return to.round()


## What a cell draws of the steps in it, each a polygon `[points, colours, uvs,
## texture]` or a line `[points, colours, width]`. Every `STEP` pixels across,
## where the land steps down going south there is a face, hung from the step
## (`_crossing`) and drawn with the quarry's rock; down every `STEP` pixels,
## where it steps down going east or west, the lower side is in shadow. A cell
## the step does not cross - most of them - costs five looks at the noise.
func _cliffs(cell: Vector2i) -> Array:
	var out := []
	if not _terraced(cell):
		return out
	var size := Grid.TILE_SIZE.x
	var corner := Grid.cell_to_world(cell) - Grid.TILE_SIZE * 0.5
	var level := _tier(corner)
	var flat := true
	for at: Vector2 in [Vector2(size, 0.0), Vector2(0.0, size), Vector2(size, size),
			Vector2(size, size) * 0.5]:
		if _tier(corner + at) != level:
			flat = false
	if flat:
		return out
	var own: Array = World.ground_of(cell)
	var rock: Array = World.ground_as(cell, World.CANTERA)
	var faces := [[]]
	for t in range(0, int(size) + 1, STEP):
		var top := corner + Vector2(t, 0.0)
		var bottom := top + Vector2(0.0, size)
		var up := _tier(top)
		var down := _tier(bottom)
		var run: Array = faces[faces.size() - 1]
		if up <= down:
			if not run.is_empty():
				faces.append([])
			continue
		var edge := _crossing(top, bottom)
		# Only over land that shows it: a step meeting water or a path stops.
		if not _terraced(Grid.world_to_cell(edge - Vector2(0.0, 1.0))):
			if not run.is_empty():
				faces.append([])
			continue
		var tall := minf(FACE * (up - down), FACE_MOST)
		run.append([edge, roundf(tall + _depth(edge.x, cell.y, FACE_WOBBLE))])
	for run: Array in faces:
		if run.size() > 1:
			_face(run, corner, own, rock, out)
	var shades := [[]]
	for t in range(0, int(size) + 1, STEP):
		var left := corner + Vector2(0.0, t)
		var right := left + Vector2(size, 0.0)
		var west := _tier(left)
		var east := _tier(right)
		var run: Array = shades[shades.size() - 1]
		if west == east:
			if not run.is_empty():
				shades.append([])
			continue
		run.append([_crossing(left, right), 1.0 if west > east else -1.0])
	for run: Array in shades:
		if run.size() > 1:
			var line := PackedVector2Array()
			var shade := PackedVector2Array()
			for point: Array in run:
				line.append(point[0])
				shade.append(point[0] + Vector2(point[1] * SIDE_SHADE, 0.0))
			var points := line.duplicate()
			var colours := _all(SIDE_DARK, line.size())
			for i in range(shade.size() - 1, -1, -1):
				points.append(shade[i])
				colours.append(Color(SIDE_DARK, 0.0))
			# A shade whose step doubles back on itself cannot be filled.
			if not Geometry2D.triangulate_polygon(points).is_empty():
				out.append([points, colours, PackedVector2Array(), null])
	return out


## One run of face: `[edge, tall]` per point, the rock hung from the edge, lit
## at the top and dark at the foot, the shadow it casts, its foot, and the
## turf's lip along the edge.
func _face(run: Array, corner: Vector2, own: Array, rock: Array, out: Array) -> void:
	var top := PackedVector2Array()
	var foot := PackedVector2Array()
	var cast := PackedVector2Array()
	for point: Array in run:
		top.append(point[0])
		foot.append(point[0] + Vector2(0.0, maxf(point[1], 1.0)))
		cast.append(foot[foot.size() - 1] + Vector2(0.0, CAST_WIDTH * 0.5))
	var points := top.duplicate()
	var colours := _all(FACE_TOP, top.size())
	for i in range(foot.size() - 1, -1, -1):
		points.append(foot[i])
		colours.append(FACE_FOOT)
	var uvs := PackedVector2Array()
	for point in points:
		var at := point - corner
		uvs.append((rock[1].position + Vector2(_fold(at.x), _fold(at.y)).clamp(Vector2.ZERO,
			rock[1].size)) / rock[0].get_size())
	out.append([cast, _all(CAST, cast.size()), CAST_WIDTH])
	# A face whose top doubles back on itself (two crossings a step apart
	# rounding to one pixel) cannot be filled; its lines are still drawn.
	if not Geometry2D.triangulate_polygon(points).is_empty():
		out.append([points, colours, uvs, rock[0]])
	out.append([foot, _all(FOOT, foot.size()), 1.0])
	out.append([top, _lip_along(top, own[0], own[1], corner), LIP])


## Brings the waterfalls in view into being and lets the ones out of view go:
## a set of pieces at the west end of each falling run, keyed on that cell.
func _show_falls() -> void:
	for cell: Vector2i in _falls.keys():
		if not _shown.has_point(cell):
			for piece: Sprite2D in _falls[cell]:
				piece.queue_free()
			_falls.erase(cell)
	for y in range(_shown.position.y, _shown.end.y):
		for x in range(_shown.position.x, _shown.end.x):
			var cell := Vector2i(x, y)
			if _falls.has(cell) or not World.falls_at(cell) or World.falls_at(cell + Vector2i.LEFT):
				continue
			var run: int = World.brook_row(cell)[0].size()
			var frame := FALLS.get_size() / Vector2(FALL_FRAMES, 1)
			var left := Grid.cell_to_world(cell) - Grid.TILE_SIZE * 0.5 + Vector2(FALL_INSET, 0.0)
			var wide := Grid.TILE_SIZE.x * run - FALL_INSET * 2.0
			# From the step itself, where the land either side drops: the same
			# line the rock faces hang from, so the fall and its cliffs are one.
			# The land either side is looked at first: under the brook itself
			# the step can lie a row off, the brook's level being its row's.
			var top := Grid.cell_to_world(cell).y - Grid.TILE_SIZE.y * 0.5
			for side: float in [left.x - FALL_INSET * 2.0, left.x + wide + FALL_INSET * 2.0,
					left.x + wide * 0.5]:
				var over := Vector2(side, Grid.cell_to_world(cell).y - Grid.TILE_SIZE.y * 1.5)
				var under := Vector2(side, Grid.cell_to_world(cell).y + Grid.TILE_SIZE.y * 0.5)
				if _tier(over) > _tier(under):
					top = _crossing(over, under).y
					break
			var pieces: Array[Sprite2D] = []
			var done := 0.0
			while done < wide:
				var piece := Sprite2D.new()
				piece.texture = FALLS
				piece.centered = false
				piece.region_enabled = true
				piece.modulate = FALL_TINT
				# A piece cut short keeps the middle of the picture, its sides
				# being the same water as anywhere else.
				var w := minf(frame.x, wide - done)
				piece.set_meta(&"from", floorf((frame.x - w) * 0.5))
				piece.region_rect = Rect2(piece.get_meta(&"from"), 0.0, w, frame.y)
				piece.position = Vector2(left.x + done, top).round()
				add_child(piece)
				pieces.append(piece)
				done += w
			_falls[cell] = pieces


## Keeps the waterfalls falling, all on one clock.
func _pour(delta: float) -> void:
	if _falls.is_empty():
		return
	_fall_time += delta
	var frame := int(_fall_time * FALL_FPS) % FALL_FRAMES
	var wide := FALLS.get_width() / float(FALL_FRAMES)
	for pieces: Array in _falls.values():
		for piece: Sprite2D in pieces:
			piece.region_rect.position.x = frame * wide + piece.get_meta(&"from")
```
<!-- /código -->

## Trepar y saltar

Pasar por encima de una cara de roca al mismo paso parecía deslizarse sobre un
dibujo. `Climb` es lo que cada uno que anda lleva encima, el cavernícola y
cada vecino, y cada fotograma de andar le pregunta dos cosas: a qué paso ir y
cuánto levantar el dibujo.

- `ground` le dice en qué escalón está un punto, o -1 donde no se ve ninguno.
  Lo da `main.gd` (`_step_at`): dentro de una casa no hay escalones, y en el
  suelo `Ground.step_at` deja fuera caminos, agua y orillas, igual que las
  caras.
- **Subir es trepar.** Con un escalón más alto justo al norte de los pies
  (`FACE_REACH`) y andando hacia arriba, está en la cara. Avanza a tirones:
  cada `PULL` segundos un impulso que sube el cuerpo `BOB` píxeles y casi
  nada entre dos, `SCRAMBLE` de su paso de media. Arriba se aúpa con un salto
  de `HOP_UP`.
- **Bajar es saltar.** Al pasar el borde hacia el sur salta durante
  `JUMP_FOR` segundos, a `LEAP` de su paso. Los pies siguen bajando por la
  cara, pero el cuerpo se queda un momento arriba y luego cae como cae algo:
  lo que han avanzado los pies menos lo que ha caído el cuerpo es una
  parábola, `FALL * t * (1 - t)`, más un pequeño arco de `HOP_DOWN`. Al tocar
  suelo, `landed` da una pisada.
- De lado, el escalón es un salto pequeño (`SIDE_HOP`).
- En el aire (`airborne`) las piernas no siguen el ciclo: se quedan en la
  zancada.

El jugador lo usa sólo cuando anda por su cuenta: un paseo que el juego da por
él, como rodear una casa al construirla, no salta. Los vecinos multiplican por
el paso tanto su avance como sus piernas.

<!-- código: scripts/climb.gd -->
**`scripts/climb.gd`**

```gdscript
class_name Climb
extends RefCounted

## Getting up and down a step in the land, for anyone who walks: the player
## and every villager hold one. The steps change nothing about where you can
## go (`World.tier_at`), and walking straight over a face of rock at the same
## pace read as gliding over a painting of one. So whoever crosses one makes
## the gesture, and each is a lift of the sprite in whole pixels, the feet
## never leaving the ground's line:
## - Up a face they climb: heaves (`PULL` long, `SCRAMBLE` of their pace on
##   average, almost still between two), the body bobbing with each, and at
##   the top they pull themselves over with a hop (`HOP_UP`).
## - Off the edge they jump: `JUMP_FOR` long at a bound (`LEAP`), the body
##   rising `HOP_DOWN` and then falling under gravity to the feet, which have
##   gone on down the face, so it reads as a drop and not a step; `landed`
##   says when they touch down, for a footfall.
## - A step seen from the side is a smaller hop (`SIDE_HOP`).
## `airborne` is true in the air, for holding a stride frame meanwhile.

const HOP_FOR := 0.22
const HOP_UP := 5.0
const SIDE_HOP := 3.0
const JUMP_FOR := 0.34
const HOP_DOWN := 5.0
const LEAP := 1.4
## About how far the feet go in a jump (a walker at `LEAP` for `JUMP_FOR`):
## what the body lags them by, at most a quarter of it.
const FALL := 40.0
const SCRAMBLE := 0.4
const PULL := 0.32
const BOB := 3.0
## How far north of the feet the top of a face is looked for: a face is
## `Ground.FACE` pixels a step, and feet that far below a higher step are on it.
const FACE_REACH := 12.0

## Point -> the step there, or -1 where no step shows (indoors, on a path or
## in water: a path is the ramp). Handed in by whoever knows; unset, nothing
## happens.
var ground := Callable()

var _was := -1
var _hop := 0.0
var _long := 0.0
var _height := 0.0
var _down := false
var _climb := 0.0
## Whether the last `step` touched down from a jump.
var landed := false


## Whether they are in the air, mid-hop or mid-jump.
func airborne() -> bool:
	return _hop > 0.0


## One frame of walking at `at` towards `way`: `x` is what to multiply the
## pace by, `y` how many pixels to lift the sprite.
func step(at: Vector2, way: Vector2, delta: float) -> Vector2:
	if not ground.is_valid():
		return Vector2(1.0, 0.0)
	var here: int = ground.call(at)
	if here >= 0 and _was >= 0 and here != _was and _hop <= 0.0:
		_down = here < _was
		var across := absf(way.x) > absf(way.y)
		if across:
			_height = SIDE_HOP
			_long = HOP_FOR
			_down = false
		elif _down:
			_height = HOP_DOWN
			_long = JUMP_FOR
		else:
			_height = HOP_UP
			_long = HOP_FOR
		_hop = _long
	_was = here
	landed = false
	if _hop > 0.0:
		_hop = maxf(_hop - delta, 0.0)
		var t := 1.0 - _hop / _long
		var lift := sin(PI * t) * _height
		if not _down:
			return Vector2(1.0, roundf(lift))
		# The feet go on down the face at `LEAP`; the body hangs over the edge
		# and then drops to them: how far the feet have come less how far a
		# falling body has, which is a parabola, t(1 - t).
		landed = _hop <= 0.0
		return Vector2(LEAP, roundf(lift + FALL * t * (1.0 - t)))
	if here >= 0 and way.y < -0.3 \
			and int(ground.call(at - Vector2(0.0, FACE_REACH))) > here:
		# Climbing: a heave, then a breath; the body rises a little ahead of
		# the feet on each heave.
		_climb += delta
		var heave := maxf(sin(TAU * _climb / PULL), 0.0)
		return Vector2(SCRAMBLE * (0.15 + 2.6 * heave), roundf(heave * BOB))
	_climb = 0.0
	return Vector2(1.0, 0.0)
```
<!-- /código -->

<!-- código: scripts/player.gd -->
**`scripts/player.gd`** (cambios)

```gdscript
const WALKS := 7

## Up and down the steps in the land: a scramble and a hop (`Climb`), its
## `ground` handed in by `main.gd`, which knows when he is indoors.
var climb := Climb.new()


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
	if still or listening:
		input = Vector2.ZERO
		_route.clear()
	if input != Vector2.ZERO:
		_route.clear()

	var pace := speed * (tired_pace if tired else 1.0)
	var got_there := false
	var routed := _goal == NOWHERE and _steer(pace * delta)
	if routed:
		input = (_route[0] - position).normalized()
	# Only on his own feet: a walk the game takes for him goes round a house.
	var lift := 0.0
	if _goal == NOWHERE and input != Vector2.ZERO:
		var climbing := climb.step(position, input, delta)
		pace *= climbing.x
		lift = climbing.y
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
		var was := position
		velocity = input * pace
		move_and_slide()
		if routed:
			_stuck = _stuck + delta if position.distance_to(was) < pace * delta * 0.25 else 0.0
			if _stuck > STUCK:
				_route.clear()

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
		_walk.position.y = -lift
		# Wind the cycle down with the pace, or a tired caveman would trudge
		# along scrubbing his legs at full speed.
		# In the air the legs hold their stride.
		if not climb.airborne():
			_walk_time += delta * walk_fps * (pace / speed)
		var step := STANDING + 1 + int(_walk_time) % (WALK_FRAMES - 1)
		if climb.landed:
			stepped.emit()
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
```
<!-- /código -->

<!-- código: scripts/villager.gd -->
**`scripts/villager.gd`** (cambios)

```gdscript
@onready var _sprite: Sprite2D = $Walk
## Up and down the steps in the land, as he does (`Climb`).
var climb := Climb.new()


func _process(delta: float) -> void:
	_show_beckon()
	_spare -= delta
	var goal := Grid.cell_to_world(_cell)
	if position.is_equal_approx(goal):
		if _speech.busy() and (listener or _speech.aside):
			_listen(delta)
			return
		_stand(delta)
		return
	var climbing := climb.step(position, goal - position, delta)
	position = position.move_toward(goal, pace * climbing.x * delta)
	if not climb.airborne():
		_walk_time += delta * walk_fps * climbing.x
	var step := int(_walk_time) % _sprite.hframes
	if climb.landed:
		stepped.emit()
	_sprite.frame = _row * _sprite.hframes + step
	if step != _last_step and step in FOOTFALLS:
		stepped.emit()
	_last_step = step
	_sprite.position.y = -climbing.y
```
<!-- /código -->

<!-- código: scripts/village.gd -->
**`scripts/village.gd`** (cambios)

```gdscript
var kind_at: Callable
## Point -> the step in the land there (`Climb.ground`), for everyone's walk.
var ground: Callable


## A person, standing at `at` among the entities, in front of whom he still is.
## `can_stand` is handed in rather than answered by them: whether a cell can be
## stood in depends on the planks you laid and the trees you felled.
func _spawn(who: int, at: Vector2, can_stand: Callable, walks := true) -> Villager:
	var person: Villager = VillagerScene.instantiate()
	person.who = who
	person.home = Folk.KINDS[who]["home"]
	var row: Dictionary = Folk.KINDS[who]
	if walks and row.has("works"):
		person.trade = row["works"]
		person.find_work = _work_spot.bind(who)
		person.works_at = _works_at.bind(who)
		# What they bring home goes into their building, or onto the hearth for
		# one who has none.
		person.drop_at = Grid.cell_to_world(row["site"]) + House.PLAN.get_center() \
			if row.has("site") else Grid.cell_to_world(World.HEARTH)
		person.bring = _bring.bind(who)
		person.done = done.bind(who)
		person.pastime = _pastime.bind(who)
		person.may_speak = may_speak
	person.position = at
	person.can_stand = can_stand
	person.climb.ground = ground
	person.listener = player
	if walks:
		person.stepped.connect(footprint.bind(person))
	entities.add_child(person)
	entities.move_child(player, -1)
	return person
```
<!-- /código -->

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
func _ready() -> void:
	# A faint light of his own, for the night: see `NightLight`.
	_player.add_child(NightLight.aura())
	# The corner map asks for what it shows as it draws, like the villagers'
	# `can_stand`: where he is, the buildings, and the mission being followed.
	_hud.watch_map(func() -> Vector2: return _player.position, _snapshots,
		func() -> Array: return _fires.keys(),
		func() -> Dictionary: return _tracked_mission(_missions()))
	_hud.watch_people(_village.about_now, _beckoning)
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
	_says.hushed_by_escape = false
	_player.add_child(_says)
	# What he says out loud the first time, and the key it is about lit up.
	_thought.use_voice(_says, func(key: StringName, word: String) -> void:
		_hud.spotlight(key, word, _says), _hud.unspot)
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
	_village.ground = _step_at
	_player.climb.ground = _step_at
	_village.door = Grid.world_to_cell(_house.position + House.OUTSIDE)
	_village.dialogue = _dialogue
	_village.raining = func() -> bool: return _weather.kind == Weather.RAIN
	add_child(_village)
	_player.get_node("Camera2D").add_child(_weather)
	_streamer.entities = _entities
	_streamer.player = _player
	_streamer.clock = _clock
	_streamer.walls = _walls
	_streamer.shoals = _shoals
	_streamer.kind_at = _prop_kind
	_streamer.taken = func(cell: Vector2i) -> bool:
		return _crops.has(cell) or _fires.has(cell) or _placed.has(cell) or _covered(cell)
	_streamer.untouched = func(cell: Vector2i) -> bool:
		return not (_worked.has(cell) or _tilled.has(cell) or _crops.has(cell)
			or _fires.has(cell) or _placed.has(cell) or _covered(cell))
	_streamer.decked = func(cell: Vector2i) -> bool: return _decks.has(cell)
	_streamer.fires = func() -> Array: return _fires.values()
	_streamer.moved = func() -> Dictionary: return _fished
	_streamer.wire = _wire_prop
	_streamer.oaks = func() -> bool:
		return _village.state(Folk.ELDER) >= Folk.HOUSED
	add_child(_streamer)
	# Under the entities, so he is drawn over the floor.
	_rooms = Interior.build_all()
	for kind: int in _rooms:
		add_child(_rooms[kind])
		move_child(_rooms[kind], _entities.get_index())
	# The cook keeps his fire in: it is what he cooks on.
	_rooms[House.CANTINA].lit = true
	_clock.phase_changed.connect(_hud.show_phase)
	# Every two minutes, and at dawn after a night slept through, which is often
	# enough for something that takes a day.
	_clock.phase_changed.connect(func(_phase: int) -> void: _regrow())
	_clock.phase_changed.connect(func(_phase: int) -> void: _spring_trap())
	# Deferred, so that at dawn the day turns over first (`_on_day_changed`:
	# the village eaten, nothing brought home yet) and they set off knowing it.
	_clock.phase_changed.connect(_village.send, CONNECT_DEFERRED)
	_village.brought.connect(_on_brought)
	_village.led.connect(_on_led)
	_clock.phase_changed.connect(_warn_short)
	# Bees are out in the day only. Theirs is a flag rather than a question,
	# because there are as many of them as there are flowers with bees in view.
	_clock.phase_changed.connect(func(phase: int) -> void:
		Bees.out = not Clock.PHASES[phase]["night"])
	# The fire in a villager's room burns while they are in for the night.
	_clock.phase_changed.connect(func(phase: int) -> void:
		for room: Interior in _rooms.values():
			if room.burns_at_night():
				room.lit = Clock.PHASES[phase]["night"])
	_clock.day_changed.connect(_on_day_changed)
	_clock.announce()
	_hud.tool_picked.connect(_hold)
	_hud.item_picked.connect(func() -> void: _hold(_bag.item))
	_craft.tool_picked.connect(_hold)
	_bench.craft_requested.connect(_on_craft_requested)
	_craft.seed_picked.connect(_sow_with)
	_craft.dish_picked.connect(_take_dish)
	_craft.work_picked.connect(_take_up)
	_craft.store_all.connect(_store_all)
	_craft.mission_tracked.connect(func(id: int) -> void:
		_tracking = id
		_refresh_craft())
	_show_tools()
	_show_seeds()
	_refresh_craft()
	_quit.save_requested.connect(func() -> void: _slots.open_to_save(_title, _slot))
	_quit.help_requested.connect(_help.open)
	_slots.chosen.connect(_save)
	_slots.retitled.connect(func(slot: int, title: String) -> void:
		if slot == _slot:
			_title = title)
	for resource in _bag.carried:
		_show_stock(resource)
	if SaveGame.resume != SaveGame.NEW:
		_slot = SaveGame.resume
		SaveGame.resume = SaveGame.NEW
		_load(SaveGame.read(_slot))
	else:
		_wake()


func _walkable(cell: Vector2i) -> bool:
	...


## The step in the land under a point, for anyone's hop up or down (`Climb`):
## none indoors, where the rooms are far off the map and its noise means
## nothing.
func _step_at(at: Vector2) -> int:
	return -1 if _indoors else _ground.step_at(at)
```
<!-- /código -->
