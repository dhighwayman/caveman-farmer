# 64 - Quien habla se para: un vecino que te habla termina el paso que estaba
# dando y se queda quieto mirándote hasta que acaba (`Villager.listener`); una
# tecla mientras se escribe el bocadillo lo escribe entero, y Esc lo disuelve.

CUTS = {
    "scripts/villager.gd": [
        cut('''var can_stand := Callable()
## Whoever they talk to - you. While their balloon is up they stop where they
## are, once the step they are on is over, and stand facing you: somebody who
## talks to you while walking off reads as somebody who is not talking to you.
var listener: Node2D = null

''', '''var can_stand := Callable()

'''),
        cut('''	if position.is_equal_approx(goal):
		if listener and _speech.busy():
			_listen(delta)
			return
		_stand(delta)
''', '''	if position.is_equal_approx(goal):
		_stand(delta)
'''),
        cut('''	_beckon.position = Vector2(-BECKON.get_width() / 2, top - BECKON.get_height() + bob).round()


## Talking to you: standing where they are, turned to you, breathing - and
## their plans waiting until they have finished, wherever they were going.
func _listen(delta: float) -> void:
	position = Grid.cell_to_world(_cell)
	if listener.position.distance_to(position) > 1.0:
		_face(Player.heading_of(listener.position - position))
	_breath_time += delta
	_sprite.position.y = roundf((sin(_breath_time * breath) - 1.0) * 0.5)

''', '''	_beckon.position = Vector2(-BECKON.get_width() / 2, top - BECKON.get_height() + bob).round()

'''),
    ],
    "scripts/village.gd": [
        cut('''	person.can_stand = can_stand
	person.listener = player
	if walks:
''', '''	person.can_stand = can_stand
	if walks:
'''),
    ],
    "scripts/speech.gd": [
        cut('''## The words are written in a letter at a time (`TYPE`), the pictures arriving
## once they are all there; a key or click while they are being written writes
## them all at once, and once they are, any key or click puts the line away -
## the next one, or the balloon - rather than waiting out its reading time,
## which is still how long it stays if nobody presses anything. Esc dissolves
## the balloon there and then (`hush`).

''', '''## The words are written in a letter at a time (`TYPE`), the pictures arriving
## once they are all there, and from `SKIP_AFTER` later any key or click puts
## the line away - the next one, or the balloon - rather than waiting out its
## reading time, which is still how long it stays if nobody presses anything.

'''),
        cut('''const PER_LETTER := 0.06
## Writing the words in, a letter every `TYPE` seconds; left to itself, a key
## puts the line away only `SKIP_AFTER` after the last one, so a key pressed for
## something else as it arrives does not throw away a line nobody has read - it
## only writes it in whole.
const TYPE := 0.03
''', '''const PER_LETTER := 0.06
## Writing the words in, a letter every `TYPE` seconds; a key puts the line away
## only `SKIP_AFTER` after the last one, so a key pressed for something else as
## it arrives does not throw away a line nobody has read.
const TYPE := 0.03
'''),
        cut('''var lets_through := &""
## Whether Esc dissolves what is being said. Off for the thought's voice, whose
## Esc `Thought` answers, spotlight and all; and never for a held line, which
## is a building asking for as long as you stand there.
var hushed_by_escape := true
var _holding := false
## Where the balloon was last drawn, in its own coordinates; see `on_screen`.
''', '''var lets_through := &""
## Where the balloon was last drawn, in its own coordinates; see `on_screen`.
'''),
        cut('''	_run += 1
	_holding = false
	var run := _run
''', '''	_run += 1
	var run := _run
'''),
        cut('''	_run += 1
	_holding = true
	_stop_typing()
''', '''	_run += 1
	_stop_typing()
'''),
        cut('''
## Esc dissolves what is being said. Heard before anything else, in `_input`:
## the quit dialog is further down the tree and would hear it first otherwise.
## Only in play - a paused tree has a screen over it, and its Esc is that
## screen's.
func _input(event: InputEvent) -> void:
	if not hushed_by_escape or _signs.is_empty() or _holding or get_tree().paused:
		return
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		get_viewport().set_input_as_handled()
		hush()


## Any key or click while the words are being written writes them in whole;
## once they are written, and have been up `SKIP_AFTER` or were written in by a
## key, it puts the line away. Either way it is used up - except Esc (above, or
## `Thought`'s) and the key a spotlit line is about, which does its job.
## Unhandled, so a screen over the game or a button pressed hears it first.
func _unhandled_input(event: InputEvent) -> void:
''', '''
## Any key or click, once the line is written and has been up `SKIP_AFTER`,
## puts it away and is used up doing so - except Esc, which `Thought` answers,
## and the key a spotlit line is about. Unhandled, so a screen over the game or
## a button pressed hears it first.
func _unhandled_input(event: InputEvent) -> void:
'''),
        cut('''func _unhandled_input(event: InputEvent) -> void:
	if _signs.is_empty() or _holding or event.is_echo() or not event.is_pressed():
		return
''', '''func _unhandled_input(event: InputEvent) -> void:
	if not _skippable or _signs.is_empty() or event.is_echo() or not event.is_pressed():
		return
'''),
        cut('''	if lets_through != &"" and event.is_action(lets_through):
		return
	if _letters < _letter_count(_signs):
		get_viewport().set_input_as_handled()
		_stop_typing()
		_skippable = true
		queue_redraw()
		return
	if not _skippable:
		return
''', '''	if lets_through != &"" and event.is_action(lets_through):
		return
'''),
    ],
    "scripts/main.gd": [
        lines("	_says.hushed_by_escape = false"),
    ],
}
