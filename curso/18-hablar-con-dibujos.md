# 18. Hablar con dibujos
<!-- {% raw %} -->

Ameka ya pasea, pero no se le puede decir nada. Al terminar esta lección, si te
pones delante de ella se ilumina, igual que se ilumina un árbol que puedes
talar, y al pulsar la tecla de acción (`gather`, E) se vuelve hacia ti, te
saluda con la mano y te contesta con un bocadillo sobre la cabeza: unas pocas
palabras y, debajo, los pictogramas de lo que dicen. Y él también aprende a
hablar en voz alta: cuando la bolsa no admite más de algo, lo dice, y los
pensamientos que tienen palabras (`says`) ya no se piensan arriba de la
pantalla, se dicen en un bocadillo sobre su cabeza.

Lo que la gente dice se dibuja con los mismos pictogramas en que él piensa
(`Bubble.GLYPHS`), en el bocadillo de `Speech` con el que la casa y las hogueras
ya piden lo que les falta, y ahora lleva encima unas pocas palabras: los dibujos
dicen de qué va, las palabras lo dicen del todo. La
diferencia con un pensamiento es dónde está: el pensamiento es suyo y va arriba
de la pantalla; esto es de otro, y cuelga sobre la cabeza de quien habla y anda
con él.

## Palabras en el bocadillo

Una fila de `Speech` era una lista de pictogramas. Ahora puede llevar también
texto: un `String` en la fila son palabras, un `StringName` (`&"wood"`) un
pictograma, un número una cuenta y una textura un dibujo suelto, para lo que no
tiene pictograma. `["Me dará madera", &"fist", &"arrow", &"wood"]` es una frase
dicha. En `scripts/speech.gd`:

- **La fuente** es la de píxeles de la interfaz (`assets/ui/font.fnt`) a su
  tamaño (`FONT_SIZE`), en carbón (`INK`) sobre la roca.
- **`_words`** parte las palabras en renglones de como mucho `WRAP` píxeles, una
  palabra cada vez, midiendo con `_text_width`: una frase es un bloque sobre los
  dibujos, no una pancarta de lado a lado de la pantalla.
- **`_draw`** mide las dos cosas, los renglones (`LINE` píxeles cada uno) y la
  fila de dibujos, hace la losa del ancho de la mayor y de alto la suma (con
  `UNDER` entre ambas si hay de las dos), y pinta primero los renglones,
  centrados, y debajo los dibujos.
- **`_reading`** es cuánto se queda una fila: `LINGER`, un segundo por dibujo y
  `PER_LETTER` por letra. `say` lo usa en vez de contar sólo dibujos.

Comprueba con `assets/ui/font.fnt` las letras de cualquier frase nueva: la
fuente sólo tiene 103.

<!-- código: scripts/speech.gd -->
**`scripts/speech.gd`** (cambios)

```gdscript
const FRAME := Color(0.20, 0.15, 0.10)

## Words: the interface's pixel font at its own size, in charcoal on the rock,
## wrapped at `WRAP` pixels so a sentence is a block over the pictures rather
## than a banner across the screen, and read at `PER_LETTER` seconds a letter.
const FONT := preload("res://assets/ui/font.fnt")
const FONT_SIZE := 9
const INK := Color(0.16, 0.11, 0.07)
const WRAP := 180.0
const LINE := 11.0
const UNDER := 5.0
const PER_LETTER := 0.06


## Says these rows of pictures, one after the other. Saying something new cuts
## off whatever was being said: the latest is the one that matters.
func say(lines: Array) -> void:
	_run += 1
	var run := _run
	for line: Array in lines:
		_signs = line
		queue_redraw()
		create_tween().tween_property(self, "modulate:a", 1.0, FADE)
		await get_tree().create_timer(_reading(line)).timeout
		if run != _run:
			return
	var out := create_tween()
	out.tween_property(self, "modulate:a", 0.0, FADE)
	await out.finished
	if run == _run:
		_signs = []
		finished.emit()


func busy() -> bool:
	...


## How long a line takes to read: a little to notice it, a second a picture,
## and the words letter by letter.
static func _reading(line: Array) -> float:
	var seconds := LINGER
	for item: Variant in line:
		seconds += (item as String).length() * PER_LETTER if item is String else PER_SIGN
	return seconds


## The words of a line, wrapped into rows no wider than `WRAP`.
static func _words(line: Array) -> PackedStringArray:
	var rows := PackedStringArray()
	for item: Variant in line:
		if not item is String:
			continue
		var row := ""
		for word: String in (item as String).split(" ", false):
			var longer: String = word if row == "" else row + " " + word
			if row != "" and _text_width(longer) > WRAP:
				rows.append(row)
				row = word
			else:
				row = longer
		if row != "":
			rows.append(row)
	return rows


static func _text_width(text: String) -> float:
	return FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x


func _draw() -> void:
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
		at.x += _width(item) + Bubble.GLYPH_GAP
```
<!-- /código -->

