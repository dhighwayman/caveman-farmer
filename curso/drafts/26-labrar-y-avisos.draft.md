# 26. Labrar y sembrar, semillas en la barra, y avisos que no interrumpen

Esta lección no añade nada al juego. Quita.

Son cuatro cambios y los cuatro salen de jugar un rato y anotar lo que molesta,
que es la única forma de encontrarlos:

- Sembrar era **una acción** que hacía dos trabajos.
- Elegir la semilla estaba **en el taller**, tres teclas dentro de una pantalla
  que pausa el juego.
- El recuadro de la casilla estaba **siempre**.
- Y las pistas, al empezar, llegaban **todas a la vez**.

## Labrar no es sembrar

Hasta ahora `Espacio` abría la tierra y metía la semilla de una vez, con la azada
en la mano. Funciona, y es mentira sobre el trabajo que estás haciendo.

Un campo se abre **una vez** y se siembra **todas las temporadas**. Metiéndolo
todo en una acción, cada semilla que ponías en tierra que ya habías cavado te
cobraba la cavada otra vez. Así que se parte en dos, y el precio se parte con
ellas:

```gdscript
const TILL_ENERGY := 3
const PLANT_ENERGY := 1
```

Tres contra uno, porque el trabajo de un campo es la azada; la semilla es un
gesto de la mano. Y el surco **sobrevive a la cosecha**:

```gdscript
var _tilled := {}
```

Un diccionario más de los que solo guardan lo que existe. Cosechar borra la
planta y deja la casilla ahí dentro, así que la siguiente semilla entra directa.
Eso es lo que hace que un campo sea un campo y no un sitio donde cavas cada
mañana.

### Labrar no necesitó tecla

Esto es lo bonito del cambio, y no es casualidad: es la regla de la lección 12
cobrándose otra factura. Sin nada que trabajar debajo, **lo que llevas en las
manos decide qué hace la `E`**.

```gdscript
		if _held == Toolkit.FIRE:
			_light_fire(cell)
		elif _held == Toolkit.ROD and _water_near(cell):
			_cast(cell)
		elif _held == Toolkit.HOE:
			_till(cell)
		return
```

La caña echa el sedal, la hoguera se queda en el suelo, la azada abre el surco.
Una acción nueva, una línea, ninguna tecla, ningún gesto nuevo y ninguna fila
nueva en la tabla de instrucciones más allá de la suya.

## Las semillas, en la barra

«No sé muy bien cómo se eligen las semillas» es una frase que mata un diseño, y
tenía razón: se elegían en el taller, que es una pantalla que pausa el juego. Eso
es un **ajuste**, y de qué grano sale la próxima semilla no es un ajuste, es una
decisión que tomas de pie en el campo.

Así que van a la barra rápida, que es donde están las decisiones que se toman de
pie. Cinco herramientas del `1` al `5`, cuatro cultivos del `6` al `9`.

```gdscript
const TOOL := 0
const SEED := 1
const SEED_KEY := 6
```

Y aquí viene lo que merece la pena entender: **es el mismo widget**. `ToolSlot`
gana una variable `holds` y lee una tabla o la otra. No dos huecos parecidos: uno.
Porque el sentido de meter la semilla en la barra rápida es que elegir qué sembrar
se parezca *exactamente* a elegir qué blandir, y dos widgets se separarían — y lo
primero que se separaría es justo lo que importa.

Lo mismo con la fila:

```gdscript
@export var holds := ToolSlot.TOOL
...
	for kind in (Crop.KINDS if holds == ToolSlot.SEED else Toolkit.KINDS):
```

`ToolRow` se usa ya tres veces sin cambiarle una línea: las cinco herramientas de
la barra, las cuatro semillas al lado, y la mitad del taller.

### Cuatro montoncitos de grano

Un hueco de semilla no puede llevar el dibujo de la planta. Eso ya lo sabíamos de
la lección 19: los cuatro cultivos metidos en una caja de 22 píxeles son cuatro
manchas verdes. Por eso el HUD pone el **nombre** en una esquina.

Pero el nombre no vale para cuatro huecos a la vez. Lo que sí se distingue a ese
tamaño es el **color**, así que el grano se dibuja, y su color es una columna más
de `Crop.KINDS`:

```gdscript
	TRIGO: {"name": "Trigo", "grows": 6.0, "gives": 3,
		"tint": Color(0.90, 0.74, 0.34)},
```

Una columna y no una paleta en `tool_slot.gd`, por la misma razón que `chart` está
en `World.ZONES`: un cultivo que añadas es una fila, y un cultivo sin color es un
hueco que no distingues del de al lado.

Tres granos y no uno, colocados a mano y no en línea, que es exactamente lo que
aprendieron las piedras de la hoguera en la lección 17: uno solo parece un fallo y
tres descolocados parecen un puñado.

Y debajo, un **número** en vez de la barra de desgaste:

