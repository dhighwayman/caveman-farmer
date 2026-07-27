extends Node2D

## Outlines the tile the player is currently standing on.

const COLOR := Color(1.0, 1.0, 1.0, 0.45)


func _draw() -> void:
	var half := Grid.TILE_SIZE * 0.5
	draw_rect(Rect2(-half, Grid.TILE_SIZE), COLOR, false, 1.0)
