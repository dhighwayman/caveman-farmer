# 26 - Ruma y la hoguera que se lleva: la última maestra, y un fuego que se
# planta donde haga falta.
CUTS = {
    "data/rutinas/ruma.txt": [gone()],
    "scripts/folk.gd": [
        cut('''
	FIREKEEPER: {"name": "Ruma", "home": Vector2i(92, 176), "focus": &"fuego",
		"roam": 3, "says": [&"fire"], "teaches": Toolkit.FIRE, "after": FARMER},'''),
        cut('''## The fisherwoman, who teaches the rod once Tarsa has taught the pick; the
## farmer, who teaches the hoe after her; and the fire-keeper, who teaches the
## fire you can carry last. None of the three builds anything: they make what
## they teach wherever you find them.''', '''## The fisherwoman, who teaches the rod once Tarsa has taught the pick, and the
## farmer, who teaches the hoe after her. Neither builds anything: they make
## what they teach wherever you find them.'''),
        lines("const FIREKEEPER := 22"),
    ],
    "scripts/main.gd": [
        drop("func _light_fire"),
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
