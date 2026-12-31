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
## Some he says out loud: a row with `says` is spoken, in words and pictures, in
## a balloon over his own head (`use_voice`) rather than thought at the top of
## the screen. Those are the first times - the first tree, the first rock, the
## first load for the house, the first long walk - and a row with `key` as well
## lights up that key's button, the rest of the screen dark, so the line and the
## key it is about are one moment. For the action key, `word` says which of its
## jobs: it is lit only while its button says that.
##
## What somebody - or something - else says is theirs, `Speech`, over its head.

## Every thought the game has, in roughly the order you meet them.
##
## Each is thought in pictures, `draws` - `Bubble.GLYPHS`, left to right - and
## its `text` is only what they mean, for whoever reads this table: he has no
## words to think them in.
const HINTS := {
	&"mala_noche": {"says": "Vaya noche he pasado... Tres días huyendo de la crecida que se llevó mi campamento, y otra noche al raso. Dormiría mejor en una casa.",
		"draws": [&"tired", &"arrow", &"house"]},
	&"fuego": {"says": "Este fuego arde y no hay nadie a su lado. Alguien lo aviva cada noche... pero ¿quién?",
		"draws": [&"fire"]},
	&"casa": {"says": "Agua cerca, leña de sobra y un fuego que no se apaga. Creo que este es un buen lugar para asentarme y construir mi casa.",
		"draws": [&"plot", &"arrow", &"house"]},
	&"golpear_wood": {"says": "Si lo golpeo fuerte {gather}, seguro que me da madera.",
		"draws": [&"fist", &"arrow", &"wood"], "key": &"gather", "word": "Golpear"},
	&"golpear_stone": {"says": "Si la golpeo fuerte {gather}, seguro que me da piedra.",
		"draws": [&"fist", &"arrow", &"stone"], "key": &"gather", "word": "Golpear"},
	&"empezar": {"says": "Con estos materiales puedo empezar a construir {gather}.",
		"draws": [&"bag", &"arrow", &"plot"], "key": &"gather", "word": "Entregar"},
	&"mapa": {"says": "Me estoy alejando mucho. Miraré el mapa {map} para no perderme.",
		"draws": [preload("res://assets/ui/icon_map.png")], "key": &"map"},
	&"hambre": {"says": "Tengo hambre. Pescado o carne, mejor asados en un fuego {gather}, o un plato del cocinero.",
		"draws": [&"hunger", &"arrow", &"roast_fish", &"plus", &"roast_meat"]},
	&"crudo": {"says": "Crudo llena poco. Asado junto a un fuego llenaría mucho más.",
		"draws": [&"meat", &"arrow", &"fire", &"arrow", &"roast_meat"]},
	&"sueno": {"says": "Se me cierran los ojos. O duermo junto a un fuego {gather}, o caeré rendido donde esté.",
		"draws": [&"drowsy", &"arrow", &"fire", &"plus", &"sleep"]},
	&"fosil": {"says": "Una concha de piedra. Dicen que en el mercado de la costa, al final del camino del sur, las cambian por cosas raras.",
		"draws": [&"fossil", &"arrow", &"bag"]},
	&"mercado": {"says": "El mercado. Aquí no quieren madera ni piedra: solo fósiles {gather}.",
		"draws": [&"hello", &"plus", &"fossil"]},
	&"homoterio": {"says": "¡Un homoterio! Corre {run}, que a la carrera no me alcanza; agachado {sneak} no me ve hasta tenerme encima.",
		"draws": [&"paws", &"arrow", &"stamina"]},
	&"sin_aliento": {"says": "Sin aliento. Andando lo recupero; hasta entonces, nada de correr.",
		"draws": [&"stamina", &"arrow", &"tired"]},
	&"cueva": {"says": "Qué oscuro. Aquí dentro la roca esconde obsidiana y piedra para picar {gather}.",
		"draws": [&"pick", &"arrow", &"obsidian", &"plus", &"stone"]},
	&"cimientos": {"says": "Ya tengo para el suelo. Lo llevo al sitio marcado y lo entrego {gather}.",
		"draws": [&"stone", &"plus", &"wood", &"arrow", &"plot"]},
	&"cansado": {"says": "Estoy agotado. Tengo que dormir {gather} junto a una hoguera: la del pueblo siempre arde.",
		"draws": [&"tired", &"arrow", &"fire", &"plus", &"sleep"]},
	&"junto_al_fuego": {"draws": [&"fire", &"plus", &"sleep", &"arrow", &"full"],
		"text": "Durmiendo junto al fuego las recupero todas."},
	&"casa_hecha": {"says": "Esto ya sí que es una casa. Ahora podré descansar dentro.",
		"draws": [&"house"]},
	&"dentro": {"says": "Aquí dentro estoy a cubierto. Si enciendo el hogar {gather}, podré descansar.",
		"draws": [&"fire", &"plus", &"house", &"arrow", &"sleep"]},
	&"hogar": {"says": "Con un poco de madera enciendo el fuego {gather}.",
		"draws": [&"wood", &"arrow", &"fire"], "key": &"gather", "word": "Encender"},
	&"dormir_casa": {"says": "Durmiendo {gather} junto al fuego, bajo mi techo, recupero todas las fuerzas.",
		"draws": [&"house", &"plus", &"sleep", &"arrow", &"full"], "key": &"gather",
		"word": "Dormir"},
	&"comer": {"says": "Cuando me falten fuerzas, lo cojo del inventario {craft} y me lo como {gather}.",
		"draws": [preload("res://assets/ui/icon_dish_3.png"), &"arrow", &"energy"],
		"key": &"craft"},
	&"obras": {"says": "Lo que me hace Ruma lo llevo en el inventario {craft}: lo cojo y lo pongo {gather} donde quiera. Con el hacha lo desmonto.",
		"draws": [&"bag", &"arrow", &"plot"],
		"key": &"craft"},
	&"valla": {"says": "La valla la giro con {rotate} o con la rueda del ratón, y la pongo {gather} donde la veo.",
		"draws": [&"wood", &"arrow", &"plot"], "key": &"gather", "word": "Poner valla"},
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

## What he says out loud with, and what lights up a key's button.
## Both `main.gd`'s, handed in by `use_voice`.
var _voice: Speech = null
var _spot := Callable()
var _unspot := Callable()

var _said := {}
var _queue: Array[Dictionary] = []
var _busy := false
## The thought up now, and which one: Esc and its own time both end it through
## `_over`, and a time left over from one put away must not end the next.
var _showing := false
var _run := 0

signal _over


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


## Thinks something, unless it has already been thought. Returns whether it was
## news, so a caller with several things it could point out can try them in order
## and stop at the first one that landed.
func think(id: StringName) -> bool:
	if _said.has(id) or not HINTS.has(id):
		return false
	_said[id] = true
	var row: Dictionary = HINTS[id]
	if row.has("says") and _voice:
		_say(row)
		return true
	_queue.append(row)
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


## Whether this is the first time for something that is not a line of the
## table - a room shown round, say - and marks it, so it is saved with the
## thoughts and happens once ever like them.
func first(id: StringName) -> bool:
	if _said.has(id):
		return false
	_said[id] = true
	return true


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
	_showing = true
	var run := _run
	_real(LINGER + signs.size() * PER_SIGN).timeout.connect(func() -> void:
		if run == _run:
			_over.emit())
	await _over
	_showing = false
	up.kill()
	var down := create_tween()
	down.set_ignore_time_scale(true)
	down.tween_property(_bubble, "modulate:a", 0.0, FADE)
	await down.finished
	_speak()


## Says a line out loud, over his head, and lights its key if it has one. No
## beat, and no chime: he is talking, not stopping to think, and a chime at
## every line said was more nag than notice.
func _say(row: Dictionary) -> void:
	_voice.say([[KeyPad.keyed(row["says"])] + row["draws"]])
	_voice.lets_through = row.get("key", &"")
	if row.has("key") and _spot.is_valid():
		_spot.call(row["key"], row.get("word", ""))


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
