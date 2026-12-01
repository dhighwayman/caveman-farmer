# 07 - Lo que crece: árboles, rocas, arbustos y troncos caídos, sembrados por el
# mundo según la zona, traídos alrededor de él y apartados cuando se aleja; los
# troncos le cortan el paso y lo que tiene delante se vuelve transparente.
CUTS = {
    "scripts/harvestable.gd": [gone()],
    "scenes/prop.tscn": [gone()],
    "scripts/puff.gd": [gone()],
    "scripts/world.gd": [
        regex(r'"finds": \{[^}]*\},(?:\n\t\t| )', "", 16),
        cut('''## you cannot fell.
## `finds` is what is scattered there, as percentages of its cells, in
## exactly the shape the old field's `SCATTER` had - a zone *is* a scatter, which
## is why "the forest is where the trees are" needed no new machinery.
## The forest's trees were halved when they were redrawn at PixelLab's size: at 24
## in a hundred, trees three cells across closed over the path, and over you.
## Then everything was halved again, every zone, keeping the proportions between
## them: a screen with something on every other step is a screen you pick your way
## through rather than look across, and what you find is worth more for being
## found. The deep forest is the exception, because its trees are not finds - you
## cannot walk in there - but the wall that says where the map ends.
''', '''## you cannot fell.
'''),
        drop("func prop_at", "func prop_offset"),
    ],
    "scripts/streamer.gd": [
        drop("const PropScene", "var props", "var trunks", "var kind_at", "var taken",
             "func _add_trunk", "func _add_prop"),
        cut('''## Lets go of what has left the square and brings in what has come into it, in
## one pass: walls a row of runs at a time, and in the same row every prop.
func stream(live: Rect2i) -> void:
	for cell: Vector2i in props.keys():
		if not live.has_point(cell):
			props[cell].queue_free()
			props.erase(cell)
	for old in walls.get_children():
		walls.remove_child(old)
		old.free()
	trunks.clear()
''', '''## Lets go of the old walls and builds the square's, a row of runs at a time.
func stream(live: Rect2i) -> void:
	for old in walls.get_children():
		walls.remove_child(old)
		old.free()
'''),
        cut('''			if not inside:
				continue
			if not props.has(cell) and not taken.call(cell):
				var kind: int = kind_at.call(cell)
				if kind != Harvestable.GONE:
					_add_prop(cell, kind)

	for cell: Vector2i in props:
		_add_trunk(cell)
	entities.move_child(player, -1)''', '''	entities.move_child(player, -1)'''),
    ],
    "scripts/main.gd": [
        drop("var _veiled", "func _see_through", "func _stand_in_front"),
        lines("	_stand_in_front()", "	_streamer.kind_at = World.prop_at", "	_see_through(cell)"),
        cut('''	_streamer.taken = func(_cell: Vector2i) -> bool:
		return false
'''),
    ],
}
