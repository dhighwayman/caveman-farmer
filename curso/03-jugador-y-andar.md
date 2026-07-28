# 3. El jugador, la cámara y el ciclo de andar

El jugador vive en su propia escena. En Godot una escena no es «una pantalla»:
es cualquier grupo de nodos guardado aparte para reutilizarlo. El cavernícola es
una escena, cada cultivo será otra.

Al acabar la lección se moverá por el campo con la cámara detrás, y andará —
moviendo las piernas, y mirando hacia donde va.

## Crear la escena del jugador

**Escena → Nueva escena**. En el panel *Scene*, en vez de `Node2D`, pulsa **+
Otro nodo** y busca `CharacterBody2D`. Renómbralo **`Player`** y guarda como
`scenes/player.tscn`.

Verás un aviso de que le falta una forma de colisión. Lo arreglamos enseguida.

`CharacterBody2D` es el cuerpo pensado para personajes que se mueven por código
y chocan con cosas. Trae `move_and_slide()`, que mueve y resbala contra los
obstáculos en vez de clavarse.

Con `Player` seleccionado, en el *Inspector*:

- **Motion Mode** → `Floating`

Por defecto está en `Grounded`, que asume que hay gravedad y un suelo abajo. Eso
es para plataformas; lo nuestro es vista cenital, sin arriba ni abajo.

- **Y Sort Enabled** → activado

## Los tres hijos

Con `Player` seleccionado, añade tres nodos hijos:

**1. `Sprite2D`** — el dibujo.

Arrastra `assets/player_walk.png` desde *FileSystem* hasta la propiedad
*Texture* del *Inspector*. En *Animation*:

| Propiedad | Valor |
| --- | --- |
| Hframes | `8` |
| Vframes | `3` |
| Frame | `8` |

La imagen es una rejilla de ocho fotogramas de ancho por tres de alto: ocho
poses de un paso, vistas de lado, de frente y de espaldas. `Hframes` y `Vframes`
le dicen a Godot cómo partirla, y `Frame` cuál de las 24 casillas dibujar,
contando de izquierda a derecha y luego hacia abajo. El `8` es la primera de la
segunda fila, que es la de frente: quieto y mirando a cámara es como mejor se
presenta un personaje.

Las tres filas llegan más adelante en esta misma lección. De momento basta con
saber que hay más de una.

En *Offset*:

| Propiedad | Valor |
| --- | --- |
| Offset | `(0, -18)` |

Cada fotograma mide 24×36. Un `Sprite2D` se dibuja centrado en su posición, así
que sin `offset` el cavernícola quedaría cortado por la mitad a la altura de la
cintura. Subirlo 18 píxeles (la mitad de 36) deja **los pies exactamente en la
posición del nodo**, que es lo que queremos: la posición del jugador es donde
pisa, no donde tiene el ombligo.

**2. `CollisionShape2D`** — por dónde choca.

En *Shape* despliega y elige **Nueva CircleShape2D**. Pincha en ella y pon
*Radius* = `4`.

Un círculo pequeño a la altura de los pies. Ojo: la colisión no es el dibujo. El
cavernícola mide 36 de alto, pero lo que choca es un circulito en su base, así
que su cabeza puede solaparse con lo que tenga detrás. Es justo lo que hace que
una vista cenital parezca tener profundidad.

**3. `Camera2D`** — la vista.

Déjala en `zoom = (1, 1)` y activa:

| Propiedad | Valor |
| --- | --- |
| Position Smoothing → Enabled | activado |
| Position Smoothing → Speed | `8` |

Al ser hija del jugador, la cámara lo sigue sola. El suavizado hace que vaya un
pelín por detrás en vez de ir pegada, y el movimiento se siente mucho mejor.

> **El zoom tiene que ser entero.** Con `1` cada píxel del arte es un píxel del
> viewport. Si pones `1.5`, unos píxeles ocuparán 1 y otros 2, y el arte se verá
> irregular — el mismo problema que evitábamos con `scale_mode = integer`.

