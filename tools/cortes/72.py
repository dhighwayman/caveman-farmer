# 72 - Las flores se apartan: cada pisada, suya o de un vecino, inclina las
# flores que tiene cerca hacia donde va quien pasa, y vuelven con un vaivén.

CUTS = {
    "scripts/ground.gd": [
        drop("var _brushed", "var _strides", "const BRUSH_REACH", "const BRUSH_FOR",
             "const BRUSH_LEAN", "const BRUSH_SWINGS", "func brush", "func _sway_back"),
        cut("\t_breeze(delta)\n\t_sway_back(delta)\n", "\t_breeze(delta)\n"),
    ],
    "scripts/main.gd": [
        cut('''## A footprint where someone has just put a foot down, unless it is on planks,
## and the flowers round it pushed aside.
func _footprint(walker: Node2D) -> void:
	_ground.brush(walker, walker.position)
''', '''## A footprint where someone has just put a foot down, unless it is on planks.
func _footprint(walker: Node2D) -> void:
'''),
    ],
}
