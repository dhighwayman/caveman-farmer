# 24 - Pescar: Ameka enseña la caña; bancos de peces que burbujean, la caña
# dibujada, lanzar y esperar.
CUTS = {
    "scripts/shoals.gd": [gone()],
    "scripts/rod.gd": [gone()],
    "scenes/main.tscn": [node("Shoals"), ext("8_shoals")],
    "scenes/player.tscn": [node("Rod"), ext("4_rod"),
                           cut("load_steps=5", "load_steps=4")],
    "scripts/player.gd": [
        drop("var _rod", "func fish_at"),
        cut('''	# The rod is in his hands for the two halves of fishing and nowhere else.
	# Behind him when he faces away, because then it is in front of him.
	_rod.visible = action == CAST or action == WAIT
	_rod.heading = _heading
	_rod.cast = 0.0 if action == CAST else 1.0
	move_child(_rod, 0 if _heading in Rod.AWAY else -1)
'''),
        lines("		_rod.visible = false"),
        cut('''	if _action == CAST:
		_rod.cast = minf(_action_time / (FRAMES - first), 1.0)

'''),
    ],
    "scripts/folk.gd": [
        cut('''		"says": [&"rod"], "teaches": Toolkit.ROD, "after": MASON},''',
            '''		"says": [&"rod"]},'''),
        cut('''## The fisherwoman, who teaches the rod once Tarsa has taught the pick. She
## builds nothing: she makes what she teaches wherever you find her.''',
            '''## The fisherwoman.'''),
    ],
    "scripts/hud.gd": [
        drop("const MISS", "func deny_catch"),
        cut('''## What a counter flashes when it goes up, and what the fish counter flashes when
## the line comes back empty. Bright for a gain, cold for a miss - the same place
## on screen answering "did that work" either way.
const GAIN''', '''## What a counter flashes when it goes up.
const GAIN'''),
    ],
    "scripts/world.gd": [
        regex(r'"fish": \d+, ', "", 16),
        cut('''## `fish` is the percentage of that zone's cells with a shoal in them, zero for
## dry land. `finds` is''', '''## `finds` is'''),
        drop("func watery", "func has_shoal"),
    ],
    "scripts/streamer.gd": [
        cut('''## The square of the world round him that is real: the props he could walk up
## to, the animals living among them, the walls that make water water and the
## ripples that say where the fish are.''', '''## The square of the world round him that is real: the props he could walk up
## to, the animals living among them and the walls that make water water.'''),
        cut('''## It is one sweep of the square. It used to be four - props, animals, walls,
## ripples - each walking the same two and a half thousand cells.''',
            '''## It is one sweep of the square, rather than one for each of the three, each
## walking the same two and a half thousand cells.'''),
        drop("var shoals"),
        cut('''## Lets go of what has left the square and brings in what has come into it, in
## one pass: walls a row of runs at a time, and in the same row every prop,
## animal and shoal.''', '''## Lets go of what has left the square and brings in what has come into it, in
## one pass: walls a row of runs at a time, and in the same row every prop and
## animal.'''),
        cut('''
	var spots := []
	var homes := []''', '''
	var homes := []'''),
        cut('''			if World.has_shoal(cell):
				spots.append(Grid.cell_to_world(cell))
'''),
        lines("	shoals.show_spots(spots)"),
    ],
    "scripts/main.gd": [
        drop("const CAST_ENERGY", "const CATCH_CHANCE", "const SHOAL_REACH",
             "var _shoals", "var _reach_key", "func _mark_reach", "func _water_near",
             "const NO_SHOAL", "func _shoal_by", "func _cast"),
        lines("	_streamer.shoals = _shoals", "	_mark_reach(cell)"),
        cut('''
# --------------------------------------------------------------------------
# Fishing
# --------------------------------------------------------------------------
'''),
        cut('''	if not prop or not prop.workable():
		# Nothing to work underfoot, so what is in your hands decides what that
		# key means. The rod casts a line - which is why fishing needed no key
		# of its own.
		if _bag.held == Toolkit.ROD and _water_near(cell):
			_cast(cell)
		return''', '''	if not prop or not prop.workable():
		return'''),
    ],
}
