extends Node2D

## A planted crop that walks through the three frames of crop.png.

const SECONDS_PER_STAGE := 6.0
const LAST_STAGE := 2

@onready var _sprite: Sprite2D = $Sprite2D

var _elapsed := 0.0


func _process(delta: float) -> void:
	if _sprite.frame >= LAST_STAGE:
		set_process(false)
		return

	_elapsed += delta
	if _elapsed >= SECONDS_PER_STAGE:
		_elapsed = 0.0
		_sprite.frame += 1