## El script del jugador

Añade un script a `Player`, guárdalo como `scripts/player.gd`:

**`scripts/player.gd`**

```gdscript
extends CharacterBody2D

## Pixels per second.
@export var speed := 120.0


func _physics_process(_delta: float) -> void:
	var input := Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down")
	).normalized()

	velocity = input * speed
	move_and_slide()
```

**`_physics_process`** es como `_process` pero corre a un ritmo fijo (60 veces
por segundo por defecto), independiente de los FPS. Todo lo que empuje cuerpos
va aquí.

**`Input.get_axis("move_left", "move_right")`** devuelve `-1`, `0` o `1` de una
sola llamada, en vez de tener que preguntar por cada tecla y restar.

**`.normalized()`** deja el vector de longitud 1. Sin esto, ir en diagonal
sumaría los dos ejes y correrías un 41% más rápido en diagonal que en recto: un
clásico de los primeros juegos cenitales.

**`@export`** hace que `speed` aparezca en el *Inspector*. Puedes tocarla y
probar sin editar el script.

## Meter al jugador en el campo

Vuelve a `main.tscn`.

1. Selecciona `Main`, añade un `Node2D` y renómbralo **`Entities`**.
2. Con `Entities` seleccionado, en el *Inspector* activa **Y Sort Enabled**.
3. Clic derecho sobre `Entities` → **Instanciar escena hija** → `player.tscn`.

`Entities` agrupa todo lo que «está de pie» sobre el suelo: el jugador y, más
adelante, los cultivos. **Y Sort** ordena a sus hijos por su coordenada Y: lo
que está más abajo en pantalla se dibuja delante. Es lo que hace que puedas
pasar por detrás de una planta y que te tape.

Por eso el suelo va en `Ground` y no aquí: los tiles no deben competir en ese
orden, siempre van debajo de todo.

Ahora coloca al jugador en el centro. En `main.gd` añade la referencia y una
línea en `_ready`:

```gdscript
@onready var _player: CharacterBody2D = $Entities/Player
```

```gdscript
func _ready() -> void:
	_build_ground()
	_player.position = Grid.cell_to_world(GRID_SIZE / 2)
```

`GRID_SIZE / 2` es `Vector2i(8, 8)`: división entera entre dos `Vector2i`, sin
decimales.

## El ciclo de andar

Ya se mueve, pero se desliza: es un dibujo quieto que cambia de sitio. Con ocho
fotogramas y cuatro líneas eso se arregla, y de paso se arregla algo más
gordo — que ande hacia el norte mirándote a la cara.

`player_walk.png` es una rejilla de **8 columnas por 3 filas**: ocho fotogramas
de un paso, repetidos en tres puntos de vista. La fila 0 es de lado, la 1 de
frente y la 2 de espaldas. Ya le dijimos al `Sprite2D` que la partiera con
`Hframes = 8` y `Vframes = 3`; ahora solo hay que ir eligiendo casilla.

Godot tiene nodos dedicados a esto (`AnimatedSprite2D`, `AnimationPlayer`), pero
para un ciclo de ocho fotogramas son más máquina de la que hace falta. Cambiar
un número es suficiente, y de paso se ve exactamente qué está pasando.

### El código

Toda la lección cabe en `player.gd`. Añade arriba:

```gdscript
## Walk cycle frames per second.
@export var walk_fps := 12.0

## Which row of the walk sheet each way of facing is drawn on.
const SIDE := 0
const FRONT := 1
const BACK := 2

@onready var _sprite: Sprite2D = $Sprite2D

var _walk_time := 0.0
## Which walk row is showing.
var _row := FRONT
```

Y al final de `_physics_process`:

