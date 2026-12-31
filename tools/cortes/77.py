# 77 - Un camino del mismo ancho: el camino se dobla desplazando la linea entera
# y no cada casilla, y su borde muerde menos la hierba.

CUTS = {
    'scripts/world.gd': [
        cut('static func _near_road(cell: Vector2i) -> bool:\n\tvar at := Vector2(cell)\n\tvar reach := ROAD_HALF + ROAD_WANDER\n\tfor road: Array in ROADS:\n\t\tfor i in road.size() - 1:\n\t\t\tvar a := Vector2(road[i])\n\t\t\tvar b := Vector2(road[i + 1])\n\t\t\tif at.x < minf(a.x, b.x) - reach or at.x > maxf(a.x, b.x) + reach \\\n\t\t\t\t\tor at.y < minf(a.y, b.y) - reach or at.y > maxf(a.y, b.y) + reach:\n\t\t\t\tcontinue\n\t\t\tvar near := Geometry2D.get_closest_point_to_segment(at, a, b)\n\t\t\tvar across := (b - a).normalized().orthogonal()\n\t\t\tvar shift := (_smooth(Vector2i(near.round()), ROAD_BEND, 5501) - 0.5) \\\n\t\t\t\t* ROAD_WANDER * 2.0\n\t\t\tvar off := at - near\n\t\t\t# Off the end of a segment its nearest point is the end: round it,\n\t\t\t# about the end shifted as the rest is, so two segments meeting at an\n\t\t\t# angle are joined rather than notched.\n\t\t\tif absf(off.dot((b - a).normalized())) > 0.01:\n\t\t\t\tif (off - across * shift).length() <= ROAD_HALF:\n\t\t\t\t\treturn true\n\t\t\t\tcontinue\n\t\t\tif absf(off.dot(across) - shift) <= ROAD_HALF:\n\t\t\t\treturn true\n\treturn false\n\n',
            'static func _near_road(cell: Vector2i) -> bool:\n\treturn _near_line(cell, ROADS, ROAD_HALF)\n\n'),
        cut("\n## The bend is a shift of the whole line, across it, by noise read where the\n## cell's nearest point on the line is - so the cells either side of one point\n## are shifted alike, and the path is as wide everywhere. Shoving each cell\n## about on its own, as the brooks do (`_near_line`), stretched a path in one\n## place and pinched it in the next, which a trodden way does not do.\nstatic func _near_road(cell: Vector2i) -> bool:\n",
            '\nstatic func _near_road(cell: Vector2i) -> bool:\n'),
        cut('## Each is a line of cells, and a cell is on a path if it is within `ROAD_HALF` of\n## one, the line itself pushed sideways by value noise along it (`ROAD_WANDER`,\n## over `ROAD_BEND` cells), so a path bends round nothing in particular the way a\n## path does, and keeps its width while it does (`_near_road`). Where they meet\n## the river they meet it at a ford.\n##\n',
            '## Each is a line of cells, and a cell is on a path if it is within `ROAD_HALF` of\n## one - measured from a point shoved about by value noise (`ROAD_WANDER`, over\n## `ROAD_BEND` cells), so a path bends round nothing in particular the way a path\n## does. Where they meet the river they meet it at a ford.\n##\n'),
    ],
    'scripts/ground.gd': [
        cut('\t\t\treach = WASH\n\t\telif theirs == World.ROADED:\n\t\t\treach = PATH_REACH\n\t\tvar points := _ragged(cell, side, reach)\n',
            '\t\t\treach = WASH\n\t\tvar points := _ragged(cell, side, reach)\n'),
        cut("const PATH_SHARE := 60\n## How far a path's edge reaches into the ground beside it, as `REACH`: less,\n## and wandering less, because a path the width of the walking is the same\n## width all along, and the frontiers' bite made it a different one every cell.\nconst PATH_REACH := Vector2(3.0, 7.0)\nconst CRUMBS := 16\n",
            'const PATH_SHARE := 60\nconst CRUMBS := 16\n'),
    ],
}
