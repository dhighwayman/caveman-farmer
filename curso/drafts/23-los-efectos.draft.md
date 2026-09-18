# 23. Los efectos de sonido

Hay música desde la lección 20, pero el hacha muerde el tronco en silencio. Esta
lección pone quince ruidos, y la mayor parte del trabajo **no está en el juego**:
está en una herramienta que arregla lo que un generador de sonido devuelve mal
siempre de la misma manera.

## Lo que llega, y lo que hay que hacerle

Los quince se pidieron a un servicio de texto a sonido. Llegan con tres problemas,
y los tres son sistemáticos:

**Vienen acolchados.** Pides «un paso» y te dan un fichero de dos segundos con una
décima de paso dentro y silencio a los lados. En un juego ese silencio **es
latencia**: el golpe tiene que sonar en el fotograma en que llegan las manos, y un
clip que empieza 200 ms dentro suena 200 ms tarde haga lo que haga el código.

**Vienen a volúmenes dispares.** Dos clips del mismo servicio, de la misma sesión,
pueden llevarse 12 dB sin que nada en la descripción lo explique.

**Y vienen en estéreo**, que en un campo 2D sin paneo es el mismo sonido dos veces
y el doble de bytes.

Crea `tools/import_audio.py`. Decodifica con `afconvert`, que viene con macOS —el
mismo trato que el proyecto ya hace al pedirte `brew install godot`—, y todo lo
demás es el módulo `wave` de la biblioteca estándar.

### Recortar

```python
    peak = max(abs(s) for s in samples) or 1
    floor = max(int(peak * SILENCE), NOISE_FLOOR)
```

El umbral va **relativo al pico del propio clip**, no absoluto: un clip flojo tiene
el ruido de fondo flojo, y un umbral fijo o te deja el siseo en los fuertes o te
come la cola de los suaves. Y debajo lleva un suelo, para el clip que es *todo*
ruido, donde el 2% del pico sigue siendo ruido.

Se guardan unos milisegundos a cada lado: pocos delante, porque la primera muestra
de un golpe no es la más fuerte y afeitarla le quita el ataque; y más detrás,
porque una cola cortada en el umbral **suena cortada**.

### El clic

```python
    span = min(rate * FADE_MS // 1000, len(samples))
```

Todo corte acaba en la muestra que haya ahí, y una onda que se para en un valor
distinto de cero es un **clic**. Es el artefacto que más destaca de todos: por
encima de la música, por encima de todo. Seis milisegundos de bajada a cero y no
existe.

### «Un paso» son tres pasos

Esta no se ve venir. Pedir «one footstep on grass» devuelve dos o tres pasos, y
recortarle el silencio de los lados te deja un clip que hace *crunch crunch* cada
vez que el cavernícola da **un** paso.

```python
ONE_SHOT = {"paso_hierba", "paso_arena", "paso_piedra"}
```

Y cortarlo no es coger desde el principio hasta el primer hueco, porque dos de los
tres tienen el paso más fuerte el segundo, y uno empieza con medio segundo de
ruido de fondo que está por encima del umbral de silencio. Se ancla **en el pico**
y se crece hacia los dos lados:

```python
    peak = max(range(len(samples)), key=lambda i: abs(samples[i]))
```

Solo los pasos. `craftear` y `construir` son varios ruidos a propósito —atar un
cordel no es un sonido— y cortarlos a uno dejaría un golpe donde había un trabajo.

### Normalizar, y por qué

Todos los clips salen al mismo pico, −3 dBFS. No a cero: un clip al tope distorsiona
en cuanto suenan dos a la vez.

Y esto es lo que hace que la tabla del juego sirva para algo. **Con todos los
ficheros al mismo pico, la única cosa que decide el equilibrio es la columna `db`
de `Sound.CLIPS`**, y hay un sitio donde cambiarlo. Lo contrario —dejar los
volúmenes como llegaron— reparte esa decisión entre quince ficheros que no puedes
leer.

Lo alto que suena un fichero contra el máximo es una propiedad del fichero. Lo alto
que suena un sonido contra los demás es una decisión del juego.

<<<tools/import_audio.py>>>

## El lado del juego

Crea `scripts/sound.gd`. Es corto porque el trabajo ya está hecho:

```gdscript
	&"talar": {"clip": preload(".../talar.wav"), "db": -5.0},
	&"paso_hierba": {"clip": preload(".../paso_hierba.wav"), "db": -18.0},
```

Trece decibelios entre un paso y un hachazo, a propósito: un paso suena dos veces
por segundo durante toda la partida y un árbol cae de vez en cuando. **Lo que oyes
constantemente tiene que ir por debajo de lo que oyes rara vez**, o es lo único que
oyes.

