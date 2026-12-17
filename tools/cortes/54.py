# 54 - El tejo: el último hallazgo que crece pasa a ser material, en el hueco de
# la bolsa de la madera, y los maestros que lo pedían como hallazgo lo piden
# como material.

CUTS = {
    "scripts/bag.gd": [
        cut('''	&"resin": "resina", &"flax": "lino", &"yew": "tejo"}''',
            '''	&"resin": "resina", &"flax": "lino"}'''),
        cut('''## `CARRY`: oak and yew with the wood, obsidian and resin with the stone, flax
## with the herb. Ten logs is an armful whatever tree they came off, and the bag
## is not a set of ten pockets.
const SHARES := {&"oak": &"wood", &"yew": &"wood", &"obsidian": &"stone", &"resin": &"stone",
	&"flax": &"herb"}''',
            '''## `CARRY`: oak with the wood, obsidian and resin with the stone, flax with the
## herb. Ten logs is an armful whatever tree they came off, and the bag is not a
## set of ten pockets.
const SHARES := {&"oak": &"wood", &"obsidian": &"stone", &"resin": &"stone", &"flax": &"herb"}'''),
        cut('''var carried := {&"wood": 0, &"oak": 0, &"yew": 0, &"stone": 0, &"obsidian": 0,
	&"resin": 0, &"herb": 0, &"flax": 0, &"fish": 0, &"meat": 0}''',
            '''var carried := {&"wood": 0, &"oak": 0, &"stone": 0, &"obsidian": 0, &"resin": 0,
	&"herb": 0, &"flax": 0, &"fish": 0, &"meat": 0}'''),
        cut('''	# And obsidian, resin, flax and yew carried as finds are materials now, as
	# much as fits.
	for find: int in [Errand.OBSIDIAN, Errand.RESIN, Errand.FLAX, Errand.YEW]:''',
            '''	# And obsidian, resin and flax carried as finds are materials now, as much
	# as fits.
	for find: int in [Errand.OBSIDIAN, Errand.RESIN, Errand.FLAX]:'''),
    ],
    "scripts/errand.gd": [
        cut('''## master's tool is paid for out of it and then out of the bag. Four of them
## are a `material` besides: obsidian and resin go into the bag like stone, flax
## like herb and yew like wood, so their errands count and hand over the
## material, not a find.''',
            '''## master's tool is paid for out of it and then out of the bag. Three of them
## are a `material` besides: obsidian and resin go into the bag like stone, and
## flax like herb, so their errands count and hand over the material, not a find.'''),
        lines('		"material": &"yew",'),
    ],
    "scripts/harvestable.gd": [
        cut('''## grows back), and an outcrop of obsidian worn away. All four are materials,
## sharing the bag with the wood, the stone or the herb (`Bag.SHARES`).''',
            '''## grows back), and an outcrop of obsidian worn away. The yew hands over its
## find (`find`) instead of a material, a little at a time; the other three are
## materials, sharing the bag with the stone or the herb (`Bag.SHARES`).'''),
        cut('''		"gives": &"yew", "amount": 1, "becomes": STUMP,''',
            '''		"gives": &"", "find": Errand.YEW, "amount": 1, "becomes": STUMP,'''),
    ],
    "scripts/toolkit.gd": [
        cut('''	AXE: {"name": "Hacha de obsidiana",
		"costs": {&"wood": 4, &"stone": 4, &"obsidian": 1, &"yew": 1}, "finds": {},''',
            '''	AXE: {"name": "Hacha de obsidiana", "costs": {&"wood": 4, &"stone": 4, &"obsidian": 1},
		"finds": {Errand.YEW: 1},'''),
        cut('''	PICK: {"name": "Pico de asta", "costs": {&"wood": 3, &"stone": 5, &"yew": 1},
		"finds": {Errand.ANTLERS: 1},''',
            '''	PICK: {"name": "Pico de asta", "costs": {&"wood": 3, &"stone": 5},
		"finds": {Errand.ANTLERS: 1, Errand.YEW: 1},'''),
        cut('''	HOE: {"name": "Arado", "costs": {&"wood": 5, &"stone": 4, &"flax": 1, &"yew": 1},
		"finds": {},''',
            '''	HOE: {"name": "Arado", "costs": {&"wood": 5, &"stone": 4, &"flax": 1},
		"finds": {Errand.YEW: 1},'''),
    ],
    "scripts/bench.gd": [
        cut('''			# Some are all materials now: no finds, and no " + " after them.
			var bill := Bag.bill(master["costs"])
			if not master["finds"].is_empty():
				bill += " + " + Toolkit.finds_bill(master["finds"])
''',
            '''			var bill := "%s + %s" % [Bag.bill(master["costs"]), Toolkit.finds_bill(master["finds"])]
'''),
    ],
    "scripts/handover.gd": [
        lines('	&"yew": preload("res://assets/ui/icon_yew.png"),'),
    ],
    "scripts/hud.gd": [
        lines('	&"yew": $Panel/Box/Bag/Yew/Count,', '	&"yew": $Panel/Box/Store/Yew/Count,'),
    ],
    "scripts/craft_menu.gd": [
        lines('	&"yew": $Center/Panel/Box/Columns/Bag/Counters/Yew/Count,'),
        cut('''## What you carry of the errands' finds - a shell or antlers on your way to
## whoever asked. Not yew, obsidian, resin or flax, which are materials and
## counted with them. Under him, three to a row: the bag's column is already
## the height of the screen.''',
            '''## What you carry of the errands' finds - the yew you fell, and a shell or
## antlers on your way to whoever asked. Not obsidian, resin or flax, which are
## materials and counted with them. Under him, three to a row: the bag's column
## is already the height of the screen.'''),
    ],
    "scripts/bubble.gd": [
        cut('''&"flax", &"resin",
	&"yew"]''', '''&"flax", &"resin"]'''),
    ],
    "scenes/hud.tscn": [
        node("Yew", "Panel/Box/Bag"), node("Yew", "Panel/Box/Store"), ext("19_yew"),
    ],
    "scenes/craft_menu.tscn": [
        node("Yew", "Center/Panel/Box/Columns/Bag/Counters"), ext("17_yew"),
    ],
}
