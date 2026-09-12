# 16. Un cavernícola que piensa

El juego tiene trece zonas, cuatro herramientas y siete teclas, y la única manera
de enterarse es abrir «Cómo se juega» desde el menú. Esa pantalla es un manual, y
un manual es donde va la información que nadie lee.

Esta lección la reparte por el mundo. El cavernícola va **pensando en voz alta**:
la primera vez que se pone debajo de un árbol piensa cómo tirarlo, la primera vez
que ha tirado uno a puñetazos piensa en un hacha, y la primera vez que se acerca
al río piensa en una caña. Nada se explica antes de que se pueda hacer.

Al terminar tienes una burbuja de pensamiento sobre la pantalla, una tabla con
todo el tutorial dentro, y unas zonas que se presentan solas.

## Tres reglas

Antes del código, porque son lo que hace que esto no se convierta en un sistema
de tutoriales con estados:

**Una pista es una fila.** `HINTS` es el guion completo del tutorial. Añadir una
pista es una línea ahí más el único sitio de `main.gd` que sabe que ha llegado el
momento — y ese sitio ya lo sabía de antes. El tutorial no necesita estado propio.

**Una vez y para siempre.** `think` se acuerda de lo que ha dicho y **devuelve si
lo ha dicho**. Eso es lo que permite probar varias pistas en orden de importancia
y parar en la primera que fuera noticia.

**Piensa, no instruye.** Todas las frases van en primera persona. «Pulsa E para
talar» es un bocadillo de ayuda; «si me pongo justo debajo y pulso E, lo tiro a
golpes» es un hombre atando cabos, y enseña la misma tecla.

## La burbuja

Crea `scripts/bubble.gd`. Es un `Control` que se dibuja, como la barra de energía
y la esfera del reloj, y aquí el motivo es el texto: la caja tiene que medir
exactamente lo que miden las palabras que lleva dentro, y un panel que se mide a
sí mismo no puede estar hecho de una imagen estirada sin que uno de los dos
mienta. Así que se le pregunta a la fuente y se dibuja la caja alrededor de la
respuesta.

```gdscript
	var words := font.get_multiline_string_size(_text, HORIZONTAL_ALIGNMENT_LEFT,
		WRAP, font_size)
```

Tres detalles que cuestan media hora si no te los cuentan.

**La línea base no es el borde de arriba.** `draw_multiline_string` pone la
*línea base* de la primera línea en la `y` que le das, no su borde superior. Sin
sumarle `font.get_ascent()`, la primera línea sale por encima de la caja.

**El control ocupa toda la pantalla.** No tiene ni anclas ni contenedor: cubre el
viewport entero y se centra él mismo dentro de `_draw`. Una burbuja que cambia de
tamaño cada vez que habla se pasaría la vida peleándose con un contenedor.

**Las esquinas son un píxel que falta.** Redondear una esquina a esta escala no es
una curva. El panel son dos rectángulos cruzados y cuatro líneas de marco, y así
el borde sigue las muescas en vez de volver a cuadrarlas.

Y los tres puntos que bajan de la caja, cada uno más pequeño, son lo que hace que
se lea como un pensamiento y no como un diálogo. Apuntan al cavernícola, que
siempre está en el centro de la pantalla.

### Cuidado con la fuente

La fuente de píxeles del juego tiene 103 glifos: ASCII menos `@ $ ^ { } | ~` más
`¡¿ÁÉÍÑÓÚÜáéíñóúü`. No hay `·`, no hay `«»` y no hay guiones más largos que `-`.
Un glifo que falta se dibuja como un cuadrado vacío, así que cada frase nueva de
`HINTS` hay que mirarla contra `assets/ui/font.fnt`. Los puntos suspensivos se
escriben con tres puntos normales.

## La tabla

Crea `scripts/thought.gd`. Tiene la tabla, una cola y un desvanecido, y la
función que importa son doce líneas:

```gdscript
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
```

El parámetro `text` es para los pensamientos cuyas palabras viven en otro sitio:
**las zonas guardan la suya en `World.ZONES`**, en la columna `thought`, junto a
todo lo demás que se sabe de ellas. Una zona nueva es una fila, y su frase entra
en la fila. Si `text` viene vacío, se busca el `id` en `HINTS`.

La cola es porque llegan de dos en dos. Entras en el bosque y a la vez tienes un
árbol al lado: son dos pensamientos, y el segundo espera a que el primero se
apague en vez de pisarlo.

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
## The zones are not in this table: their line lives in `World.ZONES` next to
## everything else about them, and arrives here through `think` as text.

