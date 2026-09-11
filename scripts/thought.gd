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
	&"talar": "Un árbol. Si me pongo justo debajo y pulso E, lo tiro a golpes.",
	&"recoger": "Eso está en el suelo. Con E lo recojo, y apenas cansa.",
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

@onready var _bubble: Bubble = $Bubble

var _said := {}
var _queue: Array[String] = []
var _busy := false


func _ready() -> void:
	_bubble.modulate.a = 0.0


## Thinks something, unless it has already been thought. Returns whether it was
## news, so a caller with several things it could point out can try them in order
## and stop at the first one that landed.
##
## `text` is for thoughts whose words belong somewhere else - the zones keep
## theirs in `World.ZONES` - and an empty one means look the id up in `HINTS`.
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

	var up := create_tween()
	up.tween_property(_bubble, "modulate:a", 1.0, FADE)
	await get_tree().create_timer(LINGER + words.length() * PER_LETTER).timeout
	var down := create_tween()
	down.tween_property(_bubble, "modulate:a", 0.0, FADE)
	await down.finished
	_speak()
