class_name House
extends Node2D

## The shelter, put up in three goes: a stone floor, log walls, a thatch roof.
##
## Same shape as the props and the tools — the three stages are one behaviour with
## three sets of numbers, so `STAGES` is the whole design and how far down it you
## are is a single integer. Only a finished house is worth sleeping in, which is
## what makes the last stage feel like arriving somewhere.
##
## Walls and roof are drawn rather than sprited: a hut is a box and a pitched roof,
## and drawing it parametrically means the same code works whatever `SIZE` is.
##
## It is drawn **at an angle**, not from straight above, because everything else in
## the game is: the trees show their trunks, the caveman is seen from a high three
## quarters. A roof seen from directly overhead is a rectangle, and a rectangle with
## a seam down it reads as a crate however good the straw on it is. So the hut
## stands up: the footprint is where it meets the ground, the walls rise *up the
## screen* from their ground lines, and the roof spans from the back wall's top to
## the front wall's, overhanging both.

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

## The front wall faces you and gets the light; the two sides turn away from it and
## the back wall is seen from the inside, in its own shade. Three values on the same
## logs are what make the box read as a box.
const WALL_FRONT := Color(1.00, 0.98, 0.94)
const WALL_SIDE := Color(0.74, 0.72, 0.72)
const WALL_BACK := Color(0.58, 0.58, 0.62)

## The far slope is tinted down and the near one left alone. The value break along
## the ridge is what makes the eye read a pitch - more than any amount of texture
## does, which is why the real straw still needs this.
## Both slopes are taken down a little from the straw's own brightness: the sheet
## came back a saturated gold that shouts next to the field's greens.
const ROOF_FAR := Color(0.58, 0.59, 0.64)
const ROOF_NEAR := Color(0.96, 0.93, 0.86)
const RIDGE := Color(0.34, 0.26, 0.15)
const EAVES_SHADE := Color(0.10, 0.12, 0.08, 0.35)

## What the near slope fades to at the eaves, and in how many steps. Thatch is laid
## in courses from the ridge down, so stepping the tone down the slope is both the
## shading and the courses - one flat tint over a hundred pixels of straw reads as a
## painted ramp however good the texture is.
const ROOF_EAVES := Color(0.72, 0.70, 0.68)
const COURSES := 4

## The pole along the ridge, and its lashings. Straight off the generated panel,
## and it earns its place: it is the one line that says the two slopes meet there
## rather than the roof simply changing colour.
const POLE := Color(0.44, 0.43, 0.41)
const POLE_DARK := Color(0.28, 0.27, 0.26)
const POLE_H := 4.0

## How tall the walls stand **up the screen** from the ground line they sit on, how
## thick the two side walls are seen almost edge-on, and the doorway they leave.
## The height is what the whole three-quarter reading rests on: at zero the hut is
## a floor plan again.
const WALL_H := 20.0
const WALL_THICK := 8.0
const DOOR := 20.0

## The roof, all measured from the walls it sits on. It overhangs the sides by
## `EAVES`, its ridge floats `RIDGE_RISE` above the back wall, and it narrows by
## `RIDGE_INSET` on the way up, which is the hip that stops it reading as a flat
## lid. `FAR_SLOPE` is the sliver of the back pitch you can still see over the
## ridge from this height - small, but it is what says there is another side.
const EAVES := 6.0
const RIDGE_RISE := 6.0
const RIDGE_INSET := 6.0
const FAR_SLOPE := 8.0
const FAR_INSET := 7.0

## How far down the front wall the eaves come. A few pixels, so the roof rests on
## the wall instead of hovering over it - and no more, because the rest of that
## wall is where the doorway is, and a house you cannot see the door of does not
## read as one.
const EAVES_DROP := 5.0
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
		_draw_roof(plot)


## The box, standing up. Each wall is drawn from the ground line it stands on and
## rises `WALL_H` up the screen from there, which is the whole of the trick: the
## back wall's ground line is the plot's far edge, so it climbs *out* of the
## footprint, and the front wall's is the near edge, so it climbs *into* it and
## hides the strip of floor closest to you. That difference is the depth.
func _draw_walls(plot: Rect2) -> void:
	# The two sides first, so the front wall's ends cover where they meet it.
	for side in [plot.position.x, plot.end.x - WALL_THICK]:
		_logs(Rect2(Vector2(side, plot.position.y - WALL_H),
			Vector2(WALL_THICK, plot.size.y + WALL_H)), WALL_SIDE)

	_logs(Rect2(Vector2(plot.position.x, plot.position.y - WALL_H),
		Vector2(plot.size.x, WALL_H)), WALL_BACK)

	# The front, in two pieces with the doorway between them.
	var gap := (plot.size.x - DOOR) * 0.5
	var front := plot.end.y - WALL_H
	_logs(Rect2(Vector2(plot.position.x, front), Vector2(gap, WALL_H)), WALL_FRONT)
	_logs(Rect2(Vector2(plot.end.x - gap, front), Vector2(gap, WALL_H)), WALL_FRONT)

	# The dark of the doorway, so the gap reads as a way in rather than as a
	# missing piece of wall. It stops short of the ground line, leaving a sill:
	# a doorway drawn to the very bottom looks like the wall is simply broken.
	draw_rect(Rect2(Vector2(plot.position.x + gap, front),
		Vector2(DOOR, WALL_H - 2.0)), DOORWAY)


