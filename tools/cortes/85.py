# 85 - Las cuevas: una boca al pie de cada macizo de riscos lleva a un
# laberinto oscuro, cavado con una semilla, con roca y obsidiana que picar.

CUTS = {
    'scripts/cave.gd': [gone()],
    'scripts/main.gd': [
        cut('\t_quit.say("Guardada en el hueco %d." % (slot + 1))\n\n\n## Where he is in the world while he is in a room or a cave: at its door.\nfunc _outside() -> Vector2:\n\tif _cave:\n\t\treturn Cave.outside(_cave.index)\n\treturn _inside_of.position + House.OUTSIDE\n\n',
            '\t_quit.say("Guardada en el hueco %d." % (slot + 1))\n\n'),
        cut('\t\t# the door.\n\t\t"at": _outside() if _indoors else _player.position,\n\t\t"heading": _player.heading(),\n',
            '\t\t# the door.\n\t\t"at": _inside_of.position + House.OUTSIDE if _indoors else _player.position,\n\t\t"heading": _player.heading(),\n'),
        cut('func _homes() -> Dictionary:\n\tif not (_room or not _indoors and World.in_clearing(_player_cell())):\n\t\treturn {}\n',
            'func _homes() -> Dictionary:\n\tif not (_indoors or World.in_clearing(_player_cell())):\n\t\treturn {}\n'),
        cut('\n## In a cave the key quarries what is ahead, and a dish in your hands is\n## eaten; there is nothing else down there.\nfunc _intent_in_cave() -> Array:\n\tvar at := _target(_player_cell())\n\tvar prop: Harvestable = _streamer.props.get(at)\n\tif prop and prop.workable():\n\t\tif Harvestable.KINDS[prop.kind]["action"] == Player.SWING \\\n\t\t\t\tand _bag.helping(prop.kind) == Toolkit.NONE:\n\t\t\treturn ["Golpear", _work.bind(at)]\n\t\treturn [Harvestable.KINDS[prop.kind]["verb"], _work.bind(at)]\n\tif _bag.held == Bag.DISH and _bag.dishes.has(_bag.eating) and _energy < MAX_ENERGY:\n\t\treturn ["Comer", _eat.bind(_bag.eating)]\n\treturn []\n\n\n## The action key in a room: the store, if you are at it with something for it -\n',
            '\n## The action key in a room: the store, if you are at it with something for it -\n'),
        cut('func _intent() -> Array:\n\tif _cave:\n\t\treturn _intent_in_cave()\n\tif _indoors:\n',
            'func _intent() -> Array:\n\tif _indoors:\n'),
        cut('\t\treturn _worked[cell]\n\tvar number := Cave.holding(cell)\n\tif number >= 0:\n\t\treturn _caves[number].rock_at(cell)\n\treturn World.prop_at(cell)\n',
            '\t\treturn _worked[cell]\n\treturn World.prop_at(cell)\n'),
        cut('\t\t_regrows.erase(cell)\n\t\tvar number := Cave.holding(cell)\n\t\tif number >= 0:\n\t\t\t# Back to what the cave was dug with, and stood up if he is in it.\n\t\t\t_worked.erase(cell)\n\t\t\tif _cave and _cave.index == number and not _streamer.props.has(cell):\n\t\t\t\t_streamer.place(cell, _prop_kind(cell))\n\t\t\tcontinue\n\t\tvar prop: Harvestable = _streamer.props.get(cell)\n',
            '\t\t_regrows.erase(cell)\n\t\tvar prop: Harvestable = _streamer.props.get(cell)\n'),
        cut("\t\t_worked[cell] = Harvestable.GONE\n\t\t# A cave's rock is there again in a few days: it is rock all the way.\n\t\tif Cave.holding(cell) >= 0:\n\t\t\t_regrows[cell] = _clock.now() + Cave.REGROWS\n\t\t_streamer.forget(cell))\n",
            '\t\t_worked[cell] = Harvestable.GONE\n\t\t_streamer.forget(cell))\n'),
        cut('\t_player.face(Vector2.DOWN)\n\t_limit_camera()\n\t_player.get_node("Camera2D").reset_smoothing()\n\t_crossing = false\n\n\n## Into a cave, behind a blink like a door: the ground put away as for a\n## room, the cave\'s rock stood up where it has not been quarried (or has come\n## back), and the camera free to follow him round it, stopped at its rock.\nfunc _enter_cave(number: int) -> void:\n\t_crossing = true\n\tawait _hud.blink()\n\t_indoors = true\n\t_cave = _caves[number]\n\t_weather.indoors = true\n\t_hud.show_minimap(false)\n\t_ground.visible = false\n\t_ground.process_mode = Node.PROCESS_MODE_DISABLED\n\tfor cell: Vector2i in _cave.rocks():\n\t\tvar kind := _prop_kind(cell)\n\t\tif kind != Harvestable.GONE and not _streamer.props.has(cell):\n\t\t\t_streamer.place(cell, kind)\n\t_player.position = _cave.arrival()\n\t_player.face(Vector2.UP)\n\t_cave.enter(_player)\n\tvar camera: Camera2D = _player.get_node("Camera2D")\n\tvar view := _cave.view()\n\tcamera.limit_left = int(view.position.x)\n\tcamera.limit_top = int(view.position.y)\n\tcamera.limit_right = int(view.end.x)\n\tcamera.limit_bottom = int(view.end.y)\n\tcamera.reset_smoothing()\n\t_thought.think(&"cueva")\n\t_crossing = false\n\n\n## And out at its mouth, the world streamed back round him - which lets the\n## cave\'s rocks go, since no square of the world has them in.\nfunc _leave_cave() -> void:\n\t_crossing = true\n\tawait _hud.blink()\n\t_indoors = false\n\t_weather.indoors = false\n\t_hud.show_minimap(true)\n\t_ground.visible = true\n\t_ground.process_mode = Node.PROCESS_MODE_INHERIT\n\t_player.position = Cave.outside(_cave.index)\n\t_cave.leave()\n\t_cave = null\n\t_player.face(Vector2.DOWN)\n\t_stream()\n\t_limit_camera()\n',
            '\t_player.face(Vector2.DOWN)\n\t_limit_camera()\n'),
        cut('\tvar straight: Array[Vector2] = [point]\n\tif _cave:\n\t\tvar open := func(cell: Vector2i) -> bool:\n\t\t\treturn _cave.walkable(cell) and not Harvestable.blocks(_prop_kind(cell))\n\t\treturn Route.points(_player.position,\n\t\t\tRoute.find(_player_cell(), Grid.world_to_cell(point), open), point, open)\n\tif _indoors:\n',
            '\tvar straight: Array[Vector2] = [point]\n\tif _indoors:\n'),
        cut('\t\t\t\t_go_in(building)\n\t\t\t\treturn\n\t\tfor number in Cave.MOUTHS.size():\n\t\t\tif _player.position.distance_to(Cave.mouth_spot(number)) < Cave.ENTER:\n\t\t\t\t_enter_cave(number)\n\t\t\t\treturn\n',
            '\t\t\t\t_go_in(building)\n\t\t\t\treturn\n'),
        cut('\t\t\t_set_down(at)\n\tif _cave:\n\t\tif _cave.leaving(_player.position):\n\t\t\t_leave_cave()\n\t\t\treturn\n\t\t_aim(_player_cell())\n\t\t_name_action()\n\t\treturn\n\tif _indoors:\n',
            '\t\t\t_set_down(at)\n\tif _indoors:\n'),
        cut('\t\tmove_child(_rooms[kind], _entities.get_index())\n\t# The caves too, and their mouths in the crags.\n\tfor number in Cave.MOUTHS.size():\n\t\t_caves[number] = Cave.dig(number)\n\t\tadd_child(_caves[number])\n\t\tmove_child(_caves[number], _entities.get_index())\n\t\t_entities.add_child(Cave.mouth(number))\n\t# The cook keeps his fire in: it is what he cooks on.\n',
            '\t\tmove_child(_rooms[kind], _entities.get_index())\n\t# The cook keeps his fire in: it is what he cooks on.\n'),
        cut("var _indoors := false\n## The caves (`Cave`, by their mouth's number), and the one he is in: inside\n## one he is `_indoors` too, with no `_room`.\nvar _caves := {}\nvar _cave: Cave = null\n## Whose bench is open, or was last: who is making for you, or -1.\n",
            'var _indoors := false\n## Whose bench is open, or was last: who is making for you, or -1.\n'),
    ],
    'scripts/streamer.gd': [
        cut("\n## A prop on a cell no sweep reaches - a cave's - brought in by hand with its\n## trunk, and let go by the next sweep like any other, since no square of the\n## world has it in.\nfunc place(cell: Vector2i, kind: int) -> void:\n\t_add_prop(cell, kind)\n\t_add_trunk(cell)\n\n\n## A prop that has gone from its cell for good: picked up, or burnt to nothing.\n",
            '\n## A prop that has gone from its cell for good: picked up, or burnt to nothing.\n'),
    ],
    'scripts/night_light.gd': [
        cut("\n## A light to see by where it is always dark - a cave's: as strong as a\n## fire's, barely trembling, `reach` round.\nstatic func lamp(reach: float, colour: Color) -> NightLight:\n\treturn _made(reach, colour, 1.0, 0.02)\n\n\nstatic func _made(reach: float, colour: Color, strength: float, flicker: float) -> NightLight:\n",
            '\nstatic func _made(reach: float, colour: Color, strength: float, flicker: float) -> NightLight:\n'),
    ],
    'scripts/clock.gd': [
        cut('\tcolor = PHASES[_phase]["tint"].lerp(PHASES[next]["tint"],\n\t\t_elapsed / SECONDS_PER_PHASE) * Weather.tint * Cave.shade\n\ttint = color\n',
            '\tcolor = PHASES[_phase]["tint"].lerp(PHASES[next]["tint"],\n\t\t_elapsed / SECONDS_PER_PHASE) * Weather.tint\n\ttint = color\n'),
        cut('\t# what makes dusk feel like dusk falling. A rainy day greys it all\n\t# (`Weather.tint`), and a cave is dark whatever the hour (`Cave.shade`).\n\tvar next := (_phase + 1) % PHASES.size()\n',
            '\t# what makes dusk feel like dusk falling. A rainy day greys it all\n\t# (`Weather.tint`).\n\tvar next := (_phase + 1) % PHASES.size()\n'),
    ],
    'scripts/world.gd': [
        cut('static func prop_at(cell: Vector2i) -> int:\n\tif in_clearing(cell) or on_road(cell) or Cave.by_mouth(cell):\n\t\treturn Harvestable.GONE\n',
            'static func prop_at(cell: Vector2i) -> int:\n\tif in_clearing(cell) or on_road(cell):\n\t\treturn Harvestable.GONE\n'),
    ],
    'scripts/thought.gd': [
        cut('\t\t"draws": [preload("res://assets/ui/icon_map.png")], "key": &"map"},\n\t&"cueva": {"says": "Qué oscuro. Aquí dentro la roca esconde obsidiana y piedra para picar {gather}.",\n\t\t"draws": [&"pick", &"arrow", &"obsidian", &"plus", &"stone"]},\n\t&"cimientos": {"says": "Ya tengo para el suelo. Lo llevo al sitio marcado y lo entrego {gather}.",\n',
            '\t\t"draws": [preload("res://assets/ui/icon_map.png")], "key": &"map"},\n\t&"cimientos": {"says": "Ya tengo para el suelo. Lo llevo al sitio marcado y lo entrego {gather}.",\n'),
    ],
    'scripts/instructions.gd': [
        cut('\t\t"En el minimapa son puntos ocres, y en el mapa (M) se ven enteros. De noche duermen en casa."],\n\t["¿Hay cuevas?",\n\t\t"Tres, al pie de los riscos grandes: entras andando por la boca. Dentro está oscuro y los pasillos son un laberinto; en los fondos sin salida hay rocas y obsidiana que picar (mejor con el pico). Lo que picas vuelve a estar a los tres días. Para salir, vuelve al pasillo por el que entraste, donde entra la luz del día."],\n\t["¿Llueve?",\n',
            '\t\t"En el minimapa son puntos ocres, y en el mapa (M) se ven enteros. De noche duermen en casa."],\n\t["¿Llueve?",\n'),
    ],
}
