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
## Cell -> `[seconds since, side]` for a flower someone has just walked
## through: it leans the way they were going (`side`, -1 west, 1 east), swings
## back past upright and settles. A lean, not the breeze's frames, because the
## wind blows every flower the same way and a leg pushes each one its own.
var _brushed := {}
## Walker's instance id -> where their last foot came down: the way from that
## one to this one is the way they are going. Away from the foot was the first
## try, and since a foot lands past the flower it was going through, every
## flower fell back against the walk.
var _strides := {}
## How near a foot a flower has to be to be pushed, in pixels; how long it takes
## to settle, in seconds; how far it leans at most (the sprite's skew, which
## bends it at its base); and how many swings it makes before it is still.
const BRUSH_REACH := 16.0
const BRUSH_FOR := 1.0
const BRUSH_LEAN := 0.6
const BRUSH_SWINGS := 1.5
## Cell -> the pieces of neighbouring ground drawn over its edges, the same way.
var _edges := {}
## Texture -> its pixels, for the few tilesets a lip is coloured from.
var _images := {}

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
## meeting have no line between them. A path's is a shadow under the turf,
## fainter and broken (on `PATH_SHARE` percent of every `PATH_RUN` pixels): drawn
## all the way round, it was an outline, and the path a cut-out laid on the
## grass rather than a way worn into it. `CRUMBS` and `BLADES` fray it (`_fray`).
const PATH_LIP := Color(0.22, 0.14, 0.06, 0.45)
const PATH_RUN := 5.0
const PATH_SHARE := 60
## How far a path's edge reaches into the ground beside it, as `REACH`: less,
## and wandering less, because a path the width of the walking is the same
## width all along, and the frontiers' bite made it a different one every cell.
const PATH_REACH := Vector2(3.0, 7.0)
const CRUMBS := 16
const BLADES := 14
const BANK_LIP := Color(0.13, 0.20, 0.07, 0.80)
## The same drop where it is bare earth and not turf that meets the sand: a
## green lip along brown earth was grass growing on nothing. Which one is read
## off the very pixels the lip runs along (`_lip_along`), so a bank of half
## turf, half earth changes colour where they do.
const EARTH_LIP := Color(0.22, 0.12, 0.05, 0.85)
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
const WOBBLE := 6
## How far past a frontier's ragged line between two lands the neighbour's
## ground fades out, in pixels, and how strong it is at the line (`_fade`).
const FADE := 14.0
const FADE_FROM := 0.55
## A bog's pools are the river's water, and they looked like the brooks you
## can wade - and cannot be waded. Still water is murky: this tint on them
## (not on one against the sea, which is the sea's).
const POOL := Color(0.62, 0.70, 0.45)
## A brook's edge (`_brook_edge`): the bank's shadow on the water, and the
## ripple further out, in pixels from the land.
const BROOK_SHADE := Color(0.03, 0.10, 0.16, 0.45)
const BROOK_SHADE_WIDTH := 4.0
const RIPPLE := Color(0.80, 0.92, 0.96, 0.45)
const RIPPLE_OUT := 6.0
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


## `walker`'s foot has come down at `at`: every flower within `BRUSH_REACH` of
## it is pushed over the way they are going. Called on footfalls, his and the
## villagers', which come about a cell apart, so a walk through a meadow parts
## it all the way.
func brush(walker: Node2D, at: Vector2) -> void:
	var id := walker.get_instance_id()
	var going: float = at.x - _strides.get(id, at).x
	# Nobody is forgotten when they go, so the list is let go of now and then;
	# losing it only costs the next step its direction.
	if _strides.size() > 64:
		_strides.clear()
	_strides[id] = at
	var middle := Grid.world_to_cell(at)
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var cell := middle + Vector2i(dx, dy)
			var bloom: Sprite2D = _blooms.get(cell)
			if not bloom or bloom.position.distance_to(at) > BRUSH_REACH:
				continue
			# Walking straight up or down the screen, it falls whichever way the
			# cell says, so a row of them does not all go over the same side.
			var side := signf(going) if absf(going) >= 4.0 else float(World.roll(cell, 4241) % 2 * 2 - 1)
			_brushed[cell] = [0.0, side]


