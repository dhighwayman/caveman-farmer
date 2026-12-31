# 46 - El ratón: un clic lleva al cavernícola allí, rodeando lo que estorba, y
# junto a algo que la tecla de acción trabajaría, el puntero se vuelve el dibujo
# de esa acción y el clic la hace.

CUTS = {
    "scripts/route.gd": [gone()],
    "scripts/player.gd": [
        drop("var _route", "const ARRIVE", "const STUCK", "var _stuck",
             "func follow", "func halt", "func _steer", "func acting",
             "func turned", "func turn_back"),
        cut('''	if still:
		input = Vector2.ZERO
		_route.clear()
	if input != Vector2.ZERO:
		_route.clear()

	var pace := speed * (tired_pace if tired else 1.0)
	var got_there := false
	var routed := _goal == NOWHERE and _steer(pace * delta)
	if routed:
		input = (_route[0] - position).normalized()
	if _goal != NOWHERE:''',
            '''	if still:
		input = Vector2.ZERO

	var pace := speed * (tired_pace if tired else 1.0)
	var got_there := false
	if _goal != NOWHERE:'''),
        cut('''	else:
		var was := position
		velocity = input * pace
		move_and_slide()
		if routed:
			_stuck = _stuck + delta if position.distance_to(was) < pace * delta * 0.25 else 0.0
			if _stuck > STUCK:
				_route.clear()
''',
            '''	else:
		velocity = input * pace
		move_and_slide()
'''),
        lines("	_route.clear()\n"),
    ],
    "scripts/bench.gd": [lines('Cursor.point(&"")')],
    "scripts/craft_menu.gd": [lines('Cursor.point(&"")')],
    "scripts/map_screen.gd": [lines('Cursor.point(&"")')],
    "scripts/quit_dialog.gd": [lines('Cursor.point(&"")')],
    "scripts/cursor.gd": [
        drop("const MOUSE", "const MOUSE_INK", "func point", "func _blown_up", "func _with_mouse"),
        regex(r'\n## What it is now:.*?static var _made := \{\}\n', "", count=1),
        cut('''static func _fit(resized := true) -> void:
	if resized:
		_made.clear()
	if not _made.has(_sign):
		_made[_sign] = _blown_up(_sign)
	var made: Array = _made[_sign]
	Input.set_custom_mouse_cursor(made[0], Input.CURSOR_ARROW, made[1])
''',
            '''static func _fit() -> void:
	var head: Image = (load(PICTURE) as Texture2D).get_image()
	head = head.get_region(head.get_used_rect())
	var scale := maxi(1, floori(DisplayServer.window_get_size().y / HEIGHT / 2.0))
	scale = mini(scale, LARGEST / maxi(head.get_width(), head.get_height()))
	var tip := _tip(head) * scale
	head.resize(head.get_width() * scale, head.get_height() * scale,
		Image.INTERPOLATE_NEAREST)
	Input.set_custom_mouse_cursor(ImageTexture.create_from_image(head),
		Input.CURSOR_ARROW, tip)
'''),
    ],
    "scripts/instructions.gd": [
        lines('	["Clic izquierdo", "Ir hasta allí"],',
              '	["Clic derecho", "Actuar, como la E, sobre lo que tengas al lado"],'),
    ],
    "scripts/main.gd": [
        drop("const CLICK_REACH", "const MIDDLE", "func _free", "func _intent_at",
             "const POINTERS", "func _pointer", "func _click", "func _way_to"),
        lines("	Cursor.point(_pointer())\n"),
        cut('''	if event is InputEventMouseButton and event.pressed \\
			and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		_click((make_input_local(event) as InputEventMouseButton).position,
			event.button_index == MOUSE_BUTTON_RIGHT)
		get_viewport().set_input_as_handled()
		return
''', ""),
    ],
}