```gdscript
	if holds == SEED:
		...
		draw_string(font, Vector2(0.0, box.end.y + font.get_ascent(font_size) - 1.0),
			str(_uses), HORIZONTAL_ALIGNMENT_CENTER, WIDTH, font_size,
			FRAME_HELD if _held else KEY)
		return
```

No es una decisión de estilo. La vida de una herramienta es una fracción de un
total conocido, y eso lo dice una barra de un vistazo. Un puñado de grano **no
tiene máximo**, así que una barra tendría que inventarse uno.

Fíjate también en `FOOT_HEIGHT`: la banda de debajo de la caja mide para un dígito
y no para la barra que casi siempre lleva, porque nueve huecos que no se pusieran
de acuerdo en su altura harían escalones a lo largo de la pantalla.

<<<scripts/crop.gd>>>

<<<scripts/tool_slot.gd>>>

<<<scripts/tool_row.gd>>>

En `scenes/hud.tscn`, el `Hotbar` pasa a llevar un `HBoxContainer` llamado `Bar`
con las dos filas dentro, separadas 10 píxeles para que se lean como dos grupos:

- `Bar/Slots` — `tool_row.gd`, tal cual estaba.
- `Bar/Seeds` — `tool_row.gd` otra vez, con `Holds` a `1`.

Y en el Input Map, cuatro entradas nuevas.

| Acción | Tecla |
| --- | --- |
| `slot_6` | `6` |
| `slot_7` | `7` |
| `slot_8` | `8` |
| `slot_9` | `9` |

## Fuera el recuadro

El recuadro de la casilla activa lleva en el juego desde la lección 4. En la 25 se
quedó solo para un caso, el de la tierra que vas a sembrar. Ahora se va del todo, y
`scripts/highlight.gd` se **borra**.

El argumento es el mismo de la 25, llevado hasta el final. Estaba en pantalla todo
el rato que andabas, y algo que está siempre no es información: es mobiliario. Y lo
que decía, ya lo sabías, porque estaba dibujado alrededor de tus propios pies. Lo
que sí es información es el objeto que se enciende — y **el silencio cuando no hay
nada que hacer es la señal más fuerte de las dos**.

Borra el nodo `Highlight` de `main.tscn` y el fichero.

## Y las pistas, escalonadas

Esta es la que más vueltas tiene, porque «agobia al principio» no se arregla con
un número.

### Primero: los sitios no son reglas

Había trece zonas, y cada una **paraba el mundo** para decir cómo se llamaba.

Eso es confundir tres cosas distintas que el juego tiene que decir:

| Qué es | Cómo llega | Si te lo pierdes |
| --- | --- | --- |
| Una **regla** — qué tecla tala | Tarjeta: el árbol se para y espera su tecla | No sabes jugar |
| Algo que **nota** | Burbuja, con su respiro de cámara lenta | Nada |
| **Dónde estás** | Cartel que se va solo | Nada: el sitio sigue ahí |

Así que aparece `notice.gd`, el tercero, y es el más barato de todos: sin respiro,
sin cámara lenta, sin tecla, sin cola. Entra por arriba, se queda lo que se tarda
en leerlo, y se va.

Dos líneas, y pesan distinto. El **nombre** es lo que venías a ver y se lee de un
golpe. La **frase** de debajo es para qué sirve el sitio, y solo sale **la primera
vez**, porque después ya lo sabes.

```gdscript
func _arrive(zone: int) -> void:
	_jukebox.play(World.ZONES[zone]["music"])
	var line := ""
	if not _seen.has(zone):
		_seen[zone] = true
		line = World.ZONES[zone]["note"]
```

La columna `thought` de `World.ZONES` se llama ahora `note`, y ya **no empieza por
el nombre de la zona** — el cartel lo dibuja encima como título, así que una frase
que volviera a nombrar el sitio lo diría dos veces.

Con eso, `think` se queda más simple de lo que estaba: ya no le pasa nadie texto
de fuera, así que todas las filas salen de `HINTS` y la función se lee de un
tirón.

### Segundo: solo lo que puedes hacer *ahora*

Todos los disparadores hacen ya la misma pregunta, y conviene decirla en voz
alta: **¿puede hacer esto ahora mismo?** No «está cerca». No «existe».

Dos cambios, y los dos son además más correctos:

```gdscript
	var prop: Harvestable = _props.get(cell)
	if prop and prop.workable() and _notice_prop(prop.kind):
		return
```

La pista del recurso mira **la casilla que pisa**, no las nueve de alrededor. Que
es lo que debió mirar siempre: la casilla activa es la de los pies, así que un
árbol a dos pasos es un árbol al que la `E` no llega. Mirando las nueve, te
explicaba cosas por las que estabas *pasando*.

Y la del campo espera a que tengas grano:

```gdscript
func _notice_field(cell: Vector2i) -> bool:
	if _seeds.is_empty() or not _sowable(cell):
		return false
	if _tilled.has(cell):
		return _thought.think(&"sembrar")
	if not _tools.has(Toolkit.HOE):
		return _thought.think(&"azada")
	return _thought.think(&"labrar")
```