## La tecla, escrita

Algunas frases dicen qué tecla pulsar: «si lo golpeo fuerte (E)». La tecla no se
escribe a mano en la frase, porque podría acabar diciendo una distinta de la que
de verdad hace eso. Se escribe `{gather}`, el nombre de la acción del mapa de
entradas, y `KeyPad.keyed` la cambia por la tecla que le toca leyéndola de una
tabla, `PADS`.

Crea `scripts/key_pad.gd` con el bloque. Es el principio del fichero de los
botones en pantalla, que llegan en la lección 29: de momento sólo tiene la tabla
(cada botón con su palabra, su tecla, su acción y su icono) y `keyed`, que es
`static` y no necesita ningún botón. La cabecera ya describe el fichero entero.

<!-- código: scripts/key_pad.gd -->
**`scripts/key_pad.gd`**

```gdscript
class_name KeyPad
extends BoxContainer

## The on-screen buttons: the one key you do things with, and the screens you open.
##
## The whole of this file is one idea, and it is the reason there is no second
## copy of anything here. A button does not call `main.gd`, and it does not emit a
## signal that something has to be wired to. **It presses the key.**
##
## ```gdscript
## var press := InputEventAction.new()
## press.action = action
## press.pressed = true
## Input.parse_input_event(press)
## ```
##
## That goes through Godot's own input pipeline, so `_unhandled_input` sees it
## exactly as it sees the keyboard and `event.is_action_pressed("craft")` is true
## for both. Every rule about what a key does - that `E` means a cast with the rod
## out and a bridge on a bank, that the workshop closes itself because
## it is paused - keeps working without knowing that buttons exist, and there is
## no second path to keep in step with the first.
##
## `Input.action_press()` is the nearby function that does *not* work: it sets the
## action's state for polling, which is what `Input.get_axis` reads for walking,
## but dispatches no event, so nothing listening in `_unhandled_input` ever hears
## it.

## The two groups, and what is in them. Rows rather than two hand-laid-out rows of
## buttons, so adding a key to the game is a line here and a line in the input map.
##
## `label` is the word and `key` is what is written on the keyboard - both, because
## the word is what you press with a mouse and the key is how you learn to stop.
const PADS := {
	&"do": [
		{"label": "Inventario", "key": "I", "action": &"craft",
			"icon": preload("res://assets/ui/icon_workshop.png")},
		{"label": "Mapa", "key": "M", "action": &"map",
			"icon": preload("res://assets/ui/icon_map.png")},
		{"label": "Actuar", "key": "E", "action": &"gather",
			"icon": preload("res://assets/ui/icon_act.png")},
	],
}

## A line with its keys written in: `{gather}` becomes "(E)", `{map}` "(M)",
## read off `PADS` so a line that tells you which key to press can never name a
## different one from the button that presses it.
static func keyed(text: String) -> String:
	for group: StringName in PADS:
		for key: Dictionary in PADS[group]:
			text = text.replace("{%s}" % key["action"], "(%s)" % key["key"])
	return text
```
<!-- /código -->

## Él habla

En `scripts/thought.gd`, `use_voice` le da a los pensamientos un `Speech`, el
que `main.gd` le cuelga al jugador. A partir de ahí, `think` mira si la fila
tiene `says`: si lo tiene, no la pone en la cola de la losa de arriba, sino que
la dice (`_say`): en su bocadillo van las palabras con la tecla escrita
(`KeyPad.keyed`) y, debajo, los mismos dibujos. Sin compás de cámara lenta ni
aviso: está hablando, no parándose a pensar, y un pitido a cada frase dicha
cansaba más que avisaba. Las filas sin `says`, como
`junto_al_fuego`, se siguen pensando como siempre.

<!-- código: scripts/thought.gd -->
**`scripts/thought.gd`** (cambios)

```gdscript
var _sound: Sound = null

