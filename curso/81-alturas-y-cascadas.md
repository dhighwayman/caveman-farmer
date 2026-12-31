# 81. Alturas y cascadas

El mapa era una llanura: un prado en la cumbre estaba a la misma altura que el
pueblo. Ahora la tierra sube en bancales. Cada escalón se ve como una cara de
roca, y donde un arroyo baja un escalón cae en cascada.

**Sólo se ve.** Se anda por todo igual que antes: subes una cara como cruzas
una frontera entre zonas. Cambiar por dónde se puede pasar sería otro mapa, y
los caminos, los encargos y las rutas de los vecinos están trazados sobre este.

## La altura es una función más

Como todo en `World`, la altura no se guarda: se calcula.

- `tier_at(at)` dice en qué escalón está cualquier punto del mapa, contado en
  casillas. Mezcla dos ruidos: uno ancho cada `HILLS` casillas para las lomas, y
  otro fino (`CRUMPLE`) para que el borde de un bancal serpentee en vez de ir
  recto como un muro.
- El ruido se corta en escalones de `STEP`, de 0 a `TIERS`.
- Cerca del pueblo se hunde (`LOWLAND` casillas más allá del claro), así que la
  plaza es llana y las lomas empiezan en el campo.
- `height(cell)` es el escalón del centro de una casilla, memorizado.

`_smooth` se parte en dos para esto: `_smooth_at` hace el ruido en cualquier
punto, no sólo en las esquinas de una mancha.

<!-- código: scripts/world.gd -->
**`scripts/world.gd`** (cambios)

```gdscript
static func in_clearing(cell: Vector2i) -> bool:
	...


## How many steps up the land stands, from 0 (the clearing's level) to
## `TIERS`: value noise every `HILLS` cells cut into steps `STEP` apart from
## `STEP_FROM`, held down near the village (`LOWLAND` cells past the clearing),
## so the hills start out in the country and the square is flat. Only drawn:
## a step is a cliff's face (`ground.gd`'s `_cliffs`) and where a brook steps
## down, a waterfall, but every cell is exactly as walkable as before, since
## every path, errand and villager's walk was laid out over this map.
const TIERS := 3
const HILLS := 13.0
const STEP_FROM := 0.36
const STEP := 0.13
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

La cascada es un objeto de PixelLab animado: el agua cae sobre una repisa de
roca a una poza. Son nueve fotogramas en `waterfall.png`:

```bash
python3 tools/pixellab.py objects art_src/pixellab/objects waterfall.png "waterfall@flowing"
```

Un arroyo cruza los escalones en diagonal, así que sus propias casillas suelen
quedar a dos alturas. Por eso cada fila del arroyo tiene un único nivel, el más
alto de sus casillas (`_brook_row`). `_falls_into` dice si el agua cae donde ese
nivel baja respecto a la fila de arriba.

`_show_falls` hace con las cascadas lo mismo que con las flores: las crea al
entrar en la vista y las suelta al salir. Cada una es un `Sprite2D`, hijo del
suelo, centrado en el tramo de arroyo. `_pour` las mueve todas con un mismo
reloj. Al ser hijas del suelo, se pintan encima de él pero debajo de todos: el
cavernícola vadea por delante.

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
## Where a brook steps down: a PixelLab waterfall (`waterfall.png`, nine frames
## of water falling, `FALL_FPS`), a sprite each, made and freed with the view
## like the flowers, and over the ground but under everyone, as a frontier is.
const FALLS := preload("res://assets/waterfall.png")
const FALL_FRAMES := 9
const FALL_FPS := 9.0
const FALL_ABOVE := 10.0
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


## A brook's level on a row: the highest step under the cells of its run
## across that row (`cell` is any of them), each cell of the run as well. A
## brook runs across the steps at a slant, so its own cells straddle one; the
## water on a row is one level, and it falls where that level drops.
func _brook_row(cell: Vector2i) -> Array:
	while World.zone_at(cell + Vector2i.LEFT) == World.ARROYO:
		cell += Vector2i.LEFT
	var run: Array[Vector2i] = []
	var level := 0
	while World.zone_at(cell) == World.ARROYO and run.size() < 5:
		run.append(cell)
		level = maxi(level, World.height(cell))
		cell += Vector2i.RIGHT
	return [run, level]


## Whether the brook falls into the run of brook that starts at `cell`, from
## the row above, and so a waterfall stands over it.
func _falls_into(cell: Vector2i) -> bool:
	if World.zone_at(cell) != World.ARROYO or World.zone_at(cell + Vector2i.LEFT) == World.ARROYO:
		return false
	var row := _brook_row(cell)
	for under: Vector2i in row[0]:
		if World.zone_at(under + Vector2i.UP) == World.ARROYO:
			return _brook_row(under + Vector2i.UP)[1] > row[1]
	return false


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
	out.append([points, colours, uvs, rock[0]])
	out.append([foot, _all(FOOT, foot.size()), 1.0])
	out.append([top, _lip_along(top, own[0], own[1], corner), LIP])


## Brings the waterfalls in view into being and lets the ones out of view go:
## one where a brook's row is a step below the row above (`_falls_into`),
## centred on the row's run of brook and hung from the top of its cells.
func _show_falls() -> void:
	for cell: Vector2i in _falls.keys():
		if not _shown.has_point(cell):
			_falls[cell].queue_free()
			_falls.erase(cell)
	for y in range(_shown.position.y, _shown.end.y):
		for x in range(_shown.position.x, _shown.end.x):
			var cell := Vector2i(x, y)
			if _falls.has(cell) or not _falls_into(cell):
				continue
			var run: int = _brook_row(cell)[0].size()
			var fall := Sprite2D.new()
			fall.texture = FALLS
			fall.hframes = FALL_FRAMES
			fall.centered = false
			var width := FALLS.get_width() / float(FALL_FRAMES)
			var left := Grid.cell_to_world(cell).x - Grid.TILE_SIZE.x * 0.5 \
				+ (Grid.TILE_SIZE.x * run - width) * 0.5
			fall.position = Vector2(left, Grid.cell_to_world(cell).y
				- Grid.TILE_SIZE.y * 0.5 - FALL_ABOVE).round()
			add_child(fall)
			_falls[cell] = fall


## Keeps the waterfalls falling, all on one clock.
func _pour(delta: float) -> void:
	if _falls.is_empty():
		return
	_fall_time += delta
	var frame := int(_fall_time * FALL_FPS) % FALL_FRAMES
	for fall: Sprite2D in _falls.values():
		fall.frame = frame
```
<!-- /código -->
