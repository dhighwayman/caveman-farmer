# 75 - Briznas de hierba: matas de hierba sueltas por la llanada, de PixelLab,
# que se mecen con la brisa y se apartan al pisarlas como las flores.

CUTS = {
    'scripts/world.gd': [
        cut('## and it says no to nearly half the cells before anything is eased.\nstatic func _flower_at(cell: Vector2i) -> int:\n\tvar dice := roll(cell, 86028121)\n',
            '## and it says no to nearly half the cells before anything is eased.\nstatic func adorn_at(cell: Vector2i) -> int:\n\tvar dice := roll(cell, 86028121)\n'),
        cut('## everything else here: a clump of daisies you noticed is still there tomorrow.\n## A flower if one grows there, else perhaps a tuft of grass (`_blades_at`).\nstatic func adorn_at(cell: Vector2i) -> int:\n\tvar flower := _flower_at(cell)\n\treturn flower if flower >= 0 else _blades_at(cell)\n\n\n## Whether a picture of `decor.png` is a flower, and not grass: bees visit the\n## one and not the other.\nstatic func flowers(picture: int) -> bool:\n\tfor adorn: Dictionary in ADORNS.values():\n\t\tif adorn.has("blades_from") and picture >= adorn["blades_from"] \\\n\t\t\t\tand picture < adorn["blades_from"] + adorn["blades_kinds"]:\n\t\t\treturn false\n\treturn true\n\n\n## A tuft of grass blades where no flower grows: `blades` percent of the cells\n## of a zone that has them, scattered evenly - grass is everywhere, not in\n## meadows - one of `blades_kinds` pictures from `blades_from`. The same places\n## as flowers refuse them refuse it, and the village\'s plots.\nstatic func _blades_at(cell: Vector2i) -> int:\n\tvar dice := roll(cell, 39916801)\n\tif dice >= BLADES_MOST:\n\t\treturn -1\n\tvar zone := zone_at(cell)\n\tif not ADORNS.has(zone) or not ADORNS[zone].has("blades"):\n\t\treturn -1\n\tvar adorn: Dictionary = ADORNS[zone]\n\tif dice >= adorn["blades"] or (in_clearing(cell) and _on_plot(cell)):\n\t\treturn -1\n\tif prop_at(cell) != Harvestable.GONE or _water_ring(cell) != 0 or on_road(cell):\n\t\treturn -1\n\tif _on_earth(cell, ZONES[zone]["lush"]):\n\t\treturn -1\n\treturn int(adorn["blades_from"]) + roll(cell, 15485867) % int(adorn["blades_kinds"])\n\n\n## The roll comes before the zone and the field, because it is the cheap question\n',
            '## everything else here: a clump of daisies you noticed is still there tomorrow.\n##\n## The roll comes before the zone and the field, because it is the cheap question\n'),
        cut('}\n## The highest `blades` in `ADORNS`: the cheap roll that says no first.\nconst BLADES_MOST := 10\n\n',
            '}\n\n'),
        cut('\tLLANADA: {"from": 0, "kinds": [4, 3, 3], "thick": 55, "stray": 1,\n\t\t"meadow": 0.58, "edge": 0.08, "blades": 10, "blades_from": 10, "blades_kinds": 4},\n}\n',
            '\tLLANADA: {"from": 0, "kinds": [4, 3, 3], "thick": 55, "stray": 1,\n\t\t"meadow": 0.58, "edge": 0.08},\n}\n'),
        cut('## through - which is also where you would least expect one.\n##\n## Grass grows among them (`blades`, lesson 75): tufts that are only walked\n## through like the flowers, sway in the same breeze and are parted by the same\n## feet, but evenly over the zone and not in meadows - the pictures after the\n## flowers\' (`blades_from`, `blades_kinds`), and never visited by bees.\nconst DECOR := preload("res://assets/decor.png")\n',
            '## through - which is also where you would least expect one.\nconst DECOR := preload("res://assets/decor.png")\n'),
    ],
    'scripts/ground.gd': [
        cut('\t\t\tbloom.offset.y = World.DECOR_CELL.y * 0.5 - World.DECOR_BASE\n\t\t\tif World.flowers(frame) and World.roll(cell, 7727) < Bees.SHARE:\n\t\t\t\tvar bees := Bees.new()\n',
            '\t\t\tbloom.offset.y = World.DECOR_CELL.y * 0.5 - World.DECOR_BASE\n\t\t\tif World.roll(cell, 7727) < Bees.SHARE:\n\t\t\t\tvar bees := Bees.new()\n'),
    ],
}
