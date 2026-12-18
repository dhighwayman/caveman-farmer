class_name Chart
extends Control

## The world, small enough to see all of, with you on it.
##
## It used to *sample* the world: `World.zone_at` every `STEP` cells and the
## zone's own colour, which was always correct and rather ugly - flat blocks
## of colour with stepped edges. Then it was a painting, which was pretty and was
## a picture of some other game: you walked about in PixelLab's tiles and opened
## a map in watercolour.
##
## Now it is the world again, drawn rather than sampled: `tools/draw_map.gd`
## asks `World.ground_of` for every cell, shrinks each tile to a few pixels and
## puts the woods' trees and the quarry's boulders on top as their own sprites,
## shrunk the same way, and writes `assets/ui/map.png`. So the map has the
## ground's own colours, and the day the geography changes, running it again
## brings the map along.
##
## Nothing on top of the map is in the picture. You, the house, the fires and the
## bridges are placed from world coordinates, so they stay exactly right however
## the map is drawn - which is also why the picture fills its square edge to
## edge, with no margin of its own: the frame round it is drawn by `_draw`.

## The picture, and the two numbers that place things on it.
##
## `STEP` and `ZOOM` decide where a cell lands on the map: two and three means a
## cell is 1.5 pixels of map, so the whole 280 cell world is the 420 pixel square
## `draw_map.gd` writes. It is drawn at exactly its own size and never scaled.
const MAP := preload("res://assets/ui/map.png")
const STEP := 2
const ZOOM := 3

## And the close-up: `draw_map.gd`'s `DETAIL` pixels a cell, every tree and stone
## on it. The map is seen through a `WINDOW` that starts on you and pans (`PAN`
## window pixels a second) with the walking keys, at one of `LEVELS` - map
## pixels a cell, from the whole world to close up, opening on `OPENS`. Each
## level is a whole multiple of one of the two pictures, the whole map below
## `DETAIL` and the close-up from it, so zooming never resamples a pixel.
const DETAIL_MAP := preload("res://assets/ui/map_detail.png")
const DETAIL := 4
const WINDOW := Vector2(560.0, 420.0)
const PAN := 260.0
const LEVELS := [1.5, 3.0, 4.0, 8.0, 12.0]
const OPENS := 2

## What you have put on the map yourself, drawn over the terrain, and how far its
## dark outline sticks out past it.
##
## Everything drawn on top of the map got bigger and got an outline when the map
## stopped being flat colour. A three pixel brown square was perfectly findable on flat
## blocks of colour and disappears completely into textured grass - it is the same
## brown. The outline is what makes a mark a mark rather than a speck of terrain,
## whatever it happens to be sitting on.
const MARK := 4.0
const EDGE := 1.0

## You, drawn from the walk sheet rather than as a shape.
##
## It was a cross, and a cross is the honest answer while the map is flat blocks
## of colour: it is the one shape nothing in the world draws. On the ground it is
## a pen mark on a landscape, and it says where you are without saying that the
## thing there is *you*. The caveman himself says both, and there is no new art in
## it: the front row of the sheet he is already drawn with, standing still.
##
## The frame is taken from `Player` rather than written down again, because the
## pass pose was *measured* out of the sheet and a copy of that number here is a
## copy that goes stale the day the sheet is redrawn.
##
## Drawn at three quarters of its size: whole, he stood a head taller than the
## houses round him and twice the height of the villagers beside him, and the
## map is about where he is, not how big. Still a step bigger than everybody
## else (`PERSON`), so the one you look for is the one you find first.
const YOU_SHEET := preload("res://assets/player_walk.png")
const YOU := 0.75

## Measured off the sheet rather than written down: eight frames of walk across,
## one row per heading down. It was written down once, as 26x36, and the map cut
## a sliver of the next frame into him the day the sheet was redrawn wider.
var _you_cell := YOU_SHEET.get_size() / Vector2(Player.WALK_FRAMES, Player.HEADINGS * Player.WALKS)

