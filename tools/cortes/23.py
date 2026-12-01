# 23 - Pescar: Ameka enseña la caña; bancos de peces que burbujean, la caña
# dibujada, lanzar y esperar.
CUTS = {
    "scripts/shoals.gd": [gone()],
    "scripts/rod.gd": [gone()],
    "scenes/main.tscn": [node("Shoals"), ext("8_shoals")],
    "scenes/player.tscn": [node("Rod"), ext("4_rod")],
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
    "data/lugares.txt": [lines("laguna       81,195")],
    "data/rutinas/ameka.txt": [lines("Mediodía:   laguna     quieto")],
    "scripts/folk.gd": [
        cut('''		"focus": &"pesca", "roam": 4, "says": [&"rod"], "teaches": Toolkit.ROD,
		"builds": House.FISHERY, "site": World.VILLAGE[&"pesquero"], "after": MASON},''',
            '''		"focus": &"pesca", "roam": 4, "says": [&"rod"]},'''),
        cut('''## The fisherwoman, who teaches the rod once Tarsa has taught the pick and wants
## a fishing hut by the pond.''', '''## The fisherwoman, who lives by the pond.'''),
    ],
    "scripts/house.gd": [
        cut('''## The store the fisherwoman wants, a picture a stage (`blows` 1): the first
## teachers' buildings have two pictures a stage, and this one - asked for when
## every picture was ten of PixelLab's generations - has the footing, the frame
## and the finished thing. Ameka's fishing hut with its drying racks.
''', ""),
        drop("const FISHERY_STAGES", "const FISHERY"),
        cut('''
	FISHERY: {"name": "pesquero", "stages": FISHERY_STAGES,
		"sheet": preload("res://assets/fishery.png"), "pictures": 4, "blows": 1,
		"base": 167.0, "walled": 2, "solid_after": 0, "walls": SHED_WALLS,
		"door": SHED_DOOR, "inside": Rect2(), "chimney": null, "stores": &"fish"},'''),
    ],
    "scripts/interior.gd": [
        cut('''
	House.FISHERY: {"picture": preload("res://assets/interior/fishery.png"),
		"blocks": [Rect2(16, 110, 32, 84), Rect2(102, 140, 56, 26), Rect2(20, 80, 64, 10),
			Rect2(100, 80, 70, 10), Rect2(214, 100, 26, 22), Rect2(196, 150, 44, 46),
			Rect2(44, 200, 32, 24), Rect2(78, 210, 20, 14)],
		"store": Rect2(16, 96, 34, 98), "master": Vector2(176, 112), "hearth": Vector2.INF},'''),
        cut(''' The fishing hut:
## the baskets of fish (the store), the drying racks, the fire pit, a pot, the
## nets, a stump and a bucket.''', ""),
    ],
    "scripts/bag.gd": [
        cut('''## Material -> how many put away in a store: the carpentry's log stack, the
## stoneyard's blocks and the fish on the racks.''', '''## Material -> how many put away in a store: the carpentry's log stack and the
## stoneyard's blocks.'''),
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
        cut('''		# Nothing to work underfoot, so where you are and what is in your hands
		# decide what that key means: beside a burning fire you lie down to
		# sleep, and the rod casts a line - which is why neither sleeping nor
		# fishing needed a key of its own.
		if _fire_near(cell):
			_sleep()
		elif _bag.held == Toolkit.ROD and _water_near(cell):
			_cast(cell)
		return''', '''		# Nothing to work underfoot: beside a burning fire, the key lies you
		# down to sleep - which is why sleeping needed no key of its own.
		if _fire_near(cell):
			_sleep()
		return'''),
    ],
}
