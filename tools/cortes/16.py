# 16 - La puerta y la habitación: una casa terminada tiene dentro una
# habitación de verdad, con su hogar, que se enciende con leña.
CUTS = {
    "scripts/campfire.gd": [drop("const ASK_ABOVE")],
    "scripts/interior.gd": [gone()],
    "scripts/thought.gd": [
        cut('''
	&"bajo_techo": {"draws": [&"house", &"plus", &"sleep", &"arrow", &"full"],
		"text": "Durmiendo bajo mi techo las recupero todas."},'''),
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
             "func _act_indoors"),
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
		return
	if not _building:
		for building: House in _all:
			if building.at_door(_player.position):
				_go_in(building)
				return
'''),
        cut('''	if event.is_action_pressed("build"):
		if not _indoors:
			_on_build_requested()''', '''	if event.is_action_pressed("build"):
		_on_build_requested()'''),
        cut('''	if event.is_action_pressed("rest"):
		if not _indoors or _room.kind == House.HOME:
			_on_rest_requested()''', '''	if event.is_action_pressed("rest"):
		_on_rest_requested()'''),
        cut('''func _on_stepped() -> void:
	if _indoors:
		_sound.play(&"paso_piedra")
		return
''', '''func _on_stepped() -> void:
'''),
        cut('''func _on_gather_requested() -> void:
	if _indoors:
		_act_indoors()
		return
''', '''func _on_gather_requested() -> void:
'''),
        cut('''	# Indoors needs no fire: it is the room with the roof over it, and the
	# whole of a night's sleep.
	var fire: Campfire = null if _indoors else _fire_near(_player_cell())
	if not fire and not _indoors:''', '''	var fire := _fire_near(_player_cell())
	if not fire:'''),
        cut("	var indoors := _indoors or (_house.finished() and _house.inside(_player.position))",
            "	var indoors := _house.finished() and _house.inside(_player.position)"),
        cut('''	# The hearth burns through the night and is ash by morning.
	_rooms[House.HOME].lit = false
'''),
    ],
}