## Each pushed flower a frame further through its swing back, and let go once
## it is upright and still, or no longer in view.
func _sway_back(delta: float) -> void:
	for cell: Vector2i in _brushed.keys():
		var bloom: Sprite2D = _blooms.get(cell)
		var swing: Array = _brushed[cell]
		swing[0] += delta
		var through: float = swing[0] / BRUSH_FOR
		if not bloom or through >= 1.0:
			if bloom:
				bloom.skew = 0.0
			_brushed.erase(cell)
			continue
		bloom.skew = BRUSH_LEAN * swing[1] \
			* sin(through * TAU * BRUSH_SWINGS) * (1.0 - through) * (1.0 - through)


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
			if World.flowers(frame) and World.roll(cell, 7727) < Bees.SHARE:
				var bees := Bees.new()
				bees.salt = World.roll(cell, 9091) / 100.0
				bees.count = 1 + World.roll(cell, 6133) % 2
				bloom.add_child(bees)
			flowers.add_child(bloom)
			_blooms[cell] = bloom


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


## Takes away the flower on a cell, if there is one: it has just been dug up or
## built over.
func _pick(cell: Vector2i) -> void:
	if _blooms.has(cell):
		_blooms[cell].queue_free()
		_blooms.erase(cell)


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
			elif mine == World.ARROYO:
				lips.append_array(_brook_edge(line, side, texture, region, corner))
		var specks := []
		if theirs == World.ROADED and line.size() > 1:
			specks = _fray(cell, side, line, texture, region, corner)
		var fade := []
		if line.size() > 1 and mine in World.BLENDS and theirs in World.BLENDS:
			fade = _fade(line, side, edge, axis, texture, region, corner)
		out.append([texture, points, uvs, lips, specks, fade])
	return out


## Between two lands, the neighbour's ground does not stop at the ragged
## line: it carries on `FADE` pixels further, thinning out to nothing
## (`FADE_FROM` opaque at the line), so one ground goes over into the other
## instead of meeting it at a cut. `[points, colours, uvs]` for `draw_polygon`;
## where the line tapers back to the edge, so does the fade.
func _fade(line: PackedVector2Array, side: Vector2i, edge: float, axis: Vector2,
		texture: Texture2D, region: Rect2, corner: Vector2) -> Array:
	var inward := -Vector2(side)
	var inner := PackedVector2Array()
	for point in line:
		var depth := absf(point.dot(axis) - edge)
		inner.append(point + inward * roundf(FADE * clampf(depth / REACH.x, 0.0, 1.0)))
	var points := line.duplicate()
	var colours := PackedColorArray()
	for point in line:
		colours.append(Color(1.0, 1.0, 1.0, FADE_FROM))
	for i in range(inner.size() - 1, -1, -1):
		points.append(inner[i])
		colours.append(Color(1.0, 1.0, 1.0, 0.0))
	var uvs := PackedVector2Array()
	for point in points:
		var at := point - corner
		uvs.append((region.position + Vector2(_fold(at.x), _fold(at.y)).clamp(Vector2.ZERO,
			region.size)) / texture.get_size())
	return [points, colours, uvs]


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


## A brook's edge, as lines: the shadow the bank casts on the water
## (`BROOK_SHADE`, `BROOK_SHADE_WIDTH` wide just off the land), the turf's
## lip over it as on a bank, and a broken ripple a little further out
## (`RIPPLE`, on `RIPPLE_SHARE` percent of every `FOAM_RUN` pixels), where the
## water runs past the stones. Without them a brook was a strip of blue
## pasted between two meadows, with nothing to say which was higher.
func _brook_edge(line: PackedVector2Array, side: Vector2i, texture: Texture2D,
		region: Rect2, corner: Vector2) -> Array:
	var shade := PackedVector2Array()
	var ripple := PackedVector2Array()
	var ripples := PackedColorArray()
	for point in line:
		shade.append(point - Vector2(side) * (BROOK_SHADE_WIDTH * 0.5 + 1.0))
		ripple.append(point - Vector2(side) * RIPPLE_OUT)
		var run := Vector2i((point / FOAM_RUN).floor())
		ripples.append(RIPPLE if World.roll(run, 7243) < RIPPLE_SHARE else Color.TRANSPARENT)
	var shades := PackedColorArray()
	shades.resize(line.size())
	shades.fill(BROOK_SHADE)
	return [[shade, shades, BROOK_SHADE_WIDTH], [ripple, ripples, 1.0],
		[line, _lip_along(line, texture, region, corner), LIP]]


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
