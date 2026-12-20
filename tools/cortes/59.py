# 59 - Las instrucciones a mano: el menú de Esc de la partida tiene un botón
# «Instrucciones» que abre la lista de teclas del menú sin salir del juego.

CUTS = {
    "scripts/quit_dialog.gd": [
        cut('''## is; it asks, and `main.gd`, which owns every piece of state, answers with `say`.
##
## The keys are there too, for the same reason: the menu's list of them, opened
## over the stopped game, so you need not leave it to look one up.
''', '''## is; it asks, and `main.gd`, which owns every piece of state, answers with `say`.
'''),
        lines("signal help_requested", "var _help: Button", "_help.visible =", "_help.pressed.connect"),
    ],
    "scenes/quit_dialog.tscn": [node("Help", "Center/Panel/Box")],
    "scenes/main.tscn": [node("Instructions"), ext("18_help")],
    "scripts/main.gd": [drop("var _help"), lines("_quit.help_requested.connect")],
}
