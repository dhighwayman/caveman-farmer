extends SceneTree

## Draws the world map, `assets/ui/map.png`, out of the world itself.
##
##     godot --headless --script res://tools/draw_map.gd
##
## The map was a painting, and a painting is a second description of the world
## in a second style: you walked about in PixelLab's tiles and opened a map in
## watercolour. This draws the same ground you walk on, shrunk - every cell is
## its own tile from `World.ground_of`, averaged down to a few pixels - and the
## trees and rocks on it as their own sprites, shrunk the same way. So the map
## looks like the game because it *is* the game, and the day the geography
## changes, running this again redraws it.
##
## It is a script and not something `chart.gd` does when the map opens, because
## it asks the world about all of its 78,400 cells, which is a few seconds.
## `ground.gd` is allowed to do that a screenful at a time; nothing is allowed to
## do it during play.

## Pixels of map per cell, before the last halving: three, so a cell is a 3x3
## average of its tile and two cells are three pixels once halved - which is
## `Chart.ZOOM` over `Chart.STEP`, the scale everything is placed on the map at.
const FINE := 3

## How big a prop is drawn on the map, in pixels, by kind: true scale, a tree
## being about a sixth of its sprite's height in cells. Only the two that stand
## up, because a stone lying in the grass is a speck.
const MARKS := {Harvestable.TREE: 5, Harvestable.ORE: 3}

## And only where they are the landscape: a zone has to grow a kind on at least
## this many cells in a hundred for it to be drawn there. The plain has a tree
## every fifty cells, and drawn, that scattered a whole map with dots that said
## nothing; the wood has one every sixteen and the quarry a boulder every ten,
## and there the dots are what the place is.
const DENSE := 5

## The close-up map, `map_detail.png`, which the map screen shows first and you
## pan about: `DETAIL` pixels a cell, so every tree, rock, bush and log is drawn
## (`DETAIL_MARKS`, every zone, true scale) and the ground keeps a 4x4 of each
## tile's own colours rather than one average. The whole-world map above is what
## `Z` zooms out to.
const DETAIL := 4
const DETAIL_MARKS := {Harvestable.TREE: 13, Harvestable.ORE: 7,
	Harvestable.BUSH: 6, Harvestable.STONE: 4, Harvestable.WOOD: 4}

## Relief. The world has no heights - you walk on a flat grid - but a map with
## none reads as a floor plan. So the map invents them, here and nowhere else: a
## height per cell from a couple of octaves of the world's own noise plus how
## high each kind of land sits (`RISE`), smoothed, and lit from the north-west
## (`LIGHT`), so the snow and the crags stand up and the moor rolls. And water
## gets deeper away from its shore (`DEPTH`, `DEEP`): a pale rim along every bank
## and dark open sea.
const RISE := {World.CUMBRES: 0.9, World.RISCOS: 1.1, World.CANTERA: 0.5,
	World.PARAMO: 0.25, World.BOSQUE: 0.2, World.FRONDA: 0.3, World.CIENAGA: -0.05,
	World.MARISMA: -0.1, World.PLAYA: -0.15}
const LIGHT := 2.2
const DEPTH := 10
const DEEP := 0.45
const SHALLOW := 0.18

var _images := {}
var _averages := {}
var _shade := PackedFloat32Array()


func _initialize() -> void:
	var fine := _ground(FINE)
	var side := World.SIZE * FINE

	var size := side / 2
	var map := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	for y in size.y:
		for x in size.x:
			var sum := Color(0, 0, 0, 0)
			for i in 4:
				sum += fine.get_pixel(x * 2 + i % 2, y * 2 + i / 2)
			map.set_pixel(x, y, Color(sum.r / 4.0, sum.g / 4.0, sum.b / 4.0, 1.0))

	_relief(map, FINE / 2.0)
	_stamp_props(map, FINE / 2.0, MARKS, DENSE)
	map.save_png("res://assets/ui/map.png")
	print("map.png: %dx%d" % [size.x, size.y])

	var detail := _ground(DETAIL)
	_relief(detail, DETAIL)
	_stamp_props(detail, DETAIL, DETAIL_MARKS, 0)
	detail.save_png("res://assets/ui/map_detail.png")
	print("map_detail.png: %dx%d" % [detail.get_width(), detail.get_height()])
	quit()


## Every cell's ground, `n` pixels a cell.
func _ground(n: int) -> Image:
	var side := World.SIZE * n
	var image := Image.create(side.x, side.y, false, Image.FORMAT_RGBA8)
	for y in World.SIZE.y:
		for x in World.SIZE.x:
			var ground: Array = World.ground_of(Vector2i(x, y))
			var block: Array = _average(ground[0], ground[1], n)
			for i in n * n:
				image.set_pixel(x * n + i % n, y * n + i / n, block[i])
	return image


## A tile's 32x32 region as n x n averages, worked out once per region: a world
## has a few hundred different tiles and seventy-eight thousand cells.
func _average(texture: Texture2D, region: Rect2, n: int) -> Array:
	var key := [texture.resource_path, region, n]
	if _averages.has(key):
		return _averages[key]
	var image := _image(texture)
	var out := []
	var band := region.size.x / n
	for i in n * n:
		var from := region.position + Vector2(i % n, i / n) * band
		var sum := Color(0, 0, 0, 0)
		var count := 0
		for y in int(band):
			for x in int(band):
				var px := image.get_pixelv(Vector2i(from) + Vector2i(x, y))
				if px.a > 0.5:
					sum += px
					count += 1
		out.append(Color(sum.r / count, sum.g / count, sum.b / count) if count
			else Color.BLACK)
	_averages[key] = out
	return out


