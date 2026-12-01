# 25 - Ruma y la hoguera que se lleva: la última maestra, y un fuego que se
# planta donde haga falta.
CUTS = {
    "data/rutinas/ruma.txt": [gone()],
    "scripts/folk.gd": [
        cut('''
	FIREKEEPER: {"name": "Ruma", "home": Vector2i(93, 177), "focus": &"fuego",
		"roam": 3, "says": [&"fire"], "teaches": Toolkit.FIRE, "after": FARMER},'''),
        cut('''## The fisherwoman, who teaches the rod once Tarsa has taught the pick and wants
## a fishing hut by the pond; the farmer, who teaches the hoe after her and
## wants a granary; and the fire-keeper, who teaches the fire you can carry and
## builds nothing - she makes it wherever you find her.''', '''## The fisherwoman, who teaches the rod once Tarsa has taught the pick and wants
## a fishing hut by the pond, and the farmer, who teaches the hoe after her and
## wants a granary.'''),
        lines("const FIREKEEPER := 22"),
    ],
    "scripts/campfire.gd": [
        drop("const NIGHTS", "var _nights", "var _asked",
             "func ask", "func lit", "func burn", "func relight"),
        cut('''	if not lit():
		draw_texture_rect_region(SHEET, Rect2(Vector2(-size.x * 0.5, -BASE), size),
			Rect2(Vector2(0, OUT) * size, size))
		return
'''),
    ],
    "scripts/main.gd": [
        drop("func _light_fire", "func _cold_fire", "func _relight"),
        cut('''	# A cold fire near you asks for its wood; a burning one, the first time you
	# come back to one, says over itself what a night beside it is worth - the
	# fire's to explain, not his to think.
	var beside: Campfire = null
	for fire: Campfire in _fires.values():
		var near := fire.position.distance_to(_player.position) < FIRE_ASKS
		fire.ask(not _building and near, RELIGHT)
		if near and fire.lit():
			beside = fire
''', '''	# A burning fire, the first time you come back to one, says over itself what
	# a night beside it is worth - the fire's to explain, not his to think.
	var beside: Campfire = null
	for fire: Campfire in _fires.values():
		if fire.position.distance_to(_player.position) < FIRE_ASKS:
			beside = fire
'''),
        cut('''	# A cold hearth underfoot or just ahead. Before the props, because a fire sits
	# on a cell nothing else can be on, and before the tool in your hands, because
	# lighting a new fire beside a dead one is not what anybody means.
	var cold := _cold_fire(cell)
	if cold:
		_relight(cold)
		return

'''),
        cut('''		if fire and fire.lit():
			return fire''', '''		if fire:
			return fire'''),
        cut('''	if fire:
		fire.burn()
'''),
        cut('''		# Nothing to work underfoot, so where you are and what is in your hands
		# decide what that key means: beside a burning fire you lie down to
		# sleep, the rod casts a line, the hoguera goes in the ground, an open
		# furrow takes a seed and the hoe breaks new ground. One key for all of
		# it, because what he can do is always plain from where he is.
		if _fire_near(cell):
			_sleep()
		elif _bag.held == Toolkit.FIRE:
			_light_fire(cell)
		elif _bag.held == Toolkit.ROD and _water_near(cell):
			_cast(cell)
		elif _tilled.has(cell) and not _crops.has(cell):
			_sow(cell)
		elif _bag.held == Toolkit.HOE:
			_till(cell)
		return''', '''		# Nothing to work underfoot, so where you are and what is in your hands
		# decide what that key means: beside a burning fire you lie down to
		# sleep, the rod casts a line, an open furrow takes a seed and the hoe
		# breaks new ground. One key for all of it, because what he can do is
		# always plain from where he is.
		if _fire_near(cell):
			_sleep()
		elif _bag.held == Toolkit.ROD and _water_near(cell):
			_cast(cell)
		elif _tilled.has(cell) and not _crops.has(cell):
			_sow(cell)
		elif _bag.held == Toolkit.HOE:
			_till(cell)
		return'''),
    ],
}
