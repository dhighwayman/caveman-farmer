# 17. La hoguera, el descanso y la espera

Dormir era gratis. Pulsabas `R` en cualquier parte, la pantalla parpadeaba y
amanecías. Esta lección le pone un precio y un sitio:

- Una **hoguera** que se fabrica en el taller, se lleva en la mano y se deja
  encendida en el suelo con `E`.
- **Sin hoguera al lado no se duerme.** Con hoguera recuperas el 60%; con hoguera
  **y un techo** encima, el día entero.
- Y las dos acciones que eran un golpe y no lo son: **sentarse a dormir** y
  **esperar a que pique**. Cuatro fotogramas a diez por segundo están bien para un
  hachazo; para el sueño y para la espera hacen falta otra velocidad y otra hoja.

## Por qué la hoguera

El refugio de la lección 13 daba dos cosas a la vez: un techo y la única manera de
dormir bien. Con un mundo cincuenta veces más grande eso se rompe: la cantera está
a cuatro minutos de andar de tu casa, y si dormir solo se puede hacer en casa,
media mañana se va en el camino de vuelta.

La hoguera parte eso en dos. **Dormir** necesita fuego, que es barato y se lleva
puesto, así que puedes acampar en la ciénaga. **Dormir bien** necesita un techo
sobre el fuego, que sigue estando en un solo sitio. La casa no pierde su razón de
ser: pasa de ser un requisito a ser una mejora, y de paso el mundo grande se puede
recorrer.

## Se pone con la tecla que ya había

La hoguera ya era una fila en `Toolkit.KINDS` desde la lección 12, con el hueco
`1` de la barra rápida y un icono, y sin nada que hacer. Ahora hace esto:

```gdscript
	FIRE: {"name": "Hoguera", "costs": {&"wood": 3, &"herb": 1},
		"uses": 1, "helps": Harvestable.GONE, "acts": Player.PLANT,
		"icon": preload("res://assets/ui/icon_fire.png")},
```

Tres columnas dicen todo lo que hace falta. `uses` vale **1**, porque su único
«trabajo» es que la dejes en el suelo: al hacerlo se gasta y desaparece de tus
manos. Y `acts` es `Player.PLANT`, la misma cuclilla con la que hundes una
semilla, porque es exactamente el gesto.

Y no lleva tecla nueva. Con la hoguera en la mano, `E` la planta:

```gdscript
	if not prop or not prop.workable():
		if _held == Toolkit.FIRE:
			_light_fire(cell)
		elif _held == Toolkit.ROD and _water_near(cell):
			_cast(cell)
		return
```

Es el mismo truco que ya hacía la caña en la lección 14: **lo que llevas en las
manos decide lo que significa esa tecla**. Por eso ni pescar ni encender fuego han
necesitado una tecla propia, y la tabla de teclas del menú puede listar `E` tres
veces sin mentir.

## La hoguera, dibujada

Crea `scripts/campfire.gd`. Dibujada, y por la misma razón que los círculos de los
peces: **un fuego no es una forma, es un movimiento**. Un sprite de cuatro
fotogramas de llama hace un bucle, y un bucle cuyo periodo se ve deja de parecer
fuego. Tres lenguas, cada una respirando a un ritmo distinto, no se vuelven a
juntar nunca:

```gdscript
const BEAT := [3.1, 4.3, 5.7]
```

Lo que **sí** son formas son las piedras del hogar y los dos leños cruzados, y van
dibujadas como formas. Son lo que dice *dónde está* el fuego cuando las llamas
están bajas. El orden importa: el resplandor primero (debajo de todo, para que las
llamas se asienten en él), luego los leños, las brasas, las lenguas y **al final
las piedras**, que tapan la base de las llamas y es lo que hace que el fuego se lea
como ardiendo *dentro* del corro y no encima.

Un detalle de motor: `process_mode = Node.PROCESS_MODE_ALWAYS`. El taller pausa el
árbol, y un fuego congelado detrás de un menú parece un error.

