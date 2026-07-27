# 2. La rejilla y el suelo

Un juego de granja es una rejilla. Antes de dibujar nada, necesitamos poder
traducir entre dos formas de hablar del mismo sitio:

- **Celda**: `(3, 5)`, la casilla 3 a la derecha y 5 abajo. Números enteros.
- **Posición**: `(96, 160)`, dónde cae eso en píxeles. Números con decimales.

Casi todo el juego piensa en celdas y casi todo Godot piensa en píxeles, así que
esa traducción va a aparecer una y otra vez. La escribimos una vez y la usamos
desde todas partes.

## El script de la rejilla

En el panel *FileSystem*, clic derecho sobre `res://` → **Nueva carpeta** →
`scripts`. Clic derecho sobre ella → **Nuevo script** → `grid.gd`.

Borra la plantilla y escribe:

**`scripts/grid.gd`**

```gdscript
class_name Grid
extends RefCounted

## Conversion helpers between grid cells and world positions.
## The world origin sits at the centre of cell (0, 0).

const TILE_SIZE := Vector2(32, 32)


static func cell_to_world(cell: Vector2i) -> Vector2:
	return Vector2(cell) * TILE_SIZE


static func world_to_cell(world: Vector2) -> Vector2i:
	# Tiles are centred on their cell, so shift by half before flooring.
	return Vector2i(
		floori(world.x / TILE_SIZE.x + 0.5),
		floori(world.y / TILE_SIZE.y + 0.5))


static func in_bounds(cell: Vector2i, size: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < size.x and cell.y < size.y
```

Tres cosas que explicar:

**`class_name Grid`** registra el nombre globalmente. Podrás escribir
`Grid.cell_to_world(...)` desde cualquier script sin importar ni cargar nada.

**`static`** significa que la función pertenece a la clase, no a un objeto
concreto. No hay ningún «grid» en la escena; son solo cuentas.

**El `+ 0.5` de `world_to_cell`.** Es el detalle fácil de equivocar. Los tiles
van *centrados* en su celda: el tile de la celda `(0,0)` está centrado en el
píxel `(0,0)` y por tanto ocupa de `-16` a `+16`. Si dividieras y redondearas
hacia abajo sin más, el píxel `-5` daría celda `-1` en vez de `0`. Sumar medio
tile antes de redondear desplaza el corte a donde toca.

## El nodo del suelo

Vuelve a `main.tscn`.

1. Selecciona `Main` y pulsa el **+** del panel *Scene*.
2. Añade un `Node2D` y renómbralo **`Ground`**.

Los tiles no los vamos a colocar a mano — son 256 — sino a crearlos por código,
y todos colgarán de `Ground`. Tener un padre así mantiene el árbol ordenado.

## El script principal

Selecciona el nodo `Main` y pulsa el icono de **añadir script** (una hoja con un
`+`, arriba del panel *Scene*). Guárdalo como `scripts/main.gd`.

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

var _tiles := {}  # Vector2i -> Sprite2D


func _ready() -> void:
	_build_ground()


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

**`_ready()`** lo llama Godot una vez, cuando el nodo entra en la escena. Es
donde se monta todo.

**`$Ground`** busca un nodo hijo por nombre. Si te equivocaste al renombrarlo,
aquí es donde saltará el error.

**`@onready`** retrasa la asignación hasta que la escena existe. Sin él, la
variable intentaría buscar el hijo antes de que hubiera árbol, y valdría `null`.

**El diccionario `_tiles`** guarda cada `Sprite2D` por su celda. Todavía no lo
usamos, pero en la lección 6 necesitaremos cambiarle la textura a un tile
concreto al plantar, y buscarlo por celda es inmediato.

**Las flores dispersas.** Lo interesante es el `^`, que es un XOR bit a bit. Si
en vez de eso escribieras `(x + y) % 9`, las flores saldrían en franjas
diagonales perfectas, porque `x + y` vale lo mismo en toda una diagonal. El XOR
rompe esa regularidad y las reparte de forma bastante irregular — todavía se les
notan algunos grupitos, pero ya no hay patrón que salte a la vista.

Y no es aleatorio: el mismo campo sale idéntico cada vez que arrancas, porque
depende solo de las coordenadas. Eso significa que no hay que guardar nada para
que el mundo se vea siempre igual.

## Compruébalo

Pulsa **F5**. La pantalla se llena de hierba con flores desperdigadas.

Lo que ves es la parte de arriba a la izquierda del campo. Sin `Camera2D`, Godot
pone el origen del mundo en la **esquina superior izquierda de la ventana**, así
que la celda `(0,0)` queda ahí arriba y el resto del campo se sale por la derecha
y por abajo. La cámara llega en la lección siguiente.

## Ficheros al terminar

**`scenes/main.tscn`**

```
[gd_scene load_steps=2 format=3]

[ext_resource type="Script" path="res://scripts/main.gd" id="1_main"]

[node name="Main" type="Node2D"]
script = ExtResource("1_main")

[node name="Ground" type="Node2D" parent="."]
```
