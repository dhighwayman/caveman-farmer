# 15 - Fuego y sueño: la hoguera del claro, dormir junto al fuego o bajo techo,
# y la pantalla que se funde a negro.
CUTS = {
    "scripts/campfire.gd": [gone()],
    "scripts/thought.gd": [
        cut('''
	&"cansado": {"draws": [&"tired", &"arrow", &"fire"],
		"text": "No me tengo en pie. Me hace falta una hoguera."},
	&"junto_al_fuego": {"draws": [&"fire", &"plus", &"sleep", &"arrow", &"energy"],
		"text": "Durmiendo junto al fuego recupero fuerzas."},'''),
    ],
    "scripts/hud.gd": [drop("const BLINK", "var _fade", "func blink")],
    "scenes/hud.tscn": [node("Fade")],
    "scripts/streamer.gd": [
        drop("var fires", "func add_fire_wall"),
        cut('''## Whether a cell has something of yours on it that no prop can share: a fire,
## a building.''', '''## Whether a cell has something of yours on it that no prop can share: a
## building.'''),
        cut('''	# Fires too, lit or cold: a ring of stones is something you walk round.
	for fire: Campfire in fires.call():
		if live.has_point(fire.cell):
			add_fire_wall(fire)
'''),
    ],
    "scripts/main.gd": [
        drop("const FIRE_ASKS", "const ROUGH_SLEEP",
             "const FIRE_REACH", "var _left_fire", "var _fires", "var _resting",
             "func _place_fire", "func _fire_near", "func _on_rest_requested", "func _around"),
        cut('''	# The hearth is there before anything else, saved game or not: it is part of
	# the place, not something you made. So is the plot the house goes on, staked
	# out and waiting: a house with nothing built is that.
	_place_fire(World.HEARTH)
	_found_house(World.PLOT)''', '''	# The plot the house goes on is there before anything else, saved game or
	# not, staked out and waiting: a house with nothing built is that.
	_found_house(World.PLOT)'''),
        cut('''		return _fires.has(cell) or _covered(cell)''', '''		return _covered(cell)'''),
        cut('''		return not (_worked.has(cell) or _fires.has(cell) or _covered(cell))''',
            '''		return not (_worked.has(cell) or _covered(cell))'''),
        lines("	_streamer.fires = func() -> Array: return _fires.values()"),
        cut('''	# A burning fire, the first time you come back to one, is where a night's
	# sleep gives you your strength back.
	var by_fire := false
	for fire: Campfire in _fires.values():
		by_fire = by_fire or fire.position.distance_to(_player.position) < FIRE_ASKS
	if not by_fire:
		_left_fire = true
	elif _left_fire:
		_thought.think(&"junto_al_fuego")
'''),
        cut('''	if event.is_action_pressed("rest"):
		_on_rest_requested()
		get_viewport().set_input_as_handled()
		return
'''),
        cut('''	_player.tired = _tired()
	# The one place energy leaves is the one place that can notice you are spent.
	if _tired():
		_thought.think(&"cansado")''', '''	_player.tired = _tired()'''),
    ],
}
