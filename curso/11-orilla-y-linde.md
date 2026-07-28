# 11. La orilla y la linde del bosque

El borde de la lección 5 funciona, pero miente en tres sitios. La hierba se
convierte en río de golpe, sin orilla. El bosque empieza siendo una alfombra de
copas vistas desde arriba, **sin un solo tronco**, como si los árboles no tuvieran
base. Y los tres materiales se encuentran en líneas rectas de un píxel.

Las tres cosas se arreglan sin generar ni un dibujo nuevo.

## Primero: el borde como sección, no como aritmética

Ahora mismo el borde se decide con una cuenta: agua si estás a menos de
`RIVER_WIDTH`, bosque si no. Eso se lee mal en cuanto hay más de dos capas.

Sustitúyelo por una **tabla**, una entrada por anillo hacia fuera:

```gdscript
## The border read as a cross-section, one entry per ring outwards from the
## field: the bank the grass ends on, three of river, then the forest.
const RINGS := [SHORE, WATER, WATER, WATER, FOREST_EDGE, FOREST, FOREST, FOREST]
const BORDER := 8
```

**La tabla *es* el dibujo del borde.** Leída de izquierda a derecha te dice qué ves
al mirar hacia fuera desde el campo, y cambiar la anchura del río es mover una
entrada. Con la cuenta anterior, añadir una orilla obligaba a meter otra constante y
otro `if`.

Y un aviso: `_depth_outside_field` devuelve **números negativos** dentro del campo,
no cero — es la distancia con signo. El comentario que decía «o 0 si está dentro»
era mentira y costó un error de índice fuera de rango. Los que preguntan tienen que
comprobar `<= 0`.

## Los tiles de transición, generados

Una transición entre dos materiales es **direccional**: el tile de orilla del borde
de arriba tiene río arriba y campo abajo; el de la izquierda los tiene a los lados.
Con cuatro lados y cuatro esquinas son ocho variantes por frontera, y con dos
fronteras, dieciséis dibujos. Pedirle eso a un generador es perder la tarde, y
además **no encajarían**: un modelo no puede dibujar un tile que cuadre al píxel con
otro que no ha visto.

Así que no se dibujan, se **calculan** a partir de los tiles que ya hay:

```
python3 tools/import_art.py edges
```

Es el único comando de la herramienta sin imagen de entrada: sale de `grass`,
`water`, `forest`, `sand` y `rock`, que están en `assets/` desde la lección 2. Y
escribe dos hojas, `tile_shore.png` y `tile_forest_edge.png`.

La idea, en una función:

```python
def reach_in(tile, neighbour, sides, reach=7, wobble=8, seed=1):
    size = len(tile)
    out = [row[:] for row in tile]
    for index, side in enumerate(sides):
        for along in range(size):
            depth = int(round(reach - wobble * 0.5
                              + _wander(along, seed + index * 31, wobble)))
            for d in range(max(0, depth)):
                x, y = _edge_pixel(side, along, d, size)
                out[y][x] = neighbour[y][x]
    return out
```

**Los píxeles del vecino se copian de las mismas coordenadas.** Ahí está el truco que
hace que encaje: el trozo de agua que entra en el tile de orilla está tomado de la
misma posición que tendría en el tile de agua de al lado, así que los dos se leen
como una superficie y no como un parche pegado.

**El límite serpentea en vez de ir recto.** Una costura recta entre dos texturas
planas es exactamente lo que se ve brusco.

### Tres cosas que hubo que medir

Este es el tipo de código en el que el ojo engaña, así que conviene contar los
tropiezos:

**El primer diagnóstico fue falso.** La captura mostraba el borde de la hierba
perfectamente recto, pero el tile estaba bien: la captura se reducía de 6720 a 900
píxeles con vecino más cercano, y eso se come una ondulación de cuatro píxeles. La
lección es capturar a resolución nativa antes de opinar.

**La ondulación era de dos píxeles.** Volcando el perfil del borde columna a columna
salió `4444555544433333` — o sea, plano. `_wander` interpola entre unas pocas
muestras de hash, y eso aplana la línea mucho más de lo que sugiere el parámetro. Con
`wobble` a 8 el perfil pasó a `666665666676654444333344445689aa`, que ya se ve.