## What he says out loud with, and what lights up a key's button.
## Both `main.gd`'s, handed in by `use_voice`.
var _voice: Speech = null


func use_sound(sound: Sound) -> void:
	...


func use_voice(voice: Speech) -> void:
	_voice = voice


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


func _speak() -> void:
	...


## Says a line out loud, over his head. No beat, and no chime: he is talking,
## not stopping to think, and a chime at every line said was more nag than
## notice.
func _say(row: Dictionary) -> void:
	_voice.say([[KeyPad.keyed(row["says"])] + row["draws"]])
```
<!-- /código -->

## Qué dice cada uno

Dos columnas más en la tabla de la gente: `says`, una fila de pictogramas, y
`tells`, lo mismo en palabras. Ameka enseña una caña (`rod`): más o menos, de lo
que va su vida. `telling` junta las dos cosas en una fila de bocadillo, con las
teclas escritas. `folk.gd` es corto y sale entero; sustitúyelo.

<!-- código: scripts/folk.gd -->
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
## There are six rows, every one of them a teacher, and that is on purpose:
## the sheets are commissioned one at a time, from PixelLab at the player's own
## 48-pixel canvas so that a grown villager stands as tall as he does, and a
## villager joins the table when the art for that villager exists. Eighteen more
## are written out below, waiting, because the one column that had to be
## *measured* is already right in them.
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
##
## `says` is what they tell you when you go up to them and press the action
## key: a row of pictograms (`Bubble.GLYPHS`) - what they are about, more or
## less - under `tells`, the same in words.
const KINDS := {
	FISHER: {"name": "Ameka", "home": World.VILLAGE[&"pesquero"] + DOORSTEP,
		"focus": &"pesca", "roam": 4, "says": [&"rod"],
		"tells": "Vivo junto a la laguna. Algún día te enseñaré lo que sé del agua."},
}

## Where somebody who builds lives before their building is up: on the doorstep
## of its plot, three cells in front of its middle.
const DOORSTEP := Vector2i(0, 3)

## The fisherwoman, who lives by the pond.
const FISHER := 0

## What they are about, in words and pictures.
static func telling(who: int) -> Array:
	return [KeyPad.keyed(KINDS[who]["tells"])] + KINDS[who]["says"]


## The sheet a villager is drawn from. Built from the number rather than stored,
## for the same reason a crop's kind is its row in `crop.png`: a column
## holding a path that is always the number with a prefix on it is a column that
## can disagree with the number.
static func sheet_of(who: int) -> Texture2D:
	return load("res://assets/villager_%02d.png" % who)
```
<!-- /código -->

## Quién tienes delante

En `scripts/village.gd`, `ahead` contesta a quién le hablaría la tecla de
acción: el más cercano de los que están a menos de `TALK` píxeles (de pies a
pies) y más o menos delante del jugador. «Más o menos delante» es lo mismo que
usa `_target` para los objetos: el producto escalar con la dirección en que
mira contra `Player.AHEAD`. Alguien pegado a ti, a menos de una casilla, cuenta
aunque esté a tu lado, porque a esa distancia la dirección apenas significa
nada. `TALK` es un poco más que el alcance de un objeto, porque a una persona no
te subes encima.

Dentro de una habitación no hay nadie todavía (en tu choza sólo vives tú), y por
eso `ahead(true)` devuelve siempre `null` por ahora.

`tend` se llamará cada fotograma que estés fuera. De momento sólo hace una cosa:
a quien ya te saludó y de quien te has alejado más de `FORGET` píxeles se le
olvida (`met`), así que volver a él es volver a encontrarlo, y te saluda otra
vez.

Recuerda que en un bloque de cambios lo nuevo va justo después de lo que tiene
encima en el bloque.

<!-- código: scripts/village.gd -->
**`scripts/village.gd`** (cambios)

