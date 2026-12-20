# 49 - Lino y resina: dos hallazgos que pasan a ser materiales, cada uno en el
# hueco de la bolsa de otro (la resina con la piedra y la obsidiana, el lino con
# la hierba).

# 49 - El tejo: el último hallazgo que crece pasa a ser material, en el hueco de
# la bolsa de la madera, y los maestros que lo pedían como hallazgo lo piden
# como material.

CUTS = {
    "scripts/bag.gd": [
        cut('''	&"resin": "resina", &"flax": "lino", &"yew": "tejo"}''',
            '''	&"resin": "resina", &"flax": "lino"}'''),
        cut('''## `carry`: oak and yew with the wood, obsidian and resin with the stone, flax
## with the herb. Ten logs is an armful whatever tree they came off, and the bag
## is not a set of ten pockets.
const SHARES := {&"oak": &"wood", &"yew": &"wood", &"obsidian": &"stone", &"resin": &"stone",
	&"flax": &"herb"}''',
            '''## `carry`: oak with the wood, obsidian and resin with the stone, flax with the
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
        cut('''	&"fish": "pescado", &"meat": "carne", &"oak": "roble", &"obsidian": "obsidiana",
	&"resin": "resina", &"flax": "lino"}''',
            '''	&"fish": "pescado", &"meat": "carne", &"oak": "roble", &"obsidian": "obsidiana"}'''),
        cut('''## `carry`: oak with the wood, obsidian and resin with the stone, flax with the
## herb. Ten logs is an armful whatever tree they came off, and the bag is not a
## set of ten pockets.
const SHARES := {&"oak": &"wood", &"obsidian": &"stone", &"resin": &"stone", &"flax": &"herb"}''',
            '''## `carry`: oak with the wood, obsidian with the stone. Ten logs is an armful
## whatever tree they came off, and the bag is not a set of ten pockets.
const SHARES := {&"oak": &"wood", &"obsidian": &"stone"}'''),
        cut('''var carried := {&"wood": 0, &"oak": 0, &"stone": 0, &"obsidian": 0, &"resin": 0,
	&"herb": 0, &"flax": 0, &"fish": 0, &"meat": 0}''',
            '''var carried := {&"wood": 0, &"oak": 0, &"stone": 0, &"obsidian": 0, &"herb": 0,
	&"fish": 0, &"meat": 0}'''),
        cut('''	# And obsidian, resin and flax carried as finds are materials now, as much
	# as fits.
	for find: int in [Errand.OBSIDIAN, Errand.RESIN, Errand.FLAX]:
		if finds.has(find):
			add(Errand.KINDS[find]["material"], finds[find])
			finds.erase(find)
''',
            '''	# And obsidian carried as a find is the material now, as much as fits.
	if finds.has(Errand.OBSIDIAN):
		add(&"obsidian", finds[Errand.OBSIDIAN])
		finds.erase(Errand.OBSIDIAN)
'''),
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
        cut('''## master's tool is paid for out of it and then out of the bag. Three of them
## are a `material` besides: obsidian and resin go into the bag like stone, and
## flax like herb, so their errands count and hand over the material, not a find.''',
            '''## master's tool is paid for out of it and then out of the bag. One of them is
## a `material` besides: obsidian is mined into the bag like stone, so its
## errand counts and hands over the material, not a find.'''),
        lines('		"material": &"flax",', '		"material": &"resin",'),
    ],
    "scripts/harvestable.gd": [
        cut('''## grows back), and an outcrop of obsidian worn away. All four are materials,
## sharing the bag with the wood, the stone or the herb (`Bag.SHARES`).''',
            '''## grows back), and an outcrop of obsidian worn away. The yew hands over its
## find (`find`) instead of a material, a little at a time; the other three are
## materials, sharing the bag with the stone or the herb (`Bag.SHARES`).'''),
        cut('''		"gives": &"yew", "amount": 1, "becomes": STUMP,''',
            '''		"gives": &"", "find": Errand.YEW, "amount": 1, "becomes": STUMP,'''),
        cut('''## grows back), and an outcrop of obsidian worn away. The yew hands over its
## find (`find`) instead of a material, a little at a time; the other three are
## materials, sharing the bag with the stone or the herb (`Bag.SHARES`).''',
            '''## grows back), and an outcrop of obsidian worn away. The first three hand over
## their find (`find`) instead of a material, a little at a time; obsidian is a
## material, like the stone it shares the bag with (`Bag.SHARES`).'''),
        cut('''		"gives": &"resin", "amount": 1, "becomes": BLED,''',
            '''		"gives": &"", "find": Errand.RESIN, "amount": 1, "becomes": BLED,'''),
        cut('''		"gives": &"flax", "amount": 2, "becomes": PICKED_FLAX,''',
            '''		"gives": &"", "find": Errand.FLAX, "amount": 2, "becomes": PICKED_FLAX,'''),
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
        cut('''	ROD: {"name": "Caña de lino", "costs": {&"wood": 3, &"herb": 3, &"flax": 1},
		"finds": {Errand.SHELL: 1},''',
            '''	ROD: {"name": "Caña de lino", "costs": {&"wood": 3, &"herb": 3},
		"finds": {Errand.FLAX: 1, Errand.SHELL: 1},'''),
        cut('''	HOE: {"name": "Arado", "costs": {&"wood": 5, &"stone": 4, &"flax": 1},
		"finds": {Errand.YEW: 1},''',
            '''	HOE: {"name": "Arado", "costs": {&"wood": 5, &"stone": 4},
		"finds": {Errand.YEW: 1, Errand.FLAX: 1},'''),
    ],
    "scripts/handover.gd": [
        lines('	&"yew": preload("res://assets/ui/icon_yew.png"),'),
        lines('	&"resin": preload("res://assets/ui/icon_resin.png"),',
              '	&"flax": preload("res://assets/ui/icon_flax.png"),'),
    ],
    "scripts/hud.gd": [
        lines('	&"yew": $Panel/Box/Bag/Yew/Count,', '	&"yew": $Panel/Box/Store/Yew/Count,'),
        lines('	&"resin": $Panel/Box/Bag/Resin/Count,', '	&"flax": $Panel/Box/Bag/Flax/Count,',
              '	&"resin": $Panel/Box/Store/Resin/Count,', '	&"flax": $Panel/Box/Store/Flax/Count,'),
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
        lines('	&"resin": $Center/Panel/Box/Columns/Bag/Counters/Resin/Count,',
              '	&"flax": $Center/Panel/Box/Columns/Bag/Counters/Flax/Count,'),
        cut('''## What you carry of the errands' finds - the yew you fell, and a shell or
## antlers on your way to whoever asked. Not obsidian, resin or flax, which are
## materials and counted with them. Under him, three to a row: the bag's column
## is already the height of the screen.''',
            '''## What you carry of the errands' finds - the yew, resin and flax you
## gather, and a shell or antlers on your way to whoever asked. Not obsidian,
## which is a material and counted with them. Under him, three to a row: the
## bag's column is already the height of the screen.'''),
    ],
    "scripts/bubble.gd": [
        cut('''&"flax", &"resin",
	&"yew"]''', '''&"flax", &"resin"]'''),
        cut('''&"oak", &"obsidian", &"flax", &"resin"]''', '''&"oak", &"obsidian"]'''),
    ],
    "scenes/hud.tscn": [
        node("Yew", "Panel/Box/Bag"),
        node("Yew", "Panel/Box/Store"),
        ext("19_yew"),
        node("Resin", "Panel/Box/Bag"),
        node("Flax", "Panel/Box/Bag"),
        node("Resin", "Panel/Box/Store"),
        node("Flax", "Panel/Box/Store"),
        ext("17_resin"),
        ext("18_flax"),
    ],
    "scenes/craft_menu.tscn": [
        node("Yew", "Center/Panel/Box/Columns/Bag/Counters"),
        ext("17_yew"),
        cut('''theme_override_constants/v_separation = 3
columns = 3
''', '''theme_override_constants/v_separation = 3
columns = 2
'''),
        node("Resin", "Center/Panel/Box/Columns/Bag/Counters"),
        node("Flax", "Center/Panel/Box/Columns/Bag/Counters"),
        ext("15_resin"),
        ext("16_flax"),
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
}
