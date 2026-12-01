# 05 - Caminos, arroyos y el claro: senderos de tierra que unen el pueblo con
# todo, arroyos que se vadean, y el claro donde despiertas y donde irá el pueblo.
CUTS = {
    "scripts/world.gd": [
        drop("const CLEARING", "const HEARTH", "const PLOT", "const VILLAGE", "const ROADS",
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