## The shadow he stands on, and it is not decoration. The sprite is drawn *above*
## the point, because that is where a standing figure goes, so the only thing on
## the map that is actually at your cell is this: a dark smudge under his feet.
const SOLE := Vector2(9.0, 3.0)
## How big somebody else is on the map, next to you. The one thing on the map
## drawn at half its picture, on purpose: a village of full-size people
## would hide the village.
const PERSON := 0.5
const SHADOW := Color(0.07, 0.06, 0.05, 0.55)

const BACK := Color(0.09, 0.08, 0.06, 0.94)
const FRAME := Color(0.72, 0.62, 0.44)
const INK := Color(0.97, 0.94, 0.86)
const FADED := Color(0.97, 0.94, 0.86, 0.55)
const OUTLINE := Color(0.07, 0.06, 0.05)
## A fire on the map is the fire's own picture, burning, never narrower than
## this: at the map's true scale it would be a few pixels of orange.
const FIRE_LEAST := 12.0
const BRIDGE := Color(0.62, 0.45, 0.27)

## The margin round the map inside its panel, and the room left under it for the
## two lines of text.
const PAD := 10.0
const FOOTER := 26.0
## The line over the map that names the mission you are following.
const HEADER := 18.0

## The mission's mark: a ring that breathes round where it is, in the gold the
## inventory and the HUD name missions in, or an arrow at the window's edge
## pointing the way when it is off it. The arrow has a shaft and a barbed head:
## a bare triangle is the same shape as half the map's relief and read as a
## mark, not a way.
const GOAL := Color(0.98, 0.82, 0.36)
const GOAL_RING := 7.0
const GOAL_BREATH := 3.0
const GOAL_ARROW := 7.0

## How fast he breathes on the map, in radians a second. The marker used to blink
## for the same reason the player breathes: with this much detail drawn behind
## it, the only thing that finds itself is the thing that moves. A figure that
## comes and goes reads as a fault, and one that bobs a pixel reads as a man
## standing there, so it is the same trick `Player.breath` plays and the same one
## pixel.
const BOB := 2.1

## What you have not seen. The map is drawn whole, from the world, but you only
## know the parts you have been near: the world is cut into blocks of `FOG`
## cells and `main.gd` keeps one byte per block, set once you have had it on
## screen (`SIGHT` cells either way of you). The rest is under `MIST`, and its
## edge is soft - the blocks are smoothed up to the map's size - so what you
## know fades into what you do not rather than ending in squares.
const FOG := 4
const SIGHT := Vector2i(16, 10)
const MIST := Color(0.09, 0.08, 0.06, 0.93)

var _fog: ImageTexture = null
var _fog_detail: ImageTexture = null
var _level := OPENS
## The cell in the middle of the window.
var _view := Vector2.ZERO
var _you := Vector2i.ZERO
var _buildings := []
var _mission := {}
var _fires := []
var _decks := []
## Who -> the cell they are on (`Village.whereabouts`), and their sheets, loaded
## once, when the map is opened, rather than while it draws.
var _people := {}
## Who of them has something to send you off on (`main.gd`'s `_beckoning`):
## the same mark over them as over their head in the world.
var _beckoning := []
var _sheets := {}
## What has been seen, a byte per `FOG` block (empty: everything): nobody is
## shown under the mist, or the map would give away where people live.
var _seen := PackedByteArray()
var _time := 0.0


func _ready() -> void:
	set_process(false)


## Everything that is yours, handed over when the map is opened. Nothing is kept
## between openings, because `main.gd` is where all of it lives.
func show_world(you: Vector2i, buildings: Array, fires: Array, decks: Array,
		people: Dictionary, seen := PackedByteArray(), mission := {}, beckoning := []) -> void:
	_fog = _mist(seen, MAP.get_size()) if not seen.is_empty() else null
	_fog_detail = _mist(seen, DETAIL_MAP.get_size()) if not seen.is_empty() else null
	_you = you
	_level = OPENS
	_view = Vector2(you) + Vector2(0.5, 0.5)
	_buildings = buildings
	_mission = mission
	_fires = fires
	_decks = decks
	_people = people
	_beckoning = beckoning
	_seen = seen
	for who: int in people:
		if not _sheets.has(who):
			_sheets[who] = Folk.sheet_of(who)
	set_process(true)
	queue_redraw()


