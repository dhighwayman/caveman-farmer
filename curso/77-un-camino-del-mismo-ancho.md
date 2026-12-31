# 77. Un camino del mismo ancho

Los caminos (lección 4) se doblaban empujando *cada casilla* con ruido, en x y
en y por separado, antes de medir su distancia a la línea. Ese empujón cambia
de una casilla a la vecina, así que en un sitio estiraba el camino y en otro
lo apretaba: el ancho iba y venía sin motivo. Encima, su borde mordía la hierba
hasta 13 píxeles. En esta lección el camino tiene el mismo ancho todo el rato.

## Doblar la línea, no las casillas

`_near_road` ya no usa `_near_line` (que siguen usando los arroyos). Para cada
tramo busca el punto de la línea más cercano a la casilla y lee el ruido
**ahí**: ese valor desplaza la línea entera hacia un lado, perpendicular al
tramo. Las casillas a un lado y al otro de un mismo punto se desplazan igual,
así que el camino se curva sin cambiar de ancho.

Pasado el extremo de un tramo, el punto más cercano es ese extremo. Allí se
mide en redondo alrededor del extremo *desplazado*, para que dos tramos que se
juntan en ángulo queden unidos y no con una muesca.

## Un borde más quieto

El borde irregular del camino entra en la hierba `PATH_REACH` (de 3 a 7
píxeles) en lugar del `REACH` de las demás fronteras (de 3 a 13).

Como cambia la geografía, el mapa se vuelve a dibujar:

```
godot --headless --script res://tools/draw_map.gd
```

<!-- código: scripts/world.gd -->
**`scripts/world.gd`** (cambios)

```gdscript
## The paths: trodden earth from the village out to everywhere worth going, so
## the world has a way through it and a reason to go one way rather than another.
## Each is a line of cells, and a cell is on a path if it is within `ROAD_HALF` of
## one, the line itself pushed sideways by value noise along it (`ROAD_WANDER`,
## over `ROAD_BEND` cells), so a path bends round nothing in particular the way a
## path does, and keeps its width while it does (`_near_road`). Where they meet
## the river they meet it at a ford.
##
## A path is not a zone. It is drawn over whatever zone it crosses and asks
## nothing of it: walking along one does not change the music, the woods are
## still the woods. What it does change is what grows on it
## - nothing, no tree, no flower, no crop - and what the ground looks like:
## `ROAD`, trodden earth of its own, with its edges reaching ragged into the grass
## the way every frontier does (`ROADED`).
const ROADS := [
	# North, out of the east end of the square, over the western ford and into
	# the wood.
	[Vector2i(102, 178), Vector2i(104, 168), Vector2i(95, 155), Vector2i(91, 140),
		Vector2i(89, 128), Vector2i(89, 108), Vector2i(86, 98), Vector2i(78, 90),
		Vector2i(70, 82), Vector2i(60, 72)],
	# East, along the plain, over the eastern ford and up to the quarry.
	[Vector2i(104, 168), Vector2i(110, 160), Vector2i(122, 151), Vector2i(150, 146),
		Vector2i(178, 139), Vector2i(190, 130), Vector2i(191, 108), Vector2i(182, 97),
		Vector2i(168, 91), Vector2i(172, 80), Vector2i(175, 75)],
	# South, across the moor to the beach.
	[Vector2i(102, 178), Vector2i(103, 194), Vector2i(115, 212), Vector2i(145, 227),
		Vector2i(180, 236), Vector2i(215, 239), Vector2i(238, 237)],
	# A branch off the east road into the marsh.
	[Vector2i(178, 139), Vector2i(196, 141), Vector2i(206, 149), Vector2i(212, 158)],
	# The main street: from where the paths leave, west along the square between
	# the hearth and the south row, and down to the pond.
	[Vector2i(102, 178), Vector2i(99, 181), Vector2i(76, 181), Vector2i(74, 190)],
]


## The bend is a shift of the whole line, across it, by noise read where the
## cell's nearest point on the line is - so the cells either side of one point
## are shifted alike, and the path is as wide everywhere. Shoving each cell
## about on its own, as the brooks do (`_near_line`), stretched a path in one
## place and pinched it in the next, which a trodden way does not do.
static func _near_road(cell: Vector2i) -> bool:
	var at := Vector2(cell)
	var reach := ROAD_HALF + ROAD_WANDER
	for road: Array in ROADS:
		for i in road.size() - 1:
			var a := Vector2(road[i])
			var b := Vector2(road[i + 1])
			if at.x < minf(a.x, b.x) - reach or at.x > maxf(a.x, b.x) + reach \
					or at.y < minf(a.y, b.y) - reach or at.y > maxf(a.y, b.y) + reach:
				continue
			var near := Geometry2D.get_closest_point_to_segment(at, a, b)
			var across := (b - a).normalized().orthogonal()
			var shift := (_smooth(Vector2i(near.round()), ROAD_BEND, 5501) - 0.5) \
				* ROAD_WANDER * 2.0
			var off := at - near
			# Off the end of a segment its nearest point is the end: round it,
			# about the end shifted as the rest is, so two segments meeting at an
			# angle are joined rather than notched.
			if absf(off.dot((b - a).normalized())) > 0.01:
				if (off - across * shift).length() <= ROAD_HALF:
					return true
				continue
			if absf(off.dot(across) - shift) <= ROAD_HALF:
				return true
	return false
```
<!-- /código -->

