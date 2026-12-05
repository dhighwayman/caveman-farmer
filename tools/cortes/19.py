# 19 - Hablar con dibujos: el que tienes delante se ilumina, la tecla de
# acción le habla, y contesta con un bocadillo de pictogramas.
CUTS = {
    "scripts/folk.gd": [
        cut(''', "says": [&"rod"],
		"tells": "Vivo junto a la laguna. Algún día te enseñaré lo que sé del agua."},''', '''},'''),
        cut('''##
## `says` is what they tell you when you go up to them and press the action
## key: a row of pictograms (`Bubble.GLYPHS`) - what they are about, more or
## less - under `tells`, the same in words.
''', ""),
        drop("func telling"),
    ],
    "scripts/village.gd": [
        drop("const TALK", "func ahead", "const FORGET", "func tend"),
    ],
    "scripts/villager.gd": [
        drop("signal finished_speaking", "var _speech", "func highlight", "func say",
             "var met", "const GREETING", "const WAVE_HOP", "func greet"),
        cut('''	_face(Player.SOUTH)
	_speech = Speech.new()
	_speech.finished.connect(finished_speaking.emit)
	add_child(_speech)''', '''	_face(Player.SOUTH)'''),
    ],
    "scripts/main.gd": [
        drop("func _talk", "var _says"),
        lines("	_says = Speech.new()", "	_player.add_child(_says)", "	_village.tend()"),
        cut('''	# What he says out loud the first time.
	_thought.use_voice(_says)
'''),
        cut('''		# Quiet while he is talking: the two balloons hang in the same place.
		_room.ask(_room.near_hearth(_player.position) and not _says.busy(), RELIGHT)''',
            "		_room.ask(_room.near_hearth(_player.position), RELIGHT)"),
        cut('''## Whether the bag has no room for any more of this, and if so, says so: he
## strains under it, sweat flies, the bag's count flashes, and he says which -
## the bag, ten of it - over his head, because the strain only says that
## something is too much, and a full bag of logs is no reason not to pick up a
## stone.''', '''## Whether the bag has no room for any more of this, and if so, says so: he
## strains under it, sweat flies, and the bag's count flashes.'''),
        cut('''	if not _says.busy():
		_says.say([["No me cabe más %s en la bolsa." % Bag.NAMES[resource],
			&"bag", Bag.CARRY, resource]])
'''),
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
        cut('''	var person := _village.ahead(false)
	if person:
		return ["Hablar con %s" % Folk.KINDS[person.who]["name"], _talk.bind(person)]
'''),
        cut('''## The action key in a room: whoever works here, if you are facing them, or the
## hearth: cold, the key lights it; burning, in your own room, you lie down
## beside it - the same rule as outside, a fire to sleep by.
func _intent_indoors() -> Array:
	var person := _village.ahead(true)
	if person:
		return ["Hablar con %s" % Folk.KINDS[person.who]["name"], _talk.bind(person)]
''', '''## The action key in a room: the hearth. Cold, the key lights it; burning, in
## your own room, you lie down beside it - the same rule as outside, a fire to
## sleep by.
func _intent_indoors() -> Array:
'''),
    ],
    "scripts/key_pad.gd": [gone()],
    "scripts/thought.gd": [
        drop("var _voice", "func use_voice", "func _say"),
        cut('''	var row: Dictionary = HINTS[id]
	if row.has("says") and _voice:
		_say(row)
		return true
	_queue.append(row)''', '''	_queue.append(HINTS[id])'''),
    ],
    "scripts/speech.gd": [
        drop("const FONT", "const FONT_SIZE", "const INK", "const WRAP", "const LINE",
             "const UNDER", "const PER_LETTER", "func _reading", "func _words", "func _text_width"),
        cut("create_timer(_reading(line))", "create_timer(LINGER + line.size() * PER_SIGN)"),
        cut('''func _draw() -> void:
	if _signs.is_empty():
		return
	var glyph := Bubble.GLYPH
	var pictures := _signs.filter(func(item: Variant) -> bool: return not item is String)
	var row := Vector2(-Bubble.GLYPH_GAP, glyph.y if not pictures.is_empty() else 0.0)
	for item: Variant in pictures:
		row.x += _width(item) + Bubble.GLYPH_GAP
	row.x = maxf(row.x, 0.0)
	var words := _words(_signs)
	var text := Vector2.ZERO
	for line in words:
		text.x = maxf(text.x, ceilf(_text_width(line)))
	text.y = words.size() * LINE
	var inner := Vector2(maxf(row.x, text.x), text.y + row.y
		+ (UNDER if text.y > 0.0 and row.y > 0.0 else 0.0))
	var box := Rect2(Vector2(-roundf(inner.x * 0.5) - PAD.x,
		-above - TAIL - inner.y - PAD.y * 2.0), inner + PAD * 2.0)
	draw_rect(box.grow(1.0), FRAME)
	draw_rect(box, Bubble.ROCK)
	# The tail: a little triangle under the middle, pointing at the speaker.
	var foot := Vector2(0.0, box.end.y)
	draw_colored_polygon(PackedVector2Array([foot + Vector2(-TAIL, -1.0),
		foot + Vector2(TAIL, -1.0), foot + Vector2(0.0, TAIL)]), Bubble.ROCK)
	draw_line(foot + Vector2(-TAIL, 0.0), foot + Vector2(0.0, TAIL), FRAME)
	draw_line(foot + Vector2(TAIL, 0.0), foot + Vector2(0.0, TAIL), FRAME)
	var top := box.position.y + PAD.y
	for line in words:
		var x := roundf(-_text_width(line) * 0.5)
		draw_string(FONT, Vector2(x, top + FONT.get_ascent(FONT_SIZE)), line,
			HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, INK)
		top += LINE
	if text.y > 0.0:
		top += UNDER
	var at := Vector2(-roundf(row.x * 0.5), top)
	for item: Variant in pictures:
		if item is int:
			_paint(_count(item), at)
		elif item is Texture2D:
			draw_texture(item, at + ((glyph - (item as Texture2D).get_size()) * 0.5).round())
		else:
			draw_texture_rect_region(Bubble.SIGNS, Rect2(at, glyph),
				Rect2(Vector2(Bubble.GLYPHS.find(item) * glyph.x, 0.0), glyph))
		at.x += _width(item) + Bubble.GLYPH_GAP''', '''func _draw() -> void:
	if _signs.is_empty():
		return
	var glyph := Bubble.GLYPH
	var row := Vector2(-Bubble.GLYPH_GAP, glyph.y)
	for item: Variant in _signs:
		row.x += _width(item) + Bubble.GLYPH_GAP
	var box := Rect2(Vector2(-roundf(row.x * 0.5) - PAD.x,
		-above - TAIL - row.y - PAD.y * 2.0), row + PAD * 2.0)
	draw_rect(box.grow(1.0), FRAME)
	draw_rect(box, Bubble.ROCK)
	# The tail: a little triangle under the middle, pointing at the speaker.
	var foot := Vector2(0.0, box.end.y)
	draw_colored_polygon(PackedVector2Array([foot + Vector2(-TAIL, -1.0),
		foot + Vector2(TAIL, -1.0), foot + Vector2(0.0, TAIL)]), Bubble.ROCK)
	draw_line(foot + Vector2(-TAIL, 0.0), foot + Vector2(0.0, TAIL), FRAME)
	draw_line(foot + Vector2(TAIL, 0.0), foot + Vector2(0.0, TAIL), FRAME)
	var at := box.position + PAD
	for item: Variant in _signs:
		if item is int:
			_paint(_count(item), at)
		else:
			draw_texture_rect_region(Bubble.SIGNS, Rect2(at, glyph),
				Rect2(Vector2(Bubble.GLYPHS.find(item) * glyph.x, 0.0), glyph))
		at.x += _width(item) + Bubble.GLYPH_GAP'''),
    ],
}
