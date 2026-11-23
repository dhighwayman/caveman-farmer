# 29. Menos ruido: una vecina, ninguna tarjeta, y tú en el mapa

Tres cambios que no añaden nada al juego. Los tres **quitan**, y los tres son la
misma clase de decisión: algo que estaba puesto de más y que ahora se ve porque
el juego ya está entero.

- De veinte vecinos a **uno**, hasta que el arte de cada uno exista.
- Las **tarjetas** que te paran para enseñarte una tecla, apagadas.
- Y la cruz que te señalaba en el mapa, que pasa a ser **tú**.

## Una fila, y las diecinueve esperando

`Folk.KINDS` tenía veinte filas y ahora tiene una: Ameka, la pescadora, en la
(96, 126).

No es que sobren personas, es que sobran **marcadores de posición**. Las veinte
hojas que dibuja `make_villagers.py` son la misma persona veinte veces con otro
pelo y otro color de piel, y andan todas igual porque las anda el mismo coseno.
Eso valía cuando lo que había que probar era el transmisor: veinte cuerpos
repartidos por el mapa apareciendo y desapareciendo. Para *mirarlas*, no vale.
Veinte clones no son una aldea, son un decorado repetido.

Así que las hojas de verdad se encargan de una en una —está en el apéndice de
arte— y un vecino vuelve a la tabla el día que su hoja existe.

Las diecinueve que faltan se quedan escritas ahí mismo, comentadas:

```gdscript
##	1: {"name": "Bruk", "home": Vector2i(168, 91), "focus": &"piedra", "roam": 5},
##	2: {"name": "Cira", "home": Vector2i(199, 139), "focus": &"hierbas", "roam": 6},
```

Comentadas y no borradas, y la razón es una columna. `home` es la única que hubo
que **medir**: cada una de esas casillas se buscó hacia fuera desde donde se
quería a la persona hasta que `World` dijo que ahí se puede estar de pie, que no
crece nada y que no hay ya alguien. Borrar las filas es tirar ese trabajo y
volver a hacerlo. Descomentar una línea es lo que debería costar recuperar a un
vecino.

Fíjate en lo que **no** hay que tocar. Ni el transmisor, ni la escena, ni el
pensamiento de «hay alguien ahí», ni `sheet_of`. Una persona es una fila, así que
quitar personas es quitar filas: es la décima vez que la tabla paga.

## Las tarjetas, apagadas

De la lección 24, la lección que para el mundo:

> Una tarjeta en medio de la pantalla con la tecla dibujada, y el juego no sigue
> hasta que la pulsas.

Sigue siendo la forma correcta de enseñar una tecla que no se puede perder. El
problema no es la tarjeta, es **cuántas** hay. Al principio todo es la primera
vez a la vez: das cuatro pasos y tres cosas distintas que podrías hacer son
ciertas por primera vez. `Thought.APART` ya rebajaba eso rechazando la que
llegase a menos de veinte segundos de la anterior, y aun así el arranque del
juego es una sucesión de tarjetas.

Mientras se decide qué se enseña y qué se descubre solo, se apagan enteras:

```gdscript
const TEACHING := false
```

Una constante, no veinte filas borradas. Y las filas se quedan porque `HINTS`
**es** el guion del tutorial: es el único sitio donde está escrito qué tecla va
con qué momento. Volver a encenderlo es volver a encenderlo.

Lo que se calla es solo la tarjeta. Mira las tres entregas de la lección 24 y
cuenta cuáles siguen vivas:

```gdscript
	var teaches := not String(hint["press"]).is_empty()
	if teaches and not TEACHING:
		return false
```

Una fila **con** tecla es una tarjeta, y esa se rechaza. Una fila **sin** tecla
es un pensamiento —que ha salido grano de entre las hojas, que hay alguien
ahí— y esa sigue saliendo en la burbuja. Y el cartel de la zona en la que entras
no está en este fichero siquiera: es `Notice`, y sus palabras viven en
`World.ZONES`. Ese se queda igual, que es justo lo que se quería conservar.

Y fíjate en **cómo** se rechaza: igual que una tarjeta que llega demasiado
pronto. Ni se dice, ni se apunta como dicha, ni se encola. Eso no es pereza, es
lo que hace que el resto siga funcionando: `main.gd` ofrece varias cosas por
orden de importancia y se queda con la primera que fue novedad, así que una
tarjeta que contesta «no» deja pasar al pensamiento que venía detrás.

## Tú en el mapa

La cruz que parpadeaba se va. En su sitio va el cavernícola, de la fila de frente
de la hoja con la que ya está dibujado.

Una cruz es la respuesta honesta mientras el mapa son bloques planos de color:
es la única forma que no dibuja nada del mundo. Sobre una pintura es una marca de
bolígrafo encima de un paisaje, y dice dónde estás sin decir que **eso eres tú**.

```gdscript
	var frame: int = Player.STANDING[Player.FRONT]
	var cut := Rect2(Vector2(frame, Player.FRONT) * YOU_CELL, YOU_CELL)
```

Dos cosas que no se hacen aquí y que son la lección entera.

La primera: el fotograma **no** se escribe. Se le pide a `Player`, porque ese 0
no se eligió, se midió contando cuánto se separan los pies en cada fotograma de
la hoja. Un número medido copiado en un segundo sitio es un número que se queda
viejo el día que se redibuje la hoja.

La segunda: el sprite se dibuja a **su tamaño**, 26x36, como la pintura y como
los iconos de herramienta. Reescalar arte de píxel al dibujarlo es lo único de
esta pantalla que parecería de otro juego.

Y el detalle que hace que siga siendo un mapa y no una estampa:

```gdscript
	draw_rect(Rect2(middle - SOLE * 0.5, SOLE), SHADOW)
```

Una figura de pie se dibuja **encima** del punto, no centrada en él, así que lo
único que está de verdad en tu casilla es esa mancha oscura bajo sus pies. Eso es
lo que permite meter el cuerpo dentro del panel sin mentir: en el borde norte del
mundo se recuesta hacia dentro en vez de salirse por encima del marco, y la
sombra se queda donde estás.

El parpadeo también se va, y no del todo. Parpadeaba porque con tanto detalle
pintado detrás, lo único que se encuentra es lo que se mueve; pero una figura que
aparece y desaparece parece una avería. Respira, un píxel, que es exactamente el
mismo truco que `Player.breath` en el juego.

## Compruébalo

1. Arranca y anda hacia el nordeste: hay **una** persona, y no aparece ninguna
   tarjeta en todo el camino.
2. Pisa un árbol, recoge un tronco, abre el taller: el juego no te para ni una
   vez.
3. Cosecha algo sembrado: la burbuja del pensamiento sigue saliendo, con su beat
   de cámara lenta.
4. Entra en el bosque: el cartel de la zona sigue apareciendo y desvaneciéndose
   solo.
5. Abre el mapa con `M`: estás tú, de pie, respirando, con la sombra en tu
   casilla.
6. Vete al borde norte del mundo y vuelve a abrirlo: no se sale del marco.

## Ficheros al terminar

**`scripts/folk.gd`**

```gdscript
class_name Folk
extends RefCounted

## The people who live here, one row each.
##
## The tenth table, and it follows the same rule as the other nine: a person is
## a row, not a branch. A villager's *number* is also its sheet - villager 7 is
## `assets/villager_07.png` - which is the same correspondence a tool's number
## has with its place in the quick bar, so there is nothing to keep in sync
## between this table and a directory listing.
##
## There is one row for now, and that is on purpose. Twenty placeholders drawn
## by a script are twenty people who all move like the same person; the real
## sheets are commissioned one at a time, and a villager joins the table when
## the art for that villager exists. The other nineteen are written out below
## rather than deleted, because the one column that had to be *measured* is
## already right in them.
##
## `home` is that column. A cell picked off the map by eye is a cell that turns
## out to be in the river, or inside a tree, or on top of a neighbour: each of
## the cells below was searched outwards from where the person was wanted until
## `World` agreed it was somewhere a person can stand, nothing is growing on it,
## and no one else is already there. They are written down rather than searched
## for at load because the answer cannot change while the world's numbers do not
## - which is the same bargain `World.FORDS` makes.
##
## `roam` is how far from home they will wander, and it is a column because it
## is genuinely different per person rather than a constant somebody would have
## to remember to special-case: a child does not leave the village, a hunter
## covers ground.
##
## `focus` is what they are for, and it is the one column nothing reads yet
## beyond the colour of the band they wear. The roles come later; this is where
## they will hang, and it is already what decided who lives where.
##
## Waiting on their art, with the cells already measured. Ten of them live
## within half a minute's walk of where you wake up and ten are out where their
## trade is - the quarry, the deep forest, the marsh - which is the split to
## keep as they come back: a village you can see all of at once is a village
## with nothing behind it.
##
##	1: {"name": "Bruk", "home": Vector2i(168, 91), "focus": &"piedra", "roam": 5},
##	2: {"name": "Cira", "home": Vector2i(199, 139), "focus": &"hierbas", "roam": 6},
##	3: {"name": "Dorn", "home": Vector2i(72, 84), "focus": &"madera", "roam": 4},
##	4: {"name": "Enna", "home": Vector2i(104, 164), "focus": &"campo", "roam": 5},
##	5: {"name": "Fesk", "home": Vector2i(98, 170), "focus": &"", "roam": 3},
##	6: {"name": "Gala", "home": Vector2i(101, 167), "focus": &"fuego", "roam": 2},
##	7: {"name": "Hurn", "home": Vector2i(112, 132), "focus": &"caza", "roam": 8},
##	8: {"name": "Ika", "home": Vector2i(96, 166), "focus": &"cuero", "roam": 4},
##	9: {"name": "Juno", "home": Vector2i(60, 72), "focus": &"madera", "roam": 5},
##	10: {"name": "Kesh", "home": Vector2i(103, 172), "focus": &"", "roam": 3},
##	11: {"name": "Lira", "home": Vector2i(175, 75), "focus": &"piedra", "roam": 5},
##	12: {"name": "Mok", "home": Vector2i(94, 170), "focus": &"cuero", "roam": 2},
##	13: {"name": "Nara", "home": Vector2i(106, 169), "focus": &"campo", "roam": 5},
##	14: {"name": "Odro", "home": Vector2i(99, 163), "focus": &"fuego", "roam": 3},
##	15: {"name": "Pila", "home": Vector2i(212, 159), "focus": &"hierbas", "roam": 6},
##	16: {"name": "Quel", "home": Vector2i(120, 150), "focus": &"caza", "roam": 8},
##	17: {"name": "Rhea", "home": Vector2i(93, 165), "focus": &"hierbas", "roam": 3},
##	18: {"name": "Suna", "home": Vector2i(100, 174), "focus": &"", "roam": 3},
##	19: {"name": "Turok", "home": Vector2i(207, 149), "focus": &"pesca", "roam": 4},
const KINDS := {
	0: {"name": "Ameka", "home": Vector2i(96, 126), "focus": &"pesca", "roam": 4},
}


## The sheet a villager is drawn from. Built from the number rather than stored,
## for the same reason a prop's kind is its frame in `props.png`: a column
## holding a path that is always the number with a prefix on it is a column that
## can disagree with the number.
static func sheet_of(who: int) -> Texture2D:
	return load("res://assets/villager_%02d.png" % who)
```