func rest() -> void:
	set_process(false)


func _process(delta: float) -> void:
	_time += delta
	# The same speed across the window whatever the zoom, so a key held pans a
	# screenful in the same time close up as far out.
	_view = (_view + Input.get_vector("move_left", "move_right", "move_up",
		"move_down") * PAN / _scale() * delta).clamp(Vector2.ZERO, Vector2(World.SIZE))
	queue_redraw()


## Closer (`by` 1) or further out (-1), keeping the middle of the window where it
## is.
func zoom(by: int) -> void:
	_level = clampi(_level + by, 0, LEVELS.size() - 1)
	queue_redraw()


## How many map pixels a cell is at this zoom.
func _scale() -> float:
	return LEVELS[_level]


## The picture this zoom is drawn from, and how many of its pixels a cell is.
func _source() -> Texture2D:
	return MAP if _scale() < DETAIL else DETAIL_MAP


func _native() -> float:
	return float(ZOOM) / STEP if _scale() < DETAIL else float(DETAIL)


## How much of the window the map fills: all of it, unless the whole world is
## smaller than that.
func _span() -> Vector2:
	return (Vector2(World.SIZE) * _scale()).min(WINDOW)


## Which zoomed pixel is at the window's corner: the view's middle, kept inside
## the world, and on a whole pixel of the picture so it is never resampled.
func _corner() -> Vector2:
	var most := Vector2(World.SIZE) * _scale() - _span()
	var corner := (_view * _scale() - _span() * 0.5).clamp(Vector2.ZERO, most)
	var times := _scale() / _native()
	return (corner / times).round() * times


## Where a cell's middle is, from the window's corner.
func _place(cell: Vector2i) -> Vector2:
	return Vector2(cell) * _scale() + Vector2.ONE * _scale() * 0.5 - _corner()


func _draw() -> void:
	var span := _span()
	var panel := Rect2(((size - span) * 0.5).round()
		- Vector2(PAD, PAD + HEADER), span + Vector2(PAD * 2.0, PAD * 2.0 + FOOTER + HEADER))
	draw_rect(panel, BACK)
	draw_rect(panel, FRAME, false, 1.0)

	var at := panel.position + Vector2(PAD, PAD + HEADER)
	var times := _scale() / _native()
	var region := Rect2(_corner() / times, span / times)
	var detail := _source() == DETAIL_MAP
	draw_texture_rect_region(_source(), Rect2(at, span), region)
	var fog := _fog_detail if detail else _fog
	if fog:
		draw_texture_rect_region(fog, Rect2(at, span), region)

	for deck: Vector2i in _decks:
		_mark(at, deck, BRIDGE)
	for fire: Vector2i in _fires:
		draw_building(self, fire_shot(fire), at - _corner(), _scale(), Rect2(at, span),
			FIRE_LEAST)
	var window := Rect2(at, span)
	var origin := at - _corner()
	for shot: Dictionary in _buildings:
		draw_building(self, shot, origin, _scale(), window)
	for who: int in _people:
		_mark_person(at, who, _people[who])
	_mark_you(at)
	if _mission.has("at"):
		draw_goal(self, origin + to_map(_mission["at"], _scale()), window, _time)

	var font := get_theme_default_font()
	var font_size := get_theme_default_font_size()
	var head := panel.position + Vector2(PAD, PAD + font.get_ascent(font_size))
	if _mission.is_empty():
		draw_string(font, head, "Sin misiones", HORIZONTAL_ALIGNMENT_LEFT, span.x,
			font_size, FADED)
	else:
		draw_string(font, head, "Misión: %s" % _mission["title"],
			HORIZONTAL_ALIGNMENT_LEFT, span.x, font_size, GOAL)
		draw_string(font, head, _mission["step"], HORIZONTAL_ALIGNMENT_RIGHT, span.x,
			font_size, FADED)
	var line := at + Vector2(0.0, span.y + 9.0 + font.get_ascent(font_size))
	draw_string(font, line, "Estoy en %s"
		% World.ZONES[World.zone_at(_you)]["name"],
		HORIZONTAL_ALIGNMENT_LEFT, span.x, font_size, INK)
	draw_string(font, line, "Flechas: mover  Z / X: acercar / alejar  M: cerrar",
		HORIZONTAL_ALIGNMENT_RIGHT, span.x, font_size, FADED)