### Tres cosas que hubo que desaprender

La primera hoguera parecía un broche prendido en la hierba, y las tres razones
sirven para cualquier cosa que dibujes en este juego.

**Un disco de alfa constante tiene borde.** El resplandor era un `draw_circle` con
un 13% de opacidad, y sobre hierba plana se le veía el canto: un círculo amarillo
recortado. Ahora son seis círculos concéntricos cuya opacidad cae al cuadrado
hacia fuera, y así no hay ningún borde que ver. A esa opacidad el bandeado no se
nota y cuesta lo mismo.

**Seis piedras iguales en una elipse perfecta son un collar.** Un hombre no coloca
piedras cada 72 grados ni las elige todas del mismo tamaño. Son una tabla corta de
piedras deliberadamente desiguales, cada una con una línea clara arriba y una
oscura abajo — que es todo lo que hace falta para redondear un rectángulo de cuatro
píxeles.

**Y las de detrás iban dibujadas encima del fuego.** Esta es la que más se notaba
sin saber por qué. El corro se parte por la mitad: las piedras cuya `y` queda por
encima del centro se dibujan **antes** que las llamas y el resto **después**. Eso
es lo único que convierte un adorno en un hogar con algo ardiendo dentro.

Y una cuarta, de las llamas: una lengua que acaba en punta es un pincho, y tres
pinchos son una corona. Dejando dos píxeles de ancho arriba se redondea, que a este
tamaño es todo lo que «redondeado» puede significar.

Y una cosa que es regla de juego y no de dibujo: la hoguera aguanta **tres
noches**. Una hoguera eterna es una dirección postal; tres noches es un campamento
— suficiente para desescombrar una esquina del mapa y volver, no suficiente para
olvidar que la pusiste.

<<<scripts/campfire.gd>>>

## Las acciones que no son golpes

`Player.ACTIONS` tenía dos columnas: en qué hoja se dibuja la fila y cuál es. Le
faltaban cuatro para poder hacer algo que no fuera pegar.

| Columna | Qué dice |
| --- | --- |
| `sheet` | Cuál de las **tres** hojas |
| `row` | Qué fila de ella |
| `fps` | A qué velocidad se reproduce |
| `loops` | Cuántas veces se repite la fila |
| `holds` | Cuánto se queda quieto el último fotograma después |
| `lands` | Qué fotograma es el que cuenta |
| `then` | En qué acción desemboca al acabar |

Las seis acciones de antes llevan `fps` 10, `loops` 1, `holds` ninguno, `lands` 2
y `then` ninguna, que es lo que ya hacían. Las dos nuevas usan el resto:

```gdscript
	REST: {"sheet": LONG, "row": 0, "fps": 3.5, "loops": 1, "holds": 6,
		"lands": ACTION_FRAMES, "then": -1},
	WAIT: {"sheet": LONG, "row": 1, "fps": 5.0, "loops": 3, "holds": NO_HOLD,
		"lands": ACTION_FRAMES, "then": -1},
```

### Una fila que es un ciclo y una fila que es una historia

`loops` y `holds` son la misma idea de «que dure más» por dos caminos distintos, y
equivocarse de columna se ve a la primera. Aquí se hizo mal primero, así que vale
la pena contarlo:

La primera versión puso `loops: 3` a las dos filas. La de pescar quedó bien,
porque **es un ciclo**: sus cuatro fotogramas están dibujados para que el cuarto
lleve al primero, que es literalmente lo que pedía el prompt. La de dormir quedó
ridícula, porque **es una historia**: de pie, en cuclillas, sentado, dormido. Al
repetirla, el cavernícola se levantaba y se volvía a sentar tres veces seguidas.

Una fila así no se repite: se reproduce una vez y **se queda** en el último
fotograma, que es un hombre dormido. Eso es `holds`, y hay que acordarse de pinzar
el índice o la espera daría la vuelta al principio de la fila:

