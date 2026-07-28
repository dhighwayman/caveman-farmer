# 17. Bajar a la orilla

Pescar funciona desde la lección 16, pero se pesca mal. Se lanza desde la última
fila de hierba, a un río que queda a un tile largo de distancia. Se lanza en
cualquier punto de esa fila, con un 20% de suerte donde no hay nada y un 75% junto
a los bancos. Y las ondas del agua, que costaron su rato, acaban siendo **una
sugerencia**: puedes ignorarlas y seguir sacando peces.

Esta lección arregla las tres a la vez, y las tres son la misma: hacer que el sitio
importe.

## La orilla se pisa

`RINGS` empieza por `SHORE`, la franja de arena donde la hierba se acaba. Desde la
lección 7 esa franja es decorado, porque los cuatro muros del borde arrancan justo
en el límite del campo. Muévelos **un anillo hacia fuera**:

```gdscript
## How many of those rings you can stand on. The bank, and only the bank: the walls
## start one ring out from the field instead of at its edge, which is what lets you
## walk down to the water rather than fish it from the last row of grass. Nothing
## grows or gets built out there - `Grid.in_bounds` still ends at the field - so the
## shore is somewhere you go to do exactly one thing.
const WALKABLE := 1
```

Y en `_build_banks`, una sola palabra de diferencia:

```gdscript
	var field := _field_rect().grow(WALKABLE * Grid.TILE_SIZE.x)
```

`Rect2.grow` ensancha el rectángulo por los cuatro lados a la vez, que es
exactamente la forma del borde. Las esquinas salen bien solas.

**Lo que no hay que tocar es `Grid.in_bounds`.** Es la pregunta de «¿esto es
campo?», y la arena no lo es: no se planta, no se construye y el recuadro de la
casilla activa no aparece. Que se pueda pisar y que sea campo son dos cosas
distintas, y separarlas es lo que hace que la orilla sea **un sitio al que vas a
hacer una cosa** en vez de una fila más de terreno.

Fíjate en que los límites de la cámara no se tocan: siguen a ocho anillos del
campo, así que asomarse a la arena no enseña el vacío.

## Preguntar al anillo, no a las coordenadas

Lo que había era esto, y era una lista de cuatro casos:

```gdscript
	return (cell.x == 0 or cell.y == 0
		or cell.x == GRID_SIZE.x - 1 or cell.y == GRID_SIZE.y - 1)
```

Con la arena caminable, la pregunta tiene un nombre mejor: *¿estás en el anillo que
se puede pisar?*

```gdscript
func _on_the_shore(cell: Vector2i) -> bool:
	return _depth_outside_field(cell) == WALKABLE
```

Una línea, y las cuatro esquinas salen gratis. Es el mismo truco que `RINGS`: la
profundidad ya describe la forma del borde, así que preguntar por profundidad es
preguntar por la forma.

## Sin burbujas no hay lanzamiento

Aquí está el cambio de verdad. Antes había dos probabilidades y una decisión
escondida en un ternario:

```gdscript
	var chance := CATCH_AT_SHOAL if _shoal_near(cell) else CATCH_ELSEWHERE
```

Ahora hay una sola, porque **ya no existe un sitio donde pescar sea simplemente
peor**:

```gdscript
const CAST_ENERGY := 2
const CATCH_CHANCE := 70

const SHOAL_REACH := 2
```

Y el lanzamiento se rechaza antes de gastar nada:

```gdscript
func _cast(cell: Vector2i) -> void:
	if not _shoal_near(cell):
		_hud.deny_catch()
		return
	if not _has_energy(CAST_ENERGY) or not _player.act(Player.PICK):
		return
```

**Gratis, como el arbusto pelado.** Es el mismo criterio de la lección 11: si el
juego puede saber que la acción no tiene sentido, la rechaza sin cobrarla. Cobrar
energía por lanzar a un agua donde el propio juego te está diciendo que no hay nada
sería castigarte por leer bien la pantalla.

Pero rechazar **en silencio** es peor que cobrar, porque una tecla que no hace nada
y una tecla rota se ven igual. Por eso el mismo destello frío del contador de
pescado sirve para las dos negativas: aquí no hay nada, y esta vez no ha picado. En
los dos casos la respuesta honesta es «no pasa nada».

