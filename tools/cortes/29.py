# 29 - Menús y partida guardada: la portada, el menú, salir, los botones en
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
    "scripts/key_pad.gd": [
        drop("const WIDE", "const TALL", "const DOWN", "var pad", "var _buttons", "var _keys",
             "func _ready", "func say", "func rect_of", "func _build", "func _tap"),
    ],
    "scripts/save_game.gd": [gone()],
    "scripts/slots.gd": [gone()],
    "scenes/slots.tscn": [gone()],
    "scenes/hud.tscn": [
        node("Do"), ext("9_pad"),
    ],
    "scripts/hud.gd": [
        drop("var _action", "const SIGNS", "func show_action"),
        lines("@onready var _do: KeyPad = $Do/Keys", "	_build_spot()"),
        # The spotlight on a key's button: it needs the buttons.
        # A multi-line string is not a member to `drop`: its lines are not indented.
        regex(r'^const SPOT_SHADER := """.*?"""\n', "", 1),
        drop("const SPOT_DARK", "const SPOT_IN", "const SPOT_FOR", "const SPOT_MARGIN",
             "const PULSE", "const GLOW", "var _spot", "var _ring",
             "var _spot_key", "var _spot_word", "var _spot_on", "var _spot_level",
             "var _spot_tween", "var _spot_since", "var _spot_place", "signal spot_ended",
             "func spotlight", "func unspot", "func _unspot", "func _key_rect",
             "func _fade_spot", "func _build_spot", "func _process", "func _draw_ring",
             "func _input"),
    ],
    "scripts/thought.gd": [
        regex(r', "key": &"\w+"(?:,\s*"word": "\w+")?', "", 6),
        lines("var _spot := Callable()"),
        cut('''func use_voice(voice: Speech, spot: Callable) -> void:
	_voice = voice
	_spot = spot''', '''func use_voice(voice: Speech) -> void:
	_voice = voice'''),
        cut('''## Says a line out loud, over his head, and lights its key if it has one. No
## beat, and no chime: he is talking, not stopping to think, and a chime at
## every line said was more nag than notice.''', '''## Says a line out loud, over his head. No beat, and no chime: he is talking,
## not stopping to think, and a chime at every line said was more nag than
## notice.'''),
        cut('''
	if row.has("key") and _spot.is_valid():
		_spot.call(row["key"], row.get("word", ""))'''),
    ],
    "scripts/speech.gd": [
        drop("var _box", "func on_screen"),
        lines("	_box = box.grow(1.0)"),
    ],
    "scripts/interior.gd": [drop("func store_rect")],
    "scenes/main.tscn": [node("QuitDialog"), node("Slots"), ext("4_quit"), ext("16_slots")],
    "scripts/bag.gd": [drop("func save", "func restore")],
    "scripts/main.gd": [
        cut('''	# What he says out loud the first time, and the key it is about lit up.
	_thought.use_voice(_says, func(key: StringName, word: String) -> void:
		_hud.spotlight(key, word, _says))''', '''	# What he says out loud the first time.
	_thought.use_voice(_says)'''),
        lines("	_hud.unspot()"),
        cut('''## the store, each lit with its key while the rest goes dark. Every step checks
## he is still in the room, because he can walk out halfway through.''',
            '''## the store. Every step checks he is still in the room, because he can walk
## out halfway through.'''),
        cut('''
	_hud.spotlight(&"gather", "", host.voice())
	await _hud.spot_ended'''),
        cut('''
	var room := _room
	_hud.spotlight(&"gather", "", host.voice(), func() -> Rect2:
		return get_viewport().get_canvas_transform() * room.store_rect())
	await _hud.spot_ended'''),
        drop("func _name_action"),
        lines("		_name_action()", "	_name_action()"),
        drop("var _quit", "var _slots", "var _title", "var _slot", "func _save", "func _restore_building", "func _saved_sites",
             "func _saved_building", "func _load"),
        cut('''
# --------------------------------------------------------------------------
# Saving and loading
# --------------------------------------------------------------------------
'''),
        cut('''	_quit.save_requested.connect(func() -> void: _slots.open_to_save(_title, _slot))
	_slots.chosen.connect(_save)
	if SaveGame.resume != SaveGame.NEW:
		_slot = SaveGame.resume
		SaveGame.resume = SaveGame.NEW
		_load(SaveGame.read(_slot))
	else:
		_wake()
''', '''	_wake()
'''),
    ],
}