<!-- código: scripts/ground.gd -->
**`scripts/ground.gd`** (cambios)

```gdscript
const PATH_SHARE := 60
## How far a path's edge reaches into the ground beside it, as `REACH`: less,
## and wandering less, because a path the width of the walking is the same
## width all along, and the frontiers' bite made it a different one every cell.
const PATH_REACH := Vector2(3.0, 7.0)


## The pieces of neighbouring ground that reach into a cell, each as
## `[texture, points, uvs, lips, specks]`, ready to draw: the polygon, the lines
## along its ragged edge, each `[points, colours, width]` - none, the lip of a
## path or a bank, or the foam and wet sand of water on a bank - and the crumbs
## and blades that fray a path's edge, each `[rect, colour]`.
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
		if World.deep(theirs):
			reach = WASH
		elif theirs == World.ROADED:
			reach = PATH_REACH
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
		# Only where it has reached in: a lip run back onto the shared edge where
		# the piece tapers away is a hook at the cell's corner.
		var axis := Vector2(absi(side.x), absi(side.y))
		var edge := points[0].dot(axis)
		var line := PackedVector2Array()
		for point in points:
			if point.dot(axis) != edge:
				line.append(point)
		var lips := []
		if line.size() > 1:
			if World.deep(theirs):
				# Foam and wet sand only where the line is over the sand the water
				# has worn into: at a corner the tileset's own water reaches the
				# edge, and both floated on the river there.
				var own: Array = World.ground_of(cell)
				var own_corner := Grid.cell_to_world(cell) - Grid.TILE_SIZE * 0.5
				var under := _pixels(own[0])
				var wet := PackedVector2Array()
				var damp := PackedColorArray()
				var foam := PackedColorArray()
				for point in line:
					var behind := point - Vector2(side) * WET_BEHIND
					wet.append(behind)
					damp.append(WET if _ashore(under, own[1], behind - own_corner) \
						else Color.TRANSPARENT)
					var run := Vector2i((point / FOAM_RUN).floor())
					foam.append(FOAM if _ashore(under, own[1], point - own_corner) \
						and World.roll(run, 5167) < FOAM_SHARE else Color.TRANSPARENT)
				lips.append([wet, damp, WET_WIDTH])
				lips.append([line, foam, LIP])
			elif theirs == World.ROADED:
				var shade := PackedColorArray()
				for point in line:
					var run := Vector2i((point / PATH_RUN).floor())
					shade.append(PATH_LIP if World.roll(run, 6311) < PATH_SHARE \
						else Color.TRANSPARENT)
				lips.append([line, shade, LIP])
			elif mine == World.BANKED:
				lips.append([line, _lip_along(line, texture, region, corner), LIP])
		var specks := []
		if theirs == World.ROADED and line.size() > 1:
			specks = _fray(cell, side, line, texture, region, corner)
		out.append([texture, points, uvs, lips, specks])
	return out
```
<!-- /código -->

## Pruébalo

Pulsa F5 y sigue cualquier camino: se curva igual que antes, pero ya no se
ensancha ni se estrecha a cada paso.
