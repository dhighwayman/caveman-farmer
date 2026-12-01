# 27 - Puentes: tablones sobre el agua, tendidos desde la orilla con la tecla de acción.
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
        cut('''		# Nothing to work underfoot, so where you are and what is in your hands
		# decide what that key means: beside a burning fire you lie down to
		# sleep, the rod casts a line, the hoguera goes in the ground, an open
		# furrow takes a seed, the hoe breaks new ground, and on a bank with
		# nothing else to do it lays a bridge. One key for all of it, because
		# what he can do is always plain from where he is.
		if _fire_near(cell):
			_sleep()
		elif _bag.held == Toolkit.FIRE:
			_light_fire(cell)
		elif _bag.held == Toolkit.ROD and _water_near(cell):
			_cast(cell)
		elif _tilled.has(cell) and not _crops.has(cell):
			_sow(cell)
		elif _bag.held == Toolkit.HOE:
			_till(cell)
		else:
			_lay_bridge(cell)
		return''', '''		# Nothing to work underfoot, so where you are and what is in your hands
		# decide what that key means: beside a burning fire you lie down to
		# sleep, the rod casts a line, the hoguera goes in the ground, an open
		# furrow takes a seed and the hoe breaks new ground. One key for all of
		# it, because what he can do is always plain from where he is.
		if _fire_near(cell):
			_sleep()
		elif _bag.held == Toolkit.FIRE:
			_light_fire(cell)
		elif _bag.held == Toolkit.ROD and _water_near(cell):
			_cast(cell)
		elif _tilled.has(cell) and not _crops.has(cell):
			_sow(cell)
		elif _bag.held == Toolkit.HOE:
			_till(cell)
		return'''),
    ],
}