## How many blocks the world is, a side.
static func blocks() -> Vector2i:
	return (World.SIZE + Vector2i(FOG - 1, FOG - 1)) / FOG


## The mist as a picture the map's size: a pixel per block, clear where seen,
## smoothed up.
static func _mist(seen: PackedByteArray, to: Vector2i) -> ImageTexture:
	var side := blocks()
	var image := Image.create(side.x, side.y, false, Image.FORMAT_RGBA8)
	for y in side.y:
		for x in side.x:
			image.set_pixel(x, y, Color(MIST, 0.0) if seen[y * side.x + x] else MIST)
	image.resize(to.x, to.y, Image.INTERPOLATE_BILINEAR)
	return ImageTexture.create_from_image(image)


func _mark(at: Vector2, cell: Vector2i, tone: Color) -> void:
	var middle := _place(cell)
	if not Rect2(Vector2.ZERO, _span()).has_point(middle):
		return
	var box := Rect2((at + middle - Vector2(MARK, MARK) * 0.5).round(), Vector2(MARK, MARK))
	draw_rect(box.grow(EDGE), OUTLINE)
	draw_rect(box, tone)


## You, standing on the map where you are standing in the world.
##
## The shadow goes down at the true point and the figure above it, which is what
## lets the body be clamped into the panel without lying: walk to the top edge of
## the world and he leans down into the map rather than climbing out over the
## frame, while the smudge under him stays on the cell he is really on.
func _mark_you(at: Vector2) -> void:
	var middle := (at + _place(_you)).round()
	if not Rect2(at, _span()).has_point(middle):
		return
	draw_rect(Rect2(middle - SOLE * YOU * 0.5, SOLE * YOU), SHADOW)

	var frame: int = Player.STANDING
	var cut := Rect2(Vector2(frame, Player.SOUTH) * _you_cell, _you_cell)
	var size := (_you_cell * YOU).round()
	# Whole pixels, always: half a pixel of offset resamples the sprite.
	var box := Vector2(middle.x - size.x * 0.5,
		middle.y - size.y + floor(sin(_time * BOB) + 1.0) - 1.0).round()
	box.y = maxf(box.y, at.y)
	draw_texture_rect_region(YOU_SHEET, Rect2(box, size), cut)


## Somebody else, small: their own sheet's front row, standing, at half size
## with no bob, so the people of the place are on the map without anyone being
## mistaken for you.
func _mark_person(at: Vector2, who: int, cell: Vector2i) -> void:
	var block := cell / FOG
	if not _seen.is_empty() and not _seen[block.y * blocks().x + block.x]:
		return
	var middle := (at + _place(cell)).round()
	if not Rect2(at, _span()).has_point(middle):
		return
	var sheet: Texture2D = _sheets[who]
	var frame := sheet.get_size() / Vector2(Villager.FRAMES, Player.HEADINGS)
	var small := (frame * PERSON).round()
	draw_rect(Rect2(middle - SOLE * 0.25, SOLE * 0.5), SHADOW)
	var box := Vector2(middle.x - small.x * 0.5, middle.y - small.y).round()
	box.y = maxf(box.y, at.y)
	draw_texture_rect_region(sheet, Rect2(box, small),
		Rect2(Vector2(Villager.STANDING, Player.SOUTH) * frame, frame))
	if who in _beckoning:
		# At its own size: a mark shrunk with the person would be a speck.
		var mark := Villager.BECKON.get_size()
		draw_texture(Villager.BECKON, (Vector2(middle.x - mark.x * 0.5,
			maxf(box.y - mark.y - 1.0, at.y))).round())


## Where a point in the world lands on a map `scale` pixels a cell, from the
## world's own corner: a cell is centred on its world position, so half a cell
## in.
static func to_map(world: Vector2, scale: float) -> Vector2:
	return world / Grid.TILE_SIZE.x * scale + Vector2.ONE * scale * 0.5