**Un tile repetido delata su periodo.** Con una sola versión de cada borde, la misma
ondulación aparece cada 32 píxeles y el resultado parece una cenefa de castillo, no
una orilla. De ahí `VARIANTS = 3`: tres serpenteos distintos del mismo borde, y
`main.gd` elige por casilla.

Con eso, cada hoja son 8 orientaciones × 3 variantes = **24 fotogramas**, y elegir
uno es una multiplicación:

```gdscript
	var noise := absi((cell.x * 15485863) ^ (cell.y * 32452843)) % EDGE_VARIANTS
	tile.frame = EDGE_FRAME[_ring_sides(cell, outside)] * EDGE_VARIANTS + noise
```

`_ring_sides` devuelve una máscara de bits con los lados de su anillo en los que está
la casilla: uno si está en un tramo recto, dos si está en una esquina. Eso es lo que
elige entre las ocho orientaciones sin un solo `if` por caso.

El anillo del bosque gasta cuatro fotogramas en nada: en sus esquinas el río no toca,
así que son copas normales. Cuatro fotogramas desperdiciados a cambio de una tabla
uniforme y de que `main.gd` no necesite un caso especial para un anillo — buen
cambio.

### La orilla es arena con gravilla

Arena pura al lado de hierba y agua parece una playa tropical; piedra pura parece un
empedrado. Una orilla es las dos cosas, así que `pebbled()` las mezcla en bloques de
2×2 y luego **atenúa el resultado**, porque una orilla mojada no brilla y la arena a
tope era lo más llamativo de la pantalla.

Un detalle que se hizo mal primero: atenuar hay que hacerlo **multiplicando**.
`shift_to_match` desplaza por una constante, que está bien para llevar un tono plano
a otro y aquí no: restarle ochenta a la mediana de la arena se lo resta también a la
gravilla gris, y sale casi negra y azulada.

## Los troncos que faltan

El tile de bosque son copas desde arriba, y eso está bien **de fondo**. El problema es
la primera fila: desde el campo mirás el bosque de frente, así que deberías ver
troncos.

La tentación es dibujar un tile de «linde con troncos». Es peor idea que la
alternativa, porque ya tenemos un árbol dibujado con su tronco: el de `props.png`.
Así que la linde no es un tile, son **árboles de verdad**.

```gdscript
const TREELINE := [5, 6]
const TREELINE_DENSITY := 55
```

**No van a `_props`.** Ahí está lo bonito: son la misma escena que los árboles del
campo, pero al no registrarlos en el diccionario, `_on_gather_requested` no los
encuentra nunca. Son decorado, y encima están en terreno que los muros de la lección
7 hacen inalcanzable. Cero código nuevo para que no se puedan talar.

**Dos anillos, no uno.** Con uno solo los troncos salen a distancias regulares y se ve
la rejilla: parece una valla. Con dos y el Y Sort de la lección 4, los de atrás se
dibujan detrás y la linde gana fondo.

**Desplazamiento de hasta media casilla.** Con ±2 píxeles la fila sigue viéndose
alineada; con ±8 se rompe.

## Compruébalo

Pulsa **F5** y camina hasta cualquier borde del campo.

Mirando hacia fuera tienes cuatro cosas en orden: hierba, una franja de **arena con
gravilla**, el río, y una **hilera de árboles con tronco** delante de la masa de copas.

Fíjate en los dos límites de la orilla: ni el de la hierba ni el del agua son rectos,
y no se repiten cada casilla. Ve hasta una esquina del campo y comprueba que ahí
también encaja.

Pulsa `E` contra los árboles de la linde: no pasa nada. No puedes llegar, y aunque
llegaras no están en el diccionario.

## Ficheros al terminar

**`scripts/main.gd`**

