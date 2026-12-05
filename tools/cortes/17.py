# 17 - La primera mañana: la cinemática pintada, que se funde con el juego en
# la hoguera, y él levantándose del suelo.
CUTS = {
    "scripts/intro.gd": [gone()],
    "scripts/main.gd": [
        drop("const OPENING_OUT", "var _handing", "var _showing", "var _hearth_due",
             "const SHOW_GO", "const SHOW_HOLD", "const SHOW_BACK", "const HEARTH_LEAD",
             "const PLOT_ZOOM", "func _show_site", "func _show_place", "func _show_hearth"),
        cut('''		var shown := building == _showing
		# What a building still wants is always up over it, from wherever it can
		# be seen: a list you had to walk back to read was a list you forgot.
		# Only the one going up says nothing, because it has everything.
		building.ask(shown or not (_building and building == _site))
		# The plot nobody has started on pulses while you carry something for it,
		# and while the camera has gone over to show it to you.
		building.beckon(shown or building.next_stage() == 0 and building.given.is_empty()''',
            '''		# What a building still wants is always up over it, from wherever it can
		# be seen: a list you had to walk back to read was a list you forgot.
		# Only the one going up says nothing, because it has everything.
		building.ask(not (_building and building == _site))
		# The plot nobody has started on pulses while you carry something for it.
		building.beckon(building.next_stage() == 0 and building.given.is_empty()'''),
        cut('''	if _hearth_due and not (_building or _handing or _resting or _player.walking_to()):
		_hearth_due = false
		if _thought.think(&"cansado"):
			_show_hearth()
'''),
        cut('''	# The one place energy leaves is the one place that can notice you are spent.
	# Only noted here: tiredness lands mid-swing or mid-building, and the walk
	# to the hearth waits until he is his own again (`_process`).
	if _tired():
		_hearth_due = true''', '''	# The one place energy leaves is the one place that can notice you are spent.
	if _tired():
		_thought.think(&"cansado")'''),
        cut('''## The first morning: the opening shot, then he is asleep beside the hearth and
## gets up. Waking is the same nine frames as lying down to sleep, played
## backwards, so it costs no art and he gets up the way he lies down; its `lead`
## keeps him lying there through the dissolve.
##
## The game is paused while the painting plays - the clock, the HUD, him - and
## starts again the moment it begins to dissolve. The camera starts where the
## painting left off, its fire the same size (`Intro.handover_zoom`) in the same
## spot (`Intro.landing`, reached with the camera's `offset`), holds still for the
## dissolve and then pulls back and re-centres on him.
func _wake() -> void:
	_player.face(Vector2.RIGHT)
	var intro := Intro.new()
	add_child(intro)
	get_tree().paused = true
	await intro.revealing
	get_tree().paused = false
	_player.act(Player.WAKE)
	var camera: Camera2D = _player.get_node("Camera2D")
	var zoom := intro.handover_zoom()
	var fire := Grid.cell_to_world(World.HEARTH) + Campfire.RING - _player.position
	camera.zoom = Vector2.ONE * zoom
	camera.offset = fire - intro.landing() / zoom
	camera.reset_smoothing()
	var tween := create_tween().set_parallel()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(camera, "zoom", Vector2.ONE, OPENING_OUT).set_delay(Intro.REVEAL)
	tween.tween_property(camera, "offset", Vector2.ZERO, OPENING_OUT).set_delay(Intro.REVEAL)
	await tween.finished
	# Then the first thing there is to do: the camera goes in on the empty plot,
	# and on the way back he says what it wants.
	_show_site(_house, PLOT_ZOOM, &"casa")''',
            '''## The first morning: he is beside the hearth, looking at it.
func _wake() -> void:
	_player.face(Vector2.RIGHT)'''),
    ],
    "scripts/thought.gd": [
        cut('''
	&"casa": {"says": "Necesito materiales para hacerme una casa.",
		"draws": [&"wood", &"plus", &"stone", &"arrow", &"house"]},'''),
    ],
    "scripts/player.gd": [
        drop("var still"),
        cut('''	).normalized()
	if still:
		input = Vector2.ZERO
''', '''	).normalized()
'''),
        cut("	if walking_to() or still:", "	if walking_to():"),
        cut('''## log does when he cannot carry another. Waking is last, and is the sleeping
## played backwards, so it is the one with no rows of its own.''',
            '''## log does when he cannot carry another.'''),
        drop("const WAKE"),
        cut('''
	WAKE: {"fps": 6.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": FRAMES, "then": -1, "plays": REST, "backwards": true, "lead": 9},'''),
        cut('''## out of it.
##
## Three columns only the waking needs, and so optional: `plays` is another
## action's rows to borrow, `backwards` runs them from the last frame to the first,
## and `lead` holds that first frame before anything moves. Waking up is lying
## down to sleep in reverse, from a man asleep to a man standing, and the
## sleeping lasts a moment first, so you see him lying there before he stirs.''',
            '''## out of it.'''),
        cut('''		total += ((FRAMES - step["from"]) * step["loops"] + step["holds"]
			+ step.get("lead", 0)) / step["fps"]''',
            '''		total += ((FRAMES - step["from"]) * step["loops"] + step["holds"]) \\
			/ step["fps"]'''),
        cut('''## Where an action starts on the sheet: its block of eight - or the block of the
## action it borrows - then the heading.
func _row_of(action: int) -> int:
	return int(ACTIONS[action].get("plays", action)) * HEADINGS + _heading


## The sheet frame for the `index`th frame of an action's row, the other way
## round for one played backwards.
func _frame_of(action: int, index: int) -> int:
	if ACTIONS[action].get("backwards", false):
		index = FRAMES - 1 - index
	return _row_of(action) * FRAMES + index''', '''## Where an action starts on the sheet: its block of eight, then the heading.
func _row_of(action: int) -> int:
	return action * HEADINGS + _heading


## The sheet frame for the `index`th frame of an action's row.
func _frame_of(action: int, index: int) -> int:
	return _row_of(action) * FRAMES + index'''),
        cut('''	var frame := maxi(0, int(_action_time) - int(step.get("lead", 0)))''',
            '''	var frame := int(_action_time)'''),
    ],
}
