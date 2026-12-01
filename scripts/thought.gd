extends CanvasLayer

## What the caveman works out for himself, once each.
##
## Not a manual: a thing he notices about his own life, at the moment it is
## true. Waking with nothing, he wants a roof; carrying a floor's worth, he knows
## where it goes; a fire gone out, he knows it can be lit again.
##
## Two rules hold it together:
##
## - **A thought is a row.** `HINTS` is all of them. Adding one is a line here
##   plus the one place in `main.gd` that knows the moment has arrived, which is
##   always a place that already knew.
## - **Once, ever.** `think` remembers what it has said, and returns whether it
##   actually said it - so the caller can try several in order of importance and
##   stop at the first that was news.
##
## The other way of saying something lives elsewhere, and is not this: what
## somebody - or something - else says is theirs, `Speech`, over its head.

## Every thought the game has, in roughly the order you meet them.
##
## Each is thought in pictures, `draws` - `Bubble.GLYPHS`, left to right - and
## its `text` is only what they mean, for whoever reads this table: he has no
## words to think them in.
const HINTS := {
	&"cimientos": {"draws": [&"stone", &"wood", &"arrow", &"plot"],
		"text": "Ya llevo para el suelo. Allí, en el sitio marcado, lo pongo con la E."},
	&"cansado": {"draws": [&"tired", &"arrow", &"fire"],
		"text": "No me tengo en pie. Me hace falta una hoguera."},
	&"junto_al_fuego": {"draws": [&"fire", &"plus", &"sleep", &"arrow", &"energy"],
		"text": "Durmiendo junto al fuego recupero fuerzas."},
	&"bajo_techo": {"draws": [&"house", &"plus", &"sleep", &"arrow", &"full"],
		"text": "Durmiendo bajo mi techo las recupero todas."},
}

## How long a thought stays up: a little to notice it, and a second a picture to
## read it.
const LINGER := 2.6
const PER_SIGN := 1.0
const FADE := 0.3

## The beat. For a third of a second the world runs at a sixth of its speed while
## the bubble arrives, and then it does not.
##
## Fading a panel in at the top of the screen is easy to walk straight past, and
## a hint you walked past is a hint that did not happen. Something *stopping* is
## not: the eye goes to it before you have decided to look. Short enough that it
## reads as a beat rather than as the game hanging, and not a full stop, because
## freezing solid looks like a crash and stopping short of it looks deliberate.
##
## `Engine.time_scale` rather than `get_tree().paused`, and that is the whole
## reason this is safe: the tree's pause has an owner - the workshop takes it and
## the workshop gives it back - and a second thing pausing and unpausing
## underneath it would hand the workshop a running game. Nothing else in the
## codebase touches the time scale, so there is nobody to disagree with.
const BEAT := 0.32
const BEAT_SCALE := 0.15

## How long the bubble takes to float up into place.
const POP := 0.26

@onready var _bubble: Bubble = $Bubble

## Handed over by `main.gd`, like the HUD's. A thought arriving is the one moment
## in the game that stops the world, and stopping the world silently is a lot to
## ask of two seconds of slow motion.
var _sound: Sound = null

var _said := {}
var _queue: Array[Dictionary] = []
var _busy := false


func _ready() -> void:
	_bubble.modulate.a = 0.0
	# Real-time timers keep a thought going through a pause; this keeps the node
	# that owns them going too.
	process_mode = Node.PROCESS_MODE_ALWAYS


func _exit_tree() -> void:
	# A thought still inside its beat when the scene changes would leave the whole
	# engine running at a sixth speed, on the menu and for ever.
	Engine.time_scale = 1.0


func use_sound(sound: Sound) -> void:
	_sound = sound


## Thinks something, unless it has already been thought. Returns whether it was
## news, so a caller with several things it could point out can try them in order
## and stop at the first one that landed.
func think(id: StringName) -> bool:
	if _said.has(id) or not HINTS.has(id):
		return false
	_said[id] = true
	_queue.append(HINTS[id])
	if not _busy:
		_speak()
	return true


## Marks a line as known without thinking it, for one said by something else - a
## fire saying what it is for, over itself. Returns its pictograms if it was
## news and nothing if not, so it is still said once ever and saved with the rest.
func learn(id: StringName) -> Array:
	if _said.has(id) or not HINTS.has(id):
		return []
	_said[id] = true
	return HINTS[id]["draws"]


## Everything thought so far, for a saved game to carry. Only the names: the lines
## themselves are the table's.
func said() -> Array:
	return _said.keys()


## Puts back what a saved game had already thought, so loading it does not tell
## you again what you worked out yesterday.
func remember(ids: Array) -> void:
	for id: StringName in ids:
		_said[id] = true


func _speak() -> void:
	if _queue.is_empty():
		_busy = false
		return
	_busy = true
	var next: Dictionary = _queue.pop_front()
	var signs: Array = next["draws"]
	_bubble.show_signs(signs)
	_bubble.pop = 0.0

	if _sound:
		_sound.play(&"pensar")
	_hold_the_world()
	var up := create_tween()
	# Real seconds, not game seconds: the bubble has to arrive *during* the beat
	# rather than be slowed down by it, which would leave it still sliding into
	# place once the world was moving again.
	up.set_ignore_time_scale(true)
	up.tween_property(_bubble, "modulate:a", 1.0, FADE)
	up.parallel().tween_property(_bubble, "pop", 1.0, POP) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	# A picture is read at a glance, but a row of them is a sentence: a second a
	# glyph.
	await _real(LINGER + signs.size() * PER_SIGN).timeout
	var down := create_tween()
	down.set_ignore_time_scale(true)
	down.tween_property(_bubble, "modulate:a", 0.0, FADE)
	await down.finished
	_speak()


func _hold_the_world() -> void:
	Engine.time_scale = BEAT_SCALE
	# Two thoughts are always a whole `LINGER` apart, so this can never be undone
	# early by the next one.
	await _real(BEAT).timeout
	Engine.time_scale = 1.0


## A timer in real seconds that keeps counting through a pause. Reading takes as
## long as it takes whatever the world is doing, and the beat has to end even if
## the workshop was opened during it.
func _real(seconds: float) -> SceneTreeTimer:
	return get_tree().create_timer(seconds, true, false, true)