```gdscript
const VillagerScene := preload("res://scenes/villager.tscn")

## How close you have to be to somebody to talk to them with the action key, in
## pixels from feet to feet: arm's reach and a bit, a little more than a prop's,
## because a person is not something you stand on.
const TALK := 64.0
## How far you have to walk off before somebody you said hello to would say it
## again, in pixels.
const FORGET := 192.0


func send(phase: int) -> void:
	...


## Every frame you are outdoors: somebody you said hello to forgets it once you
## have walked off, so coming back to them is meeting them again.
func tend() -> void:
	for person: Villager in folk.values():
		if person.met and person.position.distance_to(player.position) > FORGET:
			person.met = false


## Whoever is within talking distance and more or less in front of him, nearest
## first, or nobody. Indoors that is nobody yet: nobody lives in his hut but him.
func ahead(indoors: bool) -> Villager:
	var facing := player.facing()
	var best: Villager = null
	var nearest := INF
	var people: Array = [] if indoors else folk.values()
	for person: Villager in people:
		if person.asleep():
			continue
		var off := person.position - player.position
		if off.length() > TALK:
			continue
		if off.length() > Grid.TILE_SIZE.x and off.normalized().dot(facing) < Player.AHEAD:
			continue
		if off.length() < nearest:
			nearest = off.length()
			best = person
	return best
```
<!-- /código -->

## Que el aldeano pueda hablar

`scripts/villager.gd` gana un `Speech` hijo, creado en `_ready`, y dos
funciones:

- `highlight` aclara el dibujo mientras la tecla de acción le hablaría. Se llama
  igual que la de los objetos a propósito: `main.gd` guarda en `_lit` lo que está
  iluminado y le llama `highlight` sin preguntar qué es.
- `say` le pasa al bocadillo varias filas de pictogramas; `Speech` las enseña una
  tras otra, cada una el tiempo que se tarda en leerla.

La señal `finished_speaking` reenvía la de `Speech` para que quien escucha sepa
cuándo ha terminado. Todavía no la usa nadie; la usará el primer maestro.

Y el saludo. Una conversación empieza con una mano levantada: `greet`, la primera vez que te acercas a alguien, pone en su
bocadillo «¡Hola!» y la mano (`hello`), y le hace dar dos saltitos de `WAVE_HOP` píxeles.
Devuelve si ha saludado, para que quien le habla espere `GREETING` segundos
antes de lo que tenga que decir; lo siguiente que diga corta la mano.

<!-- código: scripts/villager.gd -->
**`scripts/villager.gd`** (cambios)

```gdscript
const FOOTFALLS := [2, 6]

## They have finished saying what they were saying (`say`).
signal finished_speaking


@onready var _sprite: Sprite2D = $Walk
var _speech: Speech


func _ready() -> void:
	_sprite.texture = Folk.sheet_of(who)
	# Feet on the node. Measured from the sheet rather than written in the scene,
	# because PixelLab cuts each person's cell to what they reach - a broad man is
	# a taller cell than a slight woman - and the cell's bottom edge is the floor.
	_sprite.offset.y = -_sprite.texture.get_height() / float(_sprite.vframes) / 2.0
	_cell = Grid.world_to_cell(position)
	if reach == 0 and anchor == Vector2i.ZERO:
		anchor = home
		reach = Folk.KINDS[who]["roam"]
	_rest = randf_range(rest_min, rest_max)
	# Staggered on purpose: without it every villager in a village starts its
	# first step on the same frame and the place looks mechanical for as long as
	# it takes them to drift apart.
	_walk_time = randf() * _sprite.hframes
	_face(Player.SOUTH)
	_speech = Speech.new()
	_speech.finished.connect(finished_speaking.emit)
	add_child(_speech)


func _pick() -> void:
	...


## Brightens them while the action key would talk to them, the way a prop is lit
## when it would work it.
func highlight(on: bool) -> void:
	_sprite.modulate = Color(1.3, 1.3, 1.25) if on else Color.WHITE


## Says these rows of pictures over their head, one after another.
func say(lines: Array) -> void:
	_speech.say(lines)


## Whether they have said hello to him since he last came up to them; `Village`
## forgets it once he walks off.
var met := false

## How long the wave is up before what they have to say replaces it, and how
## high the little hop that goes with it is.
const GREETING := 0.9
const WAVE_HOP := 3.0


## Hello, the first time he comes up to them: a hand raised in the balloon and a
## little hop on the spot, which is how a conversation begins when nobody has
## words. Returns whether they waved, so the one talking to them can wait for
## it; after that, the next thing they say cuts the hand off.
func greet() -> bool:
	if met:
		return false
	met = true
	_speech.say([["¡Hola!", &"hello"]])
	var hop := create_tween()
	for i in 2:
		hop.tween_property(_sprite, "position:y", -WAVE_HOP, 0.1)
		hop.tween_property(_sprite, "position:y", 0.0, 0.1)
	return true
```
<!-- /código -->

