# 30 - Menús y partida guardada: la portada, el menú, salir, los botones en
# pantalla, las instrucciones y guardar.
CUTS = {
    "scripts/campfire.gd": [drop("func nights", "func resume")],
    "scripts/splash.gd": [gone()],
    "scenes/splash.tscn": [gone()],
    "scripts/menu.gd": [gone()],
    "scenes/menu.tscn": [gone()],
    "scripts/quit_dialog.gd": [gone()],
    "scenes/quit_dialog.tscn": [gone()],
    "scripts/instructions.gd": [gone()],
    "scenes/instructions.tscn": [gone()],
    "scripts/key_pad.gd": [gone()],
    "scripts/save_game.gd": [gone()],
    "scenes/hud.tscn": [
        node("Do"), node("Open"), ext("9_pad"),
    ],
    "scenes/main.tscn": [node("QuitDialog"), ext("4_quit")],
    "scripts/bag.gd": [drop("func save", "func restore")],
    "scripts/main.gd": [
        drop("var _quit", "func _save", "func _restore_building", "func _saved_sites",
             "func _saved_building", "func _load"),
        cut('''
# --------------------------------------------------------------------------
# Saving and loading
# --------------------------------------------------------------------------
'''),
        cut('''	_quit.save_requested.connect(_save)
	if SaveGame.resume:
		SaveGame.resume = false
		_load(SaveGame.read())
	else:
		_wake()
''', '''	_wake()
'''),
    ],
}
