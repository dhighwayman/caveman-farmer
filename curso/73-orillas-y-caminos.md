# 73. Orillas y caminos

Dos bordes del mundo se ven todavía como de dibujo: la orilla del río y de los
lagos, que es una franja recta de arena con un reborde oscuro y escalones, y el
borde de los caminos, una raya marrón continua alrededor de la tierra, como si
el camino fuera un recorte pegado sobre la hierba. En esta lección los dos se
hacen a mano, en `ground.gd`, sin arte nuevo.

## El agua muerde la arena

El tileset de la orilla (`tileset_shore.png`) pinta el agua en el primer medio
cuarto de la casilla de arena y luego un reborde recto. Ahora el agua de al
lado **entra** en la casilla de orilla igual que la hierba entra en otra zona
(lección 3): un polígono irregular con la textura del agua, a `WASH` píxeles de
profundidad, lo bastante para tapar ese reborde. En `_reaches`, el agua
profunda (`World.deep`) entra en una orilla, y en `_ragged` no se afila en las
esquinas: allí el agua del tileset llega hasta el borde, y afilarla dejaba el
reborde a la vista.

Sobre esa línea van dos trazos:

- **Espuma** (`FOAM`), a trozos: cada `FOAM_RUN` píxeles, un dado decide si hay.
- **Arena mojada** (`WET`), una banda oscura y transparente `WET_BEHIND` píxeles
  más adentro.

Los dos solo donde debajo hay arena y no agua del propio tileset (`_ashore`,
que mira el píxel): en las esquinas flotaban sobre el río.

## El talud del color de lo que hay

La hierba que llega a la orilla dibuja un reborde verde, `BANK_LIP`. Pero la
llanada tiene manchas de tierra, y un reborde verde sobre tierra era hierba
creciendo en nada. `_lip_along` lee, punto a punto, el píxel del tile vecino
justo detrás de la línea: si es más verde que rojo, `BANK_LIP`; si no,
`EARTH_LIP`. Por eso cada línea es ahora `[puntos, colores, ancho]` y se pinta
con `draw_polyline_colors`, que acepta un color por punto. `_pixels` guarda la
`Image` de cada tileset la primera vez que se pide.

## Un camino pisado, no recortado

El reborde del camino, `PATH_LIP`, es ahora más tenue y a trozos (`PATH_RUN`,
`PATH_SHARE`): una sombra bajo el césped, no un contorno. Y `_fray` deshilacha
el borde: migas de la tierra del camino unos píxeles dentro de la hierba
(`CRUMBS`) y briznas de hierba sueltas sobre el camino (`BLADES`), con colores
sacados de los propios tiles, así que nunca aparece un color que el juego no
tenga. Todo se calcula una vez por casilla y se guarda en `_edges`, como antes.

<!-- código: scripts/ground.gd -->
**`scripts/ground.gd`** (cambios)

```gdscript
var _edges := {}
## Texture -> its pixels, for the few tilesets a lip is coloured from.
var _images := {}


## The line drawn along a ragged edge where it is a border and not just a change
## of ground: the trodden lip of a path, and the turf's edge where it drops to a
## river's or a lake's sand. Without it a path was a lighter patch of the plain
## and a bank a smudge; with it both read as edges. Nowhere else - two meadows
## meeting have no line between them. A path's is a shadow under the turf,
## fainter and broken (on `PATH_SHARE` percent of every `PATH_RUN` pixels): drawn
## all the way round, it was an outline, and the path a cut-out laid on the
## grass rather than a way worn into it. `CRUMBS` and `BLADES` fray it (`_fray`).
const PATH_LIP := Color(0.22, 0.14, 0.06, 0.45)
const PATH_RUN := 5.0
const PATH_SHARE := 60
const CRUMBS := 16
const BLADES := 14
```

**`scripts/ground.gd`** (cambios)

```gdscript
const BANK_LIP := Color(0.13, 0.20, 0.07, 0.80)
## The same drop where it is bare earth and not turf that meets the sand: a
## green lip along brown earth was grass growing on nothing. Which one is read
## off the very pixels the lip runs along (`_lip_along`), so a bank of half
## turf, half earth changes colour where they do.
const EARTH_LIP := Color(0.22, 0.12, 0.05, 0.85)
```

**`scripts/ground.gd`** (cambios)