## Iluminar y hablar en main.gd

`_aim` es la función que ilumina lo que tienes delante. Ahora pregunta primero a
la aldea: si hay alguien delante, se ilumina esa persona y no el objeto.

<!-- código: scripts/main.gd _aim -->
**`scripts/main.gd`** (cambios)

```gdscript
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
	var prop: Harvestable = _streamer.props.get(_target(cell))
	var person := _village.ahead(false)
	if person:
		aim = person
	elif prop and prop.workable():
		aim = prop

	if aim == _lit:
		return
	if _lit and is_instance_valid(_lit):
		_lit.highlight(false)
	_lit = aim
	if _lit:
		_lit.highlight(true)
```
<!-- /código -->

`_talk` es la conversación entera, por ahora: él se vuelve hacia la persona, la
persona se vuelve hacia su casilla (`look_at_cell`, que además la deja quieta un
rato para que no se vaya andando en mitad de la frase), saluda si no lo había
hecho y dice lo suyo (`Folk.telling`).

En `_intent`, la persona va la primera, con «Hablar con» y su nombre: gana a todo lo
que hay en el suelo, porque no te agachas a coger una piedra mientras alguien te
habla. Y dentro de una habitación, `_intent_indoors` también pregunta primero por
la persona, antes que por el hogar. Hoy no hay nadie dentro, pero dentro de dos
lecciones lo habrá.

Lo que dice él va en `_says`, otro `Speech`, hijo del jugador para que ande con
él, y `_ready` se lo pasa a los pensamientos (`use_voice`). En `_full`, además
de doblarse y sudar, dice qué es lo que no le cabe: «No me cabe más madera en la
bolsa», y debajo bolsa, `10x` y el material. Doblarse bajo el peso dice que algo pesa demasiado,
pero no qué, y con la bolsa llena de troncos sigue pudiendo coger una piedra.
Sólo lo dice si no está diciendo ya algo (`busy`), para que aporrear la tecla no
repita el bocadillo. Por lo mismo, en una habitación el hogar no pide su leña
mientras él está hablando: los dos bocadillos cuelgan en el mismo sitio.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
var _tracks: Tracks
## What he says out loud, over his own head: that the bag is full, and the
## first-time lines of `Thought.HINTS` that have `says`.
var _says: Speech


