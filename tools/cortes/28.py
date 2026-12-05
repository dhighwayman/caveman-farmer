# 28 - El mapa: el mundo dibujado desde el mundo, con relieve, detalle y niebla.
CUTS = {
    "scripts/village.gd": [drop("func whereabouts")],
    "scripts/villager.gd": [drop("const FRAMES")],
    "scripts/chart.gd": [gone()],
    "scripts/minimap.gd": [gone()],
    "scenes/hud.tscn": [node("Mini"), ext("14_mini")],
    "scripts/hud.gd": [
        lines("@onready var _minimap: Minimap = $Mini/Map"),
        drop("func watch_map", "func map_seen", "func show_minimap"),
    ],
    "scripts/house.gd": [drop("func snapshot")],
    "scripts/thought.gd": [
        cut('''
	&"mapa": {"says": "Me estoy alejando mucho. Miraré el mapa {map} para no perderme.",
		"draws": [preload("res://assets/ui/icon_map.png")]},'''),
    ],
    "scripts/map_screen.gd": [gone()],
    "scenes/map_screen.tscn": [gone()],
    "scenes/main.tscn": [node("MapScreen"), ext("11_map")],
    "scripts/main.gd": [
        drop("var _map", "var _seen_map", "func _look_around", "func _snapshots", "const FAR"),
        regex(r"\t# The corner map asks.*?_tracked_mission\(_missions\(\)\)\)\n", "", 1),
        lines("	_hud.show_minimap(false)", "	_hud.show_minimap(true)"),
        cut('''	# The first time he is a long way from home, the map.
	if Vector2(cell - World.START).length() > FAR and _thought.think(&"mapa"):
		return
'''),
        cut('''	if cell != _cell:
		_look_around(cell)
'''),
        cut('''	if event.is_action_pressed("map") and not _indoors:
		# Everything the map shows belongs to this file, so it is handed over
		# rather than looked up: the screen keeps nothing between openings.
		_map.open(_player_cell(), _snapshots(), _fires.keys(), _decks.keys(),
			_village.whereabouts(), _seen_map, _tracked_mission(_missions()))
		get_viewport().set_input_as_handled()
		return
'''),
    ],
    "scripts/world.gd": [
    ],
}
