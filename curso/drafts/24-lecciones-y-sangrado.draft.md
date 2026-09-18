# 24. Lo que no se puede perder, y un sangrado

Dos arreglos que no tienen nada que ver entre sí salvo que los dos son cosas que
llevaban muchas lecciones mal y que solo se ven cuando te fijas.

- Las pistas que enseñan una tecla **se podían perder**: aparecían arriba, se
  desvanecían a los tres segundos, y si estabas mirando tus pies te quedabas sin
  saber cómo se tala un árbol.
- Algunos fotogramas de las hojas de animación **se dibujaban encima del de al
  lado**, así que al reproducir uno se veía un trozo del siguiente asomando por el
  borde.

## Primero: no todo lo que piensa es igual

La lección 16 metió todo lo que dice el cavernícola por el mismo sitio: una
burbuja arriba, un respiro de medio segundo, y a los tres segundos se va.

Y hay dos cosas ahí dentro que no son la misma cosa.

Decir cómo se llama un sitio es **ambiente**. Te lo puedes perder y no pasa nada;
de hecho perdértelo es parte de que sea ambiente. Decirte qué tecla tala un árbol
es **el juego explicándose**, y un jugador que pasa de largo por eso es un jugador
que no sabe jugar. Las dos se entregaban igual porque nadie se había parado a
mirar que eran distintas.

### Una columna las separa

`HINTS` deja de ser texto suelto y pasa a tener columnas:

```gdscript
	&"talar": {"press": &"gather", "key": "E",
		"text": "Un árbol. Si me pongo justo debajo y pulso E, lo tiro a golpes."},
	&"mar": {"press": &"", "key": "",
		"text": "El mar abierto. Aquí abajo los peces tienen que ser más grandes."},
```

Una fila **con** `press` es una **lección**. Una fila sin él es un **pensamiento**.
Y las frases de las zonas, que llegan por el parámetro `text` desde
`World.ZONES`, son siempre pensamientos: una zona es un sitio, no una regla.

### Y la lección se sale con la suya

```gdscript
func _teach(hint: Dictionary) -> void:
	_lesson.show_lesson(hint["text"], hint["key"])
	_lesson.visible = true
	_waiting_for = hint["press"]
	if not get_tree().paused:
		_paused_it = true
		get_tree().paused = true
```

Para el árbol entero y saca una tarjeta en medio de la pantalla. No se va sola, no
tiene botón de «Vale», y **lo único que la quita es la tecla que está enseñando**.

Eso último es la idea entera. No hay forma de saltarse que te expliquen qué hace
la `E` que no sea pulsar la `E`: la has usado antes de terminar de leer para qué
sirve.

Fíjate en lo que `_teach` **no** hace: ni respiro, ni cámara lenta, ni fundido.
Todo eso existe para que algo que te puedes perder cueste más de perder, y esto no
se puede perder — el juego no va a ninguna parte hasta que pulses.

### Tres detalles de motor, y los tres son viejos conocidos

**`process_mode = ALWAYS`** en la capa. Una lección para el árbol, y un nodo
parado no oye el teclado. Es exactamente la regla que aprendieron el taller, el
mapa y el diálogo de salir.

**`_paused_it`.** La pausa del árbol tiene dueño. El taller y el mapa también
pausan, y despausar sin más le devolvería a uno de ellos un juego en marcha. Así
que solo despausa quien pausó.

**Consumir la tecla.** `get_viewport().set_input_as_handled()` al quitar la
tarjeta, o la misma `E` que la cierra seguiría su camino y talaría el árbol.

### Y una tecla que no llegaba: el cuelgue

Esta la descubrí colgando el juego, y es la parte de la lección que más se
aprende.

Una tarjeta para el mundo hasta que pulses su tecla. Eso significa que si la tecla
**no llega**, no te has perdido una pista: te has quedado sin juego. Una pista que
se desvanece perdona los fallos de esta clase; una tarjeta modal no perdona
ninguno. Y había uno.

`Espacio` es `ui_accept`. Y `ui_accept` es la tecla con la que **cualquier `Button`
que tenga el foco se activa a sí mismo** — se la queda antes de que llegue a
`_unhandled_input`. Los botones de la lección 21 tienen `focus_mode` en `None`
justo por esto, pero basta un botón con foco en cualquier parte del árbol (el
taller, el diálogo de salir, uno nuevo que añadas mañana) para que la lección de
sembrar, cuya tecla es Espacio, se quede sin forma de cerrarse. Juego colgado.

Dos arreglos, y conviene entender por qué son dos:

```gdscript
func _input(event: InputEvent) -> void:
```

**`_input`, no `_unhandled_input`.** Es el único sitio de este juego que se salta
la regla de los overlays, y a propósito. `_unhandled_input` solo ve lo que nadie
más ha querido, que es exactamente la garantía que aquí no sirve. `_input` lo ve
primero, y como solo consume mientras hay tarjeta arriba, no puede tapar nada.

```gdscript
	get_viewport().gui_release_focus()
```

**Y suelta el foco al aparecer.** Esto es correcto por sí solo, aparte del
cuelgue: la tarjeta es modal, así que un botón con el foco detrás de ella es un
botón que no debería tenerlo.

