# 15 - Fuego y sueño: la hoguera del claro, dormir junto al fuego o bajo techo,
# y la pantalla que se funde a negro.
CUTS = {
    "scripts/campfire.gd": [gone()],
    "scripts/night_light.gd": [gone()],
    "scripts/speech.gd": [
        cut('''
	# Already undoing the night's tint; a fire's light on top would burn it white.
	light_mask = 0'''),
    ],
    "scripts/thought.gd": [
        drop("func learn"),
        cut('''
	&"cansado": {"says": "Estoy agotado. Tengo que dormir {gather} junto a una hoguera: la del pueblo siempre arde.",
		"draws": [&"tired", &"arrow", &"fire", &"plus", &"sleep"]},
	&"junto_al_fuego": {"draws": [&"fire", &"plus", &"sleep", &"arrow", &"full"],
		"text": "Durmiendo junto al fuego las recupero todas."},'''),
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
        cut('''	# A faint light of his own, for the night: see `NightLight`.
	_player.add_child(NightLight.aura())
'''),
        drop("const FIRE_ASKS",
             "const FIRE_REACH", "var _left_fire", "var _fires", "var _resting",
             "func _place_fire", "func _fire_near", "func _sleep", "func _around"),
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
        cut('''	# A burning fire, the first time you come back to one, says over itself what
	# a night beside it is worth - the fire's to explain, not his to think.
	var beside: Campfire = null
	for fire: Campfire in _fires.values():
		if fire.position.distance_to(_player.position) < FIRE_ASKS:
			beside = fire
	if not beside:
		_left_fire = true
	elif _left_fire:
		var line: Array = _thought.learn(&"junto_al_fuego")
		if not line.is_empty():
			beside.say(line)
'''),
        cut('''	# Nothing to work, so where you are and what is in your hands decide what
	# the key means. One key for all of it, because what he can do is always
	# plain from where he is.
	# Beside a burning fire, you lie down to sleep.
	if _fire_near(cell):
		return ["Dormir", _sleep]
'''),
        cut('''	_player.tired = _tired()
	# The one place energy leaves is the one place that can notice you are spent.
	if _tired():
		_thought.think(&"cansado")''', '''	_player.tired = _tired()'''),
    ],
}