## Small pictures of buildings, made once per picture and size: shrunk smoothly
## rather than sampled, because a 200-pixel drawing taken down to twenty by
## picking pixels is noise, and smoothed it is still the building.
static var _thumbs := {}


## A building drawn as it stands - its own picture, the stage it is at - at the
## map's scale, `origin` being where the world's corner is on `canvas`, and cut
## to `window`.
##
## `least` is the narrowest it may be, grown from its foot if it would be
## smaller: a fire at true size is a speck on the whole-world map.
static func draw_building(canvas: CanvasItem, shot: Dictionary, origin: Vector2,
		scale: float, window: Rect2, least := 0.0) -> void:
	var rect: Rect2 = shot["rect"]
	var shrink := scale / Grid.TILE_SIZE.x
	var to := Rect2((origin + to_map(rect.position, scale)).round(),
		(rect.size * shrink).round().max(Vector2.ONE))
	if to.size.x < least:
		var foot := Vector2(to.get_center().x, to.end.y)
		to.size = (to.size * least / to.size.x).round()
		to.position = (foot - Vector2(to.size.x * 0.5, to.size.y)).round()
	var shown := to.intersection(window)
	if not shown.has_area():
		return
	var region: Rect2 = shot["region"]
	var key := "%s:%s:%s" % [shot["sheet"].get_rid(), region.position, to.size]
	if not _thumbs.has(key):
		var image: Image = (shot["sheet"] as Texture2D).get_image().get_region(Rect2i(region))
		image.resize(int(to.size.x), int(to.size.y), Image.INTERPOLATE_LANCZOS)
		_thumbs[key] = ImageTexture.create_from_image(image)
	canvas.draw_texture_rect_region(_thumbs[key], shown,
		Rect2(shown.position - to.position, shown.size))


## Where the mission is: a breathing ring round `at` if it is inside `window`,
## otherwise an arrow on the window's edge pointing at it.
static func draw_goal(canvas: CanvasItem, at: Vector2, window: Rect2, time: float) -> void:
	var breath := GOAL_BREATH * (0.5 + 0.5 * sin(time * 4.0))
	if window.grow(-2.0).has_point(at):
		canvas.draw_arc(at.round(), GOAL_RING + breath, 0.0, TAU, 24, OUTLINE, 3.0)
		canvas.draw_arc(at.round(), GOAL_RING + breath, 0.0, TAU, 24, GOAL, 1.5)
		return
	var middle := window.get_center()
	var toward := (at - middle).normalized()
	var half := window.size * 0.5 - Vector2.ONE * (GOAL_ARROW + 3.0)
	var reach := minf(half.x / maxf(absf(toward.x), 0.001), half.y / maxf(absf(toward.y), 0.001))
	var tip := middle + toward * (reach + breath * 0.5)
	var across := toward.orthogonal() * GOAL_ARROW
	var at_back := func(back: float, wide: float) -> Vector2:
		return tip - toward * GOAL_ARROW * back + across * wide
	var arrow := PackedVector2Array([tip, at_back.call(1.4, 1.0), at_back.call(1.0, 0.35),
		at_back.call(2.6, 0.35), at_back.call(2.6, -0.35), at_back.call(1.0, -0.35),
		at_back.call(1.4, -1.0)])
	# The outline is the arrow grown a pixel, not a thick line round it: a line
	# spikes out at the barbs' sharp corners.
	for rim in Geometry2D.offset_polygon(arrow, 1.0, Geometry2D.JOIN_ROUND):
		canvas.draw_colored_polygon(rim, OUTLINE)
	canvas.draw_colored_polygon(arrow, GOAL)


## A fire as a picture for `draw_building`: its burning frame, standing where
## `Campfire` stands it on its cell.
static func fire_shot(cell: Vector2i) -> Dictionary:
	var size := Campfire.SHEET.get_size() / Vector2(Campfire.FRAMES, Campfire.ROWS)
	return {"sheet": Campfire.SHEET,
		"region": Rect2(Vector2(0, Campfire.BURNING) * size, size),
		"rect": Rect2(Grid.cell_to_world(cell) + Vector2(-size.x * 0.5, -Campfire.BASE), size)}
