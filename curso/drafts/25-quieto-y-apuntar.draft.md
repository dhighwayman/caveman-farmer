# 25. Quedarse quieto, apuntar a la cosa, y llenar la pantalla

Tres cosas pequeñas que se notan mucho, y las tres son de las que solo aparecen
cuando el juego ya está terminado y lo miras un rato.

- Parado, el cavernícola se quedaba **a medio paso**.
- El recuadro señalaba **la casilla** en vez de la cosa con la que vas a
  interactuar.
- Y a pantalla completa, en algunas pantallas, el juego salía **rodeado de negro**.

## Quieto no es el fotograma cero

```gdscript
		_walk.frame = _row * _walk.hframes
```

Al soltar las teclas se mostraba el primer fotograma de la fila, que en un ciclo
de andar es el de **contacto**: una pierna adelante, el talón clavado, los brazos
cruzados. O sea la postura más dinámica de las ocho, congelada. Un personaje
parado así no parece parado, parece pausado.

La postura buena es el **paso de apoyo**, donde las piernas se juntan. Y no está
en el mismo sitio en las tres filas:

```gdscript
const STANDING := [2, 0, 2]
```

Las tres direcciones se encargaron con la misma descripción del ciclo y el
generador puso el paso de apoyo donde le pareció. Eso **no se elige a ojo**: se
mide. Para cada fotograma, cuánto se separan los pies en las seis filas de abajo:

```
lado     [17, 16, 12, 17, 17, 14, 12, 13]   -> mas juntos: 2
frente   [12, 17, 16, 12, 13, 15, 17, 13]   -> mas juntos: 0
espalda  [12, 12, 11, 12, 12, 12, 12, 13]   -> mas juntos: 2
```

Un `[2, 0, 2]` que sale de tres columnas de números es un `[2, 0, 2]` que no hay
que volver a discutir.

## Apuntar a la cosa, no al suelo

El recuadro de la lección 4 dibuja la casilla que pisas. Es **honesto** —la
casilla activa es literalmente la que tienes debajo— y contesta la pregunta que
no tienes. Ya sabes dónde tienes los pies. Lo que quieres saber es si `E` va a
tirar ese árbol o no va a hacer nada, y el recuadro se ve igual en los dos casos.

Así que ahora se enciende **la cosa**, y el recuadro queda para el único caso en
que la casilla *sí* es el objetivo: sembrarla.

```gdscript
func _aim(cell: Vector2i) -> void:
	var aim: Node2D = null
	var crop: Crop = _crops.get(cell)
	var prop: Harvestable = _props.get(cell)
	if crop and crop.ripe():
		aim = crop
	elif prop and prop.workable():
		aim = prop
	...
	_highlight.visible = _lit == null
```

Fíjate en que el orden es **el mismo** que resuelve `_on_gather_requested`: la
planta madura antes que el recurso. No es casualidad y no puede ser otro — si los
dos órdenes discreparan, el resaltado estaría mintiendo sobre lo que hace la
tecla.

Y `_lit` se guarda porque algo que se enciende hay que apagarlo, y el único que
sabe qué encendió es quien lo encendió.

### El contorno que no se pudo hacer

La primera versión trazaba una **silueta**: dibujar el sprite otra vez, un píxel
hacia cada lado, en un color plano, por detrás del de verdad. Deja un borde de un
píxel asomando y es lo que hace cualquier juego.

Y no funciona aquí, por una razón de motor que merece la pena saberse:
**`modulate` multiplica**. Una copia desplazada de un tronco oscuro teñida de
amarillo pálido sigue siendo un tronco oscuro, así que el «halo» era un borde
oscuro contra el contorno oscuro del propio árbol: invisible.

Para una silueta plana hacen falta o un shader o una segunda copia aplanada de
cada hoja de sprites, y ninguna de las dos merece la pena: este juego no tiene
shaders, y hay algo que `modulate` sí hace bien, que es **aclarar**.

### Entonces, un tinte que late

```gdscript
const LIT := Color(1.55, 1.45, 1.10)
const LIT_LOW := Color(1.12, 1.08, 0.96)
```

Cálido y no blanco: el blanco le quita el color a un sprite de este tamaño, y lo
que hay que decir es «este», no «este, desvaído».

Y **late**, que es lo que lo hace encontrable. Un tinte fijo sobre un árbol en un
bosque lleno de árboles es un árbol que está ligeramente del color equivocado.
Con un latido es lo único de la pantalla que se mueve, que es el mismo
razonamiento de los círculos del agua y de la cruz del mapa: a este tamaño **el
movimiento se encuentra antes que el color**.

El latido es un tween en bucle, no un `_process`, y se mata al apagar:

```gdscript
	_pulse = create_tween().set_loops()
	_pulse.tween_property(_sprite, "modulate", LIT_LOW, PULSE)
	_pulse.tween_property(_sprite, "modulate", LIT, PULSE)
```

<<<@highlight_v1.gd as scripts/highlight.gd>>>

<<<scripts/harvestable.gd>>>

## El negro de los bordes

Esta tiene dos ajustes, y el orden en que la cuento es el orden en que me equivoqué,
porque el error es más instructivo que el arreglo.

```
window/size/viewport_width=960
window/stretch/scale_mode="integer"
window/stretch/aspect="keep"
```

Dos cosas distintas, y confundirlas es lo que me costó dos intentos:

- **`aspect`** decide de qué **tamaño** es el viewport lógico.
- **`scale_mode`** decide por qué **factor** se multiplica para llenar la ventana.

### Primer intento: el tamaño

Con `aspect="keep"`, el viewport se queda clavado en 960x540 y se centra. En una
pantalla de otra proporción, lo que sobra a los lados es negro. El arreglo de eso
es una línea:

