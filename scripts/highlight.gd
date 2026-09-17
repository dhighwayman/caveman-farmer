extends Node2D

## Outlines the tile you are standing on, for the one case where the tile is what
## you are about to change.
##
## It used to do this always, which is honest - the active cell *is* the tile under
## your feet - and answers the wrong question. You know where your feet are; what
## you want to know is whether `E` is about to fell that tree or do nothing, and a
## box on the ground looks identical either way.
##
## So the box is now only for sowing, where the cell really is the target, and
## anything you could work lights up instead: `main.gd` asks the thing itself to
## brighten (`Harvestable.highlight`, `Crop.highlight`).
##
## A tint rather than a traced outline, and that is worth explaining because the
## outline was tried first. The trick for one is to draw the sprite again, a pixel
## out in each direction, in a flat colour, behind the real one - and `modulate`
## **multiplies**, so a displaced copy of a dark trunk is still a dark trunk. A
## flat silhouette needs either a shader or a second, flattened copy of every
## sheet, and neither is worth it here: this game has no shaders, and a warm
## brightening reads instantly at this size.

const CELL := Color(1.0, 1.0, 1.0, 0.45)


func _draw() -> void:
	var half := Grid.TILE_SIZE * 0.5
	draw_rect(Rect2(-half, Grid.TILE_SIZE), CELL, false, 1.0)
