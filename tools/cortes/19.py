# 19 - Hablar con dibujos: el que tienes delante se ilumina, la tecla de
# acción le habla, y contesta con un bocadillo de pictogramas.
CUTS = {
    "scripts/folk.gd": [
        cut(''', "says": [&"rod"]},''', '''},'''),
        cut('''##
## `says` is what they tell you when you go up to them and press the action
## key: a row of pictograms (`Bubble.GLYPHS`), because nobody has words yet -
## what they are about, more or less.
''', ""),
    ],
    "scripts/village.gd": [
        drop("const TALK", "func ahead"),
    ],
    "scripts/villager.gd": [
        drop("signal finished_speaking", "var _speech", "func highlight", "func say"),
        cut('''	_face(Player.SOUTH)
	_speech = Speech.new()
	_speech.finished.connect(finished_speaking.emit)
	add_child(_speech)''', '''	_face(Player.SOUTH)'''),
    ],
    "scripts/main.gd": [
        drop("func _talk"),
        cut('''
# --------------------------------------------------------------------------
# People
# --------------------------------------------------------------------------
'''),
        cut('''	var prop: Harvestable = _streamer.props.get(_target(cell))
	var person := _village.ahead(false)
	if person:
		aim = person
	elif prop and prop.workable():''', '''	var prop: Harvestable = _streamer.props.get(_target(cell))
	if prop and prop.workable():'''),
        cut('''	# Somebody in front of you: the key is for them. Before anything on the
	# ground, because you would not pick a pebble up while somebody is talking
	# to you.
	var person := _village.ahead(false)
	if person:
		_talk(person)
		return
'''),
        cut('''## The action key in a room: whoever works here, if you are facing them, or
## the hearth.
func _act_indoors() -> void:
	var person := _village.ahead(true)
	if person:
		_talk(person)
		return
	# At the hearth''', '''## The action key in a room: the hearth.
func _act_indoors() -> void:
	# At the hearth'''),
    ],
}
