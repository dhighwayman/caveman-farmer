# 6. Plantar y hacer crecer

La acción del juego. Al pulsar `Espacio`, la casilla bajo tus pies pasa a tierra
arada y aparece una semilla que crece sola en tres etapas.

## La escena del cultivo

**Escena → Nueva escena** → `Node2D` → renómbralo **`Crop`** → guarda como
`scenes/crop.tscn`.

Añádele un hijo `Sprite2D` y en el *Inspector*:

| Propiedad | Valor |
| --- | --- |
| Texture | `assets/crop.png` |
| Hframes | `3` |
| Offset | `(0, -17)` |

Lo mismo que con el jugador: tres fotogramas en fila, y el `offset` de media
altura para que **la base del tallo** caiga en la posición del nodo. Así la
planta brota del centro de la casilla en vez de flotar.

Nota que aquí no hay `CharacterBody2D` ni colisión: una planta no se mueve ni
choca con nada, un `Node2D` con su dibujo basta.

## El crecimiento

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

## Avisar de que se quiere plantar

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

## Plantar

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

@onready var _sprite: Sprite2D = $Sprite2D

var _walk_time := 0.0


func _physics_process(delta: float) -> void:
	var input := Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down")
	).normalized()

	velocity = input * speed
	move_and_slide()

	if not is_zero_approx(input.x):
		_sprite.flip_h = input.x < 0.0

	if input == Vector2.ZERO:
		_walk_time = 0.0
		_sprite.frame = 0
	else:
		_walk_time += delta * walk_fps
		_sprite.frame = int(_walk_time) % _sprite.hframes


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