```gdscript
	# Sideways wins a diagonal. It has to win something, and sideways is the one
	# of the three that is mirrored rather than drawn.
	if not is_zero_approx(input.x):
		_row = SIDE
		_sprite.flip_h = input.x < 0.0
	elif not is_zero_approx(input.y):
		_row = FRONT if input.y > 0.0 else BACK
		_sprite.flip_h = false

	if input == Vector2.ZERO:
		_walk_time = 0.0
		_sprite.frame = _row * _sprite.hframes
	else:
		_walk_time += delta * walk_fps
		_sprite.frame = _row * _sprite.hframes + int(_walk_time) % _sprite.hframes
```

Fíjate en que la firma cambia: donde ponía `_delta` ahora pone `delta`. El guion
bajo delante es la forma de decirle a Godot «recibo este parámetro pero no lo
uso»; ahora sí lo usamos.

### Qué hace cada parte

**Tres filas y cuatro direcciones.** De lado se dibuja una vez y se **refleja**
con `flip_h`, así que izquierda y derecha salen del mismo dibujo. De frente y de
espaldas no se reflejan, y no es por ahorro: no son simétricas. El cavernícola
lleva la piel cruzada sobre un hombro, y voltear esas filas se la cambiaría de
hombro cada dos pasos.

**Diagonal: gana el lado.** Con dos teclas pulsadas hay que elegir una fila, y la
horizontal es la que se lleva el empate. Tiene que ganar alguna, y esta es
además la única que decide algo más adelante — hacia dónde mira al dar un
hachazo.

**La condición `if not is_zero_approx(input.x)`** es importante: solo cambiamos
la dirección si te estás moviendo *en horizontal*. Sin ella, al soltar las
teclas `input.x` valdría 0, `0 < 0` sería falso, y el personaje daría un
respingo mirando a la derecha cada vez que paras.

`is_zero_approx` en vez de `== 0.0` porque son decimales, y comparar decimales
por igualdad exacta es pedir problemas.

**El acumulador `_walk_time`.** Sumamos `delta * walk_fps` en cada tick. Como
`delta` son segundos, al cabo de un segundo llevamos sumado `walk_fps`. Así el
número entero de `_walk_time` avanza 8 veces por segundo, y ese entero es el
fotograma.

**El `%`** hace que vuelva a empezar: 0, 1, 2, 3, 0, 1, 2, 3... Usamos
`_sprite.hframes` en vez de escribir `8` para que si algún día cambias la hoja
de sprites por una de seis fotogramas, esto siga funcionando.

**Y `_row * _sprite.hframes` es el salto de fila.** `frame` cuenta la rejilla
entera de izquierda a derecha y luego hacia abajo, así que la fila 1 empieza en
el 8 y la 2 en el 16. Multiplicar la fila por el ancho es toda la aritmética que
hace falta, y sigue sin haber un `8` escrito en ningún sitio.

**Parado vuelve al primer fotograma de su fila** y reinicia el contador, así el
ciclo siempre arranca desde la misma pose — y te quedas mirando hacia donde
ibas, en vez de dar un respingo hacia el sur.

## Compruébalo

Pulsa **F5**. El cavernícola mueve las piernas al andar, se para en seco al
soltar y mira a la izquierda cuando vas hacia allá.

Y ahora lo que no hacía antes: anda hacia **abajo** y te mira de cara; anda
hacia **arriba** y le ves la espalda. Para en cualquiera de las dos y se queda
mirando hacia donde iba.

Si te parece que corre demasiado, cambia `walk_fps` en el *Inspector* sin tocar
el código: para eso pusimos `@export`.

## Ficheros al terminar

**`scripts/player.gd`**

