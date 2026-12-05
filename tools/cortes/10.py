# 10 - Acciones: las once acciones del cavernícola en una hoja, la tecla de
# acción, a qué apunta, lo que se ilumina, golpear hasta que cae, lo que deja,
# lo que vuelve a crecer y los sonidos.
CUTS = {
    "scripts/sound.gd": [gone()],
    "scenes/main.tscn": [node("Sound"), ext("13_sound")],
    "scenes/player.tscn": [node("Act"), ext("3_player_actions")],
    "scripts/hud.gd": [drop("var _sound", "func use_sound")],
    "scripts/harvestable.gd": [
        regex(r' "action": Player\.\w+,', "", 7),
        cut('''## `energy` what one of those hits takes out of you, `action` how the caveman
## goes about it, `gives`/`amount` what''', '''## `energy` what one of those hits takes out of you, `gives`/`amount` what'''),
        cut('''##
## Felling costs and picking up barely does, which is what makes the two-step
## loop - tree, then log - read as work followed by reward. And every one of
## them needs only one of two animations: you swing at what is standing and stoop
## for what is lying about.
'''),
    ],
    "scripts/streamer.gd": [
        drop("var wire", "func retrunk", "func forget"),
        lines("	wire.call(prop, cell)"),
    ],
    "scripts/player.gd": [
        cut('''signal gather_requested
## Emitted on the frame the hands land, so what the action does happens when it
## looks like it should. For an action that runs into another one - a cast into
## the wait that follows it - this fires at the end of the last, which is what
## makes the fish arrive after the waiting rather than before it.
signal action_hit
'''),
        drop("const SWING", "const PICK", "const PLANT", "const CHOP", "const MINE",
             "const CAST", "const REST", "const WAIT", "const TILL", "const STRAIN",
             "const FRAMES", "const NO_HOLD", "const ACTIONS", "const NONE",
             "var _act", "var _action", "var _action_time", "var _landed",
             "func act", "func length_of", "func _begin", "func _row_of",
             "func _frame_of", "func _animate_action", "func facing_step",
             "func _unhandled_input"),
        cut('''func _physics_process(delta: float) -> void:
	if _action != NONE:
		# Feet planted while working. An action you can stroll out of halfway
		# through does not read as effort.
		velocity = Vector2.ZERO
		move_and_slide()
		_animate_action(delta)
		return

''', '''func _physics_process(delta: float) -> void:
'''),
    ],
    "scripts/main.gd": [
        drop("const ACTION_SOUNDS", "const REACH", "var _sound", "var _worked",
             "var _regrows", "var _lit", "var _look", "func _aim", "func _target",
             "func _on_stepped", "func _wire_prop", "func _regrow", "func _prop_kind",
             "func _on_gather_requested", "func _intent", "func _work"),
        cut('''
# --------------------------------------------------------------------------
# Working the land
# --------------------------------------------------------------------------
'''),
        cut('''	_player.gather_requested.connect(_on_gather_requested)
	# He knows when a foot lands; this knows what it lands on.
	_player.stepped.connect(_on_stepped)
	_hud.use_sound(_sound)
'''),
        cut("	_streamer.kind_at = _prop_kind", "	_streamer.kind_at = World.prop_at"),
        cut('''	_streamer.untouched = func(cell: Vector2i) -> bool:
		return not _worked.has(cell)
	_streamer.wire = _wire_prop''', '''	_streamer.untouched = func(_cell: Vector2i) -> bool:
		return true'''),
        cut('''	# Every two minutes, and at dawn after a night slept through, which is often
	# enough for something that takes a day.
	_clock.phase_changed.connect(func(_phase: int) -> void: _regrow())
'''),
        cut('''	var cell := _player_cell()
	_aim(cell)
	_see_through(cell)
''', '''	var cell := _player_cell()
	_see_through(cell)
'''),
        cut('''	# Turning on the spot changes what the key would act on, so it counts as
	# arriving somewhere new - and it has to, because a solid tree is a tree you
	# can only ever face. Pressed up against one, your cell never changes again.
	var look := _player.facing_step()
	if cell == _cell and look == _look:
		return
	_cell = cell
	_look = look''', '''	if cell == _cell:
		return
	_cell = cell'''),
    ],
}