## Every thought the game has, in roughly the order you meet them.
const HINTS := {
	&"sembrar": "Tierra blanda y sin nada encima. Con Espacio puedo hundir aquí una semilla.",
	&"talar": "Un árbol. Si me pongo justo debajo y pulso E, lo tiro a golpes.",
	&"recoger": "Eso está en el suelo. Con E lo recojo, y apenas cansa.",
	&"taller": "Ya llevo encima para hacer algo con ello. Con la I abro el taller y veo qué me sale de lo que traigo.",
	&"hacha": "A puñetazos, un árbol se lleva media mañana. Con un hacha de piedra costaría la mitad: 1 madera y 2 piedra en el taller, que se abre con la I.",
	&"con_hacha": "Con el hacha en la mano. Me pongo en el árbol, pulso E, y cada golpe cuesta la mitad.",
	&"mena": "Una mena. Se puede romper a pedradas con E, pero deja el día hecho polvo.",
	&"pico": "La piedra no se rompe con las manos. Un pico: 1 madera y 2 piedra en el taller.",
	&"con_pico": "Con el pico, la mena cede a la mitad de esfuerzo. E encima de ella.",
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
```

## La escena

Crea `scenes/thought.tscn`:

1. `Escena` → `Nueva escena` → nodo raíz `CanvasLayer`, renómbralo a `Thought`.
2. En el inspector, `Layer` = **5**. Por debajo de `Instructions` (que está en 10)
   y por encima del mundo.
3. Añádele un hijo `Control` llamado `Bubble`. Preajuste de anclaje **«Rect
   completo»**, y `Mouse` → `Filter` = **`Ignore`**, o la burbuja se come los
   clics de la barra rápida.
4. Script `scripts/thought.gd` en la raíz, `scripts/bubble.gd` en `Bubble`.
5. Guarda como `scenes/thought.tscn`.

Y en `scenes/main.tscn`, instánciala como hijo de `Main` **después** de
`CraftMenu`. No consume teclas, así que el orden no cambia nada del reparto de
entrada; va al final porque es lo último que se añadió.

**`scenes/thought.tscn`**

```
[gd_scene load_steps=3 format=3]

[ext_resource type="Script" path="res://scripts/thought.gd" id="1_thought"]
[ext_resource type="Script" path="res://scripts/bubble.gd" id="2_bubble"]

[node name="Thought" type="CanvasLayer"]
layer = 5
script = ExtResource("1_thought")

[node name="Bubble" type="Control" parent="."]
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
mouse_filter = 2
script = ExtResource("2_bubble")
```

## Quién sabe que ha llegado el momento

Aquí está lo que hace que esto no sea un sistema. Todo lo que el cavernícola
puede darse cuenta es algo que `main.gd` **ya sabía**, así que los disparadores no
son un módulo nuevo: son una línea en el sitio donde estaba el conocimiento.

| Pensamiento | Dónde se dispara | Qué sabía ya ese sitio |
| --- | --- | --- |
| Las zonas, el vado, los árboles, el agua | `_notice`, al cambiar de casilla | Dónde estás |
| «con un hacha sería la mitad» | `_on_gather_requested`, tras el golpe | Que lo has hecho a mano |
| «abre el taller con la I» | `_on_gathered`, al entrar algo en la mochila | Lo que acabas de coger |
| «podría levantar un refugio» | `_notice` | Lo que llevas encima |

El del taller es el que enseña a craftear, y sale en el momento exacto en que
sirve de algo: no al empezar, sino **la primera vez que llevas encima para hacer
algo**. Y va en `_on_gathered` porque esa es la única función del juego por la que
entra material en la mochila, así que es la única que puede darse cuenta:

```gdscript
	for kind in Toolkit.KINDS:
		if Toolkit.affordable(_carried, kind):
			_thought.think(&"taller")
			return
```

`_notice(cell)` se llama **una vez por casilla que pisas**, no cada fotograma, y
está escrita en orden de importancia:

```gdscript
func _notice(cell: Vector2i) -> void:
	var zone := World.zone_at(cell)
	if _thought.think(StringName("zona_%d" % zone),
			World.ZONES[zone]["thought"]):
		return
	...
```

Como `think` devuelve si fue noticia, la primera cosa que todavía no había
deducido es la única que dice. Llegar al bosque y tener un árbol al lado no
suelta dos frases: suelta la del bosque, y la del árbol espera al paso siguiente.

### Talar a mano es lo que enseña el hacha

Este es el que pedía la lección. El aviso del hacha no sale cuando ves un árbol:
sale **cuando ya has tirado uno con las manos**, en el `await` de después del
golpe.

```gdscript
	var after: Harvestable = _props.get(cell)
	if helping == Toolkit.NONE and (not after or after.kind != bare):
		if bare == Harvestable.TREE:
			_thought.think(&"hacha")
		elif bare == Harvestable.ORE:
			_thought.think(&"pico")
```

La condición es «lo que estabas golpeando ya no es lo que era», y no «ya no hay
nada ahí». Un árbol talado **sigue siendo un prop en esa casilla**: ahora es un
tronco. Preguntando si ha desaparecido, el único caso para el que existe este
aviso es justo el que nunca se cumpliría.

Y cuando ya tienes el hacha, acercarte a un árbol dice otra cosa distinta, porque
`_notice_prop` pregunta por lo que llevas en la mochila:

```gdscript
func _notice_prop(kind: int) -> bool:
	if kind == Harvestable.TREE:
		return _thought.think(&"con_hacha") if _tools.has(Toolkit.AXE) \
			else _thought.think(&"talar")
```

Dos frases para el mismo árbol, elegidas por lo que ya sabes hacer. Eso es todo
el «tutorial progresivo»: una tabla y un `if`.

### El puente espera a que sepas qué es un río

`_notice_water` tiene un último caso que usa `known` en vez de `think`:

```gdscript
	return fresh and _thought.known(&"rio") and _thought.think(&"puente")
```

Hasta que no sabes para qué sirve un río, un puente no es una idea que se te
ocurra.

## Que se note que ha pasado algo

Falta lo más importante y es lo que menos código lleva. Una pista que aparece
fundiéndose en una esquina de arriba es una pista por la que se pasa de largo, y
una pista por la que pasas de largo no ha ocurrido.

Dos cosas lo arreglan, y ninguna es hacerla más grande.

**El respiro.** Durante un tercio de segundo el mundo va a un sexto de su
velocidad mientras la burbuja llega, y luego no. Algo que *se para* no se pasa por
alto: el ojo va antes de que decidas mirar. Corto, para que se lea como un compás
y no como que el juego se ha colgado, y sin llegar a parar del todo, porque
congelarse parece un error y quedarse a punto parece a propósito.

Lo importante es **cómo** se para:

```gdscript
const BEAT := 0.32
const BEAT_SCALE := 0.15
```

`Engine.time_scale` y **no** `get_tree().paused`. La pausa del árbol tiene dueño —
el taller la coge y el taller la devuelve — y una segunda cosa pausando y
despausando por debajo le devolvería al taller un juego en marcha. Nadie más en
todo el proyecto toca la escala de tiempo, así que no hay con quién discutir.

Eso obliga a dos detalles. Los tweens de la burbuja van con
`set_ignore_time_scale(true)`, o la entrada se ralentizaría con el mundo y seguiría
deslizándose cuando todo volviera a moverse. Y los temporizadores se piden así:

```gdscript
func _real(seconds: float) -> SceneTreeTimer:
	return get_tree().create_timer(seconds, true, false, true)
```

Segundos de verdad, y que sigan contando aunque el árbol esté pausado: leer tarda
lo que tarda haga lo que haga el mundo, y el respiro tiene que acabarse aunque
hayas abierto el taller justo en ese momento. Por lo mismo, `_exit_tree` devuelve
la escala a 1: un pensamiento a medio respiro cuando cambias de escena dejaría el
motor entero a un sexto de velocidad, en el menú y para siempre.

**La llegada.** La burbuja ya no aparece, *llega*. Un número de 0 a 1 (`pop`) y
todo sale de él: la caja sube los últimos píxeles desde el lado del cavernícola,
los tres puntos entran uno detrás de otro empezando por el de abajo, y el marco
destella pálido y se apaga.

Nada de eso escala. Ni un `scale` en todo el fichero, porque una fuente de píxeles
interpolada a tamaños fraccionarios se convierte en puré — es justo por lo que el
proyecto está en escalado entero desde la lección 1. El desplazamiento va redondeado
a píxel entero y lo demás es color.

Y los puntos entran **de abajo arriba**, el más lejano primero, porque ese es el
orden que se lee como un pensamiento viajando y no como un panel que se enciende.

## Compruébalo

Pulsa F5 y no toques nada durante un segundo: aparece **«La llanada. Tierra
blanda y abierta: aquí se puede sembrar.»** con sus tres puntos apuntándote.

1. Anda hasta tener un árbol al lado: te explica cómo tirarlo.
2. Tíralo a puñetazos, los tres golpes: en cuanto cae, piensa en el hacha y te
   dice lo que cuesta.
3. Hazte el hacha en el taller y vuelve a acercarte a un árbol: la frase es otra.
4. Acércate a una mena, y luego al río: cada cosa una vez.
5. Cruza el vado: te dice lo que es al pisarlo.
6. Llega al bosque, a la cantera, a las cumbres: cada zona se presenta una sola
   vez, y nunca dos frases encima de la otra.
7. Vuelve sobre tus pasos: no repite nada. Ese es el trabajo de `_said`.
8. Fíjate en el momento de la llegada: el mundo se queda casi quieto un instante,
   la caja sube un par de píxeles y los tres puntos aparecen en orden. Si andas
   mientras pasa, notas el frenazo.
9. Recoge madera y piedra hasta tener para un hacha: en cuanto llegas, te dice que
   abras el taller con la I.

Si ves un cuadrado vacío dentro de la burbuja, has metido un glifo que la fuente
no tiene.

## Ficheros al terminar

**`scripts/bubble.gd`**

```gdscript
class_name Bubble
extends Control

## The thought bubble: a panel with a line of thinking in it and three dots
## trailing down towards whoever is thinking it.
##
## Drawn, like the rest of the small interface, and here the reason is the text:
## the bubble has to be exactly as wide as the words it holds and exactly as tall
## as the lines they wrap onto, and a panel that measures its own contents cannot
## be made of a stretched nine-patch without one of the two lying. So the font is
## asked how big the sentence is and the box is drawn round the answer.
##
## The control itself covers the whole screen and does its own centring inside
## `_draw`, which is why there is no layout here at all - a bubble that changes
## size every time it speaks would otherwise spend its life fighting a container.
##
## It arrives rather than appearing. `pop` runs from 0 to 1 while it does, and
## everything about the arrival is read off that one number: the box floats up
## the last few pixels from the caveman's side of the screen, the three dots come
## in one after the other from the bottom, and the frame flares pale and settles.
## Nothing here scales - the pop is whole pixels and colour only, because a pixel
## font tweened through fractional scales goes to mush, and the whole game is set
## to integer scaling to stop exactly that.

## How wide the words are allowed to run before they wrap, and how far below the
## top of the screen the box sits. Three hundred is about fifty characters of this
## font, which is a thought rather than a paragraph.
const WRAP := 300.0
const FROM_TOP := 26.0

## The box around the words, and the dots under it.
const PAD := Vector2(9.0, 7.0)
const NOTCH := 3.0
const DOTS := 3
const DOT_STEP := 7.0

const BACK := Color(0.09, 0.08, 0.06, 0.90)
const FRAME := Color(0.72, 0.62, 0.44)
const INK := Color(0.97, 0.94, 0.86)

## What the frame flares to on the way in, and how far below its place the box
## starts. Five pixels is enough to read as movement and few enough that the
## words never leave the box behind.
const FLARE := Color(1.00, 0.93, 0.70)
const RISE := 5.0

var _text := ""

## How far into its arrival the bubble is: 0 the instant it is given something to
## say, 1 once it has settled. `thought.gd` tweens it.
var pop := 1.0:
	set(value):
		pop = value
		queue_redraw()


func show_text(text: String) -> void:
	_text = text
	queue_redraw()


func _draw() -> void:
	if _text.is_empty():
		return

	var font := get_theme_default_font()
	var font_size := get_theme_default_font_size()
	var words := font.get_multiline_string_size(_text, HORIZONTAL_ALIGNMENT_LEFT,
		WRAP, font_size)
	# Whole pixels, always: the offset is rounded before it reaches the box, so a
	# bubble on its way in never lands the text on a half pixel.
	var box := Rect2(
		Vector2(roundf((size.x - words.x) * 0.5 - PAD.x),
			FROM_TOP + roundf((1.0 - pop) * RISE)),
		(words + PAD * 2.0).ceil())

	_panel(box)
	# `draw_multiline_string` puts the *baseline* of the first line at `y`, not
	# its top, so the ascent has to be added or the first line sits above the box.
	draw_multiline_string(font, box.position + PAD + Vector2(0.0,
		font.get_ascent(font_size)), _text, HORIZONTAL_ALIGNMENT_LEFT, WRAP,
		font_size, -1, INK)
	_dots(box)


## The panel: a rectangle with its four corner pixels taken off. Rounding a
## corner at this scale is not a curve, it is a missing pixel, and drawing three
## rectangles instead of one is the cheapest way to say so.
func _panel(box: Rect2) -> void:
	var frame := FRAME.lerp(FLARE, 1.0 - pop)
	draw_rect(Rect2(box.position + Vector2(0.0, NOTCH),
		Vector2(box.size.x, box.size.y - NOTCH * 2.0)), BACK)
	draw_rect(Rect2(box.position + Vector2(NOTCH, 0.0),
		Vector2(box.size.x - NOTCH * 2.0, box.size.y)), BACK)
	# The frame, as four lines rather than an outlined rect, so it follows the
	# notches instead of squaring them off again.
	var left := box.position.x
	var right := box.end.x
	var top := box.position.y
	var bottom := box.end.y
	draw_line(Vector2(left + NOTCH, top), Vector2(right - NOTCH, top), frame, 1.0)
	draw_line(Vector2(left + NOTCH, bottom), Vector2(right - NOTCH, bottom),
		frame, 1.0)
	draw_line(Vector2(left, top + NOTCH), Vector2(left, bottom - NOTCH), frame, 1.0)
	draw_line(Vector2(right, top + NOTCH), Vector2(right, bottom - NOTCH),
		frame, 1.0)


## The three dots, getting smaller as they go down, so the bubble reads as
## thinking rather than as speech. They hang from the middle of the box, pointing
## at the caveman, who is always in the middle of the screen.
##
## On the way in they arrive from him upwards, the furthest one first, which is
## the order that reads as a thought travelling rather than as a panel switching
## on. `DOTS + 1` steps rather than `DOTS`, so the last dot lands before the pop
## is over instead of exactly on it.
func _dots(box: Rect2) -> void:
	for i in DOTS:
		if pop * (DOTS + 1) < DOTS - i:
			continue
		var radius := 3.0 - i * 0.7
		var at := Vector2(box.get_center().x - 14.0,
			box.end.y + 4.0 + i * DOT_STEP)
		draw_circle(at, radius + 1.0, FRAME.lerp(FLARE, 1.0 - pop))
		draw_circle(at, radius, BACK)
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
## The zones are not in this table: their line lives in `World.ZONES` next to
## everything else about them, and arrives here through `think` as text.

## Every thought the game has, in roughly the order you meet them.
const HINTS := {
	&"sembrar": "Tierra blanda y sin nada encima. Con Espacio puedo hundir aquí una semilla.",
	&"talar": "Un árbol. Si me pongo justo debajo y pulso E, lo tiro a golpes.",
	&"recoger": "Eso está en el suelo. Con E lo recojo, y apenas cansa.",
	&"taller": "Ya llevo encima para hacer algo con ello. Con la I abro el taller y veo qué me sale de lo que traigo.",
	&"hacha": "A puñetazos, un árbol se lleva media mañana. Con un hacha de piedra costaría la mitad: 1 madera y 2 piedra en el taller, que se abre con la I.",
	&"con_hacha": "Con el hacha en la mano. Me pongo en el árbol, pulso E, y cada golpe cuesta la mitad.",
	&"mena": "Una mena. Se puede romper a pedradas con E, pero deja el día hecho polvo.",
	&"pico": "La piedra no se rompe con las manos. Un pico: 1 madera y 2 piedra en el taller.",
	&"con_pico": "Con el pico, la mena cede a la mitad de esfuerzo. E encima de ella.",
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

## How much of the world is real at once, in cells to a chunk and chunks each way
## from the one you are standing in. Fifty by fifty cells, against a view of
## thirty by seventeen, so nothing is ever created or destroyed within sight.
##
## Keyed on the chunk rather than the cell on purpose: rebuilding every time you
## cross a cell is four times a second, and there is nothing to do most of those
## times. This way it happens once every ten cells and the work between is none.
const CHUNK := 10
const CHUNKS := 2

## Cells around the very first spot cleared of props, so the game does not begin
## with a tree drawn on top of you. It is written into `_worked` before anything
## is streamed in, which makes the clearing the first thing you ever changed about
## the world rather than a special case in the loop that builds it.
const CLEARING := 3

## A day's worth of work. Everything else is priced against this number: with a
## tree at 4 a hit, a full day fells about eight of them.
const MAX_ENERGY := 100

## What pushing a seed into the soil takes out of you.
const PLANT_ENERGY := 2

## Below this fraction of your energy you are tired. It is the energy bar's own
## threshold rather than a number of this file's, so the red bar means exactly
## "cansado": you drag your feet, and you cannot swing at anything.
const TIRED_BELOW := EnergyBar.WARN

## What a night in the open leaves you with, against a roof's full hundred. It is
## generous on purpose - the point is that sleeping rough is worse than a house,
## not that you can be trapped without one.
const ROUGH_SLEEP := 0.6

## What a cast takes out of you, and how often the line comes back with something.
const CAST_ENERGY := 2
const CATCH_CHANCE := 70

## How near a shoal has to be, in cells, to cast at it. Two, measured from the
## bank, is the far row of a narrow river - so both rows are within reach and
## nothing beyond them is.
const SHOAL_REACH := 2

## A cell nobody is ever standing in, so that the first comparison against it
## always differs.
const NOWHERE := Vector2i(1 << 30, 1 << 30)

@onready var _ground: Node2D = $Ground
@onready var _entities: Node2D = $Entities
@onready var _player: Player = $Entities/Player
@onready var _walls: StaticBody2D = $Walls
@onready var _highlight: Node2D = $Highlight
@onready var _hud: CanvasLayer = $HUD
@onready var _clock: Clock = $Clock
@onready var _craft: CanvasLayer = $CraftMenu
@onready var _thought: CanvasLayer = $Thought
@onready var _shoals: Node2D = $Shoals

var _crops := {}  # Vector2i -> Node2D
var _props := {}  # Vector2i -> Harvestable, only the ones standing near you
## What the world no longer looks like: cell -> the kind that is there now, or
## `Harvestable.GONE` for nothing. The only record of your work on the map, and it
## holds one entry per cell you have actually touched rather than one per cell.
var _worked := {}
var _carried := {&"wood": 0, &"stone": 0, &"herb": 0, &"fish": 0}
var _tools := {}  # Toolkit kind -> uses left; only what you have actually made
var _held := Toolkit.NONE
var _energy := MAX_ENERGY
var _day := 1
var _house: House = null
## The cells a bridge has laid a deck over. Water as far as `World` is concerned,
## and walkable as far as your feet are, which is the whole of what a bridge is.
var _decks := {}
var _resting := false
## Where the streaming last ran, and where the hints last looked. Both start
## nowhere, so that the first frame counts as arriving somewhere.
var _chunk := NOWHERE
var _cell := NOWHERE


func _ready() -> void:
	_player.position = Grid.cell_to_world(World.START)
	_player.plant_requested.connect(_on_plant_requested)
	_player.gather_requested.connect(_on_gather_requested)
	_clear_start()
	_limit_camera()
	_clock.phase_changed.connect(_hud.show_phase)
	_clock.day_changed.connect(_on_day_changed)
	_clock.announce()
	_hud.tool_picked.connect(_hold)
	_craft.tool_picked.connect(_hold)
	_craft.craft_requested.connect(_on_craft_requested)
	_show_tools()


func _process(_delta: float) -> void:
	var cell := _player_cell()
	_highlight.visible = _walkable(cell)
	_highlight.position = Grid.cell_to_world(cell)
	if _house:
		_house.show_inside(_house.covers(cell))

	if cell == _cell:
		return
	_cell = cell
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
	for kind in Toolkit.KINDS:
		if event.is_action_pressed("slot_%d" % (kind + 1)):
			_hold(kind)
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


func _chunk_of(cell: Vector2i) -> Vector2i:
	return Vector2i(floori(float(cell.x) / CHUNK), floori(float(cell.y) / CHUNK))


## Brings the square of world around you into being, and lets the rest go.
##
## Three things live in that square: the props you could reach, the walls that
## make water water, and the ripples that say where the fish are. None of them is
## saved, because `World` can always say what belongs there and `_worked` says
## what you did to it.
func _stream() -> void:
	var span := (CHUNKS * 2 + 1) * CHUNK
	var live := Rect2i((_chunk - Vector2i.ONE * CHUNKS) * CHUNK,
		Vector2i(span, span))
	_stream_props(live)
	_stream_walls(live)
	_stream_shoals(live)


func _stream_props(live: Rect2i) -> void:
	for cell in _props.keys():
		if not live.has_point(cell):
			_props[cell].queue_free()
			_props.erase(cell)

	for y in range(live.position.y, live.end.y):
		for x in range(live.position.x, live.end.x):
			var cell := Vector2i(x, y)
			if _props.has(cell) or _crops.has(cell):
				continue
			if _house and _house.covers(cell):
				continue
			var kind: int = _worked.get(cell, World.prop_at(cell))
			if kind != Harvestable.GONE:
				_add_prop(cell, kind)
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
	prop.became.connect(func(next: int) -> void: _worked[cell] = next)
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
	return _decks.has(cell) or World.walkable(cell)


# --------------------------------------------------------------------------
# What he notices
# --------------------------------------------------------------------------

## Points out whatever is worth pointing out about where you have just walked.
##
## Called once per cell you step into, and in order of importance: `think`
## returns whether the thought was news, so the first thing he has not worked out
## yet is the only thing he says. Everything he could notice is something this
## file already knew - which is why the tutorial needed no state of its own.
func _notice(cell: Vector2i) -> void:
	var zone := World.zone_at(cell)
	if _thought.think(StringName("zona_%d" % zone),
			World.ZONES[zone]["thought"]):
		return
	if zone == World.VADO and _thought.think(&"vado"):
		return

	for step: Vector2i in _around(1):
		var prop: Harvestable = _props.get(cell + step)
		if prop and prop.workable() and _notice_prop(prop.kind):
			return

	if _notice_water(cell):
		return
	if World.sowable(cell) and not _props.has(cell) and not _crops.has(cell) \
			and _thought.think(&"sembrar"):
		return
	if Toolkit.can_pay(_carried, House.STAGES[House.FLOOR]["costs"]) \
			and _thought.think(&"refugio"):
		return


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

func _on_plant_requested() -> void:
	var cell := _player_cell()
	# Seed only takes where the table says it does, which is the plain and the
	# marsh. The world got fifty times bigger; the farm did not.
	if not World.sowable(cell) or _crops.has(cell) or _props.has(cell):
		return
	# The house's floor is a floor. Nothing grows on it.
	if _house and _house.covers(cell):
		return
	if not _has_energy(PLANT_ENERGY) or not _player.act(Player.PLANT):
		return
	_spend(PLANT_ENERGY)

	await _player.action_hit

	_ground.till(cell)

	var crop := CropScene.instantiate()
	crop.position = Grid.cell_to_world(cell)
	_entities.add_child(crop)
	_stand_in_front()
	_crops[cell] = crop


func _on_gather_requested() -> void:
	var cell := _player_cell()
	var prop: Harvestable = _props.get(cell)
	# Asked before paying: a stripped bush must not cost anything to poke at.
	if not prop or not prop.workable():
		# Nothing to work underfoot. If you have the rod out and there is water
		# within reach, that same key is a cast rather than a wasted press -
		# which is why fishing needed no key of its own.
		if _held == Toolkit.ROD and _water_near(cell):
			_cast(cell)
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
	var still: Harvestable = _props.get(cell)
	if still:
		still.hit()

	# Having done it the hard way is the moment to think about the easy way, and
	# only then: an axe suggested before the first tree is a manual. The test is
	# that the thing you were hitting is no longer what it was - a felled tree is
	# still a prop on that cell, it is a log now, so "is it gone" would never
	# fire for the one case this is for.
	var after: Harvestable = _props.get(cell)
	if helping == Toolkit.NONE and (not after or after.kind != bare):
		if bare == Harvestable.TREE:
			_thought.think(&"hacha")
		elif bare == Harvestable.ORE:
			_thought.think(&"pico")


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
	# The one place energy leaves is the one place that can notice you are spent.
	_player.tired = _tired()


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
## reason.
func _cast(cell: Vector2i) -> void:
	if not _shoal_near(cell):
		_hud.deny_catch()
		return
	if not _has_energy(CAST_ENERGY) \
			or not _player.act(Toolkit.KINDS[Toolkit.ROD]["acts"]):
		return
	_spend(CAST_ENERGY)
	_wear(Toolkit.ROD)

	await _player.action_hit

	if randi() % 100 < CATCH_CHANCE:
		_on_gathered(&"fish", 1)
	else:
		_hud.deny_catch()


# --------------------------------------------------------------------------
# Shelter and sleep
# --------------------------------------------------------------------------

## Sleeps until dawn. Under a finished roof that is a full night; anywhere else it
## is a night on the ground, which is worth less but is never worth nothing - the
## whole point is that you cannot get stuck without a house.
func _on_rest_requested() -> void:
	# The blink is awaited, so guard against lying down twice while it plays.
	if _resting:
		return
	_resting = true

	var indoors := _house != null and _house.finished() \
		and _house.covers(_player_cell())
	await _hud.blink()

	_clock.skip_to_dawn()
	_energy = MAX_ENERGY if indoors else int(MAX_ENERGY * ROUGH_SLEEP)
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	_resting = false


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
## nothing already standing or growing on it.
func _room_for_house(centre: Vector2i) -> bool:
	for cell in House.footprint(centre):
		if not World.walkable(cell) or _props.has(cell) or _crops.has(cell):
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
	_tools[kind] = Toolkit.KINDS[kind]["uses"]
	# Straight into empty hands, so the first thing you make is ready to use.
	if _held == Toolkit.NONE:
		_hold(kind)

	_show_tools()
	_refresh_craft()


func _show_tools() -> void:
	_hud.show_tools(_tools, _held)


func _refresh_craft() -> void:
	_craft.show_state(_carried, _tools, _held, _energy, MAX_ENERGY, _day, _house)


## Dawn no longer hands your energy back - sleeping does, and where you sleep is
## what decides how much. Time passing is not rest.
func _on_day_changed(day: int) -> void:
	_day = day
	_hud.show_day(day)


func _on_gathered(resource: StringName, amount: int) -> void:
	_carried[resource] += amount
	_hud.show_amount(resource, _carried[resource])
	# The moment the bag is worth opening is the moment something in it is worth
	# making, and this is the one function that watches the bag fill up.
	for kind in Toolkit.KINDS:
		if Toolkit.affordable(_carried, kind):
			_thought.think(&"taller")
			return
```

**`scenes/main.tscn`**

```
[gd_scene format=3 uid="uid://cunr3b5g8jare"]

[ext_resource type="Script" uid="uid://hexjxobnbboy" path="res://scripts/main.gd" id="1_main"]
[ext_resource type="Script" uid="uid://br8dkad2hgwt0" path="res://scripts/highlight.gd" id="2_highlight"]
[ext_resource type="PackedScene" path="res://scenes/player.tscn" id="3_player"]
[ext_resource type="PackedScene" path="res://scenes/quit_dialog.tscn" id="4_quit"]
[ext_resource type="PackedScene" path="res://scenes/hud.tscn" id="5_hud"]
[ext_resource type="Script" uid="uid://bg6t0pes637td" path="res://scripts/clock.gd" id="6_clock"]
[ext_resource type="PackedScene" path="res://scenes/craft_menu.tscn" id="7_craft"]
[ext_resource type="Script" uid="uid://ccjeygbke682l" path="res://scripts/shoals.gd" id="8_shoals"]
[ext_resource type="Script" path="res://scripts/ground.gd" id="9_ground"]
[ext_resource type="PackedScene" path="res://scenes/thought.tscn" id="10_thought"]

[node name="Main" type="Node2D" unique_id=2028791780]
script = ExtResource("1_main")

[node name="Clock" type="CanvasModulate" parent="." unique_id=1399128379]
script = ExtResource("6_clock")

[node name="Ground" type="Node2D" parent="." unique_id=530614623]
script = ExtResource("9_ground")

[node name="Shoals" type="Node2D" parent="." unique_id=1485892007]
script = ExtResource("8_shoals")

[node name="Highlight" type="Node2D" parent="." unique_id=1404450633]
script = ExtResource("2_highlight")

[node name="Walls" type="StaticBody2D" parent="."]

[node name="Entities" type="Node2D" parent="." unique_id=1318997843]
y_sort_enabled = true

[node name="Player" parent="Entities" unique_id=1660768600 instance=ExtResource("3_player")]

[node name="HUD" parent="." unique_id=918535596 instance=ExtResource("5_hud")]

[node name="QuitDialog" parent="." unique_id=250188503 instance=ExtResource("4_quit")]
leaves_to = "res://scenes/menu.tscn"

[node name="CraftMenu" parent="." unique_id=2044189491 instance=ExtResource("7_craft")]

[node name="Thought" parent="." instance=ExtResource("10_thought")]
```

## Y ahora qué

La tabla tiene dieciséis frases y le faltan cinco, todas sobre lo mismo: dormir.
En la lección siguiente dormir deja de ser gratis — hace falta una hoguera
encendida al lado — y de paso el cavernícola aprende a sentarse y a esperar a que
pique.
