# 4. La casilla activa y plantar en ella

Antes de plantar hace falta responder a una pregunta: **¿sobre qué casilla estoy?**

Y hace falta que el jugador también lo sepa, o plantará a ciegas. Un recuadro
bajo los pies lo resuelve, y de paso comprueba que `Grid.world_to_cell()` está
bien: si el recuadro salta o va desfasado, la conversión falla.

Con eso resuelto, la segunda mitad de la lección es la acción que le da nombre al
juego: sembrar en la casilla que pisas y ver crecer lo sembrado.

## Dibujar el recuadro

No hay ninguna imagen para esto: lo dibujamos nosotros. Cualquier `Node2D` puede
pintar sobre sí mismo implementando `_draw()`.

Crea `scripts/highlight.gd`:

**`scripts/highlight.gd`**

```gdscript
extends Node2D

## Outlines the tile the player is currently standing on.

const COLOR := Color(1.0, 1.0, 1.0, 0.45)


func _draw() -> void:
	var half := Grid.TILE_SIZE * 0.5
	draw_rect(Rect2(-half, Grid.TILE_SIZE), COLOR, false, 1.0)
```

**`_draw()`** lo llama Godot cuando toca repintar el nodo. Dentro, todo se dibuja
en coordenadas locales: el `(0, 0)` es la posición del propio nodo. Por eso el
rectángulo empieza en `-half` y mide un tile entero: así queda centrado en el
nodo, igual que los tiles del suelo.

**El `false`** de `draw_rect` es *filled*: en `false` dibuja solo el contorno. El
`1.0` final es el grosor en píxeles.

**El `0.45`** del color es la transparencia. Un blanco opaco taparía la hierba;
translúcido se lee como un resalte.

No hay que llamar a `_draw()` nunca. Godot lo invoca solo, y como el contenido no
cambia, lo dibuja una vez y reutiliza el resultado aunque movamos el nodo.

## El nodo

En `main.tscn`, con `Main` seleccionado, añade un `Node2D` y renómbralo
**`Highlight`**. Arrástrale `scripts/highlight.gd`.

**El orden importa.** En el árbol tiene que quedar **entre `Ground` y
`Entities`**:

```
Main
├── Ground
├── Highlight
└── Entities
    └── Player
```

Godot dibuja los hermanos de arriba abajo, así que `Highlight` queda por encima
del suelo (se ve) y por debajo del jugador (no le tapa los pies). Si te sale en
otro sitio, arrástralo en el árbol.

## Seguir al jugador

En `main.gd`, añade la referencia:

```gdscript
@onready var _highlight: Node2D = $Highlight
```

Y dos funciones nuevas:

```gdscript
func _process(_delta: float) -> void:
	var cell := _player_cell()
	_highlight.visible = Grid.in_bounds(cell, GRID_SIZE)
	_highlight.position = Grid.cell_to_world(cell)


func _player_cell() -> Vector2i:
	return Grid.world_to_cell(_player.position)
```

**`_process`** corre en cada fotograma dibujado. Aquí sí es lo correcto, al
contrario que con el movimiento: esto es presentación, no física, y debe ir al
ritmo de lo que se ve.

**El viaje de ida y vuelta.** Cogemos la posición del jugador en píxeles, la
convertimos a celda, y volvemos a convertir esa celda a píxeles. El resultado no
es la posición del jugador, sino **el centro de su casilla**. Por eso el
recuadro se mueve a saltos de 32 en 32 mientras tú andas suave.

**`_player_cell()`** parece de más para una línea, pero en la lección siguiente
la usaremos otra vez y conviene que la respuesta salga de un único sitio.

**`in_bounds`** oculta el recuadro si te sales del campo. Ahora mismo no puedes,
pero en la lección 5 habrá terreno fuera del campo cultivable y ahí sí importa.

## Plantar

La acción del juego. Al pulsar `Espacio`, la casilla bajo tus pies pasa a tierra
arada y aparece una semilla que crece sola en tres etapas.

### La escena del cultivo

**Escena → Nueva escena** → `Node2D` → renómbralo **`Crop`** → guarda como
`scenes/crop.tscn`.

