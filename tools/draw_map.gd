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

var _images := {}
var _averages := {}


func _initialize() -> void:
	var side := World.SIZE * FINE
	var fine := Image.create(side.x, side.y, false, Image.FORMAT_RGBA8)
	for y in World.SIZE.y:
		for x in World.SIZE.x:
			var cell := Vector2i(x, y)
			var ground: Array = World.ground_of(cell)
			var block: Array = _average(ground[0], ground[1])
			for i in FINE * FINE:
				fine.set_pixel(x * FINE + i % FINE, y * FINE + i / FINE, block[i])

	var size := side / 2
	var map := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	for y in size.y:
		for x in size.x:
			var sum := Color(0, 0, 0, 0)
			for i in 4:
				sum += fine.get_pixel(x * 2 + i % 2, y * 2 + i / 2)
			map.set_pixel(x, y, Color(sum.r / 4.0, sum.g / 4.0, sum.b / 4.0, 1.0))

	_stamp_props(map)
	map.save_png("res://assets/ui/map.png")
	print("map.png: %dx%d" % [size.x, size.y])
	quit()


## A tile's 32x32 region as FINE x FINE averages, worked out once per region:
## a world has a few hundred different tiles and seventy-eight thousand cells.
func _average(texture: Texture2D, region: Rect2) -> Array:
	var key := [texture.resource_path, region]
	if _averages.has(key):
		return _averages[key]
	var image := _image(texture)
	var out := []
	var band := region.size.x / FINE
	for i in FINE * FINE:
		var from := region.position + Vector2(i % FINE, i / FINE) * band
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
func _stamp_props(map: Image) -> void:
	var sheet := _image(preload("res://assets/props.png"))
	var cell := Vector2i(sheet.get_size().x / 9, sheet.get_size().y / Harvestable.LOOKS.size())
	var icons := {}
	for y in World.SIZE.y:
		for x in World.SIZE.x:
			var at := Vector2i(x, y)
			var kind := World.prop_at(at)
			if not MARKS.has(kind) \
					or World.ZONES[World.zone_at(at)]["finds"].get(kind, 0) < DENSE:
				continue
			var looks: Array = Harvestable.KINDS[kind]["looks"]
			var row: int = looks[World.roll(at, 6151) % looks.size()]
			if not icons.has(row):
				icons[row] = _shrink(sheet.get_region(Rect2i(Vector2i(0, row * cell.y), cell)),
					MARKS[kind])
			var icon: Image = icons[row]
			# Its foot on the cell, the way the sprite's origin is its base.
			var foot := Vector2(at) * FINE / 2.0 + Vector2(FINE, FINE) / 4.0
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