El alcance de 2 no es un número redondo elegido a ojo. Desde la arena, que es
profundidad 1, dos casillas llegan **exactamente** hasta la profundidad 3, que es
la última fila con peces. Las dos filas del río que tienen bancos están dentro y
nada más lejos lo está.

## El hash mentía en el norte

Al hacer que las ondas decidan dónde se puede pescar, sale a la luz un fallo que
llevaba dos lecciones escondido. Los bancos se reparten con el mismo truco que las
flores:

```gdscript
	var noise := absi((cell.x * 45589) ^ (cell.y * 196613)) % 100
```

Solo que las flores se reparten **dentro** del campo, donde las coordenadas son
positivas, y los bancos están **fuera**, donde la mitad son negativas. Un negativo
por un multiplicador impar, pasado por un `^` y luego por un valor absoluto, no se
reparte igual que un positivo: con un 9% pedido, la orilla sur salía con 23 bancos y
la norte con 6.

Mientras las ondas eran decoración daba igual. Ahora son el permiso, así que una
orilla con cuatro veces menos peces que la de enfrente es un campo injusto por un
detalle de aritmética. Se arregla desplazando las coordenadas a positivo antes de
mezclarlas:

```gdscript
			var noise := absi(((cell.x + BORDER) * 45589)
				^ ((cell.y + BORDER) * 196613)) % 100
```

Y con el reparto arreglado, el porcentaje baja de 9 a 4:

```gdscript
const SHOAL_RINGS := [2, 3]
const SHOAL_CHANCE := 4
```

Con 9 y el alcance nuevo, dos tercios de la orilla eran pescables y volvías a estar
donde estabas: pulsa la tecla en cualquier sitio. Con 4 salen unos veinte bancos,
tres o cuatro por lado, y **la mitad de la ribera es agua muerta**. Buscar el sitio
vuelve a ser parte de pescar.

## ¿Y hacía falta prohibir pescar sin caña?

No, y merece la pena ver por qué, porque es el tipo de comprobación que uno añade
por costumbre y sobra:

```gdscript
		if _held == Toolkit.ROD and _on_the_shore(cell):
			_cast(cell)
```

`_held` no es «la herramienta que quieres», es «la que tienes en la mano», y
`_hold` no deja coger lo que no está en `_tools`. Un diccionario que solo contiene
lo que existe hace imposible el estado malo, en vez de comprobarlo. Es la misma
razón por la que una herramienta gastada se **borra** en vez de quedarse a cero.

Añadir un `if not _tools.has(Toolkit.ROD)` aquí no arreglaría nada: sería una
segunda fuente de verdad sobre lo que llevas encima, y las segundas fuentes de
verdad son las que acaban discrepando.

## Un renglón en la ayuda

La tabla de teclas de `instructions.gd` decía «pescar desde la orilla del río»,
que ahora es literal pero incompleto. Dos palabras más y dice dónde:

```gdscript
	["E / F", "Con la caña en la orilla, pescar donde burbujea"],
```

Cuidado con la tentación de escribir «donde el agua *burbujea*…» con puntos
suspensivos: la fuente tiene 103 glifos y ese carácter no está. Un glifo que falta
se dibuja como una caja vacía.

## Compruébalo

Pulsa **F5** y entra al campo.

1. Anda hacia el río. **No te paras en la hierba**: pisas la arena, y ahí sí te
   frenas. El recuadro de la casilla activa desaparece en cuanto sales del campo.
2. Recorre la orilla mirando el agua. Hay tramos con ondas y tramos sin nada, y
   los cuatro lados tienen de los dos.
3. Craftea una caña (`I`, y `1`-`4` para cogerla) y pulsa `E` en un tramo **sin**
   ondas. El contador de pescado destella en azul y la energía **no baja**.
4. Vete a un tramo con ondas y pulsa `E` ahí. Unas veces sale pez y otras no, pero
   cada intento cuesta 2 de energía y un uso de la caña.
5. Sube a la hierba, a una casilla del agua, y prueba otra vez. No pasa nada: se
   pesca con los pies en la arena.
6. Ponte en una esquina del campo, en la arena. Funciona igual — la esquina no es
   un caso aparte.

## Ficheros al terminar

**`scripts/main.gd`**