Añádele un hijo `Sprite2D` y en el *Inspector*:

| Propiedad | Valor |
| --- | --- |
| Texture | `assets/crop.png` |
| Hframes | `3` |
| Vframes | `4` |
| Offset | `(0, -17)` |

Lo mismo que con el jugador: tres fotogramas en fila, y el `offset` de media
altura para que **la base del tallo** caiga en la posición del nodo. Así la
planta brota del centro de la casilla en vez de flotar.

Las cuatro filas son cuatro cultivos distintos, y hasta la lección 19 solo se usa
la primera. Se declaran ya porque `crop.png` viene con las cuatro: poniendo
`Vframes = 1`, Godot repartiría la hoja entera en tres fotogramas altísimos y la
planta saldría cuatro veces más alta de lo que debe.

Nota que aquí no hay `CharacterBody2D` ni colisión: una planta no se mueve ni
choca con nada, un `Node2D` con su dibujo basta.

### El crecimiento

Añade un script a `Crop`, guárdalo como `scripts/crop.gd`:

**`scripts/crop.gd`**

```gdscript
extends Node2D

## A planted crop that walks through the three frames of crop.png.

const SECONDS_PER_STAGE := 6.0
const LAST_STAGE := 2

@onready var _sprite: Sprite2D = $Sprite2D

var _elapsed := 0.0


func _process(delta: float) -> void:
	if _sprite.frame >= LAST_STAGE:
		set_process(false)
		return

	_elapsed += delta
	if _elapsed >= SECONDS_PER_STAGE:
		_elapsed = 0.0
		_sprite.frame += 1
```

Mismo patrón de acumulador que el ciclo de andar, pero mucho más lento y sin
volver a empezar.

**`set_process(false)`** apaga el `_process` de este nodo cuando la planta llega
a su última etapa. Una planta madura no tiene nada que hacer, y si plantas un
campo entero son cientos de nodos ejecutando código en cada fotograma para no
hacer nada. Apagarlos cuesta una línea.

**El `return`** después es necesario: `set_process(false)` no interrumpe la
llamada en curso, solo evita las siguientes.

### Avisar de que se quiere plantar

El jugador detecta la tecla, pero no debería saber nada de campos ni de
cultivos: eso es asunto de `main.gd`. La forma de comunicarlos sin acoplarlos son
las **señales**.

En `player.gd`, añade justo debajo de `extends`:

```gdscript
signal plant_requested
```

Y al final del script:

```gdscript
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("plant"):
		plant_requested.emit()
```

**`_unhandled_input`** solo recibe los eventos que nadie ha consumido antes. Es
lo correcto para acciones de juego: si algún día añades un menú, ese menú se
queda el evento y no plantarás sin querer con el menú abierto.

**`is_action_pressed`** se dispara una vez, en el momento de pulsar. Con
`Input.is_action_pressed()` dentro de `_process` plantarías decenas de veces por
segundo mientras mantienes la tecla.

El jugador emite `plant_requested` y se desentiende. No sabe quién escucha ni si
escucha alguien.

### Plantar de verdad

En `main.gd`, dos constantes nuevas arriba:

```gdscript
const CropScene := preload("res://scenes/crop.tscn")
const TILLED := preload("res://assets/tile_tilled.png")
```

Una referencia y un diccionario más:

```gdscript
@onready var _entities: Node2D = $Entities

var _crops := {}  # Vector2i -> Node2D
```

Conecta la señal en `_ready`:

```gdscript
	_player.plant_requested.connect(_on_plant_requested)
```

Y la función que hace el trabajo:

```gdscript
func _on_plant_requested() -> void:
	var cell := _player_cell()
	if not Grid.in_bounds(cell, GRID_SIZE) or _crops.has(cell):
		return

	_tiles[cell].texture = TILLED

	var crop := CropScene.instantiate()
	crop.position = Grid.cell_to_world(cell)
	_entities.add_child(crop)
	_crops[cell] = crop
```

**Las dos comprobaciones** son el motivo de guardar los diccionarios: `in_bounds`
evita plantar fuera del campo, y `_crops.has(cell)` evita plantar dos veces en la
misma casilla — sin él apilarías plantas invisibles unas sobre otras.

