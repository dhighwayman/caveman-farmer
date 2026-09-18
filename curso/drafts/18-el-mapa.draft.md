# 18. Un mapa del mundo

El mundo tiene 78.400 casillas y la pantalla enseña seiscientas. Cruzas el vado,
te metes en el bosque a por madera, sales por el otro lado y ya no sabes si la
llanada está al sur o al sureste. Esta lección añade la tecla `M`.

Es la lección más corta de las cuatro últimas, y eso es lo interesante: el mapa
sale casi gratis, y sale gratis por una decisión que se tomó en la lección 15.

## El mapa es la misma función, preguntada más gruesa

El mundo no está guardado en ninguna parte: `World.zone_at(cell)` contesta qué
hay en cualquier casilla a partir de quince números. Un mapa es exactamente eso
mismo preguntado cada dos casillas en vez de cada una.

No hay nada que generar, nada que mantener sincronizado con el terreno, y —esto
es lo importante— **no hay una segunda descripción del mundo que pueda
contradecir a la primera**. En un juego con el mapa guardado en una imagen, mover
el río significa acordarse de redibujar el mapa. Aquí mover el río mueve el mapa.

Añade una columna a `World.ZONES`:

```gdscript
	CUMBRES: {
		"name": "las cumbres", "ground": SNOW, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.ORE: 9, Harvestable.STONE: 6},
		"chart": Color(0.89, 0.91, 0.95),
		"thought": "Las cumbres. Hace frío, y la roca asoma entre la nieve.",
	},
```

Y va en la tabla y no en una paleta dentro de `chart.gd` por la misma razón que
todas las demás columnas: **una zona que añades es una fila**, y una zona que
existe pero no tiene color en el mapa es un agujero en el mapa.

## La tecla

`M` es una acción nueva. En el editor: `Proyecto` → `Ajustes del proyecto` →
`Mapa de entrada`, y añade la acción con su tecla, igual que hiciste en la
lección 1:

| Acción | Teclas |
| --- | --- |
| `map` | `M` |

## Dibujarlo

Crea `scripts/chart.gd`. Es un `Control` que se dibuja, el cuarto de la casa, y
lo único que tiene de particular es **cuándo** muestrea.

```gdscript
func _survey() -> Image:
	var size := World.SIZE / STEP
	var image := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	for y in size.y:
		for x in size.x:
			var zone := World.zone_at(Vector2i(x, y) * STEP)
			image.set_pixel(x, y, World.ZONES[zone]["chart"])
	return image
```

Diecinueve mil seiscientas llamadas a `zone_at`, que en esta máquina son unos 130
milisegundos. Eso es muchísimo para hacerlo cada fotograma y **nada** para hacerlo
una vez: la geografía no puede cambiar, así que el muestreo se guarda en un
`ImageTexture` la primera vez que abres el mapa y nunca más. A partir de ahí,
`_draw` es un `draw_texture_rect`.

`STEP` 2 y `ZOOM` 3: 280 casillas se convierten en 140 píxeles y se dibujan en un
cuadrado de 420, que en una pantalla de 960x540 es todo lo grande que puede ser un
mapa dejando sitio para su marco y una línea de texto debajo.

`ZOOM` tiene que ser **entero** y seguir siéndolo. El muestreo es pixel art como
todo lo demás, y tres veces es tres veces; a 3,1 el río saldría de dos píxeles de
ancho en unos sitios y de tres en otros, que es lo único que hace que un mapa
parezca roto en vez de basto.

### Lo que has puesto tú

Sobre el terreno van tus cosas: la casa, las hogueras encendidas y los puentes,
en tres píxeles cada una. Y tú, como una **cruz que parpadea**.

Una cruz y no un punto porque un punto del tamaño de la casa *es* la casa; la cruz
es la única forma del mapa que nada del mundo dibuja. Y parpadea porque en un mapa
con este detalle un punto quieto cuesta de encontrar, y uno que va y viene es lo
único de la pantalla que se está moviendo.

Fíjate en que `chart.gd` no guarda nada entre aperturas:

```gdscript
func show_world(you: Vector2i, house: Array, fires: Array, decks: Array) -> void:
```

Todo eso vive en `main.gd`, que es el que lo sabe, así que se lo pasa al abrir en
vez de que el mapa vaya a buscarlo. Es la misma regla de siempre: nada baja a
hurgar en los hijos de otro nodo.

<<<@chart_v1.gd as scripts/chart.gd>>>

## La pantalla

Crea `scripts/map_screen.gd` y `scenes/map_screen.tscn`. Es el **cuarto overlay**
del juego y no inventa nada: repite las cuatro reglas que costaron caras en su
momento, y por eso el fichero es tan corto.