```gdscript
extends Node2D

## Builds the single stage and handles planting, gathering, energy and the day.

const CropScene := preload("res://scenes/crop.tscn")
const PropScene := preload("res://scenes/prop.tscn")
const GRASS := preload("res://assets/tile_grass.png")
const GRASS_FLOWERS := preload("res://assets/tile_grass_flowers.png")
const TILLED := preload("res://assets/tile_tilled.png")
const WATER := preload("res://assets/tile_water.png")
const FOREST := preload("res://assets/tile_forest.png")
const SHORE := preload("res://assets/tile_shore.png")
const FOREST_EDGE := preload("res://assets/tile_forest_edge.png")

## Roughly what fraction of the field grows flowers, as a percentage.
const FLOWER_CHANCE := 12

## Roughly what fraction of the field each prop covers, as a percentage. They
## come out of one number rather than a roll each, so these add up: about a
## seventh of the field starts with something standing on it, which leaves
## enough clear grass between them to actually farm.
const SCATTER := {
	Harvestable.TREE: 4,
	Harvestable.ORE: 3,
	Harvestable.BUSH: 4,
	Harvestable.WOOD: 2,
	Harvestable.STONE: 2,
}

## Cells around the player's starting spot left clear, so the game does not
## begin with a tree drawn on top of you.
const CLEARING := 3

## A day's worth of work. Everything else is priced against this number: with a
## tree at 4 a hit, a full day fells about eight of them.
const MAX_ENERGY := 100

## What pushing a seed into the soil takes out of you.
const PLANT_ENERGY := 2

## The farmable field.
const GRID_SIZE := Vector2i(40, 40)

## The border read as a cross-section, one entry per ring outwards from the
## field: the bank the grass ends on, three of river, then the forest.
##
## A table rather than width arithmetic, because the border is a shape and this
## way you can read the shape off in one line. `BORDER` is how many rings that
## is, and the world has no backdrop behind it, so this only has to be wide
## enough to fill the view once the camera stops at its limits.
const RINGS := [SHORE, WATER, WATER, WATER, FOREST_EDGE, FOREST, FOREST, FOREST]
const BORDER := 8

## How many frames each ring's texture holds. One is a plain tile; more is a
## sheet of transitions, and then which frame to use depends on which way the
## cell faces and on a per-cell roll.
const RING_FRAMES := [24, 1, 1, 1, 24, 1, 1, 1]

## How many wanderings of the same edge each transition sheet carries. One tile
## repeated along a border shows its wobble every 32 pixels and starts to read as
## a frieze; picking between three by cell breaks that up.
const EDGE_VARIANTS := 3

## Which sides of its ring a border cell sits on.
const TOP := 1
const RIGHT := 2
const BOTTOM := 4
const LEFT := 8

## Frame per combination of sides, in the order the transition sheets are
## written: the four straight edges, then the four corners.
const EDGE_FRAME := {
	TOP: 0, RIGHT: 1, BOTTOM: 2, LEFT: 3,
	TOP | LEFT: 4, TOP | RIGHT: 5, BOTTOM | RIGHT: 6, BOTTOM | LEFT: 7,
}

## The forest rings that get real trees, and roughly what fraction of each does,
## as a percentage. Two rings rather than one because a single row lines up and
## reads as a fence; with a second row behind it the Y sort gives the edge some
## depth. And well under 100, because the gaps are what make it woodland.
const TREELINE := [5, 6]
const TREELINE_DENSITY := 55

@onready var _ground: Node2D = $Ground
@onready var _entities: Node2D = $Entities
@onready var _player: Player = $Entities/Player
@onready var _highlight: Node2D = $Highlight
@onready var _hud: CanvasLayer = $HUD
@onready var _clock: Clock = $Clock

var _tiles := {}  # Vector2i -> Sprite2D
var _crops := {}  # Vector2i -> Node2D
var _props := {}  # Vector2i -> Harvestable
var _carried := {&"wood": 0, &"stone": 0, &"herb": 0}
var _energy := MAX_ENERGY


func _ready() -> void:
	_build_ground()
	_build_banks()
	_player.position = Grid.cell_to_world(GRID_SIZE / 2)
	_player.plant_requested.connect(_on_plant_requested)
	_player.gather_requested.connect(_on_gather_requested)
	_build_props()
	_stand_in_front()
	_build_treeline()
	_limit_camera()
	_clock.phase_changed.connect(_hud.show_phase)
	_clock.day_changed.connect(_on_day_changed)
	_clock.announce()


func _process(_delta: float) -> void:
	var cell := _player_cell()
	_highlight.visible = Grid.in_bounds(cell, GRID_SIZE)
	_highlight.position = Grid.cell_to_world(cell)


func _build_ground() -> void:
	for y in range(-BORDER, GRID_SIZE.y + BORDER):
		for x in range(-BORDER, GRID_SIZE.x + BORDER):
			var cell := Vector2i(x, y)
			var tile := Sprite2D.new()
			_dress_ground(tile, cell)
			tile.position = Grid.cell_to_world(cell)
			_ground.add_child(tile)
			_tiles[cell] = tile


## Gives a ground tile its texture, and on the two transition rings also the
## frame that faces the right way.
func _dress_ground(tile: Sprite2D, cell: Vector2i) -> void:
	var outside := _depth_outside_field(cell)
	if outside <= 0:
		# Scatter flowers with a hash rather than a pattern, so they land
		# irregularly instead of in visible diagonal stripes.
		var noise := absi((cell.x * 73856093) ^ (cell.y * 19349663)) % 100
		tile.texture = GRASS_FLOWERS if noise < FLOWER_CHANCE else GRASS
		return

	var ring := mini(outside, RINGS.size()) - 1
	tile.texture = RINGS[ring]
	if RING_FRAMES[ring] > 1:
		tile.hframes = RING_FRAMES[ring]
		# The sheet is grouped by which way the edge faces, and within each group
		# by wandering, so the frame is one times the other.
		var noise := absi((cell.x * 15485863) ^ (cell.y * 32452843)) % EDGE_VARIANTS
		tile.frame = EDGE_FRAME[_ring_sides(cell, outside)] * EDGE_VARIANTS + noise


## Which sides of its own ring a border cell is on. A cell on a straight stretch
## is on one; a cell at a corner is on two, which is what picks the corner tile.
func _ring_sides(cell: Vector2i, depth: int) -> int:
	var sides := 0
	if cell.y == -depth:
		sides |= TOP
	if cell.y == GRID_SIZE.y - 1 + depth:
		sides |= BOTTOM
	if cell.x == -depth:
		sides |= LEFT
	if cell.x == GRID_SIZE.x - 1 + depth:
		sides |= RIGHT
	return sides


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


func _build_props() -> void:
	var start := _player_cell()
	for y in GRID_SIZE.y:
		for x in GRID_SIZE.x:
			var cell := Vector2i(x, y)
			if Vector2(cell - start).length() <= CLEARING:
				continue
			var kind := _prop_kind(cell)
			if kind != Harvestable.GONE:
				_add_prop(cell, kind)


## The forest's front row: real trees, so the trunks the field looks out at are
## actual trunks rather than a tile pretending.
##
## They are the same scene the field's trees are, but they never go into
## `_props`, so nothing can work them - which is the whole point, they are
## scenery on ground the banks make unreachable.
func _build_treeline() -> void:
	for y in range(-BORDER, GRID_SIZE.y + BORDER):
		for x in range(-BORDER, GRID_SIZE.x + BORDER):
			var cell := Vector2i(x, y)
			if not TREELINE.has(_depth_outside_field(cell)):
				continue
			var noise := absi((cell.x * 68111) ^ (cell.y * 480187)) % 100
			if noise >= TREELINE_DENSITY:
				continue
			var tree := PropScene.instantiate()
			tree.kind = Harvestable.TREE
			# Shove each one well off its cell centre. Half a tile is enough to
			# break the row up; any less and the grid underneath shows through
			# as evenly spaced trunks.
			tree.position = Grid.cell_to_world(cell) + Vector2(
				noise % 17 - 8, (noise * 7) % 13 - 6)
			_entities.add_child(tree)


## Which prop belongs on a cell, or GONE for bare grass.
func _prop_kind(cell: Vector2i) -> int:
	# Same trick as the flowers, with different multipliers so the props do not
	# land on exactly the cells that already grew a flower.
	var noise := absi((cell.x * 15485863) ^ (cell.y * 32452843)) % 100
	var edge := 0
	for kind in SCATTER:
		edge += SCATTER[kind]
		if noise < edge:
			return kind
	return Harvestable.GONE


func _add_prop(cell: Vector2i, kind: int) -> void:
	var prop := PropScene.instantiate()
	prop.kind = kind
	prop.position = Grid.cell_to_world(cell)
	prop.gathered.connect(_on_gathered)
	# Free the cell up again, so you can plant where the tree used to be.
	prop.emptied.connect(func() -> void: _props.erase(cell))
	_entities.add_child(prop)
	_props[cell] = prop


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


## Puts the player last among the entities, which is the tie-break the Y sort uses
## when two things share a row.
##
## It matters because the active tile is the one under your feet: to work a tree you
## have to be standing *in* it, and both sprites then sit on the same `y`. Whoever
## was added last won, which was the tree - so the whole swing happened behind the
## trunk. Being last is the one place where "you are in front" is the right answer,
## and it costs nothing: anything genuinely below you still has the greater `y` and
## still draws in front.
func _stand_in_front() -> void:
	_entities.move_child(_player, -1)


func _player_cell() -> Vector2i:
	return Grid.world_to_cell(_player.position)


func _on_plant_requested() -> void:
	var cell := _player_cell()
	if not Grid.in_bounds(cell, GRID_SIZE) or _crops.has(cell) or _props.has(cell):
		return
	if not _has_energy(PLANT_ENERGY) or not _player.act(Player.PLANT):
		return
	_spend(PLANT_ENERGY)

	await _player.action_hit

	_tiles[cell].texture = TILLED

	var crop := CropScene.instantiate()
	crop.position = Grid.cell_to_world(cell)
	_entities.add_child(crop)
	_stand_in_front()
	_crops[cell] = crop


func _on_gather_requested() -> void:
	var cell := _player_cell()
	var prop: Harvestable = _props.get(cell)
	# Asked before paying: a stripped bush must not cost anything to poke at.
	if not prop or not prop.workable():
		return

	var recipe: Dictionary = Harvestable.KINDS[prop.kind]
	if not _has_energy(recipe["energy"]) or not _player.act(recipe["action"]):
		return
	_spend(recipe["energy"])

	# Wait for the hands to actually arrive. `act` refused a second action, so
	# exactly one `action_hit` is coming and this cannot be left waiting.
	await _player.action_hit

	# Look the prop up again rather than trusting the one from before the wait:
	# a tree that ran out of hits freed itself while the arms were in the air.
	var still: Harvestable = _props.get(cell)
	if still:
		still.hit()


## Whether there is enough left for an action. Flashes the bar when there is
## not, because otherwise nothing on screen would explain the silence.
func _has_energy(amount: int) -> bool:
	if amount <= _energy:
		return true
	_hud.deny_energy()
	return false


func _spend(amount: int) -> void:
	_energy -= amount
	_hud.show_energy(_energy, MAX_ENERGY)


func _on_day_changed(day: int) -> void:
	_hud.show_day(day)
	# Eating and sleeping are not in the game yet, so for now the night is what
	# restores you. When they arrive, this is the line that goes.
	_energy = MAX_ENERGY
	_hud.show_energy(_energy, MAX_ENERGY)


func _on_gathered(resource: StringName, amount: int) -> void:
	_carried[resource] += amount
	_hud.show_amount(resource, _carried[resource])
```

## Y ahora qué

El borde ya es una tabla y las transiciones se calculan, así que las variaciones son
baratas:

- **Un vado.** Un hueco en el anillo de agua por un lado, con orilla a los dos lados,
  y el campo deja de ser una isla.
- **Playa en un lado y roca en otro.** `RINGS` decide por anillo; para decidir por
  *lado* hay que mirar además qué borde es, y `_ring_sides` ya lo sabe.
- **Arbustos en la linde.** Otra pasada de `_build_treeline` con `Harvestable.BUSH` y
  menos densidad, y aparece el sotobosque.
- **Más variantes.** `VARIANTS = 3` es el mínimo que rompe el patrón. Con 5 no se
  adivina el periodo ni buscándolo, a cambio de una hoja más ancha.