**`scripts/thought.gd`**

```gdscript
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
## And one that was learned by getting it wrong. **Not all of these are the same
## kind of thing**, and for a long while they were all delivered as if they were.
##
## Telling you which key fells a tree is the game explaining itself, and a player
## who walks past that is a player who does not know how to play. Remarking that
## one grain came back as several is a man talking to himself. Saying that you
## have walked into the forest is a caption. All three used to drift in at the top
## of the screen and fade out after three seconds whether you had read them or not
## — which is too much ceremony for the caption and not nearly enough for the rule.
##
## So there are three deliveries now, and the table's `press` column picks between
## the two that live here:
##
## - A row **with** a key is a **lesson**. The world stops, a card comes up in the
##   middle of the screen with the key drawn on it, and it stays until you press
##   that key. There is no button to click past, so the only way out of being told
##   what `E` does is to do it.
## - A row **without** one is a **thought**, and drifts by in the bubble with its
##   beat of slow motion.
## - And where you are is neither, so it is not in this file at all. It goes
##   through `Notice`, which is a banner that fades itself out, and its words live
##   in `World.ZONES` next to everything else about a zone.
##
## That last move is also what fixed the opening. Thirteen zones, each stopping the
## world to announce itself, meant the first few minutes were mostly a slideshow.

## Whether a row that teaches a key is delivered at all.
##
## Off for now, and it is a decision about the game and not about the code, so it
## is one constant rather than twenty rows deleted. What it silences is the
## **lesson**: the card that stops the world and holds it until you press the key
## it is teaching. Nothing else goes with it. The bubble still drifts by when he
## works something out for himself - that a grain came back as several, that there
## is somebody over there - and the banner still says which zone you have walked
## into, because that one was never in this file: it is `Notice`, and its words
## live in `World.ZONES`.
##
## The rows stay where they are, keys and all, because the table *is* the script
## of the tutorial and it is the only written record of which key each moment is
## about. Turning this back on is turning this back on.
##
## A declined lesson is declined the way a too-soon one is - not said, not
## queued - so a caller that offers three things in order of importance still gets
## to try the next one, which is how the thoughts keep arriving with the lessons
## silent.
const TEACHING := false

## Every thought the game has, in roughly the order you meet them.
const HINTS := {
	&"labrar": {"press": &"gather", "key": "E",
		"text": "Tierra blanda, y llevo grano encima. Con la azada en la mano y la E le abro un surco."},
	&"sembrar": {"press": &"plant", "key": "Espacio",
		"text": "El surco está abierto. Con Espacio meto dentro una semilla de las que llevo."},
	&"azada": {"press": &"craft", "key": "I",
		"text": "Tengo grano, pero la tierra no se abre con las manos: necesito una azada, y llevarla puesta. 2 madera y 2 piedra en el taller."},
	&"semillas": {"press": &"gather", "key": "E",
		"text": "Tengo la azada pero nada que meter en el surco. Las semillas salen de los arbustos, más o menos una de cada dos."},
	&"semilla_hallada": {"press": &"", "key": "",
		"text": "Entre las hojas había grano. Esto sí se puede sembrar: lo llevo en los huecos del 6 al 9."},
	&"gente": {"press": &"", "key": "",
		"text": "Hay alguien ahí. No estoy solo en toda esta tierra."},
	&"cosecha": {"press": &"", "key": "",
		"text": "De un grano han salido varios. Si sigo así, esto no se acaba nunca."},
	&"talar": {"press": &"gather", "key": "E",
		"text": "Un árbol. Si me pongo justo debajo y pulso E, lo tiro a golpes."},
	&"recoger": {"press": &"gather", "key": "E",
		"text": "Eso está en el suelo. Con E lo recojo, y apenas cansa."},
	&"taller": {"press": &"craft", "key": "I",
		"text": "Ya llevo encima para hacer algo con ello. Con la I abro el taller y veo qué me sale de lo que traigo."},
	&"hacha": {"press": &"craft", "key": "I",
		"text": "A puñetazos, un árbol se lleva media mañana. Con un hacha de piedra costaría la mitad: 1 madera y 2 piedra en el taller, que se abre con la I."},
	&"con_hacha": {"press": &"gather", "key": "E",
		"text": "Con el hacha en la mano. Me pongo en el árbol, pulso E, y cada golpe cuesta la mitad."},
	&"mena": {"press": &"gather", "key": "E",
		"text": "Una mena. Se puede romper a pedradas con E, pero deja el día hecho polvo."},
	&"pico": {"press": &"craft", "key": "I",
		"text": "La piedra no se rompe con las manos. Un pico: 1 madera y 2 piedra en el taller."},
	&"con_pico": {"press": &"gather", "key": "E",
		"text": "Con el pico, la mena cede a la mitad de esfuerzo. E encima de ella."},
	&"cansado": {"press": &"craft", "key": "I",
		"text": "No me tengo en pie. Tengo que dormir, y para dormir hace falta una hoguera: 3 madera y 1 hierba en el taller."},
	&"hoguera_mano": {"press": &"gather", "key": "E",
		"text": "La hoguera en la mano. Con E la dejo encendida donde esté."},
	&"hoguera_puesta": {"press": &"rest", "key": "R",
		"text": "Ya arde. Pulsando R a su lado duermo hasta el amanecer. Le quedan tres noches."},
	&"sin_hoguera": {"press": &"craft", "key": "I",
		"text": "Aquí no pego ojo. Me hace falta una hoguera encendida al lado."},
	&"al_raso": {"press": &"build", "key": "B",
		"text": "Dormir al raso es dormir a medias. Con un techo sobre el fuego amanecería entero."},
	&"mar": {"press": &"", "key": "",
		"text": "El mar abierto. Aquí abajo los peces tienen que ser mucho más grandes que en el río."},
	&"rio": {"press": &"craft", "key": "I",
		"text": "El río. Debajo se mueve algo, pero con las manos no saco nada. Una caña: 1 madera y 1 hierba."},
	&"con_cana": {"press": &"gather", "key": "E",
		"text": "Con la caña. Desde la arena, donde el agua burbujea, pulso E y echo el sedal."},
	&"mapa": {"press": &"map", "key": "M",
		"text": "Esto es mucho más grande de lo que pensaba. Con la M puedo hacerme una idea de por dónde ando."},
	&"puente": {"press": &"build", "key": "B",
		"text": "Si junto madera puedo tender un puente desde la orilla con la B, y cruzar por donde me convenga."},
	&"refugio": {"press": &"build", "key": "B",
		"text": "Con piedra y madera de sobra, aquí mismo podría levantar un refugio con la B."},
}

## The shortest gap between one lesson finishing and the next being allowed to
## start, in real seconds.
##
## Every lesson is already once-ever and already waits until you could act on it,
## and that was still not enough at the beginning, because at the beginning
## *everything* is new: you take four steps, and four different things you could
## do are all true for the first time at once. Each card is reasonable and the
## sequence is a wall.
##
## So a lesson that arrives too soon after the last one is not queued and not
## marked as said - it is simply **declined**, and offered again the next time the
## moment for it comes round. Declining rather than queueing is the whole trick: a
## queue would deliver the same wall a few seconds later, and there is no hurry.
## You are standing in the plain and the tree is not going anywhere.
##
## Real seconds, from `Time`, because a lesson pauses the tree and the gap has to
## keep running while the card is up - otherwise dismissing two cards in a row
## would cost no time at all.
const APART := 20.0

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

@onready var _lesson: Lesson = $Lesson

var _said := {}
## When the last lesson was dismissed, in real seconds. Starts far enough back
## that the first one is never held up.
var _taught := -APART
var _queue: Array[Dictionary] = []
var _busy := false
## Whether *this* is what paused the tree. The workshop and the map pause it too,
## and handing one of them back a running game would be worse than any hint.
var _paused_it := false


func _ready() -> void:
	_bubble.modulate.a = 0.0
	_lesson.visible = false
	# A lesson stops the tree, and a stopped node hears no keyboard - the same
	# rule every overlay in this game learned the hard way.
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
##
## A row is queued whole rather than unpicked here, so `_speak` can decide between
## a card and a bubble by looking at the same `press` the table wrote.
func think(id: StringName) -> bool:
	if _said.has(id) or not HINTS.has(id):
		return false
	var hint: Dictionary = HINTS[id]
	var teaches := not String(hint["press"]).is_empty()
	if teaches and not TEACHING:
		return false
	# Too soon after the last card. Not said, not queued: it will be offered again
	# the next time this is true, and the caller hears "no" so it can try the next
	# thing on its list - which may well be a plain thought, and those are never
	# held back because they cost nothing to miss.
	if teaches and not ready():
		return false
	_said[id] = true
	_queue.append(hint)
	if not _busy:
		_speak()
	return true


## Whether something has been thought already. Asked by the few triggers that
## want to wait until an earlier hint has landed before offering the next one.
func known(id: StringName) -> bool:
	return _said.has(id)


## Whether enough has gone by since the last lesson for another one to be
## welcome.
func ready() -> bool:
	return Time.get_ticks_msec() / 1000.0 - _taught >= APART


## What is on the card right now, or empty. Also the flag that says a lesson is
## up: `_unhandled_input` has nothing else to test.
var _waiting_for := &""


## The key that gets you out of a lesson, and nothing else. `ui_cancel` is not
## accepted on purpose - being able to dismiss it without learning the key is
## exactly the hole this was built to close.
##
## `_input` and not `_unhandled_input`, which is the one place in this game that
## does not follow the overlay rules, and deliberately. A card holds the whole
## game still until its key is pressed, so a key that never arrives is not a
## missed hint, it is a frozen game - and `_unhandled_input` only ever sees what
## nothing else wanted. `Espacio` is `ui_accept`: any focused `Button` anywhere in
## the tree eats it to activate itself, and a lesson whose key is `Espacio` would
## then be undismissable. Listening first, and consuming only while a card is
## actually up, cannot be shadowed by anything.
func _input(event: InputEvent) -> void:
	if _waiting_for.is_empty() or not event.is_action_pressed(_waiting_for):
		return
	get_viewport().set_input_as_handled()
	_waiting_for = &""
	_taught = Time.get_ticks_msec() / 1000.0
	_lesson.visible = false
	if _paused_it:
		_paused_it = false
		get_tree().paused = false
	_speak()


func _speak() -> void:
	if _queue.is_empty():
		_busy = false
		return
	_busy = true
	var next: Dictionary = _queue.pop_front()
	if not String(next["press"]).is_empty():
		_teach(next)
		return
	var words: String = next["text"]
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


## Puts a lesson up and stops everything until the key is pressed.
##
## Note what it does *not* do: no beat, no slow motion, no fade. Those exist to
## make something you might miss harder to miss, and this one cannot be missed -
## the game is not going anywhere until you press the key.
func _teach(hint: Dictionary) -> void:
	if _sound:
		_sound.play(&"pensar")
	_lesson.show_lesson(hint["text"], hint["key"])
	_lesson.visible = true
	_waiting_for = hint["press"]
	# Nothing else may hold the keyboard while the card is up. Belt and braces
	# next to listening in `_input`, and right on its own terms: the card is
	# modal, so a button left focused behind it is a button that should not be.
	get_viewport().gui_release_focus()
	if not get_tree().paused:
		_paused_it = true
		get_tree().paused = true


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
```

