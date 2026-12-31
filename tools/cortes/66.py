# 66 - El fuego de los vecinos: el pesquero y el ahumadero tienen una hoguera
# pintada en el suelo; de noche, mientras sus dueños duermen dentro, arde.

CUTS = {
    "scripts/interior.gd": [
        drop("func burns_at_night", "func _flame_at"),
        cut('''## of logs to light (`main.gd`'s `_light_hearth`) and burns until you sleep.
## The fishing hut and the smokehouse have a `fire` painted in theirs instead:
## not yours to light or sleep by, it burns on its own at night, while whoever
## lives there is in (`main.gd` sets `lit` at each moment of the day).
''',
            '''## of logs to light (`main.gd`'s `_light_hearth`) and burns until you sleep.
'''),
        cut('''"heap_at": Vector2(8, 92),
		"fire": Vector2(128, 166)},''', '''"heap_at": Vector2(8, 92)},'''),
        cut('''"heap_at": Vector2(56, 32),
		"fire": Vector2(181, 163)},''', '''"heap_at": Vector2(56, 32)},'''),
        cut('''	if _flame_at() != Vector2.INF:
		_flames = Sprite2D.new()
		_flames.texture = FLAMES
		_flames.hframes = FLAME_FRAMES
		_flames.offset.y = -FLAMES.get_height() * 0.5
		_flames.position = _flame_at()
		add_child(_flames)
	if has_hearth():
		_asking = Speech.new()''',
            '''	if has_hearth():
		_flames = Sprite2D.new()
		_flames.texture = FLAMES
		_flames.hframes = FLAME_FRAMES
		_flames.offset.y = -FLAMES.get_height() * 0.5
		_flames.position = ROOMS[kind]["hearth"]
		add_child(_flames)
		_asking = Speech.new()'''),
        cut('''		var at: Vector2 = _flame_at() + Vector2(0, -8)''',
            '''		var at: Vector2 = ROOMS[kind]["hearth"] + Vector2(0, -8)'''),
    ],
    "scripts/main.gd": [
        cut('''		Bees.out = not Clock.PHASES[phase]["night"])
	# The fire in a villager's room burns while they are in for the night.
	_clock.phase_changed.connect(func(phase: int) -> void:
		for room: Interior in _rooms.values():
			if room.burns_at_night():
				room.lit = Clock.PHASES[phase]["night"])
''',
            '''		Bees.out = not Clock.PHASES[phase]["night"])
'''),
    ],
}
