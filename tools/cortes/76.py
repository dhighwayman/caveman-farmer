# 76 - Pajaros: bandadas de gorriones y petirrojos de PixelLab picoteando en la
# llanada, o uno posado en un arbol, que salen volando a trompicones al acercarte.

CUTS = {
    "scripts/bird.gd": [gone()],
    'scripts/world.gd': [
        cut('\n## Which birds have a flock on a cell, or `Bird.NONE`: a roll against\n## `Bird.KINDS`\' `share` on open ground where no animal lives, or against its\n## `trees` on a cell a tree grows on, where one sits up in it (`Bird` knows\n## which from the tree being there). In the forest only up trees.\nstatic func bird_at(cell: Vector2i) -> int:\n\tvar dice := roll(cell, 70001) * 100 + roll(cell, 81013)\n\tvar tree := prop_at(cell) == Harvestable.TREE\n\tvar zone := zone_at(cell)\n\tfor kind: int in Bird.KINDS:\n\t\tvar row: Dictionary = Bird.KINDS[kind]\n\t\tif dice >= (row["trees"] if tree else row["share"]):\n\t\t\tcontinue\n\t\tif not zone in row["zones"] and not (tree and zone == BOSQUE):\n\t\t\tcontinue\n\t\tif not tree and (not walkable(cell) or prop_at(cell) != Harvestable.GONE \\\n\t\t\t\tor _water_ring(cell) != 0 or on_road(cell) or in_clearing(cell) \\\n\t\t\t\tor critter_at(cell) != Critter.NONE):\n\t\t\treturn Bird.NONE\n\t\treturn kind\n\treturn Bird.NONE\n\n\n## The tree beside a cell, for a squirrel to run up - or the cell itself, which\n',
            '\n## The tree beside a cell, for a squirrel to run up - or the cell itself, which\n'),
    ],
    'scripts/streamer.gd': [
        cut('\n## A flock on the ground, a little off the middle of its cell, or a bird up the\n## tree on it - if the tree is still standing, and the ground untouched.\nfunc _add_birds(home: Vector2i, kind: int) -> void:\n\tvar flock := Bird.new()\n\tflock.kind = kind\n\tflock.home = home\n\tflock.watch = player\n\tif World.prop_at(home) == Harvestable.TREE:\n\t\tvar tree: Harvestable = props.get(home)\n\t\tif not tree or tree.kind != Harvestable.TREE:\n\t\t\treturn\n\t\tflock.perched = true\n\t\tflock.position = tree.position\n\telif untouched.call(home):\n\t\tflock.position = Grid.cell_to_world(home) + (World.prop_offset(home) * 0.5).round()\n\telse:\n\t\treturn\n\tflock.fled.connect(func() -> void:\n\t\tflown[home] = clock.now()\n\t\tbirds.erase(home))\n\tentities.add_child(flock)\n\tbirds[home] = flock\n\n\n## An animal at home, a little off the middle of its cell, and its tree if it\n',
            '\n## An animal at home, a little off the middle of its cell, and its tree if it\n'),
        cut('\t\t_add_critter(home[0], home[1])\n\tfor nest: Array in nests:\n\t\t_add_birds(nest[0], nest[1])\n\tfor cell: Vector2i in props:\n',
            '\t\t_add_critter(home[0], home[1])\n\tfor cell: Vector2i in props:\n'),
        cut('\t\t\t\t\thomes.append([cell, animal])\n\t\t\tif not birds.has(cell):\n\t\t\t\tvar bird := World.bird_at(cell)\n\t\t\t\tif bird != Bird.NONE and now - flown.get(cell, -Bird.AWAY) >= Bird.AWAY:\n\t\t\t\t\tnests.append([cell, bird])\n\t\t\tif not decked.call(cell) and World.has_shoal(cell, moved.call()):\n',
            '\t\t\t\t\thomes.append([cell, animal])\n\t\t\tif not decked.call(cell) and World.has_shoal(cell, moved.call()):\n'),
        cut('\tvar homes := []\n\tvar nests := []\n\tvar now := clock.now()\n',
            '\tvar homes := []\n\tvar now := clock.now()\n'),
        cut('\t\t\tcritters.erase(home)\n\tfor home: Vector2i in birds.keys():\n\t\tif not live.has_point(home):\n\t\t\tbirds[home].queue_free()\n\t\t\tbirds.erase(home)\n\tfor old in walls.get_children():\n',
            '\t\t\tcritters.erase(home)\n\tfor old in walls.get_children():\n'),
        cut('var fled := {}\n## Cell -> the flock of birds on it (`Bird`), and when each flock last flew off,\n## the same way: a flock is on the ground, or a bird up a tree, never both.\nvar birds := {}\nvar flown := {}\n## Cell -> the disc of a solid prop, so felling it takes away just that one.\n',
            'var fled := {}\n## Cell -> the disc of a solid prop, so felling it takes away just that one.\n'),
    ],
}
