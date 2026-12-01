# 28 - El mapa: el mundo dibujado desde el mundo, con relieve, detalle y niebla.
CUTS = {
    "scripts/chart.gd": [gone()],
    "scripts/map_screen.gd": [gone()],
    "scenes/map_screen.tscn": [gone()],
    "scenes/main.tscn": [node("MapScreen"), ext("11_map")],
    "scripts/main.gd": [
        drop("var _map", "var _seen_map", "func _look_around"),
        cut('''	if cell != _cell:
		_look_around(cell)
'''),
        cut('''	if event.is_action_pressed("map") and not _indoors:
		# Everything the map shows belongs to this file, so it is handed over
		# rather than looked up: the screen keeps nothing between openings.
		_map.open(_player_cell(),
			_all.reduce(func(cells: Array, b: House) -> Array:
				return cells + House.footprint(b.origin), []),
			_fires.keys(), _decks.keys(), _seen_map)
		get_viewport().set_input_as_handled()
		return
'''),
    ],
    "scripts/world.gd": [
        regex(r' "chart": Color\([^)]*\),$', "", 16),
        cut('''##
## `chart` is the one pixel it gets on the map, and it is a column rather than a
## palette somewhere in `chart.gd` for the reason every other column is here: a
## zone you add is a row, and a zone that exists but has no colour on the map is a
## hole in it.
'''),
    ],
}