```gdscript
extends Node2D

## Builds the single stage and handles planting, gathering, energy, the day, and
## what you have made and carry.

const CropScene := preload("res://scenes/crop.tscn")
const PropScene := preload("res://scenes/prop.tscn")
const GRASS := preload("res://assets/tile_grass.png")
const GRASS_FLOWERS := preload("res://assets/tile_grass_flowers.png")
const TILLED := preload("res://assets/tile_tilled.png")
const WATER := preload("res://assets/tile_water.png")
const FOREST := preload("res://assets/tile_forest.png")
const SHORE := preload("res://assets/tile_shore.png")
const FOREST_EDGE := preload("res://assets/tile_forest_edge.png")
const HUT_FLOOR := preload("res://assets/tile_hut_floor.png")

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

## Below this fraction of your energy you are tired. It is the energy bar's own
## threshold rather than a number of this file's, so the red bar means exactly
## "cansado": you drag your feet, and you cannot swing at anything.
const TIRED_BELOW := EnergyBar.WARN

## What a night in the open leaves you with, against a roof's full hundred. It is
## generous on purpose - the point is that sleeping rough is worse than a house,
## not that you can be trapped without one.
const ROUGH_SLEEP := 0.6

## What a cast takes out of you, and how often the line comes back with something.
## One number rather than two, because there is nowhere left to cast that is merely
## worse: no ripples, no cast.
const CAST_ENERGY := 2
const CATCH_CHANCE := 70

## How near a shoal has to be, in cells, to cast at it. Two, measured from the
## bank, is exactly the far row of fish - so both rows of river are within reach
## and nothing beyond them is.
const SHOAL_REACH := 2

## Which of the border's rings hold fish, and roughly what fraction of them does,
## as a percentage. The two nearest rings only: a shoal you cannot reach from the
## bank would be a promise the river does not keep.
##
## The fraction is low on purpose. Now that the ripples are the whole permission,
## they have to be somewhere rather than everywhere: at this rate each side of the
## field gets three or four patches with clear water between them, so walking the
## bank to find one is part of fishing.
const SHOAL_RINGS := [2, 3]
const SHOAL_CHANCE := 4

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

## How many of those rings you can stand on. The bank, and only the bank: the walls
## start one ring out from the field instead of at its edge, which is what lets you
## walk down to the water rather than fish it from the last row of grass. Nothing
## grows or gets built out there - `Grid.in_bounds` still ends at the field - so the
## shore is somewhere you go to do exactly one thing.
const WALKABLE := 1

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
@onready var _craft: CanvasLayer = $CraftMenu
@onready var _shoals: Node2D = $Shoals

var _tiles := {}  # Vector2i -> Sprite2D
var _crops := {}  # Vector2i -> Node2D
var _props := {}  # Vector2i -> Harvestable
var _carried := {&"wood": 0, &"stone": 0, &"herb": 0, &"fish": 0}
var _tools := {}  # Toolkit kind -> uses left; only what you have actually made
var _held := Toolkit.NONE
var _energy := MAX_ENERGY
var _day := 1
var _house: House = null
var _fishing := {}  # Vector2i -> true, for the water cells that hold fish
var _resting := false


func _ready() -> void:
	_build_ground()
	_build_banks()
	_player.position = Grid.cell_to_world(GRID_SIZE / 2)
	_player.plant_requested.connect(_on_plant_requested)
	_player.gather_requested.connect(_on_gather_requested)
	_build_props()
	_build_treeline()
	_build_shoals()
	_limit_camera()
	_clock.phase_changed.connect(_hud.show_phase)
	_clock.day_changed.connect(_on_day_changed)
	_clock.announce()
	_hud.tool_picked.connect(_hold)
	_craft.tool_picked.connect(_hold)
	_craft.craft_requested.connect(_on_craft_requested)
	_show_tools()


func _process(_delta: float) -> void:
	var cell := _player_cell()
	_highlight.visible = Grid.in_bounds(cell, GRID_SIZE)
	_highlight.position = Grid.cell_to_world(cell)
	if _house:
		_house.show_inside(_house.covers(cell))


## Opening the workshop and reaching for a tool live here rather than in the
## player, because what you own is here. Note that closing the workshop does
## *not*: it pauses the tree, and a paused node gets no input, so the screen has
## to let itself out.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("craft"):
		_refresh_craft()
		_craft.open()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("build"):
		_on_build_requested()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("rest"):
		_on_rest_requested()
		get_viewport().set_input_as_handled()
		return
	for kind in Toolkit.KINDS:
		if event.is_action_pressed("slot_%d" % (kind + 1)):
			_hold(kind)
			get_viewport().set_input_as_handled()
			return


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
	# Four static walls around the field, rather than a body per border tile. They
	# ring the walkable area rather than the field, so the bank is inside them.
	var field := _field_rect().grow(WALKABLE * Grid.TILE_SIZE.x)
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


## The fish, scattered through the two nearest rings of river with the same hash
## trick as the flowers. Fixed per cell rather than rolled, so a stretch of bank
## you learn is a good spot stays a good spot.
func _build_shoals() -> void:
	var spots := []
	for y in range(-BORDER, GRID_SIZE.y + BORDER):
		for x in range(-BORDER, GRID_SIZE.x + BORDER):
			var cell := Vector2i(x, y)
			if not SHOAL_RINGS.has(_depth_outside_field(cell)):
				continue
			# Shifted onto positive coordinates before hashing, unlike the flowers,
			# because unlike the flowers this runs *outside* the field: a negative
			# times an odd multiplier, xored and then made positive, is not the same
			# spread as a positive one, and the north bank came out with a quarter as
			# many shoals as the south. Only visible once the ripples decide where
			# you may fish.
			var noise := absi(((cell.x + BORDER) * 45589)
				^ ((cell.y + BORDER) * 196613)) % 100
			if noise >= SHOAL_CHANCE:
				continue
			_fishing[cell] = true
			spots.append(Grid.cell_to_world(cell))
	_shoals.show_spots(spots)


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


func _player_cell() -> Vector2i:
	return Grid.world_to_cell(_player.position)


func _on_plant_requested() -> void:
	var cell := _player_cell()
	if not Grid.in_bounds(cell, GRID_SIZE) or _crops.has(cell) or _props.has(cell):
		return
	# The house's floor is a floor. Nothing grows on it.
	if _house and _house.covers(cell):
		return
	if not _has_energy(PLANT_ENERGY) or not _player.act(Player.PLANT):
		return
	_spend(PLANT_ENERGY)

	await _player.action_hit

	_tiles[cell].texture = TILLED

	var crop := CropScene.instantiate()
	crop.position = Grid.cell_to_world(cell)
	_entities.add_child(crop)
	_crops[cell] = crop


func _on_gather_requested() -> void:
	var cell := _player_cell()
	var prop: Harvestable = _props.get(cell)
	# Asked before paying: a stripped bush must not cost anything to poke at.
	if not prop or not prop.workable():
		# Nothing to work underfoot. If you are on the bank with the rod out,
		# that same key is a cast rather than a wasted press - which is why
		# fishing needed no key of its own.
		if _held == Toolkit.ROD and _on_the_shore(cell):
			_cast(cell)
		return

	var recipe: Dictionary = Harvestable.KINDS[prop.kind]
	# Too worn out to swing at anything. Picking things up, planting and fishing
	# still work, which is what stops being tired from being a dead end.
	if recipe["action"] == Player.SWING and _tired():
		_hud.deny_energy()
		return
	# Priced with whatever is in your hands, and the tool wears the moment the
	# swing is paid for rather than when it lands - the same instant the energy
	# goes, so one refusal covers both.
	var helping := _helping_tool(prop.kind)
	var cost: int = recipe["energy"]
	if helping != Toolkit.NONE:
		cost = maxi(1, roundi(cost * Toolkit.DISCOUNT))
	if not _has_energy(cost) or not _player.act(recipe["action"]):
		return
	_spend(cost)
	if helping != Toolkit.NONE:
		_wear(helping)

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
	# The one place energy leaves is the one place that can notice you are spent.
	_player.tired = _tired()


## Whether you are standing on the bank: the one ring of border you can walk out
## onto, with your feet on the sand and the water in front of you. Asking the ring
## rather than listing coordinates means the corners come out right for free.
func _on_the_shore(cell: Vector2i) -> bool:
	return _depth_outside_field(cell) == WALKABLE


## Whether any of the river's shoals is within casting distance.
func _shoal_near(cell: Vector2i) -> bool:
	for spot in _fishing:
		if absi(spot.x - cell.x) <= SHOAL_REACH and absi(spot.y - cell.y) <= SHOAL_REACH:
			return true
	return false


## Casts a line, if there is anything down there to cast at. Bare water is refused
## before a thing is spent, the same way a stripped bush is free to poke at: the
## rings already said where the fish are, so this is a mistake the game can simply
## decline. It still flashes, or a refusal and a dead key would look identical.
##
## Unlike everything else that costs energy, a cast that *is* allowed can still come
## back with nothing - and that miss has to say something too, for the same reason.
func _cast(cell: Vector2i) -> void:
	if not _shoal_near(cell):
		_hud.deny_catch()
		return
	if not _has_energy(CAST_ENERGY) or not _player.act(Player.PICK):
		return
	_spend(CAST_ENERGY)
	_wear(Toolkit.ROD)

	await _player.action_hit

	if randi() % 100 < CATCH_CHANCE:
		_on_gathered(&"fish", 1)
	else:
		_hud.deny_catch()


## Puts up the next stage of the shelter, founding one under your feet if there is
## not one yet. Three presses of the same key from bare grass to a roof.
func _on_build_requested() -> void:
	var cell := _player_cell()

	if not _house:
		if not _room_for_house(cell):
			_hud.deny_materials()
			return
		if not _pay_for(House.STAGES[House.FLOOR]):
			return
		_found_house(cell)
		_refresh_craft()
		return

	var stage: int = _house.next_stage()
	# You have to be standing in it. A house you can finish from across the field
	# is a menu entry, not a place.
	if stage == House.DONE or not _house.covers(cell):
		_hud.deny_materials()
		return
	if not _pay_for(House.STAGES[stage]):
		return
	_house.advance()
	_refresh_craft()


## Whether a house centred here would fit: inside the field, and on ground with
## nothing already standing or growing on it.
func _room_for_house(centre: Vector2i) -> bool:
	for cell in House.footprint(centre):
		if not Grid.in_bounds(cell, GRID_SIZE) or _props.has(cell) or _crops.has(cell):
			return false
	return true


func _found_house(centre: Vector2i) -> void:
	_house = House.new()
	_house.origin = centre
	_house.position = Grid.cell_to_world(centre)
	# In `Entities` so the Y sort puts the walls in front of you when you are
	# behind them, the same way it already does with the trees.
	_entities.add_child(_house)
	for cell in House.footprint(centre):
		_tiles[cell].texture = HUT_FLOOR


## Charges a building stage, in materials and in effort, or refuses without taking
## anything. Both halves are checked before either is spent, so a stage can never
## half-happen and leave you paying twice for it.
func _pay_for(stage: Dictionary) -> bool:
	var costs: Dictionary = stage["costs"]
	if not Toolkit.can_pay(_carried, costs):
		_hud.deny_materials()
		return false
	if not _has_energy(stage["energy"]):
		return false
	for resource in costs:
		_carried[resource] -= costs[resource]
		_hud.show_amount(resource, _carried[resource])
	_spend(stage["energy"])
	return true


## Sleeps until dawn. Under a finished roof that is a full night; anywhere else it
## is a night on the ground, which is worth less but is never worth nothing - the
## whole point is that you cannot get stuck without a house.
func _on_rest_requested() -> void:
	# The blink is awaited, so guard against lying down twice while it plays.
	if _resting:
		return
	_resting = true

	var indoors := _house != null and _house.finished() and _house.covers(_player_cell())
	await _hud.blink()

	_clock.skip_to_dawn()
	_energy = MAX_ENERGY if indoors else int(MAX_ENERGY * ROUGH_SLEEP)
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	_resting = false


## Whether the day has caught up with you.
func _tired() -> bool:
	return float(_energy) / MAX_ENERGY <= TIRED_BELOW


## The tool in your hands, if it is the one this job wants and has anything left
## in it. Anything else - empty hands, the wrong tool, a broken one - is
## `Toolkit.NONE`, so the caller has one thing to test.
func _helping_tool(prop_kind: int) -> int:
	if _tools.get(_held, 0) <= 0:
		return Toolkit.NONE
	return _held if Toolkit.KINDS[_held]["helps"] == prop_kind else Toolkit.NONE


## Puts a tool in your hands, or back down if it was already there. Reaching for
## a slot you have made nothing for does nothing at all.
func _hold(kind: int) -> void:
	if not _tools.has(kind):
		return
	_held = Toolkit.NONE if _held == kind else kind
	_show_tools()
	_refresh_craft()


## Uses a tool up by one job, and drops it out of the bag when there is nothing
## left of it.
func _wear(kind: int) -> void:
	_tools[kind] -= 1
	if _tools[kind] <= 0:
		_tools.erase(kind)
		if _held == kind:
			_held = Toolkit.NONE
	_show_tools()


func _on_craft_requested(kind: int) -> void:
	# Asked again here rather than trusting the greyed-out button: the workshop
	# decides what to draw, this decides what happens.
	if not Toolkit.affordable(_carried, kind):
		return

	var costs: Dictionary = Toolkit.KINDS[kind]["costs"]
	for resource in costs:
		_carried[resource] -= costs[resource]
		_hud.show_amount(resource, _carried[resource])

	# Making one you already carry leaves it as good as new instead of handing
	# you a second: two axes of different wear in the same pair of hands is not a
	# decision worth having.
	_tools[kind] = Toolkit.KINDS[kind]["uses"]
	# Straight into empty hands, so the first thing you make is ready to use.
	if _held == Toolkit.NONE:
		_held = kind

	_show_tools()
	_refresh_craft()


func _show_tools() -> void:
	_hud.show_tools(_tools, _held)


func _refresh_craft() -> void:
	_craft.show_state(_carried, _tools, _held, _energy, MAX_ENERGY, _day, _house)


## Dawn no longer hands your energy back - sleeping does, and where you sleep is
## what decides how much. Time passing is not rest.
func _on_day_changed(day: int) -> void:
	_day = day
	_hud.show_day(day)


func _on_gathered(resource: StringName, amount: int) -> void:
	_carried[resource] += amount
	_hud.show_amount(resource, _carried[resource])
```

