# 13 - La casa: la parcela marcada desde el principio, los bocadillos con lo
# que pide cada etapa, entregar con B y la vuelta a la casa construyéndola.
CUTS = {
    "scripts/house.gd": [gone()],
    "scripts/speech.gd": [gone()],
    "scripts/bubble.gd": [gone()],
    "scripts/energy_bar.gd": [
        cut('''## How much work is left in you, as a bar that empties, behind the bolt the
## thoughts use for strength (`Bubble.GLYPHS`' `energy`): when he thinks that
## sleeping by the fire gives it back, this is the thing it gives back to.''',
            '''## How much work is left in you, as a bar that empties.'''),
        drop("const BAR", "const GAP"),
        cut('''	var glyph := Bubble.GLYPH
	draw_texture_rect_region(Bubble.SIGNS, Rect2(Vector2(0.0, roundf((size.y - glyph.y) * 0.5)), glyph),
		Rect2(Vector2(Bubble.GLYPHS.find(&"energy") * glyph.x, 0.0), glyph))
	var bar := Rect2(glyph.x + GAP, roundf((size.y - BAR) * 0.5),
		size.x - glyph.x - GAP, BAR)
	draw_rect(bar, BACK)''', '''	var bar := Rect2(Vector2.ZERO, size)
	draw_rect(bar, BACK)'''),
    ],
    "scenes/hud.tscn": [node("Short", "Panel/Box"),
                        cut('''[node name="Energy" type="Control" parent="Panel/Box"]
custom_minimum_size = Vector2(0, 30)''', '''[node name="Energy" type="Control" parent="Panel/Box"]
custom_minimum_size = Vector2(120, 7)''')],
    "scripts/hud.gd": [
        drop("const SHORT_FOR", "const SHORT_FADE", "var _short", "var _short_tween",
             "func deny_materials"),
    ],
    "scripts/ground.gd": [
        drop("var _covered", "func cover"),
        cut("if _blooms.has(cell) or _covered.has(cell):", "if _blooms.has(cell):"),
    ],
    "scripts/player.gd": [
        cut('''## Emitted when a walk started by `walk_to` gets where it was going.
signal arrived
'''),
        drop("const NOWHERE", "var _goal", "var _hurry", "func walk_to", "func walking_to"),
        cut('''	var pace := speed * (tired_pace if tired else 1.0)
	var got_there := false
	if _goal != NOWHERE:
		pace *= _hurry
		# Straight there, through whatever is in the way: the way round a house
		# is clear by the time there is a house, and a walk the game takes for
		# you must not be able to get stuck on a tree.
		var way := _goal - position
		if way.length() <= pace * delta:
			position = _goal
			_goal = NOWHERE
			input = Vector2.ZERO
			got_there = true
		else:
			input = way.normalized()
			position += input * pace * delta
	else:
		velocity = input * pace
		move_and_slide()''', '''	var pace := speed * (tired_pace if tired else 1.0)
	velocity = input * pace
	move_and_slide()'''),
        cut('''		_last_step = step
	# Last, so that whoever was waiting can start an action straight away without
	# this frame's walking drawing over it.
	if got_there:
		arrived.emit()''', '''		_last_step = step'''),
        cut('''	if walking_to():
		return
'''),
    ],
    "scripts/main.gd": [
        drop("const BUILD_HURRY", "var _house", "var _all", "var _site", "var _building",
             "func _carries_any", "func _build", "func _raise",
             "func _found_house", "func _found", "func _covered", "func _site_at_hand"),
        cut('''
# --------------------------------------------------------------------------
# Fire, shelter and sleep
# --------------------------------------------------------------------------
'''),
        cut('''	# The plot the house goes on is there before anything else, saved game or
	# not, staked out and waiting: a house with nothing built is that.
	_found_house(World.PLOT)
'''),
        cut('''	_streamer.taken = func(cell: Vector2i) -> bool:
		return _covered(cell)
	_streamer.untouched = func(cell: Vector2i) -> bool:
		return not (_worked.has(cell) or _covered(cell))''', '''	_streamer.taken = func(_cell: Vector2i) -> bool:
		return false
	_streamer.untouched = func(cell: Vector2i) -> bool:
		return not _worked.has(cell)'''),
        cut('''	for building: House in _all:
		# Not while building it: walking round it is walking behind it, and the
		# roof fading in and out on the way round is not something to watch.
		building.show_inside(building.covers(cell) and not _building)
		var wanted := building.needs()
		# What a building still wants is always up over it, from wherever it can
		# be seen: a list you had to walk back to read was a list you forgot.
		# Only the one going up says nothing, because it has everything.
		building.ask(not (_building and building == _site))
		# The plot nobody has started on pulses while you carry something for it.
		building.beckon(building.next_stage() == 0 and building.given.is_empty()
			and not _building and _carries_any(wanted))
'''),
        cut('''	# A building at hand that still has something to put up: the same key that
	# works the land builds on it - handing over what it wants, or, with
	# nothing missing, putting it up.
	var site := _site_at_hand()
	if site:
		var giving := site.needs().keys().any(func(resource: StringName) -> bool:
			return _bag.stock().get(resource, 0) > 0)
		return ["Entregar" if giving else "Construir", _build.bind(site)]
'''),
        cut('''
# --------------------------------------------------------------------------
# What he notices
# --------------------------------------------------------------------------
'''),
    ],
}
