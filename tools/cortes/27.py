# 27 - Puentes: tablones sobre el agua, tendidos desde la orilla con B.
CUTS = {
    "scripts/bridge.gd": [gone()],
    "scripts/streamer.gd": [
        drop("var decked"),
        cut("inside and not decked.call(cell) and not World.walkable(cell)",
            "inside and not World.walkable(cell)"),
        cut("if not decked.call(cell) and World.has_shoal(cell):",
            "if World.has_shoal(cell):"),
    ],
    "scripts/main.gd": [
        drop("var _bridges", "var _decks", "func _lay_bridge", "func _place_bridge",
             "func _pay_for"),
        lines("_streamer.decked = "),
        cut("if not _decks.has(cell + step) and World.has_shoal(cell + step):",
            "if World.has_shoal(cell + step):"),
        cut('''		if not _decks.has(cell + step) and World.has_shoal(cell + step) \\
				and step.length_squared() < near:''',
            '''		if World.has_shoal(cell + step) and step.length_squared() < near:'''),
        cut('''## A footprint where someone has just put a foot down, unless it is on planks.
func _footprint(walker: Node2D) -> void:
	if not _decks.has(Grid.world_to_cell(walker.position)):
		_tracks.press(walker)''', '''## A footprint where someone has just put a foot down.
func _footprint(walker: Node2D) -> void:
	_tracks.press(walker)'''),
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
        cut('''## Puts up the next stage of the shelter, founding one under your feet if there is
## not one yet - or lays a bridge, if you are standing on a bank with water in
## front of you. One key, because they are the same intention: make this place
## somewhere you can be.''', '''## Puts up the next stage of whichever building you are at.'''),
        cut('''func _on_build_requested() -> void:
	var cell := _player_cell()

''', "func _on_build_requested() -> void:\n"),
        cut('''
	# The bank goes first. A house on the water's edge was never going to happen,
	# and a bridge from anywhere else cannot, so there is nothing to be ambiguous
	# about.
	if not site and _lay_bridge(cell):
		return'''),
    ],
}