```
window/stretch/aspect="expand"
```

Con `expand`, **el viewport crece** hasta la proporción de la ventana. En un panel
de 1800x1169 lógicos pasa de 960x540 a 960x602, y el hueco que sobraba se rellena
con mundo en vez de con negro.

Y ahí canté victoria, porque hice la cuenta y me salió que no quedaban barras. La
cuenta estaba bien. Lo que estaba mal es que era una cuenta.

### Seguía habiendo negro

```
window     3600 x 2260
viewport      960 x 602
```

3600 / 960 = **3.75**. Y `scale_mode="integer"` significa que el juego solo se
amplía por números **enteros** — que es lo que mantiene los píxeles cuadrados —,
así que 3.75 se redondea hacia abajo a **3**. El juego se dibuja a 2880x1806 en
medio de una ventana de 3600x2260:

| | |
| --- | --- |
| Textura que Godot dibuja | 2880 x 1806 |
| Ventana | 3600 x 2260 |
| Borde negro por lado | 360 y 227 píxeles |
| En negro | **36.1%** |

`expand` arregló el tamaño del viewport y no podía hacer nada con el factor. Son
los dos ajustes, y hacían falta los dos.

### Cómo se mide esto, que es la lección de verdad

Todo lo de arriba sale de **un** número, y no es ninguno de los que imprimen los
ajustes:

```gdscript
	var shot := root.get_texture().get_image().get_size()
```

El tamaño de la textura que Godot **de verdad ha dibujado**. `content_scale_size`
dice 960x540, `content_scale_factor` dice 1.0 y `root.size` dice el tamaño de la
ventana: los tres son ciertos y ninguno contesta la pregunta. Yo estuve dividiendo
esos tres entre sí y deduciendo que no había barras, mientras la captura de
pantalla que tenía delante medía 2880x1806 y me lo estaba diciendo.

Cuando algo se ve mal y los ajustes dicen que está bien, **mide la salida, no la
entrada**.

### El arreglo

```
window/stretch/scale_mode="fractional"
```

0% de negro. Y lo que cuesta es menos de lo que parece: a 3.75, unos trazos miden
cuatro píxeles de pantalla y otros tres, así que la rejilla de píxeles deja de ser
perfectamente regular. Con el filtro en **nearest** no hay ningún desenfoque —los
bordes siguen duros—, y a 300 dpi la irregularidad no se ve.

Lo importante es que **no cuesta nada donde `integer` ya funcionaba**: en un
monitor de 1920x1080 el factor es 2 exacto, y un factor entero es entero con los
dos ajustes. `fractional` solo cambia algo justo donde `integer` estaba dejando un
tercio de la pantalla en negro.

Y de paso desaparecen estas dos líneas de la lección 1:

```
window/size/window_width_override=1920
window/size/window_height_override=1080
```

Eran una comodidad para desarrollar —una ventana a 2x—, y 1920x1080 es más grande
que muchos paneles de portátil. Una ventana mayor que la pantalla en la que se
abre es una ventana que el sistema tiene que encajar. No era la causa del negro
(lo comprobé, y no lo era), pero es una trampa esperando a alguien.

### Por qué esto no rompió la interfaz

Aquí está lo bonito, y es gratis: **no hubo que tocar ni un nodo de la interfaz**.

Los contadores están anclados a una esquina. El reloj a otra. Los botones a las
dos de abajo. La burbuja, la tarjeta de lección y el mapa se centran sobre `size`
dentro de su `_draw`. Y `ground.gd` calcula cada fotograma qué rectángulo de
casillas ve la cámara en vez de dar por hecho que son treinta por diecisiete.

Nada de eso se hizo pensando en esto. Salió de dibujar la interfaz en vez de
maquetarla a un tamaño fijo, y de que el suelo tuviera que ser dinámico para que
un mundo de 280x280 fuera posible. Un juego con el HUD colocado a mano en
coordenadas de 960x540 habría necesitado rehacerlo entero.

Lo que **sí** cambia es que el área de mundo visible depende de la pantalla: en un
portátil alto se ve un poco más de campo. Para este juego da igual. Si prefirieras
que todo el mundo viera exactamente lo mismo, deja `aspect="keep"` y acepta las
barras — pero entonces son barras que has elegido, no barras que te han salido.

## Compruébalo

Pulsa F5.

1. Anda y suelta las teclas: se queda **de pie**, con las piernas juntas, no a
   medio paso. Y respira.
2. Ponte encima de un árbol: el árbol se enciende y late, y **el recuadro
   desaparece**.
3. Sal de él: el árbol vuelve a su color.
4. Ponte en hierba pelada de la llanada: vuelve el recuadro, porque ahí la casilla
   *es* lo que vas a cambiar.
5. Espera a que madure algo que hayas sembrado: se enciende la planta, no la
   casilla.
6. Pantalla completa: sin barras negras. Si las ves, comprueba **los dos**
   ajustes: `aspect` en `expand` y `scale_mode` en `fractional`. Y no te fíes de
   los ajustes, mide `root.get_texture().get_image().get_size()` contra
   `DisplayServer.window_get_size()`.

## Ficheros al terminar

<<<@highlight_v1.gd as scripts/highlight.gd>>>

<<<scripts/harvestable.gd>>>

<<<scripts/crop.gd>>>

<<<scripts/player.gd>>>

<<<scripts/main.gd>>>

## Y ahora qué

Se acabaron las piezas. Lo que le falta al juego a partir de aquí es contenido:
más props por zona, más recetas, algo que hacer con el pescado y con el grano.
Y todo eso son filas en tablas que ya existen.
