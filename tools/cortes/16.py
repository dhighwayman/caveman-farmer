# 16 - La puerta y la habitación: una casa terminada tiene dentro una
# habitación de verdad, con su hogar, que se enciende con leña.
CUTS = {
    "scripts/interior.gd": [gone()],
    "scripts/thought.gd": [
        cut('''
	&"casa_hecha": {"says": "Esto ya sí que es una casa. Ahora podré descansar dentro.",
		"draws": [&"house"]},
	&"dentro": {"says": "Aquí dentro estoy a cubierto. Si enciendo el hogar {gather}, podré descansar.",
		"draws": [&"fire", &"plus", &"house", &"arrow", &"sleep"]},
	&"hogar": {"says": "Con un poco de madera enciendo el fuego {gather}.",
		"draws": [&"wood", &"arrow", &"fire"]},
	&"dormir_casa": {"says": "Durmiendo {gather} junto al fuego, bajo mi techo, recupero todas las fuerzas.",
		"draws": [&"house", &"plus", &"sleep", &"arrow", &"full"]},'''),
    ],
    "scripts/house.gd": [
        drop("const DOOR", "const OUTSIDE", "func at_door"),
        cut('''## `door` the way in (an empty rect for none) and `inside` the room;
## `chimney` where smoke comes out, or nowhere. `OUTSIDE` is where he comes out.''',
            '''## `inside` the room; `chimney` where smoke comes out, or nowhere.'''),
        cut(''' "door": DOOR,''', ""),
    ],
    "scripts/main.gd": [
        drop("var _rooms", "var _room", "var _inside_of", "var _indoors", "var _crossing",
             "func _go_in", "func _go_out", "func _frame_camera", "func _light_hearth",
             "const RELIGHT", "func _pay", "const FIRE_ENERGY",
             "func _intent_indoors"),
        cut('''	# Under the entities, so he is drawn over the floor.
	_rooms = Interior.build_all()
	for kind: int in _rooms:
		add_child(_rooms[kind])
		move_child(_rooms[kind], _entities.get_index())
'''),
        cut('''	if _crossing:
		return
	if _indoors:
		if _room.leaving(_player.position):
			_go_out()
			return
		_room.ask(_room.near_hearth(_player.position), RELIGHT)
		# At his own hearth for the first time: what lighting it is for, and,
		# once it burns, what it lets him do.
		if _room.kind == House.HOME and _room.at_hearth(_player.position):
			_thought.think(&"dormir_casa" if _room.lit else &"hogar")
		return
	if not _building:
		for building: House in _all:
			if building.at_door(_player.position):
				_go_in(building)
				return
'''),
        cut('''func _on_stepped() -> void:
	if _indoors:
		_sound.play(&"paso_piedra")
		return
''', '''func _on_stepped() -> void:
'''),
        cut('''	if _indoors:
		return _intent_indoors()
'''),
        cut('''	# Indoors the fire is the hearth, which whoever sent him to bed has
	# already seen burning; the room with the roof over it is the whole of a
	# night's sleep.
	var fire: Campfire = null if _indoors else _fire_near(_player_cell())
	if not fire and not _indoors:''', '''	var fire := _fire_near(_player_cell())
	if not fire:'''),
        cut('''
	if site == _house and site.finished():
		_thought.think(&"casa_hecha")'''),
        cut('''	# The hearth burns through the night and is ash by morning.
	_rooms[House.HOME].lit = false
'''),
    ],
}
