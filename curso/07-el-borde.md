# 7. Río, bosque y colisiones

El juego funciona, pero el mundo se acaba de golpe: llegas al borde del campo y
más allá hay vacío gris. Falta cerrarlo.

Una opción sería poner una imagen de fondo detrás de todo. **No lo hagas.** Un
fondo así no se desplaza con el mundo, así que al andar la hierba se mueve y el
paisaje se queda quieto, y el efecto es de calcomanía pegada a la pantalla. Se
nota mucho.

La alternativa es no tener fondo: que el mundo sean tiles hasta donde alcanza la
vista, y que los de fuera del campo sean intransitables. Un río alrededor y
bosque detrás.

## Tres piezas

Esta lección tiene tres partes que se apoyan entre sí:

1. **Dibujar** el borde: tiles de agua y bosque alrededor del campo.
2. **Bloquear** el paso con muros de colisión.
3. **Frenar la cámara** para que nunca enseñe el vacío de más allá.

La tercera es la que permite que el borde sea estrecho. Sin límites de cámara
harían falta unos 8 tiles a cada lado para tapar el campo de visión; con ellos
bastan 4.

## Dibujar el borde

En `main.gd`, dos texturas y una constante más:

```gdscript
const WATER := preload("res://assets/tile_water.png")
const FOREST := preload("res://assets/tile_forest.png")
```

```gdscript
## Rings of impassable ground drawn around the field. The world has no backdrop
## behind it, so the border is what the player sees past the edge - it only has
## to be wide enough to fill the view once the camera stops at its limits.
const BORDER := 8

## How much of that border is river before the forest closes in behind it.
const RIVER_WIDTH := 4
```

El bucle de `_build_ground` ahora empieza en negativo:

```gdscript
func _build_ground() -> void:
	for y in range(-BORDER, GRID_SIZE.y + BORDER):
		for x in range(-BORDER, GRID_SIZE.x + BORDER):
			var cell := Vector2i(x, y)
			var tile := Sprite2D.new()
			tile.texture = _ground_texture(cell)
			tile.position = Grid.cell_to_world(cell)
			_ground.add_child(tile)
			_tiles[cell] = tile
```

Ojo al cambio: antes era `for y in GRID_SIZE.y`, que recorre `0..39`. Ahora
`range(-4, 20)` recorre también las celdas negativas. Las coordenadas negativas
no son ningún problema: `cell_to_world` las multiplica igual y salen a la
izquierda y arriba del origen.

Y la elección de textura pasa a mirar cuánto se sale la celda:

```gdscript
func _ground_texture(cell: Vector2i) -> Texture2D:
	var outside := _depth_outside_field(cell)
	if outside > 0:
		return WATER if outside <= RIVER_WIDTH else FOREST
	# Scatter flowers with a hash rather than a pattern, so they land
	# irregularly instead of in visible diagonal stripes.
	var noise := absi((cell.x * 73856093) ^ (cell.y * 19349663)) % 100
	return GRASS_FLOWERS if noise < FLOWER_CHANCE else GRASS


## How many rings beyond the field's edge a cell sits. Zero or less means
## inside, and how far inside, which is why callers test for `<= 0` rather
## than `== 0`.
func _depth_outside_field(cell: Vector2i) -> int:
	return maxi(
		maxi(-cell.x, cell.x - (GRID_SIZE.x - 1)),
		maxi(-cell.y, cell.y - (GRID_SIZE.y - 1)))
```

**`_depth_outside_field`** mide a cuántos tiles del campo está una celda. Para la
celda `(-2, 5)`: `-cell.x` es `2`, y los otros tres términos salen negativos, así
que devuelve `2`. Para una celda de dentro, los cuatro términos son negativos o
cero y el máximo es `0`.

Los cuatro términos son la distancia por cada lado — izquierda, derecha, arriba,
abajo — y quedarnos con el máximo hace que las esquinas funcionen solas: la celda
`(-3, -1)` está a distancia 3, así que es río o bosque según el mismo criterio
que el resto.

Guarda y prueba: ya hay agua y bosque alrededor. Pero puedes cruzarlos andando.

## Bloquear el paso

Podríamos poner un colisionador en cada tile de agua, pero son cientos y no hace
falta: el hueco transitable es un rectángulo, así que cuatro muros alrededor
bastan.

Primero, una función que diga dónde está el campo en píxeles:

```gdscript
## Rect2 covering the walkable field, in world coordinates.
func _field_rect() -> Rect2:
	var half := Grid.TILE_SIZE * 0.5
	return Rect2(Grid.cell_to_world(Vector2i.ZERO) - half, Vector2(GRID_SIZE) * Grid.TILE_SIZE)
```

