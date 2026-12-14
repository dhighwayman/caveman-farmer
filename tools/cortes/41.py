# 41 - Esc para cerrar: una pista (el pensamiento, lo que dice en voz alta y la
# tecla iluminada) se quita con Esc en cuanto la has leído.

CUTS = {
    "scripts/hud.gd": [
        cut('''
## Ends the spotlight from outside: whatever it lit has gone, or Esc put it
## away. Whether there was one to end.
func unspot() -> bool:
	if _spot_key == &"":
		return false
	_unspot()
	return true

''',
            '''
## Ends the spotlight from outside: whatever it lit has gone.
func unspot() -> void:
	if _spot_key != &"":
		_unspot()

'''),
    ],
    "scripts/speech.gd": [
        cut('''
## Stops what is being said and fades it out now, as if it had run its
## course: Esc on a line already read.
func hush() -> void:
	if _signs.is_empty():
		return
	_run += 1
	var run := _run
	await _fade_to(0.0).finished
	if run == _run:
		_signs = []
		queue_redraw()
		finished.emit()


## One fade at a time: a new one stops the last, so asking again while the
''',
            '''
## One fade at a time: a new one stops the last, so asking again while the
'''),
    ],
    "scripts/thought.gd": [
        cut('''var _spot := Callable()
var _unspot := Callable()

''',
            '''var _spot := Callable()

'''),
        cut('''var _busy := false
## The thought up now, and which one: Esc and its own time both end it through
## `_over`, and a time left over from one put away must not end the next.
var _showing := false
var _run := 0

signal _over

''',
            '''var _busy := false

'''),
        cut('''
func use_voice(voice: Speech, spot: Callable, unspot: Callable) -> void:
	_voice = voice
	_spot = spot
	_unspot = unspot


## Esc on a hint puts it away. Only in play: a screen over the game (the map,
## the workshop, the quit dialog) pauses the tree and closes on the same key;
## and only when there is something to put away, or Esc is the quit dialog's.
func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel") or get_tree().paused:
		return
	var put_away: bool = _unspot.is_valid() and _unspot.call()
	if _voice and _voice.busy():
		_voice.hush()
		put_away = true
	if _showing:
		_run += 1
		_over.emit()
		put_away = true
	if put_away:
		get_viewport().set_input_as_handled()

''',
            '''
func use_voice(voice: Speech, spot: Callable) -> void:
	_voice = voice
	_spot = spot

'''),
        cut('''	# glyph.
	_showing = true
	var run := _run
	_real(LINGER + signs.size() * PER_SIGN).timeout.connect(func() -> void:
		if run == _run:
			_over.emit())
	await _over
	_showing = false
	up.kill()
	var down := create_tween()
''',
            '''	# glyph.
	await _real(LINGER + signs.size() * PER_SIGN).timeout
	var down := create_tween()
'''),
    ],
    "scripts/main.gd": [
        cut('''	_thought.use_voice(_says, func(key: StringName, word: String) -> void:
		_hud.spotlight(key, word, _says), _hud.unspot)
	# The flowers stand among everything else, sorted by their base; the ground
''',
            '''	_thought.use_voice(_says, func(key: StringName, word: String) -> void:
		_hud.spotlight(key, word, _says))
	# The flowers stand among everything else, sorted by their base; the ground
'''),
    ],
}