`VOICES` reproductores en anillo y no uno. Los sonidos se solapan sin parar —un
paso bajo un hacha bajo la hoguera prendiendo— y con uno solo cada sonido cortaría
al anterior. Ocho es más de los que coinciden nunca y no cuesta nada cuando están
parados.

### El paso que no es un metrónomo

```gdscript
const WANDER = 0.06
```

Las mismas veinte milésimas de onda, dos veces por segundo, durante una hora, dejan
de ser un sonido y se convierten en un **tic**. Un 6% de variación de tono arriba o
abajo no se oye como un cambio de tono y basta para que el oído no se enganche.

Solo lo llevan los pasos, que son los que suenan cientos de veces.

<<<scripts/sound.gd>>>

## Quién dispara cada uno

Lo de siempre: el sitio que ya lo sabía.

| Sonido | Dónde |
| --- | --- |
| El gesto (talar, picar, coger, sembrar) | `_on_gather_requested`, tras el `await` |
| `lanzar` y `pica` | `_cast`, al echar el sedal y al tirón |
| `hoguera`, `craftear`, `construir` | Donde se paga cada cosa |
| `negar` | Las cinco funciones `deny_` del HUD |
| `pensar` | `thought.gd`, junto al respiro |
| Los pasos | `main.gd`, cuando el jugador dice que ha pisado |

### El gesto, no la herramienta

```gdscript
const ACTION_SOUNDS := {
	Player.SWING: &"golpe",
	Player.CHOP: &"talar",
	Player.MINE: &"picar",
	...
}
```

Una tabla sobre `Player.ACTIONS` y no un `if` sobre la herramienta, porque el ruido
es **del gesto**: talar con hacha y aporrear un tronco con los puños son el mismo
trabajo y dos ruidos distintos, y quien ya distingue esos dos es el gesto.

### Los pasos: quién sabe qué

El jugador sabe **cuándo** cae un pie —es él quien lleva el ciclo de andar— y no
sabe nada de sobre qué cae. Así que emite y ya:

```gdscript
		if step != _last_step and step in FOOTFALLS:
			stepped.emit()
```

Comparando con el fotograma anterior, no solo mirando cuál es: un cavernícola
cansado anda despacio, y sin esa comparación el mismo fotograma dispararía el paso
varias veces seguidas.

Y qué suena lo decide `main.gd`, que sí sabe en qué zona estás, leyéndolo de la
columna `step` de `World.ZONES`. Quinta vez que una zona nueva trae algo gratis por
ser una fila.

### Dos nodos que reciben el sonido en la mano

`hud.gd` y `thought.gd` necesitan hacer ruido y son **hermanos** del nodo que lo
hace. Un nodo que se va a buscar a un primo por el padre es justo el acoplamiento
que este proyecto evita, así que `main.gd` se lo pasa:

```gdscript
	_hud.use_sound(_sound)
	_thought.use_sound(_sound)
```

Lo guardan y comprueban que no es nulo antes de usarlo. Merece la pena por lo que
centraliza: las cinco negativas del juego ya pasaban todas por las funciones
`deny_` del HUD, así que el ruido de «no» se pone **una vez** en vez de en los ocho
sitios que las llaman.

## Compruébalo

Pulsa F5. Con auriculares, que la mitad de esto está a −18 dB.

1. Anda: se oyen los pasos, y cambian de superficie al cruzar el vado a la arena y
   al llegar a la cantera.
2. Anda un rato largo por lo mismo y escucha si se convierte en un tic. No debería:
   eso es `WANDER`.
3. Talar a puñetazos y talar con hacha suenan distinto.
4. Pulsa `R` lejos del fuego: suena el «no» seco a la vez que parpadea la barra.
5. La primera vez que entras en una zona nueva: la flauta corta justo cuando el
   mundo se frena.
6. Craftea algo con el taller abierto: se oye **con el juego pausado**, que es para
   lo que está el `process_mode`.

Si algo suena tarde, el clip tiene silencio al principio y el recorte no lo cogió:
baja `SILENCE` y vuelve a importarlo.

## Ficheros al terminar

<<<tools/import_audio.py>>>

<<<scripts/sound.gd>>>

<<<scripts/world.gd>>>

<<<@player_v2.gd as scripts/player.gd>>>

<<<scripts/hud.gd>>>

<<<@thought_v4.gd as scripts/thought.gd>>>

<<<@main_v7.gd as scripts/main.gd>>>

<<<scenes/main.tscn>>>

## Y ahora qué

Ya está: un mundo con sitios, un maestro por dentro, un día que se cierra junto al
fuego, un campo que devuelve más de lo que metiste, un mapa pintado y algo que oír.
Lo que le falta ahora ya no es una pieza, es contenido — más props por zona, más
recetas, algo que hacer con el pescado.
