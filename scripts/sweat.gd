class_name Sweat
extends Node2D

## A drop of sweat flicked off his brow: up and out to one `side`, then down,
## fading. The strain animation has him bent double and wiping his forehead, and
## at 48 pixels that reads as tired as easily as overloaded; the drops are what
## say he is working too hard. Drawn rather than drawn by PixelLab because they
## have to leave him, and a sprite's frames cannot.

const COLOR := Color(0.72, 0.88, 1.0)
const OUTLINE := Color(0.20, 0.30, 0.45)
const LIFE := 0.7
## How fast it leaves, in pixels a second, and how hard it falls.
const FLING := Vector2(28.0, -46.0)
const FALL := 150.0

## Which way it flies: -1 left, 1 right. Set before adding it.
var side := 1.0
## How long it waits before it appears, so a few drops come one after another.
var delay := 0.0

var _age := 0.0


func _ready() -> void:
	z_as_relative = false
	z_index = 90
	visible = delay <= 0.0


func _process(delta: float) -> void:
	if delay > 0.0:
		delay -= delta
		visible = delay <= 0.0
		return
	_age += delta
	if _age >= LIFE:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	if delay > 0.0:
		return
	var at := Vector2(FLING.x * side * _age, FLING.y * _age + FALL * 0.5 * _age * _age)
	var alpha := 1.0 - _age / LIFE
	at = at.round()
	# A teardrop three pixels wide: a point on top, round underneath.
	draw_rect(Rect2(at + Vector2(-1, -2), Vector2(3, 4)), Color(OUTLINE, alpha))
	draw_rect(Rect2(at + Vector2(0, -3), Vector2(1, 1)), Color(OUTLINE, alpha))
	draw_rect(Rect2(at + Vector2(0, -1), Vector2(1, 2)), Color(COLOR, alpha))
