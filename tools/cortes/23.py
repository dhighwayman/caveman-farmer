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
    "data/rutinas/ameka.txt": [
        cut('''Amanecer:   laguna     trabajar''', '''Amanecer:   casa       pasear'''),
    ],
    "scripts/folk.gd": [
        cut('''		"focus": &"pesca", "roam": 4, "says": [&"rod"], "teaches": Toolkit.ROD,
		"meets": "Soy Ameka. En el agua hay peces, y con una caña puedes sacarlos. Yo sé hacerlas.",
		"tells": "Los peces se mueven: si dejan de picar, prueba más allá en la orilla.",
		"thanks": "¡Gracias por tu esfuerzo! Ya tengo mi pesquero. Entra siempre que quieras: allí te hago cañas, y puedes guardar tu pescado.",
		"bench": "Aquí te hago una caña cuando la necesites. Háblame {gather} y elige qué fabricar.",
		"heap": "Y en esas rejillas puedes dejar tu pescado. Acércate con él y déjalo {gather}: lo guardado lo puedes gastar en cualquier sitio.",
		"builds": House.FISHERY, "site": World.VILLAGE[&"pesquero"], "after": MASON,
		"works": {"water": true, "chips": Puff.SPLASH, "carries": &"fish", "rod": true}},''',
            '''		"focus": &"pesca", "roam": 4, "says": [&"rod"],
		"tells": "Vivo junto a la laguna. Algún día te enseñaré lo que sé del agua."},'''),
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
		"door": SHED_DOOR, "inside": Rect2(), "chimney": null, "stores": [&"fish"]},'''),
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
        drop("func watery", "func has_shoal", "const SHOAL_THICK", "const SHOAL_APART",
             "func _in_the_running", "func _shoal_rank", "const SHOAL_OUT", "var _offshore",
             "func on_shoal_line", "func _out"),
    ],
    "scripts/streamer.gd": [
        drop("var shoals", "var moved", "func reshoal"),
        cut('''## Lets go of what has left the square and brings in what has come into it, in
## one pass: walls a row of runs at a time, and in the same row every prop,
## animal and shoal.''', '''## Lets go of what has left the square and brings in what has come into it, in
## one pass: walls a row of runs at a time, and in the same row every prop and
## animal.'''),
        cut('''
	var spots := []
	var homes := []''', '''
	var homes := []'''),
        cut('''			if World.has_shoal(cell, moved.call()):
				spots.append(Grid.cell_to_world(cell))
'''),
        lines("	shoals.show_spots(spots)"),
    ],
    "scripts/village.gd": [
        cut('''			var fits: bool = World.watery(cell) if trade.get("water", false) \\
				else kind_at.call(cell) in trade.get("props", [])''',
            '''			var fits: bool = kind_at.call(cell) in trade.get("props", [])'''),
        cut("				if open.call(cell + side) and not World.watery(cell + side):",
            "				if open.call(cell + side):"),
    ],
    "scripts/villager.gd": [
        drop("var _tool", "func _show_tool"),
        cut('''
	if trade.get("rod", false):
		_tool = Rod.new()
		_tool.visible = false
		add_child(_tool)'''),
        lines("			_show_tool(true)", "			_show_tool(false)"),
        regex(r"^\t_show_tool\(false\)\n", "", 2),
    ],
    "scripts/main.gd": [
        drop("const CAST_ENERGY", "const CATCH_CHANCE", "const SHOAL_REACH",
             "var _shoals", "var _reach_key", "func _mark_reach", "func _water_near",
             "const NO_SHOAL", "func _shoal_by", "func _cast", "var _fished",
             "const FISH_BACK", "const FISH_MOVE", "func _move_shoal"),
        lines("	_streamer.shoals = _shoals", "	_mark_reach(cell)",
              "	_streamer.moved = func() -> Dictionary: return _fished"),
        cut('''## into `_worked` when it is not, and the stream finds it grown when you return.
## Fish come back to a shoal fished out long enough ago, too, seen next time the
## water is streamed.
func _regrow() -> void:
	var now := _clock.now()
	for cell: Vector2i in _fished.keys():
		if now - _fished[cell][1] >= FISH_BACK:
			_fished.erase(cell)
''', '''## into `_worked` when it is not, and the stream finds it grown when you return.
func _regrow() -> void:
	var now := _clock.now()
'''),
        cut('''
# --------------------------------------------------------------------------
# Fishing
# --------------------------------------------------------------------------
'''),
        cut('''	var held := _bag.held if _bag.tools.get(_bag.held, 0) > 0 else Toolkit.NONE
	# The rod casts a line.
	if held == Toolkit.ROD and _water_near(cell):
		return [Toolkit.KINDS[held]["verb"], _cast.bind(cell)]
'''),
    ],
}
