# 04 - El agua: orillas de arena donde la tierra toca el agua, y muros que no
# dejan entrar en el río ni en el mar, levantados solo alrededor de él.
CUTS = {
    "scripts/streamer.gd": [gone()],
    "scenes/main.tscn": [node("Walls")],
    "scripts/world.gd": [
        drop("func _bank", "func _bits", "const BANKED"),
        cut('''## Two things happen here. A cell with water against it is drawn as a piece of
## sand bank cut to face the water, which is what gives the river its shore and
## the sea its beach for free. Everywhere else, the cell is its quarter of its
## patch's tile.''', '''## The cell is its quarter of its patch's tile.'''),
        cut('''	if ZONES[zone]["walk"]:
		var wet := _water_ring(cell)
		if wet != 0:
			return _bank(cell, wet)
'''),
        cut('''static func look_of(cell: Vector2i) -> int:
	var zone := zone_at(cell)
	if ZONES[zone]["walk"] and _water_ring(cell) != 0:
		return BANKED
	return ground_zone(cell)''', '''## What a cell looks like, for the purpose of deciding where a frontier is
## drawn: its zone.
static func look_of(cell: Vector2i) -> int:
	return ground_zone(cell)'''),
    ],
    "scripts/ground.gd": [
        drop("const PATH_LIP", "const BANK_LIP", "const LIP"),
        cut('''## `[texture, points, uvs, lip, line]`, ready to draw: the polygon, and the
## colour of the lip to draw along its ragged `line`, clear if it has none.''',
            '''## `[texture, points, uvs]`, ready to draw.'''),
        cut('''
				if edge[3].a > 0.0 and edge[4].size() > 1:
					draw_polyline(edge[4], edge[3], LIP)'''),
        cut('''		var lip := Color.TRANSPARENT
		if mine == World.BANKED:
			lip = BANK_LIP
		# Only where it has reached in: a lip run back onto the shared edge where
		# the piece tapers away is a hook at the cell's corner.
		var axis := Vector2(absi(side.x), absi(side.y))
		var edge := points[0].dot(axis)
		var line := PackedVector2Array()
		for point in points:
			if point.dot(axis) != edge:
				line.append(point)
		out.append([texture, points, uvs, lip, line])''', '''		out.append([texture, points, uvs])'''),
        cut("		var reach := REACH * (0.5 if mine == World.BANKED else 1.0)",
            "		var reach := REACH"),
        cut('''## `mine`. Only land reaches, and never a bank: sand is drawn against the water
## it faces and has nothing to say to the cell beside it.
func _reaches(theirs: int, mine: int) -> bool:
	if theirs == mine or theirs == World.BANKED:
		return false
	if not World.ZONES[theirs]["walk"]:
		return false
	if mine == World.BANKED or not World.ZONES[mine]["walk"]:''', '''## `mine`. Only land reaches.
func _reaches(theirs: int, mine: int) -> bool:
	if theirs == mine:
		return false
	if not World.ZONES[theirs]["walk"]:
		return false
	if not World.ZONES[mine]["walk"]:'''),
    ],
    "scripts/main.gd": [
        drop("const CHUNK", "const CHUNKS", "const NOWHERE", "var _walls", "var _streamer",
             "var _chunk", "var _cell", "func _process", "func _chunk_of", "func _stream",
             "func _live", "func _player_cell"),
        cut('''	_streamer.entities = _entities
	_streamer.player = _player
	_streamer.walls = _walls
	add_child(_streamer)
'''),
        cut('''
# --------------------------------------------------------------------------
# The world round him
# --------------------------------------------------------------------------
'''),
    ],
}
