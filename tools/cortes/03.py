# 03 - Fronteras: tierras de bordes torcidos, suelos que se mezclan cerca del
# límite, la cara pelada que avanza hacia la tierra vecina y un borde dibujado,
# irregular, donde una tierra entra en la otra.
CUTS = {
    "scripts/world.gd": [
        drop("const WARP", "const WARP_SIZE", "const RAGGED", "const RAGGED_SIZE",
             "const BLEND", "const BLEND_SIZE", "const MINGLE", "const BLENDS",
             "func _bent", "var _grounds", "func ground_zone", "func look_of",
             "var _nearness", "const LOOKOUTS"),
        regex(r'"edge": \d+, ', "", 4),
        cut('''	# Which side of the river is decided on the cell itself, or the wood would
	# spill over the water; where on that side, on the bent point.
	var north := cell.y < centre
	var bent := _bent(cell)
	cell = Vector2i(bent.round())
	if north:''', '''	if cell.y < centre:'''),
        cut("	return ground_as(cell, ground_zone(cell))", "	return ground_as(cell, zone_at(cell))"),
        cut('''## A zone's `lush` where the patch is, which is its own `lush` deep inside it
## and moves towards its `edge` as another land gets near. This is the other
## half of a progressive frontier, and the half that does most of it: each
## ground's two faces are already a step towards the next land - the plain's
## bare face is earth, the moor's rich one is tufted dirt - so the plain going
## bald and the moor growing tufts as they meet is grass, then earth, then
## tufts, then cracked clay, with no one step between any two. A zone without an
## `edge` keeps its `lush` right up to its frontier.
static func _lush(patch: Vector2i, zone: int) -> int:
	var row: Dictionary = ZONES[zone]
	if not row.has("edge"):
		return row["lush"]
	var key := Vector3i(patch.x, patch.y, zone)
	var near: float = _nearness.get(key, -1.0)
	if near < 0.0:
		var centre := patch * 2 + Vector2i.ONE
		var other := 0
		for reach: int in LOOKOUTS:
			for step: Vector2i in RING:
				var there := zone_at(centre + step * reach)
				if there != zone and there in BLENDS:
					other += 1
		near = other / float(LOOKOUTS.size() * RING.size())
		_nearness[key] = near
	return roundi(lerpf(row["lush"], row["edge"], minf(1.0, near * 2.0)))''',
            '''## A zone's `lush`: how much of its ground wears the rich face.
static func _lush(_patch: Vector2i, zone: int) -> int:
	return ZONES[zone]["lush"]'''),
    ],
    "scripts/ground.gd": [
        drop("var _edges", "const REACH", "const STEP", "const WOBBLE", "func _frontier",
             "func _reaches", "func _ragged", "func _fold", "func _continues", "func _depth"),
        cut("	for cache: Dictionary in [_tiles, _edges]:", "	for cache: Dictionary in [_tiles]:"),
        cut('''

	# The frontiers, in a pass of their own for the same reason as the flowers:
	# a neighbour's ground reaching into this cell would be drawn over by the
	# cell's own tile if it came first.
	for y in range(_shown.position.y, _shown.end.y):
		for x in range(_shown.position.x, _shown.end.x):
			var cell := Vector2i(x, y)
			var edges: Array = _edges.get(cell, [])
			if not _edges.has(cell):
				edges = _frontier(cell)
				_edges[cell] = edges
			for edge: Array in edges:
				draw_polygon(edge[1], [Color.WHITE], edge[2], edge[0])'''),
    ],
}
