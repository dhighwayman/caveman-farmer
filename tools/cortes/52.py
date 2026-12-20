# 52 - El roble espera: no hay robles hasta que Urko tiene su carpintería, para
# no llenar la bolsa de una madera que nada pide todavía.

# 52 - El tejo y la resina al almacén: la carpintería guarda también el tejo y
# la cantería la resina, cada uno en su montón.

CUTS = {
    "scripts/streamer.gd": [
        cut("var wire: Callable\n## Whether oak grows yet: not until Urko's carpentry is up. Oak shares the bag\n## with wood (`Bag.SHARES`), and a bag full of oak that nothing wants yet left a\n## new player with no room for the wood the first buildings ask for. Until\n## then an oak is drawn, felled and gathered as the broadleaf it would be.\nvar oaks: Callable\n\n",
            'var wire: Callable\n\n'),
        cut('\tprop.kind = kind\n\tprop.look = _look(cell, kind)\n\tprop.position = Grid.cell_to_world(cell) + World.prop_offset(cell)\n',
            '\tprop.kind = kind\n\tprop.look = World.roll(cell, 6151)\n\tprop.position = Grid.cell_to_world(cell) + World.prop_offset(cell)\n'),
        cut('\tprops[cell] = prop\n\n\n## Which of its kind\'s looks a prop wears: the cell\'s roll, unless that is an\n## oak (`LOOKS`\' `gives`) before oaks grow, which is then its kind\'s first look.\nfunc _look(cell: Vector2i, kind: int) -> int:\n\tvar look := World.roll(cell, 6151)\n\tvar looks: Array = Harvestable.KINDS[kind]["looks"]\n\tvar at := look % looks.size()\n\tif Harvestable.LOOKS[looks[at]].get("gives", &"") == &"oak" and not oaks.call():\n\t\tlook -= at\n\treturn look\n\n\n## Gives every prop in the live square the look it should have now: when oaks\n## start growing, the broadleaves standing in for them become them in place.\nfunc relook() -> void:\n\tfor cell: Vector2i in props:\n\t\tvar prop: Harvestable = props[cell]\n\t\tvar look := _look(cell, prop.kind)\n\t\tif look != prop.look:\n\t\t\tprop.relook(look)\n\n',
            '\tprops[cell] = prop\n\n'),
    ],
    "scripts/harvestable.gd": [
        cut("\n## Wears another of its kind's looks from now on (`Streamer.relook`).\nfunc relook(value: int) -> void:\n\tlook = value\n\t_take_shape()\n\n\nfunc _take_shape() -> void:\n",
            '\nfunc _take_shape() -> void:\n'),
    ],
    "scripts/main.gd": [
        cut('\t_streamer.wire = _wire_prop\n\t_streamer.oaks = func() -> bool:\n\t\treturn _village.state(Folk.ELDER) >= Folk.HOUSED\n\tadd_child(_streamer)\n',
            '\t_streamer.wire = _wire_prop\n\tadd_child(_streamer)\n'),
        cut('\t_village.lessons[who] = Folk.HOUSED\n\tif who == Folk.ELDER:\n\t\t_streamer.relook()\n\t# They come over to say thank you, wherever they were: following him if he\n',
            '\t_village.lessons[who] = Folk.HOUSED\n\t# They come over to say thank you, wherever they were: following him if he\n'),
    ],
    "scripts/house.gd": [
        cut('"stores": [&"wood", &"oak", &"yew"]}', '"stores": [&"wood", &"oak"]}'),
        cut('"stores": [&"stone", &"obsidian", &"resin"]}', '"stores": [&"stone", &"obsidian"]}'),
    ],
    "scripts/interior.gd": [
        cut('Rect2(70, 130, 46, 28),\n\t\t\tRect2(148, 144, 40, 28)],', 'Rect2(70, 130, 46, 28)],'),
        cut('\t\t\t"at": Vector2(60, 112)},\n\t\t\t&"yew": {"art": preload("res://assets/interior/carpentry_yew.png"),\n\t\t\t"at": Vector2(140, 128)}}},',
            '\t\t\t"at": Vector2(60, 112)}}},'),
        cut('Rect2(138, 72, 32, 28), Rect2(54, 188, 32, 28)],', 'Rect2(138, 72, 32, 28)],'),
        cut('\t\t\t"at": Vector2(132, 60)},\n\t\t\t&"resin": {"art": preload("res://assets/interior/stoneyard_resin.png"),\n\t\t\t"at": Vector2(48, 176)}}},',
            '\t\t\t"at": Vector2(132, 60)}}},'),
    ],
}