**`_tiles[cell]`** es donde por fin se usa el diccionario de la lección 2: nos
da el `Sprite2D` de esa casilla para cambiarle la textura a tierra arada.

**`instantiate()`** crea una copia nueva de la escena del cultivo. `CropScene` es
la plantilla; cada llamada produce una planta independiente con su propio
temporizador.

**El cultivo va a `_entities`, no a `_ground`.** Ahí es donde actúa el Y Sort, y
por eso puedes pasar por delante de una planta y taparla, o por detrás y que te
tape.

## Compruébalo

Pulsa **F5**. Sitúate en una casilla y pulsa `Espacio`: la hierba pasa a tierra
arada y brota un tallito. A los 6 segundos es una mata, a los 12 tiene bayas.

Prueba a plantar dos veces en la misma casilla — no debe pasar nada la segunda
vez. Y camina alrededor de una planta crecida: por debajo te tapa, por arriba la
tapas tú.

## Ficheros al terminar

**`scenes/crop.tscn`**

```
[gd_scene load_steps=3 format=3]

[ext_resource type="Script" path="res://scripts/crop.gd" id="1_crop"]
[ext_resource type="Texture2D" path="res://assets/crop.png" id="2_crop_tex"]

[node name="Crop" type="Node2D"]
script = ExtResource("1_crop")

[node name="Sprite2D" type="Sprite2D" parent="."]
texture = ExtResource("2_crop_tex")
hframes = 3
vframes = 4
offset = Vector2(0, -17)
```

**`scripts/player.gd`**

```gdscript
extends CharacterBody2D

signal plant_requested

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


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("plant"):
		plant_requested.emit()
```

**`scripts/main.gd`**

```gdscript
extends Node2D

## Builds the single stage and handles planting.

const CropScene := preload("res://scenes/crop.tscn")
const GRASS := preload("res://assets/tile_grass.png")
const GRASS_FLOWERS := preload("res://assets/tile_grass_flowers.png")
const TILLED := preload("res://assets/tile_tilled.png")

## Roughly what fraction of the field grows flowers, as a percentage.
const FLOWER_CHANCE := 12

## The farmable field.
const GRID_SIZE := Vector2i(40, 40)

@onready var _ground: Node2D = $Ground
@onready var _entities: Node2D = $Entities
@onready var _player: CharacterBody2D = $Entities/Player
@onready var _highlight: Node2D = $Highlight

var _tiles := {}  # Vector2i -> Sprite2D
var _crops := {}  # Vector2i -> Node2D


func _ready() -> void:
	_build_ground()
	_player.position = Grid.cell_to_world(GRID_SIZE / 2)
	_player.plant_requested.connect(_on_plant_requested)


func _process(_delta: float) -> void:
	var cell := _player_cell()
	_highlight.visible = Grid.in_bounds(cell, GRID_SIZE)
	_highlight.position = Grid.cell_to_world(cell)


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


func _player_cell() -> Vector2i:
	return Grid.world_to_cell(_player.position)


func _on_plant_requested() -> void:
	var cell := _player_cell()
	if not Grid.in_bounds(cell, GRID_SIZE) or _crops.has(cell):
		return

	_tiles[cell].texture = TILLED

	var crop := CropScene.instantiate()
	crop.position = Grid.cell_to_world(cell)
	_entities.add_child(crop)
	_crops[cell] = crop
```

**`scenes/main.tscn`**

```
[gd_scene load_steps=4 format=3]

[ext_resource type="Script" path="res://scripts/main.gd" id="1_main"]
[ext_resource type="Script" path="res://scripts/highlight.gd" id="2_highlight"]
[ext_resource type="PackedScene" path="res://scenes/player.tscn" id="3_player"]

[node name="Main" type="Node2D"]
script = ExtResource("1_main")

[node name="Ground" type="Node2D" parent="."]

[node name="Highlight" type="Node2D" parent="."]
script = ExtResource("2_highlight")

[node name="Entities" type="Node2D" parent="."]
y_sort_enabled = true

[node name="Player" parent="Entities" instance=ExtResource("3_player")]
```
