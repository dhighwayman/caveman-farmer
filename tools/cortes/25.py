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
        drop("const NIGHTS", "var _nights", "var _asking", "var _asked",
             "func ask", "func lit", "func burn", "func relight"),
        cut('''
	_asking = Speech.new()
	_asking.above = ASK_ABOVE
	add_child(_asking)
''', "\n"),
        cut('''	if not lit():
		draw_texture_rect_region(SHEET, Rect2(Vector2(-size.x * 0.5, -BASE), size),
			Rect2(Vector2(0, OUT) * size, size))
		return
'''),
        cut('''
	elif _nights <= 1:
		row = EMBERS'''),
    ],
    "scripts/main.gd": [
        drop("func _light_fire", "func _cold_fire", "func _relight"),
        cut('''	# A cold fire near you asks for its wood; a burning one, the first time you
	# come back to one, is where a night's sleep gives you your strength back.
	var by_fire := false
	for fire: Campfire in _fires.values():
		var near := fire.position.distance_to(_player.position) < FIRE_ASKS
		fire.ask(not _building and near, RELIGHT)
		by_fire = by_fire or (near and fire.lit())
''', '''	# A burning fire, the first time you come back to one, is where a night's
	# sleep gives you your strength back.
	var by_fire := false
	for fire: Campfire in _fires.values():
		by_fire = by_fire or fire.position.distance_to(_player.position) < FIRE_ASKS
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
        cut('''		# Nothing to work underfoot, so what is in your hands decides what that
		# key means. The rod casts a line and the hoguera goes in the ground -
		# which is why neither fishing nor lighting a fire needed a key of its
		# own.
		if _bag.held == Toolkit.FIRE:
			_light_fire(cell)
		elif _bag.held == Toolkit.ROD and _water_near(cell):''', '''		# Nothing to work underfoot, so what is in your hands decides what that
		# key means. The rod casts a line - which is why fishing needed no key
		# of its own.
		if _bag.held == Toolkit.ROD and _water_near(cell):'''),
    ],
}