1. Es un `CanvasLayer` que sabe mostrarse y esconderse solo, así que quien lo abre
   solo dice cuál.
2. **Pausa el árbol**, porque leer un mapa no es cosa de hacer mientras pasa el
   día. Y por eso tiene que cerrarse **él**: un nodo pausado no oye el teclado, de
   ahí el `process_mode = ALWAYS`. Abrir vive en `main.gd`; cerrar, aquí.
3. **Consume la tecla.** Godot reparte `_unhandled_input` de abajo arriba, y un
   `Esc` sin consumir seguiría su camino y abriría el diálogo de salir.
4. Devuelve el foco del teclado al salir.

La escena, con la raíz en `layer = 8` (por encima del mundo y por debajo de las
instrucciones, que están en 10):

<<<scenes/map_screen.tscn>>>

<<<scripts/map_screen.gd>>>

Y en `scenes/main.tscn`, instánciala como hija de `Main` justo antes de `Thought`.

## Lo que el mapa destapó

Aquí está la parte que merece la lección. Al mirar el mundo entero por primera
vez, una cosa saltaba a la vista y ninguna de las tres lecciones anteriores la
había visto: **la ciénaga era un rectángulo perfecto.**

Llevaba siéndolo desde la lección 15:

```gdscript
const CIENAGA_RECT := Rect2i(8, 30, 52, 36)
```

Sobre el terreno no se nota. La frontera entre zonas se difumina —una casilla de
cada tres cerca del límite coge el tile de al lado— y andando por dentro, con los
árboles y los arbustos encima, nadie diría que el borde es recto. Visto desde
arriba a un píxel por cada dos casillas, es lo único de todo el mundo que parece
dibujado por una máquina.

Así que la ciénaga pasa a ser una elipse con el borde ondulado:

```gdscript
static func _in_cienaga(cell: Vector2i) -> bool:
	var away := Vector2(cell - CIENAGA_AT) / CIENAGA_SIZE
	var edge := 1.0 + (_wave(cell.x, 59, 13) + _wave(cell.y, 83, 11)) \
		* CIENAGA_WOBBLE
	return away.length_squared() < edge * edge
```

Dos ondas y no un ángulo: un `atan2` por casilla es un coste de verdad en un mapa
que pide diecinueve mil, y a la ondulación le da igual de dónde salga.

La moraleja no es sobre ciénagas. Es que **una vista nueva de lo mismo es una
forma de encontrar fallos**, y suele ser más barata que buscarlos. El mapa costó
un fichero corto y encontró algo que llevaba tres lecciones ahí.

## Y el cavernícola lo piensa

Una fila más en `HINTS`, y el momento en que se dispara vuelve a ser un sitio que
ya lo sabía — `_notice`, que sabe en qué zona estás:

```gdscript
	if zone != World.zone_at(World.START) and _thought.think(&"mapa"):
		return
```

La segunda zona que pisas en tu vida es justo el momento en que el mundo deja de
ser un campo y un mapa empieza a valer para algo. Antes de eso no.

## Compruébalo

Pulsa F5 y luego `M`.

1. Sale el mundo entero: la nieve arriba, el bosque y la cantera separados del
   verde por el río, la mancha marrón del páramo abajo, la playa y el mar a la
   derecha.
2. La cruz parpadea donde estás, y abajo pone en qué zona.
3. Cierra con `M` o con `Esc`. Con `Esc` **no** se abre el diálogo de salir: eso
   es la regla 3.
4. Mientras el mapa está abierto, el día no avanza y el cavernícola no anda.
5. Levanta la casa, enciende una hoguera y tiende un puente, y vuelve a abrirlo:
   están los tres, cada uno de su color.
6. Busca los dos vados: son las dos muescas de color arena que cruzan el azul del
   río.

## Ficheros al terminar

<<<@world_v2.gd as scripts/world.gd>>>

<<<@chart_v1.gd as scripts/chart.gd>>>

<<<scripts/map_screen.gd>>>

<<<@thought_v3.gd as scripts/thought.gd>>>

<<<@instructions_v2.gd as scripts/instructions.gd>>>

<<<@main_v4.gd as scripts/main.gd>>>

<<<scenes/map_screen.tscn>>>

<<<@main_v3.tscn as scenes/main.tscn>>>

## Y ahora qué

El mundo se puede ver entero, el cavernícola enseña a jugarlo y el día se cierra
junto al fuego. Lo que le falta es la parte que le da nombre al juego: sembrar
sigue siendo apretar una tecla sobre la hierba. Eso es lo siguiente.