func _image(texture: Texture2D) -> Image:
	if not _images.has(texture):
		var image := texture.get_image()
		if image.is_compressed():
			image.decompress()
		_images[texture] = image
	return _images[texture]


## Every tree and boulder the world starts with, drawn from the top of the map
## down so the nearer one overlaps the one behind, the way the game sorts them.
func _stamp_props(map: Image, scale: float, marks: Dictionary, dense: int) -> void:
	var sheet := _image(preload("res://assets/props.png"))
	# The columns are the prop scene's to say: it was written down here as nine
	# once, and the sheet has had twenty-seven since the trees learned to fall.
	var sprite: Sprite2D = preload("res://scenes/prop.tscn").instantiate().get_node("Sprite2D")
	var cell := Vector2i(sheet.get_size().x / sprite.hframes,
		sheet.get_size().y / Harvestable.LOOKS.size())
	sprite.get_parent().free()
	var icons := {}
	for y in World.SIZE.y:
		for x in World.SIZE.x:
			var at := Vector2i(x, y)
			var kind := World.prop_at(at)
			if not marks.has(kind) \
					or World.ZONES[World.zone_at(at)]["finds"].get(kind, 0) < dense:
				continue
			var looks: Array = Harvestable.KINDS[kind]["looks"]
			var row: int = looks[World.roll(at, 6151) % looks.size()]
			if not icons.has(row):
				icons[row] = _shrink(sheet.get_region(Rect2i(Vector2i(0, row * cell.y), cell)),
					marks[kind])
			var icon: Image = icons[row]
			# Its foot on the cell, the way the sprite's origin is its base.
			var foot := Vector2(at) * scale + Vector2(scale, scale) / 2.0
			var corner := Vector2i(roundi(foot.x - icon.get_width() / 2.0),
				roundi(foot.y - icon.get_height() + 1))
			map.blend_rect(icon, Rect2i(Vector2i.ZERO, icon.get_size()), corner)


## A sprite cut to what is drawn of it and shrunk to `tall` pixels high, with
## its edge kept hard: shrinking blends the outline into the air round it, and a
## half-transparent rim on a map reads as a smudge.
func _shrink(frame: Image, tall: int) -> Image:
	var used := frame.get_used_rect()
	var image := frame.get_region(used)
	var wide := maxi(1, roundi(tall * float(used.size.x) / used.size.y))
	image.resize(wide, tall, Image.INTERPOLATE_LANCZOS)
	for y in image.get_height():
		for x in image.get_width():
			var px := image.get_pixel(x, y)
			px.a = 1.0 if px.a > 0.5 else 0.0
			image.set_pixel(x, y, px)
	return image


## Lights the map: hills by their slope, water by its depth. Per cell, then
## laid over the map's pixels, which are two thirds of a cell each.
func _relief(map: Image, per_cell: float) -> void:
	var w := World.SIZE.x
	var h := World.SIZE.y
	var raw := PackedFloat32Array()
	raw.resize(w * h)
	var wet := PackedInt32Array()
	wet.resize(w * h)
	var queue: Array[Vector2i] = []
	for y in h:
		for x in w:
			var cell := Vector2i(x, y)
			var zone := World.zone_at(cell)
			var water: bool = not World.ZONES[zone]["walk"] and World.ZONES[zone]["fish"] > 0
			raw[y * w + x] = 0.0 if water else RISE.get(zone, 0.0) \
				+ World._smooth(cell, 9.0, 9001) * 0.5 + World._smooth(cell, 3.0, 9103) * 0.15
			wet[y * w + x] = -1 if water else 0
			if not water:
				queue.append(cell)
	# How far each cell of water is from land, breadth first from every shore.
	var head := 0
	while head < queue.size():
		var at: Vector2i = queue[head]
		head += 1
		for step: Vector2i in World.AROUND:
			var next: Vector2i = at + step
			if next.x < 0 or next.y < 0 or next.x >= w or next.y >= h:
				continue
			if wet[next.y * w + next.x] == -1:
				wet[next.y * w + next.x] = wet[at.y * w + at.x] + 1
				queue.append(next)
	# Smoothed twice over a 3x3, so a crag is a hill and not a step.
	var height := raw
	for pass_ in 2:
		var out := PackedFloat32Array()
		out.resize(w * h)
		for y in h:
			for x in w:
				var sum := 0.0
				var n := 0
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						var xx := clampi(x + dx, 0, w - 1)
						var yy := clampi(y + dy, 0, h - 1)
						sum += height[yy * w + xx]
						n += 1
				out[y * w + x] = sum / n
		height = out
	var light := PackedFloat32Array()
	light.resize(w * h)
	for y in h:
		for x in w:
			var i := y * w + x
			if wet[i] > 0:
				var depth := minf(wet[i] - 1, DEPTH) / DEPTH
				light[i] = SHALLOW - (SHALLOW + DEEP) * depth
				continue
			var up := height[maxi(y - 1, 0) * w + maxi(x - 1, 0)]
			var down := height[mini(y + 1, h - 1) * w + mini(x + 1, w - 1)]
			light[i] = clampf((up - down) * LIGHT, -0.35, 0.3)
	for y in map.get_height():
		for x in map.get_width():
			var cell := Vector2i(int(x / per_cell), int(y / per_cell))
			var shade := light[cell.y * w + cell.x]
			var px := map.get_pixel(x, y)
			px = px.lightened(shade) if shade > 0.0 else px.darkened(-shade)
			map.set_pixel(x, y, px)
