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

<<<@thought_v1.gd as scripts/thought.gd>>>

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

<<<@thought_v1.tscn as scenes/thought.tscn>>>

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

<<<scripts/bubble.gd>>>

<<<@thought_v1.gd as scripts/thought.gd>>>

<<<@main_v2.gd as scripts/main.gd>>>

<<<@main_v2.tscn as scenes/main.tscn>>>

## Y ahora qué

La tabla tiene dieciséis frases y le faltan cinco, todas sobre lo mismo: dormir.
En la lección siguiente dormir deja de ser gratis — hace falta una hoguera
encendida al lado — y de paso el cavernícola aprende a sentarse y a esperar a que
pique.
