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

## The one tile that is not geography: what you leave behind when you sow.
## Everything else comes from `World`, which is a function of the cell and cannot
## know about it - so the cells you have *changed* are kept here, and there are
## only ever a handful. The hut used to lay a floor tile here too; its PixelLab
## drawing brings its own stone floor, and a square of tiles behind it was a
## second floor sticking out round the first.
const TILLED := preload("res://assets/tile_tilled.png")

## How many cells beyond the view to draw. One would do; two means a redraw can
## land a frame late without a bare stripe appearing at the edge of the screen.
const MARGIN := 2

var _changed := {}  # Vector2i -> Texture2D
## Cells something has been built over, where nothing may grow any more.
var _covered := {}  # Vector2i -> true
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


## Lays soil over a cell, for good. Takes the texture rather than a name because
## the two callers already know which one they mean.
func change(cell: Vector2i, tile: Texture2D) -> void:
	_changed[cell] = tile
	_pick(cell)
	queue_redraw()


## Keeps the flowers off cells something now stands on: the house, which is
## drawn from its front edge up and would have them poking out round its walls,
## and a fire, which would have one standing in its flames.
func cover(cells: Array) -> void:
	for cell in cells:
		_covered[cell] = true
		_pick(cell)
	queue_redraw()


func till(cell: Vector2i) -> void:
	change(cell, TILLED)


## A furrow smoothed over: the ground's own tile again.
func untill(cell: Vector2i) -> void:
	_changed.erase(cell)
	queue_redraw()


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
			if _blooms.has(cell) or _changed.has(cell) or _covered.has(cell):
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
