# 64 - La gente en el minimapa: cada aldeano despierto es un punto ocre en el
# mapa de la esquina, que se mueve con él, con la admiración encima si tiene
# algo para ti; nadie bajo la niebla.

CUTS = {
    "scripts/village.gd": [
        drop("func about_now"),
    ],
    "scripts/hud.gd": [
        drop("func watch_people"),
    ],
    "scripts/main.gd": [
        lines("	_hud.watch_people(_village.about_now, _beckoning)"),
    ],
    "scripts/minimap.gd": [
        drop("func _draw_people", "func _seen"),
        cut('''## changes: building it is the dear part.
##
## The villagers are on it too, as dots of their own colour, with the mark of
## one who has something for you over them, as on the map screen; nobody under
## the mist, which would give away where people live.''',
            '''## changes: building it is the dear part.'''),
        cut('''const YOU_TONE := Color(0.98, 0.95, 0.86)
## Them: smaller, ochre, ringed the same, so they are people and not you.
const FOLK := 1.5
const FOLK_TONE := Color(0.90, 0.58, 0.24)
''',
            '''const YOU_TONE := Color(0.98, 0.95, 0.86)
'''),
        cut('''var mission := Callable()
## Who -> where in the world (`Village.about_now`), and who of them beckons.
var people := Callable()
var beckoning := Callable()
var _fog: ImageTexture = null
var _blocks := PackedByteArray()
''',
            '''var mission := Callable()
var _fog: ImageTexture = null
'''),
        lines("	_blocks = blocks", "	_draw_people(origin, window)"),
    ],
}
