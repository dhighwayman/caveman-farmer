class_name Minimap
extends Control

## The corner of the screen with the map round him in it: where you are among
## the buildings you are putting up, and which way the mission is.
##
## It is the map screen's picture (`Chart.MAP`), at a whole multiple of its
## own size so no pixel is resampled, centred on him and kept inside the world.
## What is on it it asks for as it draws, through Callables `main.gd` hands the
## HUD - where he is, the buildings as they stand, the mission being followed -
## the same way the villagers ask whether they can stand somewhere, so there is
## nothing here to keep in step. The fog is the one thing handed over, when it
## changes: building it is the dear part.

## Map pixels a cell: `Chart.MAP` is 1.5, so this is it doubled.
const SCALE := 3.0
## The window, in screen pixels.
const SIDE := Vector2(150.0, 100.0)

## You: a dot, light, ringed dark, so it reads on grass and on sand alike.
const YOU := 2.5
const YOU_TONE := Color(0.98, 0.95, 0.86)

var you := Callable()
var buildings := Callable()
var fires := Callable()
var mission := Callable()
var _fog: ImageTexture = null
var _time := 0.0


func _ready() -> void:
	custom_minimum_size = SIDE
	clip_contents = true


## The blocks seen so far, as the map screen's mist, smoothed up to the
## picture's size.
func seen(blocks: PackedByteArray) -> void:
	_fog = Chart._mist(blocks, Chart.MAP.get_size()) if not blocks.is_empty() else null


func _process(delta: float) -> void:
	_time += delta
	if visible and you.is_valid():
		queue_redraw()


func _draw() -> void:
	if not you.is_valid():
		return
	var native := float(Chart.ZOOM) / Chart.STEP
	var times := SCALE / native
	var here: Vector2 = Chart.to_map(you.call(), SCALE)
	var most := Vector2(World.SIZE) * SCALE - SIDE
	var corner := ((here - SIDE * 0.5).clamp(Vector2.ZERO, most) / times).round() * times
	var window := Rect2(Vector2.ZERO, SIDE)
	var region := Rect2(corner / times, SIDE / times)
	draw_texture_rect_region(Chart.MAP, window, region)
	if _fog:
		draw_texture_rect_region(_fog, window, region)
	var origin := -corner
	for shot: Dictionary in buildings.call():
		Chart.draw_building(self, shot, origin, SCALE, window)
	for cell: Vector2i in fires.call():
		Chart.draw_building(self, Chart.fire_shot(cell), origin, SCALE, window, Chart.FIRE_LEAST)
	var goal: Dictionary = mission.call()
	if goal.has("at"):
		Chart.draw_goal(self, origin + Chart.to_map(goal["at"], SCALE), window, _time)
	var dot := (origin + here).round()
	draw_circle(dot, YOU + 1.0, Chart.OUTLINE)
	draw_circle(dot, YOU, YOU_TONE)