El `- half` otra vez por lo mismo de siempre: los tiles van centrados, así que el
borde exterior de la celda `(0,0)` está medio tile antes de su centro.

Y los muros:

```gdscript
func _build_banks() -> void:
	# Four static walls around the field, rather than a body per border tile.
	var field := _field_rect()
	var thickness := BORDER * Grid.TILE_SIZE.x
	var banks := StaticBody2D.new()
	add_child(banks)
	for rect in [
		Rect2(field.position.x - thickness, field.position.y, thickness, field.size.y),
		Rect2(field.end.x, field.position.y, thickness, field.size.y),
		Rect2(field.position.x - thickness, field.position.y - thickness,
			field.size.x + thickness * 2.0, thickness),
		Rect2(field.position.x - thickness, field.end.y,
			field.size.x + thickness * 2.0, thickness),
	]:
		var shape := RectangleShape2D.new()
		shape.size = rect.size
		var collider := CollisionShape2D.new()
		collider.shape = shape
		collider.position = rect.get_center()
		banks.add_child(collider)
```

**`StaticBody2D`** es un cuerpo que no se mueve y con el que otros chocan. Uno
solo con cuatro `CollisionShape2D` hijos vale para los cuatro lados.

Los cuatro rectángulos de la lista son izquierda, derecha, arriba y abajo. Los
dos horizontales se extienden `thickness` de más por cada lado
(`field.size.x + thickness * 2.0`) para solaparse con los verticales y que no
quede una rendija en las esquinas por la que colarse.

**`collider.position = rect.get_center()`** porque un `CollisionShape2D` se
coloca por su centro, no por su esquina.

## Frenar la cámara

```gdscript
func _limit_camera() -> void:
	# Stop the camera at the border's outer edge so the void beyond is never
	# visible, which is what lets the border stay narrow.
	var camera: Camera2D = _player.get_node("Camera2D")
	var margin := BORDER * Grid.TILE_SIZE
	var field := _field_rect()
	camera.limit_left = int(field.position.x - margin.x)
	camera.limit_top = int(field.position.y - margin.y)
	camera.limit_right = int(field.end.x + margin.x)
	camera.limit_bottom = int(field.end.y + margin.y)
```

Los límites de una `Camera2D` son la caja de la que no puede salir la vista. Al
llegar al borde deja de seguir al jugador y él se acerca al lado de la pantalla,
que es como funciona cualquier juego 2D con mapa acotado.

Podrían ponerse en el *Inspector*, pero dependen de `GRID_SIZE` y `BORDER`. Si
los pusieras a mano tendrías que acordarte de recalcularlos cada vez que cambies
el tamaño del campo. Así se ajustan solos.

Por último, llama a las dos funciones nuevas en `_ready`:

```gdscript
func _ready() -> void:
	_build_ground()
	_build_banks()
	_player.position = Grid.cell_to_world(GRID_SIZE / 2)
	_player.plant_requested.connect(_on_plant_requested)
	_limit_camera()
```

## Compruébalo

Pulsa **F5**. El campo está rodeado de río y, detrás, bosque cerrado.

Camina hasta el borde: te paras en la orilla. Empuja en diagonal contra una
esquina — tampoco debes colarte. Y fíjate en que al llegar al borde la cámara se
para y sigues avanzando tú: en ningún momento se ve el vacío gris.

El recuadro de casilla desaparece al pisar la orilla, gracias al `in_bounds` de
la lección 5. Plantar tampoco funciona ahí, por la misma comprobación.

**Con esto el juego está terminado.**

## Ficheros al terminar

**`scripts/main.gd`**

