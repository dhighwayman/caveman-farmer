# 04 - Caminos, arroyos y el claro: senderos de tierra que unen el pueblo con
# todo, arroyos que se vadean, y el claro donde despiertas y donde irá el pueblo.
CUTS = {
    "scripts/world.gd": [
        cut('''		# two or four and not a single tile of water in the mud. Never on a path
		# or the cell beside it: a pool cut square across the way, the path
		# stopping at its straight edge, looked like a hole in the map.
		return POZA if roll(cell / 2, 907) < POZA_CHANCE and not _by_road(here) \\
			else MARISMA
''', '''		# two or four and not a single tile of water in the mud.
		return POZA if roll(cell / 2, 907) < POZA_CHANCE else MARISMA
'''),
        cut('''	var here := cell
''', ""),
        drop("func _by_road"),
        cut('''
	# The village is all grass: a square people live round is kept, not worn
	# through to earth. Eased in over `KEPT` cells past the clearing rather than
	# cut at it, so the bare ground outside thins away instead of stopping in a
	# straight line.
	var away := Vector2(patch * 2 + Vector2i.ONE - START).length() - CLEARING
	sum *= clampf(away / KEPT, 0.0, 1.0)'''),
        drop("const CLEARING", "const KEPT", "const HEARTH", "const PLOT", "const VILLAGE", "const ROADS",
             "const ROAD_HALF", "const ROAD_WANDER", "const ROAD_BEND", "const ROAD_ON",
             "const STREAMS", "const STREAM_HALF", "var _roads", "func on_road",
             "func _near_road", "func _near_line", "func in_clearing", "const ROADED",
             "const ROAD", "const ARROYO"),
        cut('''
	# A brook: shallow enough to wade, so a line of water across the plain is
	# not a wall.
	ARROYO: {
		"name": "el arroyo", "ground": SHORE, "lush": 0, "walk": true,
		"step": &"paso_arena",
	},'''),
        cut('''	if not in_clearing(cell) and _near_line(cell, STREAMS, STREAM_HALF):
		return ARROYO

'''),
        cut('''	if on_road(cell):
		var quarter := Vector2i(posmod(cell.x, 2), posmod(cell.y, 2))
		return [ROAD, Rect2(Vector2(BARE % BLOB_ROW, BARE / BLOB_ROW) * BLOB_TILE
			+ Vector2(quarter) * Grid.TILE_SIZE, Grid.TILE_SIZE)]
'''),
        cut('''	if on_road(cell):
		return ROADED
'''),
    ],
    "scripts/ground.gd": [
        cut('''		if theirs == World.ROADED:
			lip = PATH_LIP
		elif mine == World.BANKED:''', '''		if mine == World.BANKED:'''),
        cut("	if theirs == mine or theirs == World.BANKED or mine == World.ROADED:",
            "	if theirs == mine or theirs == World.BANKED:"),
        cut('''	# A path is trodden into whatever it runs through, and nothing grows back
	# over its edge: it reaches into the land beside it and nothing reaches into
	# it.
	if theirs == World.ROADED:
		return mine != World.BANKED and World.ZONES[mine]["walk"]
	# A brook is water you can wade, but it is still water: the banks reach
	# into it, not it into them, or it would spread into a marsh.
	if theirs == World.ARROYO:
		return false
	if mine == World.ARROYO:
		return World.ZONES[theirs]["walk"]
'''),
    ],
}
