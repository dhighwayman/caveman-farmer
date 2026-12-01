# 17 - La primera mañana: la cinemática pintada, que se funde con el juego en
# la hoguera, y él levantándose del suelo.
CUTS = {
    "scripts/intro.gd": [gone()],
    "scripts/main.gd": [
        drop("const OPENING_OUT"),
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
	tween.tween_property(camera, "offset", Vector2.ZERO, OPENING_OUT).set_delay(Intro.REVEAL)''',
            '''## The first morning: he is beside the hearth, looking at it.
func _wake() -> void:
	_player.face(Vector2.RIGHT)'''),
    ],
    "scripts/player.gd": [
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