```gdscript
extends Node2D

## Builds the single stage and handles planting.

const CropScene := preload("res://scenes/crop.tscn")
const GRASS := preload("res://assets/tile_grass.png")
const GRASS_FLOWERS := preload("res://assets/tile_grass_flowers.png")
const TILLED := preload("res://assets/tile_tilled.png")
const WATER := preload("res://assets/tile_water.png")
const FOREST := preload("res://assets/tile_forest.png")

## Roughly what fraction of the field grows flowers, as a percentage.
const FLOWER_CHANCE := 12

## The farmable field.
const GRID_SIZE := Vector2i(40, 40)

## Rings of impassable ground drawn around the field. The world has no backdrop
## behind it, so the border is what the player sees past the edge - it only has
## to be wide enough to fill the view once the camera stops at its limits.
const BORDER := 8

## How much of that border is river before the forest closes in behind it.
const RIVER_WIDTH := 4

@onready var _ground: Node2D = $Ground
@onready var _entities: Node2D = $Entities
@onready var _player: CharacterBody2D = $Entities/Player
@onready var _highlight: Node2D = $Highlight

var _tiles := {}  # Vector2i -> Sprite2D
var _crops := {}  # Vector2i -> Node2D


func _ready() -> void:
	_build_ground()
	_build_banks()
	_player.position = Grid.cell_to_world(GRID_SIZE / 2)
	_player.plant_requested.connect(_on_plant_requested)
	_limit_camera()


func _process(_delta: float) -> void:
	var cell := _player_cell()
	_highlight.visible = Grid.in_bounds(cell, GRID_SIZE)
	_highlight.position = Grid.cell_to_world(cell)


func _build_ground() -> void:
	for y in range(-BORDER, GRID_SIZE.y + BORDER):
		for x in range(-BORDER, GRID_SIZE.x + BORDER):
			var cell := Vector2i(x, y)
			var tile := Sprite2D.new()
			tile.texture = _ground_texture(cell)
			tile.position = Grid.cell_to_world(cell)
			_ground.add_child(tile)
			_tiles[cell] = tile


func _ground_texture(cell: Vector2i) -> Texture2D:
	var outside := _depth_outside_field(cell)
	if outside > 0:
		return WATER if outside <= RIVER_WIDTH else FOREST
	# Scatter flowers with a hash rather than a pattern, so they land
	# irregularly instead of in visible diagonal stripes.
	var noise := absi((cell.x * 73856093) ^ (cell.y * 19349663)) % 100
	return GRASS_FLOWERS if noise < FLOWER_CHANCE else GRASS


## How many rings beyond the field's edge a cell sits. Zero or less means
## inside, and how far inside, which is why callers test for `<= 0` rather
## than `== 0`.
func _depth_outside_field(cell: Vector2i) -> int:
	return maxi(
		maxi(-cell.x, cell.x - (GRID_SIZE.x - 1)),
		maxi(-cell.y, cell.y - (GRID_SIZE.y - 1)))


## Rect2 covering the walkable field, in world coordinates.
func _field_rect() -> Rect2:
	var half := Grid.TILE_SIZE * 0.5
	return Rect2(Grid.cell_to_world(Vector2i.ZERO) - half, Vector2(GRID_SIZE) * Grid.TILE_SIZE)


func _build_banks() -> void:
	# Four static walls around the field, rather than a body per border tile.
	var field := _field_rect()
	var thickness := BORDER * Grid.TILE_SIZE.x
	var banks := StaticBody2D.new()
	add_child(banks)
	for rect in [
		Rect2(field.position.x - thickness, field.position.y, thickness, field.size.y),
		Rect2(field.end.x, field.position.y, thickness, field.size.y),
		Rect2(field.position.x - thickness, field.position.y - thickness,
			field.size.x + thickness * 2.0, thickness),
		Rect2(field.position.x - thickness, field.end.y,
			field.size.x + thickness * 2.0, thickness),
	]:
		var shape := RectangleShape2D.new()
		shape.size = rect.size
		var collider := CollisionShape2D.new()
		collider.shape = shape
		collider.position = rect.get_center()
		banks.add_child(collider)


func _limit_camera() -> void:
	# Stop the camera at the border's outer edge so the void beyond is never
	# visible, which is what lets the border stay narrow.
	var camera: Camera2D = _player.get_node("Camera2D")
	var margin := BORDER * Grid.TILE_SIZE
	var field := _field_rect()
	camera.limit_left = int(field.position.x - margin.x)
	camera.limit_top = int(field.position.y - margin.y)
	camera.limit_right = int(field.end.x + margin.x)
	camera.limit_bottom = int(field.end.y + margin.y)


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

## Y ahora qué

Ideas por dificultad creciente:

- **Recolectar.** En `_on_plant_requested`, si ya hay un cultivo y está en su
  última etapa, quítalo y vuelve la casilla a hierba. Necesitarás preguntarle su
  fotograma al cultivo.
- **Cuatro direcciones.** Hoy el cavernícola solo mira a izquierda y derecha con
  `flip_h`. Con una hoja de sprites por dirección y `vframes`, mira a donde anda.
- **Regar.** Un segundo tile de tierra (`tile_soil_wet.png` está sin usar) y una
  acción nueva que acelere el crecimiento.
- **Guardar la partida.** Un `Dictionary` con las celdas plantadas y su etapa,
  volcado a JSON en `user://`.
