class_name House
extends Node2D

## The shelter, put up in three goes: a stone floor, log walls, a thatch roof.
##
## Same shape as the props and the tools — the three stages are one behaviour with
## three sets of numbers, so `STAGES` is the whole design and how far down it you
## are is a single integer. Only a finished house is worth sleeping in, which is
## what makes the last stage feel like arriving somewhere.
##
## Walls and roof are drawn rather than sprited, for now: a hut seen from above is
## a frame, a band and a slope, and drawing it parametrically means the same code
## works whatever `SIZE` is.

## How many cells on a side. Odd, so it can be centred on the cell you are
## standing on when you found it — you build the house around yourself.
const SIZE := 3

const FLOOR := 0
const WALLS := 1
const ROOF := 2
## Nothing left to build.
const DONE := 3

## What each stage takes out of your bag and out of you. The materials are the
## obvious ones — stones underfoot, logs standing up, straw overhead — which is
## what lets you read the costs without a legend, and the energy is priced so that
## no stage fits in a single tired afternoon.
const STAGES := [
	{"name": "Suelo", "costs": {&"stone": 8, &"wood": 2}, "energy": 10},
	{"name": "Paredes", "costs": {&"wood": 14}, "energy": 14},
	{"name": "Tejado", "costs": {&"herb": 10, &"wood": 4}, "energy": 12},
]

## The logs and the straw, imported from art_src/ by `import_art.py house`. Both
## are strips and tiles meant to repeat, which is why this node turns texture
## repeating on - a `draw_texture_rect` that tiles needs it.
const WALL_TEX := preload("res://assets/hut_wall.png")
const THATCH_TEX := preload("res://assets/hut_thatch.png")

const DOORWAY := Color(0.13, 0.10, 0.08)
const WALL_EDGE := Color(0.20, 0.13, 0.09)

## The far slope is tinted down and the near one left alone, because a thatch laid
## at one brightness is a crate seen from above. The value break along the ridge is
## what makes the eye read a pitch - more than any amount of texture does, which is
## why the real straw still needs this.
## Both slopes are taken down a little from the straw's own brightness: the sheet
## came back a saturated gold that shouts next to the field's greens.
const ROOF_FAR := Color(0.66, 0.67, 0.72)
const ROOF_NEAR := Color(0.92, 0.88, 0.80)
const RIDGE := Color(0.34, 0.26, 0.15)
const EAVES_SHADE := Color(0.10, 0.12, 0.08, 0.35)

## How thick the walls are drawn, and how wide the doorway they leave. The
## thickness is the wall strip's own height, so the logs land at the size they
## were drawn at instead of being squashed into a band that does not fit them.
const WALL_THICK := 12.0
const DOOR := 16.0

## How far the roof overhangs its walls, and how much of the front it leaves
## uncovered. That strip is the whole trick: a roof drawn over everything hides
## the doorway, and a house you cannot see the door of does not read as one. It
## has to clear `WALL_THICK`, or the front wall ends up half under the eaves.
const EAVES := 4.0
const FRONT := 14.0
## How much of the roof is left standing while you are under it, so you can see
## yourself indoors, and how long it takes to get out of the way.
const ROOF_INSIDE := 0.25
const FADE := 0.18

## Which cell the house is centred on. Set it before adding the node to the tree.
var origin := Vector2i.ZERO

var _built := 0
var _roof := 1.0
var _roof_wanted := 1.0
var _fade: Tween


## Every cell a house centred here would cover. Static because the check for
## whether there is room has to happen *before* there is a house to ask.
static func footprint(centre: Vector2i) -> Array:
	var cells := []
	var reach := SIZE / 2
	for y in range(-reach, reach + 1):
		for x in range(-reach, reach + 1):
			cells.append(centre + Vector2i(x, y))
	return cells


func _ready() -> void:
	# Founding the house *is* laying its floor, so it arrives with one stage done.
	_built = 1
	# Without this, a tiled `draw_texture_rect` draws one stretched copy.
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED


## Which stage comes next, or `DONE`.
func next_stage() -> int:
	return _built if _built < STAGES.size() else DONE


func finished() -> bool:
	return _built >= STAGES.size()


func advance() -> void:
	_built += 1
	queue_redraw()


func covers(cell: Vector2i) -> bool:
	var away := cell - origin
	var reach := SIZE / 2
	return absi(away.x) <= reach and absi(away.y) <= reach


## Fades the roof while you are under it. Without this the house would be a place
## you can only be told you are inside of.
func show_inside(inside: bool) -> void:
	var wanted := ROOF_INSIDE if inside else 1.0
	if is_equal_approx(_roof_wanted, wanted):
		return
	_roof_wanted = wanted
	if _fade:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_method(_set_roof, _roof, wanted, FADE)


func _set_roof(value: float) -> void:
	_roof = value
	queue_redraw()


func _draw() -> void:
	var span := Vector2(SIZE, SIZE) * Grid.TILE_SIZE
	var plot := Rect2(-span * 0.5, span)
	if _built > WALLS:
		_draw_walls(plot)
	if _built > ROOF:
		# Overhangs on three sides and stops short of the fourth, leaving the
		# front wall and its doorway in view.
		_draw_roof(Rect2(plot.position - Vector2(EAVES, EAVES),
			Vector2(plot.size.x + EAVES * 2.0, plot.size.y + EAVES - FRONT)))


## Four bands around the edge, with the bottom one broken for a doorway. Drawn as
## rectangles rather than one outlined rect because the gap is the whole point:
## a house you cannot walk out of the front of reads as a box.
func _draw_walls(walls: Rect2) -> void:
	var gap := (walls.size.x - DOOR) * 0.5
	for band in [
		Rect2(walls.position, Vector2(walls.size.x, WALL_THICK)),
		Rect2(walls.position, Vector2(WALL_THICK, walls.size.y)),
		Rect2(Vector2(walls.end.x - WALL_THICK, walls.position.y),
			Vector2(WALL_THICK, walls.size.y)),
		Rect2(Vector2(walls.position.x, walls.end.y - WALL_THICK),
			Vector2(gap, WALL_THICK)),
		Rect2(Vector2(walls.end.x - gap, walls.end.y - WALL_THICK),
			Vector2(gap, WALL_THICK)),
	]:
		draw_texture_rect(WALL_TEX, band, true)
		draw_rect(band, WALL_EDGE, false, 1.0)

	# The dark of the doorway, so the gap reads as a way in rather than as a
	# missing piece of wall.
	draw_rect(Rect2(Vector2(walls.position.x + gap, walls.end.y - WALL_THICK),
		Vector2(DOOR, WALL_THICK)), DOORWAY)


## Real straw, tiled, with the far slope tinted down. The texture runs its courses
## from ridge to eaves — vertically, seen from above — which is the one thing the
## first hand-drawn version got wrong: laid across, thatch reads as decking.
func _draw_roof(roof: Rect2) -> void:
	var ridge := roof.position.y + roof.size.y * 0.55
	var far := Rect2(roof.position, Vector2(roof.size.x, ridge - roof.position.y))
	var near := Rect2(Vector2(roof.position.x, ridge),
		Vector2(roof.size.x, roof.end.y - ridge))

	# A shadow on the ground under the eaves, so the roof sits above the wall
	# rather than being painted onto it.
	draw_rect(Rect2(Vector2(roof.position.x + 1.0, roof.end.y),
		Vector2(roof.size.x - 2.0, 3.0)), Color(EAVES_SHADE, EAVES_SHADE.a * _roof))

	draw_texture_rect(THATCH_TEX, far, true, Color(ROOF_FAR, _roof))
	draw_texture_rect(THATCH_TEX, near, true, Color(ROOF_NEAR, _roof))

	draw_line(Vector2(roof.position.x, ridge), Vector2(roof.end.x, ridge),
		Color(RIDGE, RIDGE.a * _roof), 2.0)
	draw_rect(roof, Color(RIDGE, RIDGE.a * _roof), false, 1.0)