**`scripts/chart.gd`**

```gdscript
class_name Chart
extends Control

## The world, small enough to see all of, with you on it.
##
## It used to *sample* the world: `World.zone_at` every `STEP` cells and the
## zone's `chart` colour, which was free, always correct, and honestly rather
## ugly - flat blocks of colour with stepped edges. It is a painting now, and that
## is a trade worth stating plainly rather than quietly:
##
## **What was lost.** The map was the same function the ground is, asked more
## coarsely, so moving the river moved the map. A painting is a second description
## of the world, and a second description can disagree with the first: change the
## geography and this is now a picture of a place that no longer exists. The
## appendix keeps the recipe for regenerating the reference the painting was made
## from, which turns redrawing it into a repeatable job rather than a guess.
##
## **What was kept, and it is the part that mattered.** Nothing on top of the map
## is in the painting. You, the house, the fires and the bridges are placed from
## world coordinates, so they stay exactly right however the map is drawn - which
## is also why the painting had to fill its square edge to edge, with no frame and
## no margin of its own. A decorative border would have shifted every cell inwards
## and put you in the wrong place on your own map.

## The painting, and the two numbers that place things on it.
##
## `STEP` and `ZOOM` no longer decide what the map looks like - they decide where
## a cell lands on it. Two and three means a cell is 1.5 pixels of map, so the
## whole 280 cell world is the 420 pixel square the painting was imported at. The
## painting is drawn at exactly its own size and never scaled: it is the one piece
## of art in this game that is not pixel art, and resampling a painting at draw
## time is how it goes soft.
const MAP := preload("res://assets/ui/map.png")
const STEP := 2
const ZOOM := 3

## What you have put on the map yourself, drawn over the terrain, and how far its
## dark outline sticks out past it.
##
## Everything drawn on top of the map got bigger and got an outline when the map
## became a painting. A three pixel brown square was perfectly findable on flat
## blocks of colour and disappears completely into painted grass - it is the same
## brown. The outline is what makes a mark a mark rather than a speck of terrain,
## whatever it happens to be sitting on.
const MARK := 4.0
const EDGE := 1.0

## You, drawn from the walk sheet rather than as a shape.
##
## It was a cross, and a cross is the honest answer while the map is flat blocks
## of colour: it is the one shape nothing in the world draws. On a painting it is
## a pen mark on a landscape, and it says where you are without saying that the
## thing there is *you*. The caveman himself says both, and there is no new art in
## it: the front row of the sheet he is already drawn with, standing still.
##
## The frame is taken from `Player` rather than written down again, because the
## pass pose was *measured* out of the sheet and a copy of that number here is a
## copy that goes stale the day the sheet is redrawn.
##
## Drawn at exactly its own size, like the painting and like the tool icons: a
## sprite resampled at draw time is the one thing on this screen that would look
## like a different game.
const YOU_SHEET := preload("res://assets/player_walk.png")
const YOU_CELL := Vector2(26.0, 36.0)

## The shadow he stands on, and it is not decoration. The sprite is drawn *above*
## the point, because that is where a standing figure goes, so the only thing on
## the map that is actually at your cell is this: a dark smudge under his feet.
const SOLE := Vector2(9.0, 3.0)
const SHADOW := Color(0.07, 0.06, 0.05, 0.55)

const BACK := Color(0.09, 0.08, 0.06, 0.94)
const FRAME := Color(0.72, 0.62, 0.44)
const INK := Color(0.97, 0.94, 0.86)
const FADED := Color(0.97, 0.94, 0.86, 0.55)
const OUTLINE := Color(0.07, 0.06, 0.05)
const HOUSE := Color(0.85, 0.55, 0.30)
const FIRE := Color(1.00, 0.52, 0.16)
const BRIDGE := Color(0.62, 0.45, 0.27)

## The margin round the map inside its panel, and the room left under it for the
## two lines of text.
const PAD := 10.0
const FOOTER := 26.0

## How fast he breathes on the map, in radians a second. The marker used to blink
## for the same reason the player breathes: with this much detail painted behind
## it, the only thing that finds itself is the thing that moves. A figure that
## comes and goes reads as a fault, and one that bobs a pixel reads as a man
## standing there, so it is the same trick `Player.breath` plays and the same one
## pixel.
const BOB := 2.1

var _you := Vector2i.ZERO
var _house_at := []
var _fires := []
var _decks := []
var _time := 0.0


func _ready() -> void:
	set_process(false)


## Everything that is yours, handed over when the map is opened. Nothing is kept
## between openings, because `main.gd` is where all of it lives.
func show_world(you: Vector2i, house: Array, fires: Array, decks: Array) -> void:
	_you = you
	_house_at = house
	_fires = fires
	_decks = decks
	set_process(true)
	queue_redraw()


func rest() -> void:
	set_process(false)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var span := MAP.get_size()
	var panel := Rect2(((size - span) * 0.5).round()
		- Vector2(PAD, PAD), span + Vector2(PAD * 2.0, PAD * 2.0 + FOOTER))
	draw_rect(panel, BACK)
	draw_rect(panel, FRAME, false, 1.0)

	var at := panel.position + Vector2(PAD, PAD)
	draw_texture(MAP, at)

	for deck: Vector2i in _decks:
		_mark(at, deck, BRIDGE)
	for fire: Vector2i in _fires:
		_mark(at, fire, FIRE)
	for cell: Vector2i in _house_at:
		_mark(at, cell, HOUSE)
	_mark_you(at)

	var font := get_theme_default_font()
	var font_size := get_theme_default_font_size()
	var line := at + Vector2(0.0, span.y + 9.0 + font.get_ascent(font_size))
	draw_string(font, line, "Estoy en %s"
		% World.ZONES[World.zone_at(_you)]["name"],
		HORIZONTAL_ALIGNMENT_LEFT, span.x, font_size, INK)
	draw_string(font, line, "M o Esc para cerrar",
		HORIZONTAL_ALIGNMENT_RIGHT, span.x, font_size, FADED)


func _mark(at: Vector2, cell: Vector2i, tone: Color) -> void:
	var box := Rect2(at + Vector2(cell / STEP) * ZOOM
		- Vector2(MARK, MARK) * 0.5, Vector2(MARK, MARK))
	draw_rect(box.grow(EDGE), OUTLINE)
	draw_rect(box, tone)


## You, standing on the map where you are standing in the world.
##
## The shadow goes down at the true point and the figure above it, which is what
## lets the body be clamped into the panel without lying: walk to the top edge of
## the world and he leans down into the map rather than climbing out over the
## frame, while the smudge under him stays on the cell he is really on.
func _mark_you(at: Vector2) -> void:
	var middle := at + Vector2(_you / STEP) * ZOOM
	draw_rect(Rect2(middle - SOLE * 0.5, SOLE), SHADOW)

	var frame: int = Player.STANDING[Player.FRONT]
	var cut := Rect2(Vector2(frame, Player.FRONT) * YOU_CELL, YOU_CELL)
	# Whole pixels, always: half a pixel of offset resamples the sprite.
	var box := Vector2(middle.x - YOU_CELL.x * 0.5,
		middle.y - YOU_CELL.y + floor(sin(_time * BOB) + 1.0) - 1.0).round()
	box.y = maxf(box.y, at.y)
	draw_texture_rect_region(YOU_SHEET, Rect2(box, YOU_CELL), cut)
```

