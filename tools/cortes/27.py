# 27 - Puentes: tablones sobre el agua, tendidos desde la orilla con la tecla de acción.
CUTS = {
    "scripts/bridge.gd": [gone()],
    "scripts/streamer.gd": [
        drop("var decked"),
        cut("inside and not decked.call(cell) and not World.walkable(cell)",
            "inside and not World.walkable(cell)"),
        cut("if not decked.call(cell) and World.has_shoal(cell, moved.call()):",
            "if World.has_shoal(cell, moved.call()):"),
        cut("if World.watery(cell) and not decked.call(cell) and World.has_shoal(cell, fished):",
            "if World.watery(cell) and World.has_shoal(cell, fished):"),
    ],
    "scripts/main.gd": [
        drop("var _bridges", "var _decks", "func _bridge_from", "func _lay_bridge",
             "func _place_bridge", "func _pay_for"),
        lines("_streamer.decked = "),
        cut("if not _decks.has(cell + step) and World.has_shoal(cell + step, _fished):",
            "if World.has_shoal(cell + step, _fished):"),
        cut('''		if not _decks.has(cell + step) and World.has_shoal(cell + step, _fished) \\
				and step.length_squared() < near:''',
            '''		if World.has_shoal(cell + step, _fished) and step.length_squared() < near:'''),
        cut('''		if maxi(absi(step.x), absi(step.y)) < FISH_MOVE.x or not World.on_shoal_line(cell) \\
				or _decks.has(cell):''',
            '''		if maxi(absi(step.x), absi(step.y)) < FISH_MOVE.x or not World.on_shoal_line(cell):'''),
        cut('''## A footprint where someone has just put a foot down, unless it is on planks.
func _footprint(walker: Node2D) -> void:
	var cell := Grid.world_to_cell(walker.position)
	if not _decks.has(cell):
		_tracks.press(walker, World.print_of(cell))''', '''## A footprint where someone has just put a foot down.
func _footprint(walker: Node2D) -> void:
	_tracks.press(walker, World.print_of(Grid.world_to_cell(walker.position)))'''),
        cut('''## Whether your feet can be somewhere. `World` says what the ground is; this adds
## the one thing the ground does not know about, which is the planks you have laid
## over it.
func _walkable(cell: Vector2i) -> bool:
	if _decks.has(cell):
		return true
	if not World.walkable(cell):''', '''## Whether your feet can be somewhere. `World` says what the ground is; this adds
## what you put on it.
func _walkable(cell: Vector2i) -> bool:
	if not World.walkable(cell):'''),
        cut('''	# On a bank, it lays a bridge.
	if not _bridge_from(cell).is_empty():
		return ["Puente", _lay_bridge.bind(cell)]
'''),
    ],
}