```gdscript
const LIP := 2.0
## The water's own edge on a bank. The shore tileset draws it as a straight rim
## half a cell in (its quarter of a tile is water for about 15 pixels, then the
## rim), so a river read as a canal in steps; now the water wears into the sand
## (`WASH`, pixels, as `REACH`) along a ragged line, deep enough to cover that
## rim, with foam on it in patches (`FOAM`, on `FOAM_SHARE` percent of every
## `FOAM_RUN` pixels) and a band of wet, darker sand just behind (`WET`,
## `WET_WIDTH`, `WET_BEHIND` pixels further in).
const WASH := Vector2(16.0, 21.0)
const FOAM := Color(0.86, 0.93, 0.95, 0.55)
const FOAM_RUN := 6.0
const FOAM_SHARE := 55
const WET := Color(0.45, 0.30, 0.15, 0.30)
const WET_WIDTH := 4.0
const WET_BEHIND := 2.0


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
			if _changed.has(cell):
				continue
			var edges: Array = _edges.get(cell, [])
			if not _edges.has(cell):
				edges = _frontier(cell)
				_edges[cell] = edges
			for edge: Array in edges:
				draw_polygon(edge[1], [Color.WHITE], edge[2], edge[0])
				for lip: Array in edge[3]:
					draw_polyline_colors(lip[0], lip[1], lip[2])
				for speck: Array in edge[4]:
					draw_rect(speck[0], speck[1])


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


## The loose bits along a path's edge, each `[rect, colour]`: crumbs of the
## path's earth kicked a few pixels out into the grass (`CRUMBS` percent of the
## edge's points) and blades of grass standing on the path just inside it
## (`BLADES`). Their colours are pixels of the two tiles themselves, so they
## are the ground's own and never a colour the tilesets do not have.
func _fray(cell: Vector2i, side: Vector2i, line: PackedVector2Array,
		path: Texture2D, region: Rect2, corner: Vector2) -> Array:
	var own: Array = World.ground_of(cell)
	var own_corner := Grid.cell_to_world(cell) - Grid.TILE_SIZE * 0.5
	var grass := _pixels(own[0])
	var earth := _pixels(path)
	var out := []
	var toward := Vector2(side)
	for point in line:
		var dice := World.roll(Vector2i(point), 7919)
		if dice < CRUMBS:
			var at := (point - toward * (2 + dice % 5)).floor()
			var from := point - corner
			var colour := earth.get_pixelv(Vector2i(region.position
				+ Vector2(_fold(from.x), _fold(from.y)).clamp(Vector2.ZERO, region.size - Vector2.ONE)))
			out.append([Rect2(at, Vector2(1 + dice % 2, 1)), colour])
		elif dice < CRUMBS + BLADES:
			var at := (point + toward * (1 + dice % 3)).floor()
			var behind := (point - toward * 3.0 - own_corner).clamp(Vector2.ZERO,
				Grid.TILE_SIZE - Vector2.ONE)
			var colour := grass.get_pixelv(Vector2i(own[1].position + behind))
			out.append([Rect2(at, Vector2(1, 2)), colour.darkened(0.1)])
	return out


## Whether a bank's own tile (`image` at `region`) is sand or rim, not water, at
## `at` pixels into the cell.
func _ashore(image: Image, region: Rect2, at: Vector2) -> bool:
	var pixel := image.get_pixelv(Vector2i(region.position
		+ at.clamp(Vector2.ZERO, Grid.TILE_SIZE - Vector2.ONE)))
	return pixel.b < pixel.r


## A tileset's pixels, fetched once.
func _pixels(texture: Texture2D) -> Image:
	var image: Image = _images.get(texture)
	if not image:
		image = texture.get_image()
		if image.is_compressed():
			image.decompress()
		_images[texture] = image
	return image


func _all(colour: Color, count: int) -> PackedColorArray:
	var colours := PackedColorArray()
	colours.resize(count)
	colours.fill(colour)
	return colours


## The lip's colour at each point of a land's edge on a bank: `BANK_LIP` where
## the ground just behind it is green, `EARTH_LIP` where it is earth - read off
## the neighbour's own tile (`texture` at `region`, the cell's top-left at
## `corner`), folded the way the piece is.
func _lip_along(line: PackedVector2Array, texture: Texture2D, region: Rect2,
		corner: Vector2) -> PackedColorArray:
	var image := _pixels(texture)
	var colours := PackedColorArray()
	for point in line:
		var at := point - corner
		var pixel := image.get_pixelv(Vector2i(region.position
			+ Vector2(_fold(at.x), _fold(at.y)).clamp(Vector2.ZERO, region.size - Vector2.ONE)))
		colours.append(BANK_LIP if pixel.g > pixel.r else EARTH_LIP)
	return colours


## Whether ground that looks like `theirs` reaches into a cell that looks like
## `mine`. Only land reaches, and the water a bank faces, into that bank; never
## a bank itself: sand is drawn against the water it faces and has nothing to
## say to the cell beside it.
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
	# Water with a bank wears into the sand, so the line where they meet is the
	# water's own and wanders, not the tileset's straight rim.
	if mine == World.BANKED and World.deep(theirs):
		return true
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
	# Water on a bank runs the whole edge: the tileset's water does, in the
	# corner a frontier would taper towards, and tapering left its rim showing.
	if World.deep(theirs):
		goes_back = true
		goes_on = true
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
```
<!-- /código -->

## Pruébalo

Pulsa F5 y baja a la laguna: la orilla ya no es una regla, el agua entra y
sale de la arena con espuma aquí y allá. Busca una mancha de tierra junto al
río: el talud es marrón. Y sigue un camino: su borde se deshace en migas y
briznas en vez de tener una raya alrededor.