```gdscript
	_sheet.frame = int(step["row"]) * ACTION_FRAMES \
		+ mini(frame, playing - 1) % ACTION_FRAMES
```

Y `lands` valiendo `ACTION_FRAMES` significa «esto llega al final», que para
dormirse es literal: el momento que cuenta es cuando acaba la fila y empieza la
espera — se duerme, y **entonces** pasa la noche.

### La cadena

`then` es lo que convierte lanzar el sedal en lanzar el sedal *y esperar*:

```gdscript
	CAST: {"sheet": TOOL, "row": 2, "fps": 10.0, "loops": 1,
		"lands": ACTION_FRAMES, "then": WAIT},
```

Al terminar `CAST`, `_animate_action` no para: arranca `WAIT` y sigue. Para todo
lo demás sigue siendo **una sola acción**, porque de la cadena entera sale
exactamente un `action_hit`, y sale al final:

```gdscript
	if step["then"] == NONE and not _landed \
			and frame >= total - ACTION_FRAMES + int(step["lands"]):
		_landed = true
		action_hit.emit()
```

Solo el final de una cadena «llega». Un lanzamiento no es el momento en que se
pesca nada.

Y eso arregla, sin tocar `main.gd`, algo que chirriaba desde la lección 14: el pez
aparecía en el contador en el instante en que el sedal tocaba el agua. Ahora el
`await _player.action_hit` de `_cast` se resuelve cuando la caña da el tirón, tres
segundos después, con la línea en el agua entre medias.

<<<@player_v1.gd as scripts/player.gd>>>

### Respirar quieto

Mientras estamos en `player.gd`, lo más rígido de la pantalla no era ninguna de
las animaciones: era que al soltar la tecla el cavernícola **se queda congelado**.
La hoja de andar no tiene fotograma de reposo y no hace falta que lo tenga.

```gdscript
		_walk.position.y = roundf((sin(_breath_time * breath) - 1.0) * 0.5)
```

Un píxel arriba y abajo, y sale gratis. Un fotograma fijo se lee como un fallo; un
ciclo de andar corriente solo se lee como corriente.

Lo importante es el `roundf`: **un píxel entero o ninguno**. A esta escala medio
píxel no es un movimiento más pequeño, es un sprite borroso — que es exactamente la
razón por la que el proyecto está en escalado entero desde la lección 1.

### La tercera hoja

En `scenes/player.tscn`, con `Player` seleccionado, añade un hijo `Sprite2D`
llamado `ActLong` y ponlo **justo después** de `ActTool`:

| Propiedad | Valor |
| --- | --- |
| `Texture` | `assets/player_long.png` |
| `Hframes` | 4 |
| `Vframes` | **2** |
| `Offset` | `(0, -20)` |
| `Visible` | desmarcado |

Dos filas y no tres, porque son dos acciones. El `offset` es la mitad de la altura
de celda que imprime el importador — aquí la celda salió de 34x40, así que -20 — y
por eso cada hoja tiene el suyo en vez de compartir uno.

Y en el script, las tres hojas dejan de ser dos variables sueltas y pasan a ser un
array, para que `sheet` sea un índice:

```gdscript
@onready var _sheets: Array[Sprite2D] = [$Act, $ActTool, $ActLong]
```

<<<scenes/player.tscn>>>

## Dormir

`_on_rest_requested` es donde se juntan las tres cosas:

```gdscript
	var fire := _fire_near(_player_cell())
	if not fire:
		_hud.deny_energy()
		_thought.think(&"sin_hoguera")
		return
	if not _player.act(Player.REST):
		return
```

El fuego tiene que estar a **una casilla**: te tumbas a su lado o no te tumbas. Y
la negativa hace dos cosas, porque una tecla muerta y una negativa se ven igual:
la barra de energía parpadea, y el cavernícola dice qué le falta.

Después, el orden importa:

```gdscript
	await _player.action_hit
	fire.burn()
	await _hud.blink()
```

