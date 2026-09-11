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
## still costs nothing and walking costs one redraw every 32 pixels.

## The two tiles that are not geography: what you leave behind when you sow, and
## the floor of the hut. Everything else comes from `World`, which is a function
## of the cell and cannot know about them - so the cells you have *changed* are
## kept here, and there are only ever a handful.
const TILLED := preload("res://assets/tile_tilled.png")
const HUT_FLOOR := preload("res://assets/tile_hut_floor.png")

## How many cells beyond the view to draw. One would do; two means a redraw can
## land a frame late without a bare stripe appearing at the edge of the screen.
const MARGIN := 2

var _changed := {}  # Vector2i -> Texture2D
var _shown := Rect2i()


func _process(_delta: float) -> void:
	var wanted := _in_view()
	if wanted != _shown:
		_shown = wanted
		queue_redraw()


## Lays soil over a cell, for good. Takes the texture rather than a name because
## the two callers already know which one they mean.
func change(cell: Vector2i, tile: Texture2D) -> void:
	_changed[cell] = tile
	queue_redraw()


func till(cell: Vector2i) -> void:
	change(cell, TILLED)


func lay_floor(cells: Array) -> void:
	for cell in cells:
		_changed[cell] = HUT_FLOOR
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
			# `[texture, frame, frames]`: a plain tile is one frame of one, and a
			# bank is one of the twenty-four in a transition strip.
			var ground: Array = World.ground_of(cell)
			var strip: Texture2D = ground[0]
			var frames: int = ground[2]
			if frames == 1:
				draw_texture(strip, at)
				continue
			var whole := strip.get_size()
			var wide := whole.x / frames
			draw_texture_rect_region(strip, Rect2(at, Vector2(wide, whole.y)),
				Rect2(int(ground[1]) * wide, 0.0, wide, whole.y))