```gdscript
extends CharacterBody2D

## Pixels per second.
@export var speed := 120.0
## Walk cycle frames per second.
@export var walk_fps := 12.0

## Which row of the walk sheet each way of facing is drawn on. Three rows and four
## directions, because sideways is drawn once and mirrored — and only sideways: the
## front and back rows are not symmetrical, and flipping the hide slung over one
## shoulder would swap it every other step.
const SIDE := 0
const FRONT := 1
const BACK := 2

@onready var _sprite: Sprite2D = $Sprite2D

var _walk_time := 0.0
## Which walk row is showing.
var _row := FRONT


func _physics_process(delta: float) -> void:
	var input := Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down")
	).normalized()

	velocity = input * speed
	move_and_slide()

	# Sideways wins a diagonal. It has to win something, and sideways is the one
	# of the three that is mirrored rather than drawn.
	if not is_zero_approx(input.x):
		_row = SIDE
		_sprite.flip_h = input.x < 0.0
	elif not is_zero_approx(input.y):
		_row = FRONT if input.y > 0.0 else BACK
		_sprite.flip_h = false

	if input == Vector2.ZERO:
		_walk_time = 0.0
		_sprite.frame = _row * _sprite.hframes
	else:
		_walk_time += delta * walk_fps
		_sprite.frame = _row * _sprite.hframes + int(_walk_time) % _sprite.hframes
```

**`scripts/main.gd`**

```gdscript
extends Node2D

## Builds the single stage.

const GRASS := preload("res://assets/tile_grass.png")
const GRASS_FLOWERS := preload("res://assets/tile_grass_flowers.png")

## Roughly what fraction of the field grows flowers, as a percentage.
const FLOWER_CHANCE := 12

## The farmable field.
const GRID_SIZE := Vector2i(40, 40)

@onready var _ground: Node2D = $Ground
@onready var _player: CharacterBody2D = $Entities/Player

var _tiles := {}  # Vector2i -> Sprite2D


func _ready() -> void:
	_build_ground()
	_player.position = Grid.cell_to_world(GRID_SIZE / 2)


func _build_ground() -> void:
	for y in GRID_SIZE.y:
		for x in GRID_SIZE.x:
			var cell := Vector2i(x, y)
			var tile := Sprite2D.new()
			tile.texture = _ground_texture(cell)
			tile.position = Grid.cell_to_world(cell)
			_ground.add_child(tile)
			_tiles[cell] = tile


func _ground_texture(cell: Vector2i) -> Texture2D:
	# Scatter flowers with a hash rather than a pattern, so they land
	# irregularly instead of in visible diagonal stripes.
	var noise := absi((cell.x * 73856093) ^ (cell.y * 19349663)) % 100
	return GRASS_FLOWERS if noise < FLOWER_CHANCE else GRASS
```

**`scenes/player.tscn`**

```
[gd_scene load_steps=4 format=3]

[ext_resource type="Script" path="res://scripts/player.gd" id="1_player"]
[ext_resource type="Texture2D" path="res://assets/player_walk.png" id="2_player_tex"]

[sub_resource type="CircleShape2D" id="CircleShape2D_1"]
radius = 4.0

[node name="Player" type="CharacterBody2D"]
y_sort_enabled = true
motion_mode = 1
script = ExtResource("1_player")

[node name="Sprite2D" type="Sprite2D" parent="."]
texture = ExtResource("2_player_tex")
hframes = 8
vframes = 3
frame = 8
offset = Vector2(0, -18)

[node name="CollisionShape2D" type="CollisionShape2D" parent="."]
shape = SubResource("CircleShape2D_1")

[node name="Camera2D" type="Camera2D" parent="."]
zoom = Vector2(1, 1)
position_smoothing_enabled = true
position_smoothing_speed = 8.0
```

**`scenes/main.tscn`**

```
[gd_scene load_steps=3 format=3]

[ext_resource type="Script" path="res://scripts/main.gd" id="1_main"]
[ext_resource type="PackedScene" path="res://scenes/player.tscn" id="3_player"]

[node name="Main" type="Node2D"]
script = ExtResource("1_main")

[node name="Ground" type="Node2D" parent="."]

[node name="Entities" type="Node2D" parent="."]
y_sort_enabled = true

[node name="Player" parent="Entities" instance=ExtResource("3_player")]
```