**`scripts/instructions.gd`**

```gdscript
extends CanvasLayer

## The keys, from the menu. A table rather than a paragraph, and the table is
## data, so adding a key is a line here and nothing else.

## Every key and what it does, in the order you meet them.
const KEYS := [
	["WASD / flechas", "Andar por el campo"],
	["Espacio / Intro", "Plantar en la casilla que pisas"],
	["E / F", "Talar, romper o recoger lo que hay en ella"],
	["1 - 4", "Coger o dejar una herramienta de la barra"],
	["E / F", "Con la caña en la orilla, pescar donde burbujea"],
	["B", "Construir el refugio, una fase cada vez"],
	["R", "Dormir hasta el amanecer"],
	["I / C", "Abrir el taller: personaje, mochila y crafteo"],
	["Esc", "Volver al menú, o cerrar lo que esté abierto"],
]

const KEY_TONE := Color(1.00, 0.87, 0.55)

@onready var _table: GridContainer = $Center/Panel/Box/Table
@onready var _back: Button = $Center/Panel/Box/Back

var _was_focused: Control = null


func _ready() -> void:
	visible = false
	_back.pressed.connect(close)
	for row in KEYS:
		var key := Label.new()
		key.text = row[0]
		key.modulate = KEY_TONE
		_table.add_child(key)
		var what := Label.new()
		what.text = row[1]
		_table.add_child(what)


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event.is_action_pressed("ui_cancel"):
		return
	close()
	# Consumed, or the same Escape would go on to open the quit dialog.
	get_viewport().set_input_as_handled()


func open() -> void:
	# Remember what had the keyboard, so closing this hands it back rather than
	# leaving the menu with nothing selected.
	_was_focused = get_viewport().gui_get_focus_owner()
	visible = true
	_back.grab_focus()


func close() -> void:
	visible = false
	if _was_focused:
		_was_focused.grab_focus()
```

## Y ahora qué

La orilla ya es un sitio y las ondas ya mandan. Lo que sigue sin verse es **la
caña**: el cavernícola lanza con la misma animación con la que recoge un tronco del
suelo, y el hacha y el pico son un descuento invisible en la energía. Esa es la
lección siguiente, y la única de todo el curso que necesita arte nuevo.