Se sienta, se acomoda y se duerme; **entonces** se va la pantalla. El corte de
antes llegaba un tercio de segundo después de la tecla, y eso se leía como una
teletransportación en vez de como quedarse dormido.

`fire.burn()` gasta una de las tres noches, y si era la última la hoguera se
apaga y se libera ella sola avisando con su señal `died`.

### El techo sigue valiendo para algo

```gdscript
	_energy = MAX_ENERGY if indoors else int(MAX_ENERGY * ROUGH_SLEEP)
```

`indoors` es «hay casa terminada y estás dentro de ella». Como el fuego hay que
tenerlo al lado, dormir entero quiere decir **la hoguera encendida dentro de la
choza**, que es exactamente la imagen que se buscaba. Y si duermes al raso, el
cavernícola lo dice una vez.

## Las cinco frases que faltaban

`HINTS` se completa con las de dormir, y cada una se dispara en el sitio que ya
sabía la respuesta:

| Frase | Dónde |
| --- | --- |
| `cansado` | `_spend`, la única función por la que sale energía |
| `hoguera_mano` | `_hold`, cuando coges la hoguera de la barra |
| `hoguera_puesta` | `_light_fire`, al plantarla |
| `sin_hoguera` | `_on_rest_requested`, en la negativa |
| `al_raso` | `_on_rest_requested`, al despertar sin techo |

La de `cansado` es la que pedía la lección: la primera vez que te quedas sin
fuerzas, y solo la primera, el cavernícola piensa en la hoguera. Y está en
`_spend` porque **el único sitio del juego por donde se va la energía es el único
que puede darse cuenta de que se ha acabado**.

## El arte nuevo

Una hoja de ocho fotogramas, `assets/player_long.png`: cuatro de sentarse hasta
quedarse dormido y cuatro de esperar con la caña, en bucle. El prompt está en el
apéndice. Se importa así:

```
python3 tools/import_art.py long art_src/long.png
```

La hoguera y el puente no llevan arte: se dibujan.

## Compruébalo

Pulsa F5.

1. Talar hasta quedarte sin fuerzas. En cuanto la barra se pone roja, el
   cavernícola piensa en la hoguera.
2. Pulsa `R` ahí mismo: no pasa nada, la barra parpadea y te dice por qué.
3. Abre el taller con `I` y hazte la hoguera (3 madera y 1 hierba). Entra sola en
   la mano.
4. Pulsa `E` en suelo despejado: se agacha, y al levantarse hay un fuego
   encendido, con sus piedras y sus tres llamas moviéndose cada una a su ritmo.
   La ranura `1` se queda vacía.
5. Pulsa `R` a su lado: se sienta, se acurruca, se duerme **una vez** — no tres —
   y se queda dormido un momento antes de que se vaya la pantalla. Amaneces con el
   60%.
6. Repítelo tres noches: a la tercera la hoguera se apaga y desaparece.
7. Levanta la casa, pon una hoguera dentro y duerme: amaneces al 100%.
8. Con la caña en la orilla, pulsa `E` donde burbujea: lanza, se queda quieto con
   el sedal en el agua un rato, y el pez aparece al final.
9. Suelta las teclas y míralo parado: respira.

## Ficheros al terminar

<<<scripts/campfire.gd>>>

<<<scripts/toolkit.gd>>>

<<<@player_v1.gd as scripts/player.gd>>>

<<<@thought_v2.gd as scripts/thought.gd>>>

<<<@instructions_v1.gd as scripts/instructions.gd>>>

<<<@main_v3.gd as scripts/main.gd>>>

<<<scenes/player.tscn>>>

## Y ahora qué

El juego tiene un mundo con sitios, un maestro que va por dentro y un día que se
cierra junto al fuego. Lo siguiente que pide, si sigues, es que las zonas tengan
cosas propias que recoger: juncos en la marisma, pedernal en la cantera, hongos en
la ciénaga. Y eso, con `Harvestable.KINDS` y la columna `finds` de cada zona, es
una fila en dos tablas.