func _logs(band: Rect2, tone: Color) -> void:
	draw_texture_rect(WALL_TEX, band, true, tone)
	draw_rect(band, WALL_EDGE, false, 1.0)


## Real straw over both pitches, the near one big and the far one a sliver above
## the ridge. The texture runs its courses from ridge to eaves - down the slope,
## which from here is down the screen - and that is the one thing the first
## hand-drawn version got wrong: laid across, thatch reads as decking.
func _draw_roof(plot: Rect2) -> void:
	var eaves_y := plot.end.y - WALL_H + EAVES_DROP
	var ridge_y := plot.position.y - WALL_H - RIDGE_RISE
	var eaves_x := plot.size.x * 0.5 + EAVES
	var ridge_x := plot.size.x * 0.5 - RIDGE_INSET

	# A shadow across the front wall under the eaves, so the roof sits on the wall
	# rather than being painted onto it.
	draw_rect(Rect2(Vector2(-eaves_x + 2.0, eaves_y), Vector2(eaves_x * 2.0 - 4.0, 3.0)),
		Color(EAVES_SHADE, EAVES_SHADE.a * _roof))

	# The sliver of the far pitch that clears the ridge from this height.
	_thatch(PackedVector2Array([
		Vector2(-ridge_x + FAR_INSET, ridge_y - FAR_SLOPE),
		Vector2(ridge_x - FAR_INSET, ridge_y - FAR_SLOPE),
		Vector2(ridge_x, ridge_y), Vector2(-ridge_x, ridge_y)]), ROOF_FAR)

	# The near pitch, in courses that darken towards the eaves.
	for course in COURSES:
		var from := float(course) / COURSES
		var to := float(course + 1) / COURSES
		var top_x := lerpf(ridge_x, eaves_x, from)
		var bottom_x := lerpf(ridge_x, eaves_x, to)
		_thatch(PackedVector2Array([
			Vector2(-top_x, lerpf(ridge_y, eaves_y, from)),
			Vector2(top_x, lerpf(ridge_y, eaves_y, from)),
			Vector2(bottom_x, lerpf(ridge_y, eaves_y, to)),
			Vector2(-bottom_x, lerpf(ridge_y, eaves_y, to))]),
			ROOF_NEAR.lerp(ROOF_EAVES, to))

	_draw_ridge_pole(ridge_x, ridge_y)

	var edge := Color(RIDGE, RIDGE.a * _roof)
	draw_line(Vector2(-eaves_x, eaves_y), Vector2(eaves_x, eaves_y), edge, 1.0)
	draw_line(Vector2(-ridge_x, ridge_y), Vector2(-eaves_x, eaves_y), edge, 1.0)
	draw_line(Vector2(ridge_x, ridge_y), Vector2(eaves_x, eaves_y), edge, 1.0)


## The ridge pole and the two lashings holding it down.
func _draw_ridge_pole(ridge_x: float, ridge_y: float) -> void:
	var pole := Rect2(Vector2(-ridge_x - 1.0, ridge_y - POLE_H * 0.5),
		Vector2(ridge_x * 2.0 + 2.0, POLE_H))
	draw_rect(pole, Color(POLE, _roof))
	# One dark line along the underside rather than an outline all round: a log lit
	# from above is a band of light with a shadow under it, and drawing the shadow
	# is what rounds it.
	draw_rect(Rect2(Vector2(pole.position.x, pole.end.y - 1.0),
		Vector2(pole.size.x, 1.0)), Color(POLE_DARK, _roof))
	for at in [-0.45, 0.0, 0.45]:
		draw_rect(Rect2(Vector2(ridge_x * at - 1.0, pole.position.y - 1.0),
			Vector2(2.0, POLE_H + 2.0)), Color(POLE_DARK, _roof))


## Straw over any shape, tiled at the size it was drawn. The UVs are normalised, so
## dividing by the texture's size is what stops one 32x32 tile being stretched over
## the whole roof - and taking them from the same origin for every piece is what
## makes the courses line up where two pitches meet.
func _thatch(points: PackedVector2Array, tone: Color) -> void:
	var size := THATCH_TEX.get_size()
	var uvs := PackedVector2Array()
	for point in points:
		uvs.append(point / size)
	draw_colored_polygon(points, Color(tone, _roof), uvs, THATCH_TEX)