«Aquí se puede labrar» saltaba en cuanto pisabas la llanada, que son los primeros
diez segundos de la partida, antes de que exista una semilla en el mundo, sobre un
trabajo que no puedes empezar y que habría que volver a explicarte más tarde.
Ahora los arbustos te dan el grano primero, y **el grano es lo que hace que la
tierra merezca mención**.

Lo mismo con el refugio, que espera a que el taller sea una idea que ya ha tenido:
poder pagar un suelo llega pronto, y «aquí podrías levantar un refugio» dicho
antes de su primera herramienta es un menú que no tiene razón para abrir.

### Y tercero: racionadas

Todo lo anterior seguía sin bastar, y la razón es que al principio **todo es
nuevo**. Das cuatro pasos y cuatro cosas distintas son verdad por primera vez a la
vez. Cada tarjeta es razonable y la secuencia es un muro.

```gdscript
const APART := 20.0
```

Una lección que llegue a menos de veinte segundos de la anterior no se encola: se
**rechaza**.

Y ahí está el truco, que es lo único de esta sección que no es obvio. Rechazar no
es retrasar. No se marca como dicha, así que **se vuelve a ofrecer** la próxima vez
que el momento llegue — y el momento vuelve, porque `_notice` corre cada vez que
cambias de casilla. Una cola entregaría el mismo muro unos segundos después. No hay
ninguna prisa: estás de pie en la llanada y el árbol no se va a ninguna parte.

```gdscript
	if not String(hint["press"]).is_empty() and not ready():
		return false
```

Solo las lecciones. Los pensamientos de la burbuja no se racionan nunca, porque
perderse uno no cuesta nada. Y el reloj es de segundos reales, de `Time`, porque
una tarjeta pausa el árbol: si contara tiempo de juego, quitarte dos tarjetas
seguidas no costaría tiempo ninguno.

## Y el ruido

`pensar` estaba a -13 dB, al lado del hacha. O sea que tener una idea sonaba casi
como talar un árbol, y a diferencia del hacha llega sin que lo pidas, que es lo que
lo hacía sobresaltar más que sonar fuerte.

```gdscript
	&"pensar": {"clip": preload("res://assets/audio/sfx/pensar.wav"), "db": -21.0},
```

A -21 se mete **por debajo de los pasos**. Es el único sonido de la tabla que no es
una cosa pasando en el mundo: los demás son una mano dando en algo, y ese es el
juego hablando. Un sonido que hace la interfaz tiene que ser más callado que el
mundo que interrumpe.

## Compruébalo

Pulsa F5. Lo importante de esta lección es lo que **no** pasa.

1. Al despertar: un cartel que dice `La llanada` y su frase, y se va solo. Sin
   pausa, sin cámara lenta y sin tarjeta.
2. Anda un rato por la llanada sin pisar nada: **ninguna pista**. Antes te caían
   tres en el primer minuto.
3. Ponte encima de un árbol: ahí sí, la tarjeta de talar. Pásate por al lado sin
   pisarlo: nada.
4. Talar a mano y luego pisar otro árbol dentro de veinte segundos: la tarjeta del
   hacha **no** sale todavía. Sigue andando y vuelve a pisar uno: ahora sí.
5. Pela arbustos hasta que salga grano. Los huecos 6 a 9 se llenan, cada cultivo de
   su color, con su número debajo.
6. Pulsa `8` sin lentejas: suena la negativa. Con lentejas: se enciende el hueco.
7. Ponte en hierba pelada con la azada en la mano y pulsa `E`: surco. Pulsa
   `Espacio`: semilla.
8. Cosecha esa planta y pulsa `Espacio` otra vez **sin volver a labrar**: entra
   directa. El surco sigue ahí.
9. Y el recuadro blanco bajo tus pies no está en ninguna parte.

## Ficheros al terminar

<<<scripts/notice.gd>>>

<<<scripts/bubble.gd>>>

<<<scripts/thought.gd>>>

<<<scripts/sound.gd>>>

<<<scripts/hud.gd>>>

<<<scripts/world.gd>>>

<<<scripts/instructions.gd>>>

<<<scenes/hud.tscn>>>

<<<scenes/main.tscn>>>

<<<scripts/main.gd>>>

## Y ahora qué

Ahora sí se acabaron las piezas. Y fíjate en lo que ha costado esta lección: un
fichero nuevo de cien líneas, una variable en un widget, cuatro filas en el mapa de
entrada, un número de decibelios y un fichero borrado. Todo lo demás era mover
condiciones de sitio.

Eso pasa porque el juego estaba hecho de tablas y de funciones que preguntan. Un
juego con el tutorial repartido en `if`s por todas partes no habría podido
racionarlo, y uno con la barra rápida maquetada a mano no habría podido meterle
cuatro huecos más.
