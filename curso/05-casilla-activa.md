# 5. Resaltar la casilla

Antes de plantar hace falta responder a una pregunta: **¿sobre qué casilla estoy?**

Y hace falta que el jugador también lo sepa, o plantará a ciegas. Un recuadro
bajo los pies lo resuelve, y de paso comprueba que `Grid.world_to_cell()` está
bien: si el recuadro salta o va desfasado, la conversión falla.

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
pero en la lección 7 habrá terreno fuera del campo cultivable y ahí sí importa.

## Compruébalo

Pulsa **F5**. Un recuadro blanco tenue bajo tus pies, que salta de casilla en
casilla al andar.

Camina despacio hasta el borde entre dos casillas: el recuadro debe cambiar justo
cuando cruzas la línea, ni antes ni después. Si cambia desfasado medio tile,
revisa el `+ 0.5` de `world_to_cell` en `grid.gd`.

## Ficheros al terminar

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
@onready var _highlight: Node2D = $Highlight

var _tiles := {}  # Vector2i -> Sprite2D


func _ready() -> void:
	_build_ground()
	_player.position = Grid.cell_to_world(GRID_SIZE / 2)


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
```