**`scripts/main.gd`**

```gdscript
extends Node2D

## Owns the world's state: what you carry, what you have made, what you have left
## in you, and everything you have changed about the map.
##
## What it no longer does is *build* the map. The field used to be 40x40 and was
## laid out cell by cell in `_ready()`; the world is now 280x280, which is fifty
## times the ground and about ninety-six thousand nodes if you keep doing that.
## So `World` answers what any cell is without being asked first, `ground.gd`
## draws the few hundred you can see, and this file keeps only two things around
## you: the props you could walk up to and the walls that stop you walking into
## water. Everything outside that square is forgotten, because asking again gives
## the same answer.
##
## The rules are unchanged, and still all here: this is the only place that spends
## energy, spends materials or mutates what you carry. Everything else reports
## upwards by signal.

const CropScene := preload("res://scenes/crop.tscn")
const PropScene := preload("res://scenes/prop.tscn")
const VillagerScene := preload("res://scenes/villager.tscn")

## How much of the world is real at once, in cells to a chunk and chunks each way
## from the one you are standing in. Fifty by fifty cells, against a view of
## thirty by seventeen, so nothing is ever created or destroyed within sight.
##
## Keyed on the chunk rather than the cell on purpose: rebuilding every time you
## cross a cell is four times a second, and there is nothing to do most of those
## times. This way it happens once every ten cells and the work between is none.
const CHUNK := 10
const CHUNKS := 2

## How far a wall reaches out past its own cell, in pixels.
##
## It exists because of where the bank is *drawn*. A cell of dry land with the
## river beside it wears a bank tile, and that tile has water lapping into the
## outer few pixels of the cell - so standing right up against the boundary put
## him ankle deep in painted river, which looked like a bug and was really the art
## and the collision disagreeing about where the water starts.
##
## Growing the wall is the cheap half of that argument and it is also the right
## half: the water in the picture is where the water is. Kept small enough that a
## one-cell gap is still a gap - 32 less twice this is 20 pixels, and he is 8
## across - because the fords are one and two cells wide and they have to stay
## crossable.
const BANK := 6.0

## Cells around the very first spot cleared of props, so the game does not begin
## with a tree drawn on top of you. It is written into `_worked` before anything
## is streamed in, which makes the clearing the first thing you ever changed about
## the world rather than a special case in the loop that builds it.
const CLEARING := 3

## Which noise each gesture makes. A table rather than an `if` on the tool,
## because the sound belongs to the *gesture*: chopping with an axe and hitting a
## trunk with your fists are the same job and two different noises, and it is
## `Player.ACTIONS` that already tells the two apart.
const ACTION_SOUNDS := {
	Player.SWING: &"golpe",
	Player.CHOP: &"talar",
	Player.MINE: &"picar",
	Player.PICK: &"recoger",
	Player.PLANT: &"sembrar",
}

## A day's worth of work. Everything else is priced against this number: with a
## tree at 4 a hit, a full day fells about eight of them.
const MAX_ENERGY := 100

## What breaking the ground takes out of you, what dropping a seed into the open
## furrow does, what pulling a ripe plant up does, and what banking a fire up and
## getting it lit does.
##
## Tilling and sowing used to be one action costing one price, and splitting them
## put nearly all of that price on the tilling - which is where it belongs. The
## work in a field is the digging; the seed is a flick of the wrist. And the
## furrow survives the harvest, so a field costs the three once and the one every
## time after that.
const TILL_ENERGY := 3
const PLANT_ENERGY := 1
const HARVEST_ENERGY := 1
const FIRE_ENERGY := 3

## How often stripping a bush turns up a seed as well as the herbs, as a
## percentage. This is where every seed in the game comes from to begin with:
## before you have a field you have bushes, and half of them are carrying
## something worth putting in the ground. After that a harvest pays you back in
## its own grain and the bushes stop mattering.
const SEED_CHANCE := 50

## Below this fraction of your energy you are tired. It is the energy bar's own
## threshold rather than a number of this file's, so the red bar means exactly
## "cansado": you drag your feet, and you cannot swing at anything.
const TIRED_BELOW := EnergyBar.WARN

## What a night beside a fire in the open leaves you with, against a roof's full
## hundred. Generous on purpose - a fire is already the thing you cannot sleep
## without, so the roof has to be worth having and not worth needing.
const ROUGH_SLEEP := 0.6

## What a cast takes out of you, and how often the line comes back with something.
const CAST_ENERGY := 2
const CATCH_CHANCE := 70

## How near a shoal has to be, in cells, to cast at it. Two, measured from the
## bank, is the far row of a narrow river - so both rows are within reach and
## nothing beyond them is.
const SHOAL_REACH := 2

## How near a fire has to be to sleep by it. One cell: you lie down beside it, or
## you do not lie down.
const FIRE_REACH := 1

## How close somebody has to be before he notices them. Wider than arm's reach,
## because you see a person across a clearing and it would be strange to walk
## past one and think nothing until you trod on them.
const FOLK_REACH := 3

## A cell nobody is ever standing in, so that the first comparison against it
## always differs.
const NOWHERE := Vector2i(1 << 30, 1 << 30)

@onready var _ground: Node2D = $Ground
@onready var _entities: Node2D = $Entities
@onready var _player: Player = $Entities/Player
@onready var _walls: StaticBody2D = $Walls
@onready var _hud: CanvasLayer = $HUD
@onready var _clock: Clock = $Clock
@onready var _craft: CanvasLayer = $CraftMenu
@onready var _map: CanvasLayer = $MapScreen
@onready var _thought: CanvasLayer = $Thought
@onready var _shoals: Node2D = $Shoals
@onready var _jukebox: Jukebox = $Jukebox
@onready var _sound: Sound = $Sound

var _crops := {}  # Vector2i -> Node2D
var _props := {}  # Vector2i -> Harvestable, only the ones standing near you
## Folk number -> Villager, only the ones whose home is near you.
##
## Keyed on the person and not on the cell, unlike everything else streamed
## here, because a villager is the one thing in the live square that moves: a
## dictionary keyed on where they are would need rewriting every time one took
## a step, and would be wrong for the fraction of a second they spend between
## two cells.
var _folk := {}
## What the world no longer looks like: cell -> the kind that is there now, or
## `Harvestable.GONE` for nothing. The only record of your work on the map, and it
## holds one entry per cell you have actually touched rather than one per cell.
var _worked := {}
var _carried := {&"wood": 0, &"stone": 0, &"herb": 0, &"fish": 0}
var _tools := {}  # Toolkit kind -> uses left; only what you have actually made
## Crop kind -> grains of it in the bag, and which of them the hoe is set to put
## in the ground. Two dictionaries rather than four more entries in `_carried`,
## because the grain *is* the seed: sowing spends one of these and harvesting
## hands several back, so there is only ever one number per crop.
var _seeds := {}
var _sowing := Crop.NONE
## The cells you have broken the ground on. A seed only takes in one of these, and
## a harvest leaves the cell in it - the furrow outlasts what grew in it, which is
## what makes a field a field rather than a thing you dig again every morning.
##
## Only the rule lives here. What tilled soil *looks* like is `ground.gd`'s own
## record, because the ground is drawn from the camera out and this dictionary is
## read by the player's feet.
var _tilled := {}
var _held := Toolkit.NONE
var _energy := MAX_ENERGY
var _day := 1
var _house: House = null
var _fires := {}  # Vector2i -> Campfire
## The cells a bridge has laid a deck over. Water as far as `World` is concerned,
## and walkable as far as your feet are, which is the whole of what a bridge is.
var _decks := {}
var _resting := false
## What is currently lit up, so it can be put back when you step off it.
var _lit: Node2D = null
## Where the streaming last ran, and where the hints last looked. Both start
## nowhere, so that the first frame counts as arriving somewhere.
var _chunk := NOWHERE
var _cell := NOWHERE
## Which way he was looking when the hints last ran.
var _look := Vector2i.ZERO
## Which zone you are in, and which ones you have ever been in. `-1` is no zone at
## all, so waking up counts as arriving in the plain.
var _zone := -1
var _seen := {}


func _ready() -> void:
	_player.position = Grid.cell_to_world(World.START)
	_player.plant_requested.connect(_on_plant_requested)
	_player.gather_requested.connect(_on_gather_requested)
	# He knows when a foot lands; this knows what it lands on.
	_player.stepped.connect(_on_stepped)
	_hud.use_sound(_sound)
	_thought.use_sound(_sound)
	_clear_start()
	_limit_camera()
	_clock.phase_changed.connect(_hud.show_phase)
	_clock.day_changed.connect(_on_day_changed)
	_clock.announce()
	_hud.tool_picked.connect(_hold)
	_hud.seed_picked.connect(_sow_with)
	_craft.tool_picked.connect(_hold)
	_craft.craft_requested.connect(_on_craft_requested)
	_craft.seed_picked.connect(_sow_with)
	_show_tools()
	_show_seeds()


func _process(_delta: float) -> void:
	var cell := _player_cell()
	_aim(cell)
	if _house:
		_house.show_inside(_house.covers(cell))

	# Turning on the spot changes what the key would act on, so it counts as
	# arriving somewhere new - and it has to, because a solid tree is a tree you
	# can only ever face. Pressed up against one, your cell never changes again.
	var look := _player.facing_step()
	if cell == _cell and look == _look:
		return
	_cell = cell
	_look = look
	var zone := World.zone_at(cell)
	if zone != _zone:
		_zone = zone
		_arrive(zone)
	var chunk := _chunk_of(cell)
	if chunk != _chunk:
		_chunk = chunk
		_stream()
	_notice(cell)


## Opening the workshop and reaching for a tool live here rather than in the
## player, because what you own is here. Note that closing the workshop does
## *not*: it pauses the tree, and a paused node gets no input, so the screen has
## to let itself out.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("craft"):
		_refresh_craft()
		_craft.open()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("build"):
		_on_build_requested()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("rest"):
		_on_rest_requested()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("map"):
		# Everything the map shows belongs to this file, so it is handed over
		# rather than looked up: the screen keeps nothing between openings.
		_map.open(_player_cell(),
			House.footprint(_house.origin) if _house else [],
			_fires.keys(), _decks.keys())
		get_viewport().set_input_as_handled()
		return
	# Nine slots and nine keys, out of two tables. A kind's number is still its
	# key; the crops are simply shifted past the tools, which is what `SEED_KEY`
	# says and what the slots draw.
	for kind in Toolkit.KINDS:
		if event.is_action_pressed("slot_%d" % (kind + 1)):
			_hold(kind)
			get_viewport().set_input_as_handled()
			return
	for crop in Crop.KINDS:
		if event.is_action_pressed("slot_%d" % (crop + ToolSlot.SEED_KEY)):
			_sow_with(crop)
			get_viewport().set_input_as_handled()
			return


## Clears the props off the spot you wake up on, by writing them out of the world
## before the world is first asked.
func _clear_start() -> void:
	for y in range(-CLEARING, CLEARING + 1):
		for x in range(-CLEARING, CLEARING + 1):
			var cell := World.START + Vector2i(x, y)
			if Vector2(Vector2i(x, y)).length() <= CLEARING:
				_worked[cell] = Harvestable.GONE


func _limit_camera() -> void:
	# Stop the camera at the scenery's outer edge so the void beyond is never
	# visible, which is what lets the border stay narrow.
	var camera: Camera2D = _player.get_node("Camera2D")
	var margin := World.BORDER * Grid.TILE_SIZE
	var half := Grid.TILE_SIZE * 0.5
	var field := Rect2(Grid.cell_to_world(Vector2i.ZERO) - half,
		Vector2(World.SIZE) * Grid.TILE_SIZE)
	camera.limit_left = int(field.position.x - margin.x)
	camera.limit_top = int(field.position.y - margin.y)
	camera.limit_right = int(field.end.x + margin.x)
	camera.limit_bottom = int(field.end.y + margin.y)


## Lights up whatever the action key would act on, and nothing at all when the
## answer is nothing.
##
## The order is the same order `_on_gather_requested` resolves in, and that is not
## a coincidence: if the two disagreed, the highlight would be lying about what the
## key does.
##
## `_lit` is remembered because something that was brightened has to be put back,
## and the thing that brightened it is the only one who knows.
##
## There used to be a box round the cell under your feet as well, kept for the one
## case where the cell *was* the target: bare ground about to be sown. It is gone.
## The box was on screen the whole time you were walking, which made it furniture
## rather than information - and what it said, you already knew, because it was
## drawn around your own feet. Silence when there is nothing to act on is the
## louder signal.
func _aim(cell: Vector2i) -> void:
	var aim: Node2D = null
	var crop: Crop = _crops.get(cell)
	var prop: Harvestable = _props.get(_target(cell))
	if crop and crop.ripe():
		aim = crop
	elif prop and prop.workable():
		aim = prop

	if aim == _lit:
		return
	if _lit and is_instance_valid(_lit):
		_lit.highlight(false)
	_lit = aim
	if _lit:
		_lit.highlight(true)


## The cell the action key acts on.
##
## Two answers, and which one you get depends on what is there, because the two
## kinds of work happen from different places. You stand **on** the field you are
## tilling and **in front of** the tree you are felling - so a solid prop one step
## ahead is the target, and everything else is still underfoot.
##
## That is a real change to the oldest rule in this file, and it is what solid
## trees cost. It was "the active cell is the one under your feet", which was only
## ever true because you could stand in everything.
func _target(cell: Vector2i) -> Vector2i:
	# Underfoot first, which keeps the old rule intact wherever it still applies:
	# you are standing on it, so there is nothing to be ambiguous about.
	var here: Harvestable = _props.get(cell)
	if here and here.workable():
		return cell
	var ahead := cell + _player.facing_step()
	var prop: Harvestable = _props.get(ahead)
	if prop and Harvestable.blocks(prop.kind) and prop.workable():
		return ahead
	return cell


func _on_stepped() -> void:
	_sound.play(World.ZONES[World.zone_at(_player_cell())]["step"])


func _chunk_of(cell: Vector2i) -> Vector2i:
	return Vector2i(floori(float(cell.x) / CHUNK), floori(float(cell.y) / CHUNK))


## Brings the square of world around you into being, and lets the rest go.
##
## Four things live in that square: the props you could reach, the walls that
## make water water, the ripples that say where the fish are, and the people who
## live nearby. None of them is saved, because `World` can always say what
## belongs there, `_worked` says what you did to it, and `Folk` says who lives
## where.
func _stream() -> void:
	var live := _live()
	_stream_props(live)
	_stream_walls(live)
	_stream_shoals(live)
	_stream_folk(live)


## The square of the world that is real right now.
func _live() -> Rect2i:
	var span := (CHUNKS * 2 + 1) * CHUNK
	return Rect2i((_chunk - Vector2i.ONE * CHUNKS) * CHUNK, Vector2i(span, span))


func _stream_props(live: Rect2i) -> void:
	for cell in _props.keys():
		if not live.has_point(cell):
			_props[cell].queue_free()
			_props.erase(cell)

	for y in range(live.position.y, live.end.y):
		for x in range(live.position.x, live.end.x):
			var cell := Vector2i(x, y)
			if _props.has(cell) or _crops.has(cell) or _fires.has(cell):
				continue
			if _house and _house.covers(cell):
				continue
			var kind: int = _worked.get(cell, World.prop_at(cell))
			if kind != Harvestable.GONE:
				_add_prop(cell, kind)
	_stand_in_front()


## The people whose homes are in the live square, and nobody else.
##
## This is the one streamer that does not sweep the square looking for what
## belongs in it. The table says where every person in the world lives, so the
## question "who is near?" is one comparison per person rather than two and a
## half thousand cell lookups - and it stays that when the world gets bigger. Which is the same reason `_stream_props` is keyed on
## the chunk: the cheap question is the one worth asking often.
##
## They are let go the same way the props are, and they come back standing at
## home rather than where they had wandered to. That is a pop nobody can see:
## the live square reaches twenty-five cells past the edge of the screen, so by
## the time a villager is forgotten they have been out of sight for a while.
func _stream_folk(live: Rect2i) -> void:
	for who in _folk.keys():
		if not live.has_point(Folk.KINDS[who]["home"]):
			_folk[who].queue_free()
			_folk.erase(who)

	for who: int in Folk.KINDS:
		var home: Vector2i = Folk.KINDS[who]["home"]
		if _folk.has(who) or not live.has_point(home):
			continue
		var person := VillagerScene.instantiate()
		person.who = who
		person.home = home
		person.position = Grid.cell_to_world(home)
		# Handed the question rather than left to answer it: whether a cell can
		# be stood in depends on the planks you laid and the trees you felled,
		# and that is this script's to know, not theirs.
		person.can_stand = _walkable
		_entities.add_child(person)
		_folk[who] = person
	_stand_in_front()


## The walls, as one static body rebuilt from whatever water is nearby.
##
## There used to be four of them, ringing a square field. Water is not a ring any
## more - it is a river that wanders, a sea with a coast, and ponds in a marsh -
## so the walls are worked out from the ground instead of drawn round it. Not one
## body per cell, though: each row of unwalkable cells is merged into runs first,
## which turns the river into a handful of long rectangles rather than a thousand
## little ones.
func _stream_walls(live: Rect2i) -> void:
	for old in _walls.get_children():
		_walls.remove_child(old)
		old.free()

	for y in range(live.position.y, live.end.y):
		var open := false
		var run := 0
		for x in range(live.position.x, live.end.x + 1):
			# One past the edge always counts as walkable, which is what closes
			# a run that reaches the far side.
			var solid := x < live.end.x and not _walkable(Vector2i(x, y))
			if solid and not open:
				open = true
				run = x
			elif not solid and open:
				open = false
				_add_wall(run, x, y)


func _add_wall(from_x: int, to_x: int, y: int) -> void:
	var half := Grid.TILE_SIZE * 0.5
	var rect := Rect2(Grid.cell_to_world(Vector2i(from_x, y)) - half,
		Vector2((to_x - from_x) * Grid.TILE_SIZE.x, Grid.TILE_SIZE.y))
	rect = rect.grow(BANK)
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var collider := CollisionShape2D.new()
	collider.shape = shape
	collider.position = rect.get_center()
	_walls.add_child(collider)


func _stream_shoals(live: Rect2i) -> void:
	var spots := []
	for y in range(live.position.y, live.end.y):
		for x in range(live.position.x, live.end.x):
			var cell := Vector2i(x, y)
			if not _decks.has(cell) and World.has_shoal(cell):
				spots.append(Grid.cell_to_world(cell))
	_shoals.show_spots(spots)


func _add_prop(cell: Vector2i, kind: int) -> void:
	var prop := PropScene.instantiate()
	prop.kind = kind
	prop.position = Grid.cell_to_world(cell) + World.prop_offset(cell)
	prop.gathered.connect(_on_gathered)
	# Both of these write down what the world can no longer tell you: what this
	# cell has turned into, and that it is empty now.
	prop.became.connect(func(next: int) -> void:
		_worked[cell] = next
		# A tree that has just become a log is a wall that has to come down. The
		# walls are otherwise only rebuilt when you cross a chunk, which would
		# leave you shoving at the ghost of something you had already felled.
		if Harvestable.blocks(prop.kind) != Harvestable.blocks(next):
			_stream_walls(_live()))
	prop.emptied.connect(func() -> void:
		_worked[cell] = Harvestable.GONE
		_props.erase(cell))
	_entities.add_child(prop)
	_props[cell] = prop


## Puts the player last among the entities, which is the tie-break the Y sort uses
## when two things share a row.
##
## It matters because the active tile is the one under your feet: to work a tree you
## have to be standing *in* it, and both sprites then sit on the same `y`. Whoever
## was added last won, which was the tree - so the whole swing happened behind the
## trunk. Being last is the one place where "you are in front" is the right answer,
## and it costs nothing: anything genuinely below you still has the greater `y` and
## still draws in front.
func _stand_in_front() -> void:
	_entities.move_child(_player, -1)


func _player_cell() -> Vector2i:
	return Grid.world_to_cell(_player.position)


## Whether your feet can be somewhere. `World` says what the ground is; this adds
## the one thing the ground does not know about, which is the planks you have laid
## over it.
func _walkable(cell: Vector2i) -> bool:
	if _decks.has(cell):
		return true
	if not World.walkable(cell):
		return false
	# Whatever replaced the prop cleared the way: a crop grows in open ground, a
	# fire is banked in open ground, and a floor is a floor. These are the same
	# exclusions `_stream_props` makes, and they have to agree or there would be an
	# invisible tree standing inside your hut.
	if _crops.has(cell) or _fires.has(cell):
		return true
	if _house and _house.covers(cell):
		return true
	# A tree standing in a cell is as solid as the cell being water. Read from
	# `_worked` and not from `_props`, because `_worked` is the record of what you
	# changed and covers cells whose node has not been streamed in yet - and it
	# falls back to what the world says should be standing there.
	var kind: int = _worked.get(cell, World.prop_at(cell))
	return not Harvestable.blocks(kind)


# --------------------------------------------------------------------------
# What he notices
# --------------------------------------------------------------------------

## Says where you have just got to, and starts the music of the place.
##
## The name goes up every time you cross a boundary and the line under it only
## the first time, which is the difference between a caption and a lecture: after
## one visit you know what the forest is for.
func _arrive(zone: int) -> void:
	# Asked rather than remembered, because the jukebox already ignores being
	# asked for what it is playing.
	_jukebox.play(World.ZONES[zone]["music"])
	var line := ""
	if not _seen.has(zone):
		_seen[zone] = true
		line = World.ZONES[zone]["note"]
	var place: String = World.ZONES[zone]["name"]
	# The table's names are lowercase because `chart.gd` uses them in the middle
	# of a sentence. Here one starts one.
	_hud.show_place(place.substr(0, 1).to_upper() + place.substr(1), line)
	# The second zone you ever stand in is the moment the world stops being one
	# field, and the moment a map is worth having.
	if _seen.size() > 1:
		_thought.think(&"mapa")


## Points out whatever is worth pointing out about where you have just walked.
##
## Called once per cell you step into, and in order of importance: `think`
## returns whether the thought was news, so the first thing he has not worked out
## yet is the only thing he says. Everything he could notice is something this
## file already knew - which is why the tutorial needed no state of its own.
##
## Every trigger here asks the same question, and it is worth saying out loud
## because the opening minutes depend on it: **can he act on this right now?**
## Not "is it nearby", not "does it exist". A lesson stops the game, so a lesson
## about something you are walking past is an interruption, and three of them in
## the first minute is how a tutorial becomes the thing you are trying to get
## through. So the prop hint looks at the cell **under his feet** rather than at
## the nine around them - which is also simply more correct, since the cell under
## his feet is the only one `E` can reach - and the field hints wait until there
## is grain in the bag to put in the ground.
func _notice(cell: Vector2i) -> void:
	var prop: Harvestable = _props.get(_target(cell))
	if prop and prop.workable() and _notice_prop(prop.kind):
		return
	if _notice_water(cell):
		return
	if _notice_folk(cell):
		return
	if _notice_field(cell):
		return
	# And a roof only once the workshop is an idea he has had. Being able to
	# afford a floor comes early, and "you could build a hut" said before he has
	# made his first tool is a menu he has no reason to open.
	if _thought.known(&"taller") \
			and Toolkit.can_pay(_carried, House.STAGES[House.FLOOR]["costs"]) \
			and _thought.think(&"refugio"):
		return


## That there is somebody there, the first time one is close enough to talk to.
##
## It asks the villagers that are already streamed in rather than the table,
## which is the difference between noticing a person and knowing one lives
## nearby: a hut over the hill with somebody in it is not a meeting.
func _notice_folk(cell: Vector2i) -> bool:
	for person: Villager in _folk.values():
		if Grid.world_to_cell(person.position).distance_to(cell) <= FOLK_REACH:
			return _thought.think(&"gente")
	return false


## What to think about the ground he is standing on, in the order the work
## happens: break it, then sow it.
##
## The gate is the grain, and it is the whole of the pacing fix. "This can be
## tilled" used to fire the moment he set foot in the plain - which is the first
## few seconds of the game, before there is a seed in the world, about a job he
## cannot begin and would have to be told about again later. Now the bushes hand
## over a seed first, and the seed is what makes the ground worth mentioning.
func _notice_field(cell: Vector2i) -> bool:
	if _seeds.is_empty() or not _sowable(cell):
		return false
	if _tilled.has(cell):
		return _thought.think(&"sembrar")
	if not _tools.has(Toolkit.HOE):
		return _thought.think(&"azada")
	return _thought.think(&"labrar")


## What to think about a prop within arm's reach: how to work it if he has never
## worked one, how to work it *better* once he owns the tool for it.
func _notice_prop(kind: int) -> bool:
	if kind == Harvestable.TREE:
		return _thought.think(&"con_hacha") if _tools.has(Toolkit.AXE) \
			else _thought.think(&"talar")
	if kind == Harvestable.ORE:
		return _thought.think(&"con_pico") if _tools.has(Toolkit.PICK) \
			else _thought.think(&"mena")
	return _thought.think(&"recoger")


func _notice_water(cell: Vector2i) -> bool:
	var sea := false
	var fresh := false
	for step: Vector2i in _around(1):
		var zone := World.zone_at(cell + step)
		if zone == World.MAR:
			sea = true
		elif zone == World.RIO or zone == World.POZA:
			fresh = true
	if not sea and not fresh:
		return false
	if _tools.has(Toolkit.ROD) and _thought.think(&"con_cana"):
		return true
	if sea and _thought.think(&"mar"):
		return true
	if fresh and _thought.think(&"rio"):
		return true
	# Only once he knows what a river is for is a bridge worth thinking about.
	return fresh and _thought.known(&"rio") and _thought.think(&"puente")


## The offsets within `reach` cells, the cell itself included. Built rather than
## listed because the two callers want different reaches.
func _around(reach: int) -> Array:
	var steps := []
	for y in range(-reach, reach + 1):
		for x in range(-reach, reach + 1):
			steps.append(Vector2i(x, y))
	return steps


# --------------------------------------------------------------------------
# Working the land
# --------------------------------------------------------------------------

## Whether a seed could ever take in this cell, leaving aside whether the ground
## has been broken and whether you have a seed.
##
## Seed only takes where the table says it does, which is the plain and the marsh:
## the world got fifty times bigger and the farm did not. The rest is things
## standing in the way, the house's floor included - a floor is a floor, and
## nothing grows on it.
func _sowable(cell: Vector2i) -> bool:
	if not World.sowable(cell) or _crops.has(cell) or _props.has(cell) \
			or _fires.has(cell):
		return false
	return not (_house and _house.covers(cell))


## Breaks the ground open, which is the half of farming that is work.
##
## Reached through `E` with the hoe in your hands rather than through a key of its
## own, and that is the same rule the rod and the campfire already follow: with
## nothing to work underfoot, **what you are holding decides what `E` means**. So
## the hoe needed no new key, no new gesture and no new line in the instructions
## beyond its own.
##
## This used to be the first half of sowing, and the two were one action. They are
## separate now because they are separate jobs: you break a field once and sow it
## every season, and an action that did both charged you for the digging every
## time you put a seed in ground you had already dug.
func _till(cell: Vector2i) -> void:
	if _tilled.has(cell) or not _sowable(cell):
		return
	if not _has_energy(TILL_ENERGY) or not _player.act(Player.PLANT):
		return
	_spend(TILL_ENERGY)
	# The hoe wears the moment the swing is paid for rather than when it lands,
	# the same instant the energy goes, so one refusal covers both.
	_wear(Toolkit.HOE)

	await _player.action_hit

	_sound.play(&"sembrar")
	_ground.till(cell)
	_tilled[cell] = true
	# The furrow is open and empty, which is the first moment the seed key means
	# anything at all.
	_thought.think(&"sembrar")


## Drops a seed into an open furrow. Everything it needs has somewhere to say so.
func _on_plant_requested() -> void:
	var cell := _player_cell()
	if not _sowable(cell):
		return
	# Unbroken ground. The quick bar is what flashes either way, because the quick
	# bar is where the answer is: the hoe you have not made, or the hoe you have
	# not picked up.
	if not _tilled.has(cell):
		_hud.deny_tool()
		if not _tools.has(Toolkit.HOE):
			_thought.think(&"azada")
		else:
			_thought.think(&"labrar")
		return
	# And the seed has to be in a slot you have chosen, which is what the four
	# boxes at the end of the quick bar are for. It used to be a setting in the
	# workshop and a line of text in a corner, and a choice you make while working
	# does not belong three keys deep in a menu.
	if _seeds.get(_sowing, 0) <= 0:
		_hud.deny_seed()
		_thought.think(&"semillas")
		return
	if not _has_energy(PLANT_ENERGY) or not _player.act(Player.PLANT):
		return
	_spend(PLANT_ENERGY)
	var sown := _sowing
	_take_seed(sown)

	await _player.action_hit

	_sound.play(&"sembrar")

	var crop := CropScene.instantiate()
	crop.kind = sown
	crop.position = Grid.cell_to_world(cell)
	_entities.add_child(crop)
	_stand_in_front()
	_crops[cell] = crop


func _on_gather_requested() -> void:
	var cell := _player_cell()
	# A ripe plant comes first: it is standing on a cell nothing else can be on,
	# so there is nothing to be ambiguous about.
	var crop: Crop = _crops.get(cell)
	if crop and crop.ripe():
		_harvest(cell, crop)
		return

	var at := _target(cell)
	var prop: Harvestable = _props.get(at)
	# Asked before paying: a stripped bush must not cost anything to poke at.
	if not prop or not prop.workable():
		# Nothing to work underfoot, so what is in your hands decides what that
		# key means. The rod casts a line and the hoguera goes in the ground -
		# which is why neither fishing nor lighting a fire needed a key of its
		# own.
		if _held == Toolkit.FIRE:
			_light_fire(cell)
		elif _held == Toolkit.ROD and _water_near(cell):
			_cast(cell)
		elif _held == Toolkit.HOE:
			_till(cell)
		return

	var recipe: Dictionary = Harvestable.KINDS[prop.kind]
	# Too worn out to swing at anything. Picking things up, planting and fishing
	# still work, which is what stops being tired from being a dead end.
	if recipe["action"] == Player.SWING and _tired():
		_hud.deny_energy()
		return
	# Priced with whatever is in your hands, and the tool wears the moment the
	# swing is paid for rather than when it lands - the same instant the energy
	# goes, so one refusal covers both. The right tool also changes how he goes
	# about it, so what you are holding is finally something you can see rather
	# than a number you have to remember.
	var helping := _helping_tool(prop.kind)
	var cost: int = recipe["energy"]
	var action: int = recipe["action"]
	if helping != Toolkit.NONE:
		cost = maxi(1, roundi(cost * Toolkit.DISCOUNT))
		action = Toolkit.KINDS[helping]["acts"]
	if not _has_energy(cost) or not _player.act(action):
		return
	_spend(cost)
	if helping != Toolkit.NONE:
		_wear(helping)
	var bare := prop.kind

	# Wait for the hands to actually arrive. `act` refused a second action, so
	# exactly one `action_hit` is coming and this cannot be left waiting.
	await _player.action_hit

	# Look the prop up again rather than trusting the one from before the wait:
	# a tree that ran out of hits freed itself while the arms were in the air.
	var still: Harvestable = _props.get(at)
	if still:
		still.hit()
	# Whatever the swing was, the noise it makes is the gesture's rather than the
	# tool's - the axe and the bare fists both hit a tree, and they hit it
	# differently.
	_sound.play(ACTION_SOUNDS.get(action, &"golpe"))

	# Having done it the hard way is the moment to think about the easy way, and
	# only then: an axe suggested before the first tree is a manual. The test is
	# that the thing you were hitting is no longer what it was - a felled tree is
	# still a prop on that cell, it is a log now, so "is it gone" would never
	# fire for the one case this is for.
	var after: Harvestable = _props.get(at)
	if helping == Toolkit.NONE and (not after or after.kind != bare):
		if bare == Harvestable.TREE:
			_thought.think(&"hacha")
		elif bare == Harvestable.ORE:
			_thought.think(&"pico")


## Pulls a ripe plant up. It hands back several grains of itself, which is where
## every seed after the first comes from, and it leaves the cell in `_tilled` -
## a field you broke once stays broken, so the next seed goes straight in.
func _harvest(cell: Vector2i, crop: Crop) -> void:
	if not _has_energy(HARVEST_ENERGY) or not _player.act(Player.PICK):
		return
	_spend(HARVEST_ENERGY)

	await _player.action_hit

	# Looked up again rather than trusted, like the props: an await is long enough
	# for the world to have moved on.
	var still: Crop = _crops.get(cell)
	if not still:
		return
	_crops.erase(cell)
	_sound.play(&"recoger")
	_give_seed(still.kind, still.harvest())
	still.queue_free()
	_thought.think(&"cosecha")


## Takes one grain out of the bag, and forgets the crop entirely when that was the
## last one - `_seeds` holds only what you have, like every other dictionary here.
func _take_seed(kind: int) -> void:
	_seeds[kind] -= 1
	if _seeds[kind] <= 0:
		_seeds.erase(kind)
		_sowing = _first_seed()
	_show_seeds()


func _give_seed(kind: int, amount: int) -> void:
	_seeds[kind] = _seeds.get(kind, 0) + amount
	# The first seed you ever see is the one the hoe is set to, so that finding
	# one and sowing it is two actions rather than three.
	if _sowing == Crop.NONE:
		_sowing = kind
	_show_seeds()


## Whichever crop you still have grain of, in table order, or `Crop.NONE`.
func _first_seed() -> int:
	for kind in Crop.KINDS:
		if _seeds.has(kind):
			return kind
	return Crop.NONE


## Chooses which crop the next seed comes from.
##
## Refuses out loud rather than silently, because a key that does nothing is
## indistinguishable from a key that is not bound: pressing `7` with no barley in
## the bag has to say *no barley* and not *no such key*.
func _sow_with(kind: int) -> void:
	if not _seeds.has(kind):
		_hud.deny_seed()
		return
	_sowing = kind
	_show_seeds()
	_refresh_craft()


func _show_seeds() -> void:
	_hud.show_seeds(_seeds, _sowing)


## Whether there is enough left for an action. Flashes the bar when there is
## not, because otherwise nothing on screen would explain the silence.
func _has_energy(amount: int) -> bool:
	if amount <= _energy:
		return true
	_hud.deny_energy()
	return false


func _spend(amount: int) -> void:
	_energy -= amount
	_hud.show_energy(_energy, MAX_ENERGY)
	# The one place energy leaves is the one place that can notice you are spent,
	# and the first time it does is the one moment "you need a fire" is useful.
	_player.tired = _tired()
	if _tired():
		_thought.think(&"cansado")


## Whether the day has caught up with you.
func _tired() -> bool:
	return float(_energy) / MAX_ENERGY <= TIRED_BELOW


# --------------------------------------------------------------------------
# Fishing
# --------------------------------------------------------------------------

## Whether there is any water at all within casting distance - the test for
## whether pressing the key with a rod out was even an attempt at fishing.
func _water_near(cell: Vector2i) -> bool:
	for step: Vector2i in _around(SHOAL_REACH):
		if World.watery(cell + step):
			return true
	return false


## Whether any shoal is within casting distance. Asks the world cell by cell
## rather than keeping a list, which is what lets the sea be the size it is.
func _shoal_near(cell: Vector2i) -> bool:
	for step: Vector2i in _around(SHOAL_REACH):
		if not _decks.has(cell + step) and World.has_shoal(cell + step):
			return true
	return false


## Casts a line, if there is anything down there to cast at. Bare water is refused
## before a thing is spent, the same way a stripped bush is free to poke at: the
## ripples already said where the fish are, so this is a mistake the game can
## simply decline. It still flashes, or a refusal and a dead key would look
## identical.
##
## Unlike everything else that costs energy, a cast that *is* allowed can still
## come back with nothing - and that miss has to say something too, for the same
## reason. It says it later than it used to: the cast now runs into the wait for a
## bite, so the answer arrives when the rod twitches rather than the instant the
## line hits the water.
func _cast(cell: Vector2i) -> void:
	if not _shoal_near(cell):
		_hud.deny_catch()
		return
	if not _has_energy(CAST_ENERGY) \
			or not _player.act(Toolkit.KINDS[Toolkit.ROD]["acts"]):
		return
	_spend(CAST_ENERGY)
	_wear(Toolkit.ROD)
	_sound.play(&"lanzar")

	await _player.action_hit

	if randi() % 100 < CATCH_CHANCE:
		_sound.play(&"pica")
		_on_gathered(&"fish", 1)
	else:
		_hud.deny_catch()


# --------------------------------------------------------------------------
# Fire, shelter and sleep
# --------------------------------------------------------------------------

## Puts the fire you are carrying on the ground and lights it.
func _light_fire(cell: Vector2i) -> void:
	if not _walkable(cell) or _props.has(cell) or _crops.has(cell) \
			or _fires.has(cell):
		_hud.deny_materials()
		return
	if not _has_energy(FIRE_ENERGY) \
			or not _player.act(Toolkit.KINDS[Toolkit.FIRE]["acts"]):
		return
	_spend(FIRE_ENERGY)
	# Spent when the crouch is paid for, like every other tool: what you are
	# carrying is a hearth's worth of wood, and it stops being yours here.
	_wear(Toolkit.FIRE)

	await _player.action_hit

	_sound.play(&"hoguera")
	var fire := Campfire.new()
	fire.cell = cell
	fire.position = Grid.cell_to_world(cell)
	fire.died.connect(func() -> void: _fires.erase(cell))
	_entities.add_child(fire)
	_stand_in_front()
	_fires[cell] = fire
	_thought.think(&"hoguera_puesta")


## The fire you could lie down beside, or null.
func _fire_near(cell: Vector2i) -> Campfire:
	for step: Vector2i in _around(FIRE_REACH):
		var fire: Campfire = _fires.get(cell + step)
		if fire:
			return fire
	return null


## Sleeps until dawn, beside a fire, because there is nowhere else to sleep.
##
## This is the one rule the night got: time no longer hands your energy back and
## neither does lying down on bare ground. A fire has to be burning next to you,
## it burns one of its nights for the trouble, and a roof over the two of you is
## what makes the difference between waking up whole and waking up most of the
## way there.
func _on_rest_requested() -> void:
	# The animation and the blink are both awaited, so guard against lying down
	# twice while they play.
	if _resting:
		return
	var fire := _fire_near(_player_cell())
	if not fire:
		_hud.deny_energy()
		_thought.think(&"sin_hoguera")
		return
	if not _player.act(Player.REST):
		return
	_resting = true

	var indoors := _house != null and _house.finished() \
		and _house.covers(_player_cell())

	# He sits down, settles, and falls asleep. Only then does the screen go: the
	# old cut came a third of a second after the key, which read as a teleport.
	await _player.action_hit
	fire.burn()
	await _hud.blink()

	_clock.skip_to_dawn()
	_energy = MAX_ENERGY if indoors else int(MAX_ENERGY * ROUGH_SLEEP)
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	_resting = false
	if not indoors:
		_thought.think(&"al_raso")


## Puts up the next stage of the shelter, founding one under your feet if there is
## not one yet - or lays a bridge, if you are standing on a bank with water in
## front of you. One key, because they are the same intention: make this place
## somewhere you can be.
func _on_build_requested() -> void:
	var cell := _player_cell()

	# The bank goes first. A house on the water's edge was never going to happen,
	# and a bridge from anywhere else cannot, so there is nothing to be ambiguous
	# about.
	if not (_house and _house.covers(cell)) and _lay_bridge(cell):
		return

	if not _house:
		if not _room_for_house(cell):
			_hud.deny_materials()
			return
		if not _pay_for(House.STAGES[House.FLOOR]):
			return
		_found_house(cell)
		_refresh_craft()
		return

	var stage: int = _house.next_stage()
	# You have to be standing in it. A house you can finish from across the field
	# is a menu entry, not a place.
	if stage == House.DONE or not _house.covers(cell):
		_hud.deny_materials()
		return
	if not _pay_for(House.STAGES[stage]):
		return
	_house.advance()
	_refresh_craft()


## Lays planks over the water in front of you, and says whether that is what the
## key was for. Whichever of the four sides has water with land beyond it wins;
## on a bank there is only ever one.
func _lay_bridge(cell: Vector2i) -> bool:
	for step: Vector2i in World.AROUND:
		var span := Bridge.span(cell, step)
		if span.is_empty():
			continue
		if not _pay_for(Bridge.price(span)):
			# It was a bridge you were asking for, and you could not afford it.
			# Saying so is the answer; falling through to found a house on the
			# bank would not be.
			return true
		var bridge := Bridge.new()
		bridge.cells = span
		bridge.step = step
		# Under the entities and over the ground, which is exactly where a deck
		# belongs: you walk on it, and it never hides you.
		_ground.add_child(bridge)
		for deck: Vector2i in span:
			_decks[deck] = true
		# The walls were built when those cells were still water.
		_stream()
		return true
	return false


## Whether a house centred here would fit: on ground you can stand on, with
## nothing already standing, growing or burning on it.
func _room_for_house(centre: Vector2i) -> bool:
	for cell in House.footprint(centre):
		if not World.walkable(cell) or _props.has(cell) or _crops.has(cell) \
				or _fires.has(cell):
			return false
	return true


func _found_house(centre: Vector2i) -> void:
	_house = House.new()
	_house.origin = centre
	_house.position = Grid.cell_to_world(centre)
	# In `Entities` so the Y sort puts the walls in front of you when you are
	# behind them, the same way it already does with the trees.
	_entities.add_child(_house)
	_stand_in_front()
	_ground.lay_floor(House.footprint(centre))


## Charges a building stage, in materials and in effort, or refuses without taking
## anything. Both halves are checked before either is spent, so a stage can never
## half-happen and leave you paying twice for it.
func _pay_for(stage: Dictionary) -> bool:
	var costs: Dictionary = stage["costs"]
	if not Toolkit.can_pay(_carried, costs):
		_hud.deny_materials()
		return false
	if not _has_energy(stage["energy"]):
		return false
	for resource in costs:
		_carried[resource] -= costs[resource]
		_hud.show_amount(resource, _carried[resource])
	_spend(stage["energy"])
	_sound.play(&"construir")
	return true


# --------------------------------------------------------------------------
# What you carry and what you have made
# --------------------------------------------------------------------------

## The tool in your hands, if it is the one this job wants and has anything left
## in it. Anything else - empty hands, the wrong tool, a broken one - is
## `Toolkit.NONE`, so the caller has one thing to test.
func _helping_tool(prop_kind: int) -> int:
	if _tools.get(_held, 0) <= 0:
		return Toolkit.NONE
	return _held if Toolkit.KINDS[_held]["helps"] == prop_kind else Toolkit.NONE


## Puts a tool in your hands, or back down if it was already there. Reaching for
## a slot you have made nothing for does nothing at all.
func _hold(kind: int) -> void:
	if not _tools.has(kind):
		return
	_held = Toolkit.NONE if _held == kind else kind
	if _held == Toolkit.FIRE:
		_thought.think(&"hoguera_mano")
	_show_tools()
	_refresh_craft()


## Uses a tool up by one job, and drops it out of the bag when there is nothing
## left of it.
func _wear(kind: int) -> void:
	_tools[kind] -= 1
	if _tools[kind] <= 0:
		_tools.erase(kind)
		if _held == kind:
			_held = Toolkit.NONE
	_show_tools()


func _on_craft_requested(kind: int) -> void:
	# Asked again here rather than trusting the greyed-out button: the workshop
	# decides what to draw, this decides what happens.
	if not Toolkit.affordable(_carried, kind):
		return

	var costs: Dictionary = Toolkit.KINDS[kind]["costs"]
	for resource in costs:
		_carried[resource] -= costs[resource]
		_hud.show_amount(resource, _carried[resource])

	# Making one you already carry leaves it as good as new instead of handing
	# you a second: two axes of different wear in the same pair of hands is not a
	# decision worth having.
	_sound.play(&"craftear")
	_tools[kind] = Toolkit.KINDS[kind]["uses"]
	# Straight into empty hands, so the first thing you make is ready to use.
	if _held == Toolkit.NONE:
		_hold(kind)

	_show_tools()
	_refresh_craft()


func _show_tools() -> void:
	_hud.show_tools(_tools, _held)


func _refresh_craft() -> void:
	_craft.show_state(_carried, _tools, _held, _energy, MAX_ENERGY, _day, _house,
		_seeds, _sowing)


## Dawn no longer hands your energy back - sleeping does, and where you sleep is
## what decides how much. Time passing is not rest.
func _on_day_changed(day: int) -> void:
	_day = day
	_hud.show_day(day)


func _on_gathered(resource: StringName, amount: int) -> void:
	_carried[resource] += amount
	_hud.show_amount(resource, _carried[resource])
	# Half the bushes are carrying a seed as well as their herbs, and which seed
	# is a roll rather than a rule: the four crops arrive in the order the field
	# happens to hand them to you.
	if resource == &"herb" and randi() % 100 < SEED_CHANCE:
		_give_seed(randi() % Crop.KINDS.size(), 1)
		_thought.think(&"semilla_hallada")
	# The moment the bag is worth opening is the moment something in it is worth
	# making, and this is the one function that watches the bag fill up.
	for kind in Toolkit.KINDS:
		if Toolkit.affordable(_carried, kind):
			_thought.think(&"taller")
			return
```
