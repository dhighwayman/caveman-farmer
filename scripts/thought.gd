extends CanvasLayer

## What the caveman works out for himself, once each.
##
## The game had a table of keys on the menu, which is where a manual goes and not
## where anybody reads one. This is the same knowledge delivered where it is
## useful: the first time he stands under a tree he thinks about how to fell it,
## the first time he has felled one by hand he thinks about an axe, and the first
## time he cannot keep his eyes open he thinks about fire. Nothing is explained
## before it can be done.
##
## Three rules hold it together:
##
## - **A hint is a row.** `HINTS` is the whole script of the tutorial. Adding one
##   is a line here plus the one place in `main.gd` that knows the moment has
##   arrived, which is always a place that already knew.
## - **Once, ever.** `think` remembers what it has said, and returns whether it
##   actually said it - so the caller can try several in order of importance and
##   stop at the first that was news.
## - **He thinks, he does not instruct.** Every line is first person. "Pulsa E
##   para talar" is a tooltip; "si me pongo debajo y pulso E puedo tirarlo" is a
##   man working something out, and it teaches the same key.
##
## The zones are not in this table: their line lives in `World.ZONES` next to
## everything else about them, and arrives here through `think` as text.

## Every thought the game has, in roughly the order you meet them.
const HINTS := {
	&"sembrar": "Tierra blanda y sin nada encima. Con Espacio puedo hundir aquí una semilla.",
	&"azada": "La tierra está dura. Con las manos no hago un surco: necesito una azada, y llevarla puesta. 2 madera y 2 piedra en el taller.",
	&"semillas": "Tengo la azada pero nada que meter en el surco. Las semillas salen de los arbustos, más o menos una de cada dos.",
	&"semilla_hallada": "Entre las hojas había grano. Esto sí se puede sembrar: en el taller elijo cuál de los que llevo.",
	&"cosecha": "De un grano han salido varios. Si sigo así, esto no se acaba nunca.",
	&"talar": "Un árbol. Si me pongo justo debajo y pulso E, lo tiro a golpes.",
	&"recoger": "Eso está en el suelo. Con E lo recojo, y apenas cansa.",
	&"taller": "Ya llevo encima para hacer algo con ello. Con la I abro el taller y veo qué me sale de lo que traigo.",
	&"hacha": "A puñetazos, un árbol se lleva media mañana. Con un hacha de piedra costaría la mitad: 1 madera y 2 piedra en el taller, que se abre con la I.",
	&"con_hacha": "Con el hacha en la mano. Me pongo en el árbol, pulso E, y cada golpe cuesta la mitad.",
	&"mena": "Una mena. Se puede romper a pedradas con E, pero deja el día hecho polvo.",
	&"pico": "La piedra no se rompe con las manos. Un pico: 1 madera y 2 piedra en el taller.",
	&"con_pico": "Con el pico, la mena cede a la mitad de esfuerzo. E encima de ella.",
	&"cansado": "No me tengo en pie. Tengo que dormir, y para dormir hace falta una hoguera: 3 madera y 1 hierba en el taller.",
	&"hoguera_mano": "La hoguera en la mano. Con E la dejo encendida donde esté.",
	&"hoguera_puesta": "Ya arde. Pulsando R a su lado duermo hasta el amanecer. Le quedan tres noches.",
	&"sin_hoguera": "Aquí no pego ojo. Me hace falta una hoguera encendida al lado.",
	&"al_raso": "Dormir al raso es dormir a medias. Con un techo sobre el fuego amanecería entero.",
	&"mar": "El mar abierto. Aquí abajo los peces tienen que ser mucho más grandes que en el río.",
	&"rio": "El río. Debajo se mueve algo, pero con las manos no saco nada. Una caña: 1 madera y 1 hierba.",
	&"con_cana": "Con la caña. Desde la arena, donde el agua burbujea, pulso E y echo el sedal.",
	&"mapa": "Esto es mucho más grande de lo que pensaba. Con la M puedo hacerme una idea de por dónde ando.",
	&"vado": "Piedras que asoman. Por aquí se cruza el río sin nadar.",
	&"puente": "Si junto madera puedo tender un puente desde la orilla con la B, y cruzar por donde me convenga.",
	&"refugio": "Con piedra y madera de sobra, aquí mismo podría levantar un refugio con la B.",
}

## How long a thought stays up: a little to read the words, and a little more per
## letter. A short line and a long one get the same time to be noticed and
## different time to be read.
const LINGER := 2.6
const PER_LETTER := 0.045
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
var _queue: Array[String] = []
var _busy := false


func _ready() -> void:
	_bubble.modulate.a = 0.0


func _exit_tree() -> void:
	# A thought still inside its beat when the scene changes would leave the whole
	# engine running at a sixth speed, on the menu and for ever.
	Engine.time_scale = 1.0


## Thinks something, unless it has already been thought. Returns whether it was
## news, so a caller with several things it could point out can try them in order
## and stop at the first one that landed.
##
## `text` is for thoughts whose words belong somewhere else - the zones keep
## theirs in `World.ZONES` - and an empty one means look the id up in `HINTS`.
func use_sound(sound: Sound) -> void:
	_sound = sound


func think(id: StringName, text := "") -> bool:
	if _said.has(id):
		return false
	var words: String = text if not text.is_empty() else HINTS.get(id, "")
	if words.is_empty():
		return false
	_said[id] = true
	_queue.append(words)
	if not _busy:
		_speak()
	return true


## Whether something has been thought already. Asked by the few triggers that
## want to wait until an earlier hint has landed before offering the next one.
func known(id: StringName) -> bool:
	return _said.has(id)


func _speak() -> void:
	if _queue.is_empty():
		_busy = false
		return
	_busy = true
	var words: String = _queue.pop_front()
	_bubble.show_text(words)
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

	await _real(LINGER + words.length() * PER_LETTER).timeout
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