func _ready() -> void:
	# A faint light of his own, for the night: see `NightLight`.
	_player.add_child(NightLight.aura())
	_player.position = Grid.cell_to_world(World.START)
	_player.gather_requested.connect(_on_gather_requested)
	# He knows when a foot lands; this knows what it lands on.
	_player.stepped.connect(_on_stepped)
	_hud.use_sound(_sound)
	_thought.use_sound(_sound)
	_limit_camera()
	# Footprints go on the ground, over the grass and under whatever stands on it.
	_tracks = Tracks.new()
	_ground.add_child(_tracks)
	_says = Speech.new()
	_player.add_child(_says)
	# What he says out loud the first time.
	_thought.use_voice(_says)
	# The flowers stand among everything else, sorted by their base; the ground
	# decides which there are, and puts them here.
	var flowers := Node2D.new()
	flowers.name = "Flowers"
	flowers.y_sort_enabled = true
	_entities.add_child(flowers)
	_ground.flowers = flowers
	_stand_in_front()
	# The hearth is there before anything else, saved game or not: it is part of
	# the place, not something you made. So is the plot the house goes on, staked
	# out and waiting: a house with nothing built is that.
	_place_fire(World.HEARTH)
	_found_house(World.PLOT)
	# Told what it may not work out for itself, and kept as a child so it goes
	# with the scene.
	_village.entities = _entities
	_village.player = _player
	_village.clock = _clock
	_village.tracks = _tracks
	_village.room_for = _room_for_folk
	_village.footprint = _footprint
	add_child(_village)
	_streamer.entities = _entities
	_streamer.player = _player
	_streamer.clock = _clock
	_streamer.walls = _walls
	_streamer.kind_at = _prop_kind
	_streamer.taken = func(cell: Vector2i) -> bool:
		return _fires.has(cell) or _covered(cell)
	_streamer.untouched = func(cell: Vector2i) -> bool:
		return not (_worked.has(cell) or _fires.has(cell) or _covered(cell))
	_streamer.fires = func() -> Array: return _fires.values()
	_streamer.wire = _wire_prop
	add_child(_streamer)
	# Under the entities, so he is drawn over the floor.
	_rooms = Interior.build_all()
	for kind: int in _rooms:
		add_child(_rooms[kind])
		move_child(_rooms[kind], _entities.get_index())
	_clock.phase_changed.connect(_hud.show_phase)
	# Every two minutes, and at dawn after a night slept through, which is often
	# enough for something that takes a day.
	_clock.phase_changed.connect(func(_phase: int) -> void: _regrow())
	_clock.phase_changed.connect(_village.send)
	# Bees are out in the day only. Theirs is a flag rather than a question,
	# because there are as many of them as there are flowers with bees in view.
	_clock.phase_changed.connect(func(phase: int) -> void:
		Bees.out = not Clock.PHASES[phase]["night"])
	_clock.day_changed.connect(_on_day_changed)
	_clock.announce()
	_wake()


func _process(_delta: float) -> void:
	if _crossing:
		return
	if _indoors:
		if _room.leaving(_player.position):
			_go_out()
			return
		# Quiet while he is talking: the two balloons hang in the same place.
		_room.ask(_room.near_hearth(_player.position) and not _says.busy(), RELIGHT)
		# At his own hearth for the first time: what lighting it is for, and,
		# once it burns, what it lets him do.
		if _room.kind == House.HOME and _room.at_hearth(_player.position):
			_thought.think(&"dormir_casa" if _room.lit else &"hogar")
		return
	if not _building:
		for building: House in _all:
			if building.at_door(_player.position):
				_go_in(building)
				return
	_village.tend()
	if _hearth_due and not (_building or _handing or _resting or _player.walking_to()):
		_hearth_due = false
		if _thought.think(&"cansado"):
			_show_hearth()
	var cell := _player_cell()
	_aim(cell)
	_see_through(cell)
	# A burning fire, the first time you come back to one, says over itself what
	# a night beside it is worth - the fire's to explain, not his to think.
	var beside: Campfire = null
	for fire: Campfire in _fires.values():
		if fire.position.distance_to(_player.position) < FIRE_ASKS:
			beside = fire
	if not beside:
		_left_fire = true
	elif _left_fire:
		var line: Array = _thought.learn(&"junto_al_fuego")
		if not line.is_empty():
			beside.say(line)
	for building: House in _all:
		# Not while building it: walking round it is walking behind it, and the
		# roof fading in and out on the way round is not something to watch.
		building.show_inside(building.covers(cell) and not _building)
		var wanted := building.needs()
		var shown := building == _showing
		# What a building still wants is always up over it, from wherever it can
		# be seen: a list you had to walk back to read was a list you forgot.
		# Only the one going up says nothing, because it has everything.
		building.ask(shown or not (_building and building == _site))
		# The plot nobody has started on pulses while you carry something for it,
		# and while the camera has gone over to show it to you.
		building.beckon(shown or building.next_stage() == 0 and building.given.is_empty()
			and not _building and _carries_any(wanted))

	# Turning on the spot changes what the key would act on, so it counts as
	# arriving somewhere new - and it has to, because a solid tree is a tree you
	# can only ever face. Pressed up against one, your cell never changes again.
	var look := _player.facing_step()
	if cell == _cell and look == _look:
		return
	_cell = cell
	_look = look
	var chunk := _chunk_of(cell)
	if chunk != _chunk:
		_chunk = chunk
		_stream()
	_notice(cell)


func _live() -> Rect2i:
	...


# --------------------------------------------------------------------------
# People
# --------------------------------------------------------------------------