Para probarlo no vale jugar: hay que montar el caso malo a mano. Un script de
usar y tirar que le da el foco a un botón del HUD, lanza la lección de sembrar y
sintetiza un `InputEventKey` de Espacio:

```
foco antes: @Button@19:<Button#64491620179>
foco con la tarjeta arriba: <Object#null>
tras ESPACIO: esperando='', pausado=false
```

La capa de pensamientos va **después** de todo lo demás en `main.tscn`, y Godot
reparte la entrada de abajo arriba, así que también es la primera de las capas en
verla.

### La tarjeta

Crea `scripts/lesson.gd`. Dibujada, como todo lo pequeño, y **deliberadamente
distinta de la burbuja**: centrada en vez de arriba, con el fondo atenuado, más
grande, y con la tecla dibujada como una tecla.

Eso último merece los veinte píxeles que cuesta: una tecla que tienes que
**encontrar** en un teclado es un objeto, y una letra dentro de una frase no lo
es. Un bloque con la cara de arriba iluminada y un cuerpo debajo se lee como algo
que sobresale y se puede apretar.

<<<scripts/lesson.gd>>>

Y en `scenes/thought.tscn`, un segundo `Control` hermano de `Bubble`, a pantalla
completa y con `Mouse → Filter` en `Ignore`, con este script.

<<<scenes/thought.tscn>>>

<<<scripts/thought.gd>>>

## Segundo: el fotograma que se metía en la celda de al lado

Este se veía y costaba nombrarlo: al reproducir una animación, por un borde
asomaba un trozo de otra pose. Sobre todo al pescar.

No era un fallo de filtrado ni de la escena. Era el importador. `_build_sheet`
mide la celda así:

```python
    left = max(anchors)
    right = max(len(f[0]) - a for f, a in zip(scaled, anchors))
    cell_w = int(left + right) + 2
```

Y coloca cada fotograma así:

```python
    ox = col * cell_w + round(cell_w / 2.0 - anchors[i])
```

Lee las dos juntas y ya está: **el ancla se pone en el centro de la celda**, así
que lo que tiene que caber a cada lado es el peor caso de *cualquiera* de los dos
lados, no uno de cada. Hace falta `2 * max(left, right)`, y `left + right` es más
pequeño que eso en cuanto la pose es asimétrica.

¿Y cuál es la pose más asimétrica que hace el personaje? Sostener una caña de
pescar hacia un lado. Por eso la fila que peor sangraba era justo esa.

```python
    reach = max(max(anchors), max(len(f[0]) - a for f, a in zip(scaled, anchors)))
    cell_w = int(reach) * 2 + 2
```

Las celdas salen algo más anchas —la hoja de herramientas pasa de 40 a 50
píxeles— y ningún fotograma pisa a su vecino. El `offset` del sprite no cambia,
porque depende del **alto** de la celda y eso no se ha tocado.

### Cómo comprobarlo sin ojo clínico

Un sangrado de tres píxeles en una esquina es difícil de ver y trivial de medir:
si un fotograma tiene píxeles opacos en la **columna del borde** de su celda,
está tocando al vecino.

```
player_act   celda 40x40  lados: LIMPIO
player_tool  celda 50x42  lados: LIMPIO
player_long  celda 44x40  lados: LIMPIO
```

Los píxeles del borde de **abajo** sí están y deben estar: los pies se apoyan en
el suelo de la celda a propósito.

<<<tools/import_art.py>>>

Y después hay que volver a importar las tres hojas afectadas. Las fuentes y sus
argumentos están en el apéndice, que es exactamente para lo que sirve tenerlos
anotados:

```
python3 tools/import_art.py actions art_src/acciones.png
python3 tools/import_art.py tools   art_src/acciones_tool.png 38
python3 tools/import_art.py long    art_src/largas.png
```

## Compruébalo

Pulsa F5.

1. Acércate a un árbol sin hacha. **El juego se para** y sale una tarjeta en medio
   con una tecla `E` dibujada.
2. Pulsa `M`, `B`, lo que quieras: no pasa nada. Solo la `E`.
3. Pulsa `E`: se va la tarjeta, vuelve el juego, y **el árbol sigue en pie** — esa
   `E` se consumió en cerrar la tarjeta.
4. Pulsa `E` otra vez: ahora sí, golpe.
5. Entra en una zona nueva: eso sigue siendo una burbuja arriba que se va sola.
   Son dos cosas distintas y ahora se ve que lo son.
6. Coge la caña y ponte a pescar. Mira los bordes del cavernícola: ya no asoma
   nada.

## Ficheros al terminar

<<<scripts/lesson.gd>>>

<<<scripts/thought.gd>>>

<<<tools/import_art.py>>>

<<<scenes/thought.tscn>>>

## Y ahora qué

Queda lo que este arreglo deja a la vista: el ciclo de andar. La fila «de lado» y
la «de frente» son casi el mismo dibujo, porque el generador dibujó las dos
mirando a cámara, así que andar a la derecha y andar hacia abajo se ven igual. Eso
ya no es código: es arte nuevo.