## The action key on a person: they turn to you, wave, and say their piece, in
## pictures.
func _talk(person: Villager) -> void:
	_player.face(person.position - _player.position)
	person.look_at_cell(_player_cell())
	# Hello first: nobody has words, so a conversation begins with a raised
	# hand, and what they have to say comes after it.
	if person.greet():
		await get_tree().create_timer(Villager.GREETING).timeout
		if not is_instance_valid(person):
			return
	person.say([Folk.telling(person.who)])


## What the action key would do right now, and the word for it: `[verb,
## Callable]`, or empty for nothing. The one place that decides, read by the key
## (`_on_gather_requested`) and by the button that names it (`_name_action`), so
## the word on the button is never a guess at what the key will do - it is the
## same answer, asked twice. The questions are asked in the order things win:
## whoever is in front of you before anything on the ground, because you would
## not pick a pebble up while somebody is talking to you.
func _intent() -> Array:
	if _indoors:
		return _intent_indoors()
	var person := _village.ahead(false)
	if person:
		return ["Hablar con %s" % Folk.KINDS[person.who]["name"], _talk.bind(person)]
	var cell := _player_cell()
	# A building at hand that still has something to put up: the same key that
	# works the land builds on it - handing over what it wants, or, with
	# nothing missing, putting it up.
	var site := _site_at_hand()
	if site:
		var giving := site.needs().keys().any(func(resource: StringName) -> bool:
			return _bag.stock().get(resource, 0) > 0)
		return ["Entregar" if giving else "Construir", _build.bind(site)]
	var at := _target(cell)
	var prop: Harvestable = _streamer.props.get(at)
	if prop and prop.workable():
		return [Harvestable.KINDS[prop.kind]["verb"], _work.bind(at)]
	# Nothing to work, so where you are and what is in your hands decide what
	# the key means. One key for all of it, because what he can do is always
	# plain from where he is.
	# Beside a burning fire, you lie down to sleep.
	if _fire_near(cell):
		return ["Dormir", _sleep]
	return []


## Whether the bag has no room for any more of this, and if so, says so: he
## strains under it, sweat flies, the bag's count flashes, and he says which -
## the bag, ten of it - over his head, because the strain only says that
## something is too much, and a full bag of logs is no reason not to pick up a
## stone.
func _full(resource: StringName) -> bool:
	if not _bag.full(resource):
		return false
	if _player.act(Player.STRAIN):
		_sweat()
	if not _says.busy():
		_says.say([["No me cabe más %s en la bolsa." % Bag.NAMES[resource],
			&"bag", Bag.CARRY, resource]])
	_hud.deny_bag(resource)
	return true


## The action key in a room: whoever works here, if you are facing them, or the
## hearth: cold, the key lights it; burning, in your own room, you lie down
## beside it - the same rule as outside, a fire to sleep by.
func _intent_indoors() -> Array:
	var person := _village.ahead(true)
	if person:
		return ["Hablar con %s" % Folk.KINDS[person.who]["name"], _talk.bind(person)]
	if _room.at_hearth(_player.position):
		if not _room.lit:
			return ["Encender", _light_hearth]
		if _room.kind == House.HOME:
			return ["Dormir", _sleep]
	return []
```
<!-- /código -->

## Pruébalo

Pulsa **F5** y ve a buscar a Ameka (cerca de su casa por la mañana, junto a la
hoguera por la tarde). Al ponerte delante de ella, a un par de pasos, se
ilumina; si te das la vuelta, se apaga. Pulsa **E**: se gira hacia ti y sobre su
cabeza aparece primero una mano que saluda, mientras da dos saltitos, y luego
un bocadillo de piedra con una frase y, debajo, una caña. Vuelve a hablarle: ya no saluda. Aléjate un
buen trecho, vuelve, y saluda otra vez. Ponte delante de ella con un árbol al
lado: la tecla le habla a ella y no tala el árbol.

Llena la bolsa de troncos y pulsa **E** sobre otro: además de doblarse, dice en
un bocadillo que no le cabe más madera, y debajo bolsa, «10x» y un tronco.

Empieza una partida nueva y acércate a un árbol: lo que en la lección 13 pensaba
arriba de la pantalla ahora lo dice sobre su cabeza, «Si lo golpeo fuerte (E),
seguro que me da madera», con el puño, la flecha y el tronco debajo.

<!-- {% endraw %} -->
