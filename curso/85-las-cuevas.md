# 85. Las cuevas

Al pie de cada uno de los tres macizos de riscos se abre ahora una cueva.
Entras andando por la boca, como por la puerta de una casa, y apareces en
otro sitio: un laberinto oscuro de pasillos de roca. Al fondo de sus pasillos
sin salida hay rocas y obsidiana que picar.

## El arte

Tres piezas de PixelLab:

- **El tileset de la cueva.** Es un `create_topdown_tileset` en modo `pro`, de
  64 píxeles: abajo, suelo de cueva de tierra y grava oscura; arriba, roca de
  pared vista desde arriba. Esta vez usamos la hoja Wang de dieciséis
  baldosas tal cual, porque la versión en formato de Godot viene remuestreada
  al doble. Cada baldosa lleva en sus metadatos qué esquinas son roca.
- **La boca**, un objeto de 96 píxeles: una abertura negra entre peñas grises.
- **El pensamiento al entrar** (`cueva`) usa pictogramas que ya teníamos.

```bash
python3 tools/pixellab.py crop art_src/pixellab/tilesets/tileset_cave_wang.png tileset_cave.png 0,0,256,256
python3 tools/pixellab.py objects art_src/pixellab/objects cave_mouth.png cave_mouth
```

## Un laberinto que se calcula

Como el mundo, la cueva no se guarda: se calcula. `Cave.dig(n)` cava la cueva
número `n` siempre igual, porque su generador de números aleatorios arranca
con una semilla fija:

1. Un laberinto de `MAZE` celdas (15x11). Cada celda es un **bloque** de 2x2
   casillas, y entre dos celdas hay otro bloque, de pared o de pasillo. Así los
   pasillos tienen dos casillas de ancho.
2. Se cava en profundidad: desde la celda de la entrada, se avanza a una
   vecina sin visitar elegida al azar, se derriba la pared entre las dos, y
   cuando no queda adonde ir se vuelve atrás. Salen pasillos largos y
   retorcidos.
3. Se derriba un `LOOPS` por ciento de las paredes entre dos pasillos, para
   que haya más de un camino.
4. Se abre la salida en la pared sur, bajo la primera celda.
5. Cada fondo de saco (una celda con un solo lado abierto) recibe una roca:
   obsidiana el `OBSIDIAN` por ciento de las veces, y si no, un peñasco. A
   veces también hay un peñasco en un pasillo, siempre en una esquina de su
   bloque, para que se pueda pasar al lado.

## Dibujar con una rejilla dual

Una baldosa Wang decide su dibujo por sus cuatro esquinas. Por eso no se pone
una baldosa por bloque: se pone **una baldosa donde se juntan cuatro
bloques**, desplazada medio bloque, y sus cuatro esquinas son esos cuatro
bloques, roca o suelo. `WANG` traduce esas esquinas (NO 1, NE 2, SO 4, SE 8) a
la baldosa de la hoja.

Desde arriba, la roca parecería un suelo enlosado. Por eso, donde una pared
da a un pasillo por el sur, se cuelga bajo ella una franja de la misma roca
más oscura (`FACE`), con una sombra al pie. Las paredes chocan hasta el pie de
esa cara: una caja por cada tramo de roca de cada fila, como el agua.

## Oscuridad

`Clock` multiplica el color del mundo por `Cave.shade`, que es oscuro mientras
estás dentro. Así se aprovechan las `NightLight`, que se encienden solas
cuanto más oscuro está: él lleva una luz amplia (`NightLight.lamp`) y en la
salida entra la luz del día.

<!-- código: scripts/cave.gd -->
**`scripts/cave.gd`**

```gdscript
class_name Cave
extends Node2D

## A cave: through a mouth in the crags (`MOUTHS`) and into a maze of rock,
## somewhere far off the map like the rooms are, with stone and obsidian to
## quarry in its dead ends.
##
## A cave is worked out, not drawn: a maze of `MAZE` cells dug by a seeded
## depth-first walk, with a few walls knocked through so there is more than
## one way round. Each of its cells is a `BLOCK` of rock or floor two cells
## of the grid a side, which is what makes the corridors two cells wide, and
## it is drawn with PixelLab's Wang tileset on a grid offset by half a block
## (the dual grid): each tile sits where four blocks meet, and its four
## corners are those four blocks, rock or floor. Nothing about it is saved,
## because the same seed digs the same cave; what you quarried in it is in
## `main.gd`'s `_worked` like anything else, under cells nothing else has.

## The cave tileset: PixelLab's own sheet of sixteen 64-px tiles, a corner
## each rock (`upper`) or floor (`lower`), in the order its metadata gives.
const TILES := preload("res://assets/tileset_cave.png")
## The tile for each set of rock corners: NW 1, NE 2, SW 4, SE 8.
const WANG := {0: 6, 1: 5, 2: 2, 3: 3, 4: 10, 5: 1, 6: 4, 7: 13,
	8: 7, 9: 14, 10: 11, 11: 0, 12: 9, 13: 8, 14: 15, 15: 12}
const TILE := 64
const ROW := 4

## The cave mouths, each a cell of open ground at the foot of a crag, rock
## right above it: one per massif of `World.CRAGS`. A cave's number is its
## place here.
const MOUTHS: Array[Vector2i] = [Vector2i(152, 208), Vector2i(225, 52), Vector2i(58, 259)]
## The mouth's picture (PixelLab), standing on its cell with its foot this far
## below the cell's middle, and how close to that foot walking in takes you.
const MOUTH := preload("res://assets/cave_mouth.png")
const MOUTH_BASE := 43.0
const MOUTH_FOOT := 10.0
const ENTER := 12.0
## The rock either side of the opening, as boxes this size, this far from the
## middle: the opening between is the way in.
const MOUTH_SIDE := Vector2(30.0, 22.0)
const MOUTH_GAP := 12.0

## Where the caves are: a column of their own beside the rooms' (`Interior.AT`),
## one every `SPACING`, so none of them is anywhere the world is.
const AT := Vector2(-12288.0, -4096.0)
const SPACING := Vector2(0.0, -4096.0)
## The maze, in maze cells (each a block, with a block of wall or passage
## between two), a block in grid cells, and how many walls in a hundred are
## knocked through.
const MAZE := Vector2i(15, 11)
const BLOCK := 2
const LOOPS := 12
## What is in a dead end, in a hundred: obsidian, else a boulder; and how
## often a boulder is in a passage too.
const OBSIDIAN := 45
const BOULDERS := 6
## How long a quarried rock takes to be there again: the cave is still
## rock, and what was in the end of a passage comes back to be found.
const REGROWS := Clock.DAY * 3.0
## How far the rock face under a wall comes down, in pixels, and how dark.
const FACE := 18.0
const FACE_TINT := Color(0.55, 0.50, 0.48)
const FOOT := Color(0.0, 0.0, 0.0, 0.45)
## How dark it is in a cave, over whatever the hour's tint is (`Clock`), and
## the light he can see by: a fire's, but wider, carried with him, and the
## daylight at the way out.
const DARK := Color(0.34, 0.33, 0.40)
const SEES := 250.0
const DAYLIGHT := 140.0

## The cave being drawn, if he is in one, for `Clock` to darken the world by.
static var shade := Color.WHITE

var index := 0
## Rock (1) or floor (0) per block, a row at a time.
var _rock := PackedByteArray()
var _size := Vector2i.ZERO
## Cell -> the `Harvestable` kind standing there as the cave was dug.
var _rocks := {}
var _exit := Vector2i.ZERO
var _walls: StaticBody2D
var _lamp: NightLight
var player: Node2D


## The cave of the mouth with this number, dug and drawn, its walls up.
static func dig(number: int) -> Cave:
	var cave := Cave.new()
	cave.index = number
	cave.position = AT + SPACING * number
	cave._carve()
	cave._wall_in()
	return cave


## Which cave a cell is in, or -1: every cave's cells are far from the
## world's and from each other's.
static func holding(cell: Vector2i) -> int:
	# Every cell of the world, and of the rooms, is east of the caves: the
	# question is asked of every cell a villager's path looks at.
	if cell.x >= int(AT.x) / Grid.TILE_SIZE.x + (MAZE.x * 2 + 1) * BLOCK:
		return -1
	var size := (MAZE * 2 + Vector2i.ONE) * BLOCK
	for number in MOUTHS.size():
		var first := Grid.world_to_cell(AT + SPACING * number)
		if Rect2i(first, size).has_point(cell):
			return number
	return -1


## The mouth with its foot on this cell, if any.
static func mouth_at(cell: Vector2i) -> int:
	return MOUTHS.find(cell)


## The mouth with this number as it stands in the world: its picture, and
## its rocks either side of the opening as solid as they look.
static func mouth(number: int) -> Node2D:
	var stand := Node2D.new()
	stand.position = mouth_spot(number)
	var picture := Sprite2D.new()
	picture.texture = MOUTH
	picture.offset = Vector2(0.0, -MOUTH_BASE)
	stand.add_child(picture)
	var rocks := StaticBody2D.new()
	for x: float in [-MOUTH_SIDE.x - MOUTH_GAP, MOUTH_GAP]:
		rocks.add_child(Grid.box(Rect2(Vector2(x, -MOUTH_SIDE.y), MOUTH_SIDE)))
	stand.add_child(rocks)
	return stand


## Whether a cell is too near a mouth for anything to grow on it.
static func by_mouth(cell: Vector2i) -> bool:
	for at in MOUTHS:
		var off := cell - at
		if absi(off.x) <= 2 and off.y >= -1 and off.y <= 1:
			return true
	return false


## Where its picture stands, and the point walking up to which takes you in.
static func mouth_spot(number: int) -> Vector2:
	return Grid.cell_to_world(MOUTHS[number]) + Vector2(0.0, MOUTH_FOOT)


## And where you come back out: a step below it, facing away.
static func outside(number: int) -> Vector2:
	return Grid.cell_to_world(MOUTHS[number] + Vector2i.DOWN)


func _carve() -> void:
	_size = MAZE * 2 + Vector2i.ONE
	_rock.resize(_size.x * _size.y)
	_rock.fill(1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7919 * (index + 1)
	# A depth-first dig from the maze cell over the way in: the walk goes on
	# from wherever it last got to, so the passages are long and wind.
	var start := Vector2i(MAZE.x / 2, MAZE.y - 1)
	var seen := {start: true}
	var stack: Array[Vector2i] = [start]
	_open(_block(start))
	var steps: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
	while not stack.is_empty():
		var here: Vector2i = stack[stack.size() - 1]
		var ways: Array[Vector2i] = []
		for step in steps:
			var next := here + step
			if Rect2i(Vector2i.ZERO, MAZE).has_point(next) and not seen.has(next):
				ways.append(next)
		if ways.is_empty():
			stack.pop_back()
			continue
		var next: Vector2i = ways[rng.randi() % ways.size()]
		seen[next] = true
		_open(_block(here) + (next - here))
		_open(_block(next))
		stack.append(next)
	# A few walls between two passages knocked through, so that a dead end is
	# not the only way to find out you went wrong.
	for y in range(1, _size.y - 1):
		for x in range(1, _size.x - 1):
			var wall := Vector2i(x, y)
			if (x + y) % 2 == 1 and _is_rock(wall) and rng.randi() % 100 < LOOPS:
				var across := not _is_rock(wall + Vector2i.LEFT) and not _is_rock(wall + Vector2i.RIGHT)
				var down := not _is_rock(wall + Vector2i.UP) and not _is_rock(wall + Vector2i.DOWN)
				if across or down:
					_open(wall)
	# The way out, through the south wall under the first passage.
	_exit = _block(start) + Vector2i.DOWN
	_open(_exit)
	# Rock to quarry: in every dead end but the one you came in by, and now
	# and then in a passage, always in a corner of its block so the passage
	# stays open past it.
	for y in MAZE.y:
		for x in MAZE.x:
			var block := _block(Vector2i(x, y))
			var open := 0
			for step in steps:
				open += 0 if _is_rock(block + step) else 1
			var kind := Harvestable.GONE
			if Vector2i(x, y) == start:
				continue
			if open == 1:
				kind = Harvestable.OBSIDIAN if rng.randi() % 100 < OBSIDIAN else Harvestable.ORE
			elif rng.randi() % 100 < BOULDERS:
				kind = Harvestable.ORE
			if kind != Harvestable.GONE:
				var corner := Vector2i(rng.randi() % BLOCK, rng.randi() % BLOCK)
				_rocks[first_cell() + block * BLOCK + corner] = kind


func _block(maze: Vector2i) -> Vector2i:
	return maze * 2 + Vector2i.ONE


func _open(block: Vector2i) -> void:
	_rock[block.y * _size.x + block.x] = 0


func _is_rock(block: Vector2i) -> bool:
	if not Rect2i(Vector2i.ZERO, _size).has_point(block):
		return true
	return _rock[block.y * _size.x + block.x] == 1


## The grid cell of the cave's top-left corner.
func first_cell() -> Vector2i:
	return Grid.world_to_cell(position)


## Whether feet can be on a cell of it.
func walkable(cell: Vector2i) -> bool:
	return not _is_rock(_block_of(cell))


func _block_of(cell: Vector2i) -> Vector2i:
	var local := cell - first_cell()
	return Vector2i(floori(local.x / float(BLOCK)), floori(local.y / float(BLOCK)))


## What the cave put on a cell when it was dug.
func rock_at(cell: Vector2i) -> int:
	return _rocks.get(cell, Harvestable.GONE)


## Every cell with rock to quarry, for `main.gd` to stand them up.
func rocks() -> Array:
	return _rocks.keys()


## The whole cave in world pixels, for the camera to stop at.
func view() -> Rect2:
	var half := Grid.TILE_SIZE * 0.5
	return Rect2(position - half, Vector2(_size * BLOCK) * Grid.TILE_SIZE)


## Where you stand coming in: inside, just over the way out.
func arrival() -> Vector2:
	var cell := first_cell() + (_exit + Vector2i.UP) * BLOCK + Vector2i(0, 1)
	return Grid.cell_to_world(cell) + Vector2(Grid.TILE_SIZE.x * 0.5, 0.0)


## Whether he has walked down into the way out.
func leaving(at: Vector2) -> bool:
	return _block_of(Grid.world_to_cell(at)) == _exit


func _ready() -> void:
	# The daylight at the way out, so that it is found again from inside.
	var day := NightLight.lamp(DAYLIGHT, Color(0.95, 0.92, 0.80))
	day.position = to_local(Grid.cell_to_world(first_cell() + _exit * BLOCK + Vector2i.ONE)) \
		- Grid.TILE_SIZE * 0.5
	add_child(day)
	_lamp = NightLight.lamp(SEES, Color(1.0, 0.82, 0.62))
	add_child(_lamp)


## Dark while he is in it, and the light he sees by goes with him.
func enter(walker: Node2D) -> void:
	player = walker
	shade = DARK


func leave() -> void:
	player = null
	shade = Color.WHITE


func _process(_delta: float) -> void:
	if player:
		_lamp.position = to_local(player.position)


## The walls: a box per run of rock in each row of blocks, down to the foot
## of the rock face drawn under it, so you stop where the rock is seen to
## stand.
func _wall_in() -> void:
	_walls = StaticBody2D.new()
	add_child(_walls)
	var side := Vector2(Grid.TILE_SIZE) * BLOCK
	var corner := -Grid.TILE_SIZE * 0.5
	for y in _size.y:
		var run := -1
		for x in _size.x + 1:
			var rock := x < _size.x and _is_rock(Vector2i(x, y))
			if rock and run < 0:
				run = x
			elif not rock and run >= 0:
				var rect := Rect2(corner + Vector2(run, y) * side,
					Vector2((x - run) * side.x, side.y + FACE))
				_walls.add_child(Grid.box(rect))
				run = -1


func _draw() -> void:
	var side := Vector2(Grid.TILE_SIZE) * BLOCK
	# Block (0, 0) covers the first two cells each way, so its middle is a
	# half-cell in from the corner; a tile goes between four middles.
	var middle := Grid.TILE_SIZE * 0.5
	for y in _size.y + 1:
		for x in _size.x + 1:
			var mask := 0
			if _is_rock(Vector2i(x - 1, y - 1)):
				mask |= 1
			if _is_rock(Vector2i(x, y - 1)):
				mask |= 2
			if _is_rock(Vector2i(x - 1, y)):
				mask |= 4
			if _is_rock(Vector2i(x, y)):
				mask |= 8
			var slot: int = WANG[mask]
			var source := Rect2(Vector2(slot % ROW, slot / ROW) * TILE, Vector2(TILE, TILE))
			draw_texture_rect_region(TILES, Rect2(middle + Vector2(x - 1, y - 1) * side, side),
				source)
	# The rock's face, wherever a wall stands over a passage: a strip of the
	# rock itself, darkened, hanging from the edge, and a shadow at its foot.
	var rock := Rect2(Vector2(WANG[15] % ROW, WANG[15] / ROW) * TILE, Vector2(TILE, FACE))
	var corner := -Grid.TILE_SIZE * 0.5
	for y in _size.y - 1:
		for x in _size.x:
			if _is_rock(Vector2i(x, y)) and not _is_rock(Vector2i(x, y + 1)):
				var top := corner + Vector2(x, y + 1) * side
				draw_texture_rect_region(TILES, Rect2(top, Vector2(side.x, FACE)), rock, FACE_TINT)
				draw_rect(Rect2(top + Vector2(0.0, FACE), Vector2(side.x, 3.0)), FOOT)
```
<!-- /código -->

<!-- código: scripts/clock.gd -->
**`scripts/clock.gd`** (cambios)

```gdscript
func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= SECONDS_PER_PHASE:
		_elapsed -= SECONDS_PER_PHASE
		_advance()

	# Slide towards the next moment's colour instead of cutting to it. Two
	# minutes is long enough that a jump would read as a bug, and the slide is
	# what makes dusk feel like dusk falling. A rainy day greys it all
	# (`Weather.tint`), and a cave is dark whatever the hour (`Cave.shade`).
	var next := (_phase + 1) % PHASES.size()
	color = PHASES[_phase]["tint"].lerp(PHASES[next]["tint"],
		_elapsed / SECONDS_PER_PHASE) * Weather.tint * Cave.shade
	tint = color
```
<!-- /código -->

<!-- código: scripts/night_light.gd -->
**`scripts/night_light.gd`** (cambios)

```gdscript
static func aura() -> NightLight:
	...


## A light to see by where it is always dark - a cave's: as strong as a
## fire's, barely trembling, `reach` round.
static func lamp(reach: float, colour: Color) -> NightLight:
	return _made(reach, colour, 1.0, 0.02)
```
<!-- /código -->

## Entrar y salir

Las cuevas están lejos del mapa, en su propia columna (`Cave.AT`), igual que
las habitaciones. `main.gd` las cava todas al empezar, y pone sus bocas en
`Entities`. La boca tiene una caja de roca a cada lado de la abertura, y
`World.prop_at` no hace crecer nada justo delante (`Cave.by_mouth`).

- `_enter_cave` funciona como `_go_in`: un parpadeo, el suelo escondido. Pone
  en pie las rocas de la cueva con `Streamer.place`, porque ningún barrido del
  mundo llega hasta allí. La cámara le sigue, limitada a la roca de la cueva.
- Dentro, `_cave` no es nulo y `_indoors` es verdadero, pero no hay `_room`.
  Por eso `_homes` pregunta por `_room` y no deja guardar todo desde una
  cueva.
- La tecla de acción (`_intent_in_cave`) pica lo que tienes delante y te deja
  comer. El clic lleva por el laberinto con `Route`.
- Pisar el bloque de la salida llama a `_leave_cave`, que vuelve a barrer el
  mundo con `_stream`. Ese barrido suelta las rocas de la cueva.

Lo que picas queda en `_worked`, como cualquier otra cosa: las casillas de la
cueva no son de nadie más. `_prop_kind` le pregunta a la cueva qué había en
una casilla suya (`Cave.holding`), y lo que se acaba vuelve a crecer a los
`REGROWS` (tres días). Una partida guardada dentro de una cueva se guarda en
su boca (`_outside`).

<!-- código: scripts/streamer.gd -->
**`scripts/streamer.gd`** (cambios)

```gdscript
func add_fire_wall(fire: Campfire) -> void:
	...


## A prop on a cell no sweep reaches - a cave's - brought in by hand with its
## trunk, and let go by the next sweep like any other, since no square of the
## world has it in.
func place(cell: Vector2i, kind: int) -> void:
	_add_prop(cell, kind)
	_add_trunk(cell)
```
<!-- /código -->

<!-- código: scripts/world.gd -->
**`scripts/world.gd`** (cambios)

```gdscript
## Which prop stands on a cell, or `Harvestable.GONE` for bare ground. The same
## roll for every zone, read against that zone's own scatter, so the forest and
## the plain differ by a row in the table and nothing else.
static func prop_at(cell: Vector2i) -> int:
	if in_clearing(cell) or on_road(cell) or Cave.by_mouth(cell):
		return Harvestable.GONE
	var zone := zone_at(cell)
	# Near a frontier, rolled against a neighbour's scatter as often as not:
	# the cell `MINGLE` cells or less away that this one's dice point at. The
	# further from the frontier, the fewer of those land across it, which is
	# what makes the trees thin out rather than stop.
	if zone in BLENDS:
		var other := zone_at(cell + Vector2i(roll(cell, 6067) % (MINGLE * 2 + 1) - MINGLE,
			roll(cell, 8111) % (MINGLE * 2 + 1) - MINGLE))
		if other in BLENDS:
			zone = other
	var finds: Dictionary = ZONES[zone]["finds"]
	if finds.is_empty():
		return Harvestable.GONE
	var noise := roll(cell, 32452843)
	var edge := 0
	for kind in finds:
		edge += finds[kind]
		if noise < edge:
			# Nothing on a bank: a tree or a rock on the cell beside the water
			# stood out over it, its foot past the turf's ragged edge.
			return Harvestable.GONE if _by_water(cell) else kind
	return Harvestable.GONE
```
<!-- /código -->

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
var _indoors := false
## The caves (`Cave`, by their mouth's number), and the one he is in: inside
## one he is `_indoors` too, with no `_room`.
var _caves := {}
var _cave: Cave = null


func _ready() -> void:
	# A faint light of his own, for the night: see `NightLight`.
	_player.add_child(NightLight.aura())
	# The corner map asks for what it shows as it draws, like the villagers'
	# `can_stand`: where he is, the buildings, and the mission being followed.
	_hud.watch_map(func() -> Vector2: return _player.position, _snapshots,
		func() -> Array: return _fires.keys(),
		func() -> Dictionary: return _tracked_mission(_missions()))
	_hud.watch_people(_village.about_now, _beckoning)
	_player.position = Grid.cell_to_world(World.START)
	_player.gather_requested.connect(_on_gather_requested)
	# He knows when a foot lands; this knows what it lands on.
	_player.stepped.connect(_on_stepped)
	_hud.use_sound(_sound)
	_thought.use_sound(_sound)
	_limit_camera()
	# Footprints go on the ground, over the grass and under whatever stands on it.
	_tracks = Tracks.new()
	_ground.add_child(_tracks)
	_says = Speech.new()
	_says.hushed_by_escape = false
	_player.add_child(_says)
	# What he says out loud the first time, and the key it is about lit up.
	_thought.use_voice(_says, func(key: StringName, word: String) -> void:
		_hud.spotlight(key, word, _says), _hud.unspot)
	# The flowers stand among everything else, sorted by their base; the ground
	# decides which there are, and puts them here.
	var flowers := Node2D.new()
	flowers.name = "Flowers"
	flowers.y_sort_enabled = true
	_entities.add_child(flowers)
	_ground.flowers = flowers
	_stand_in_front()
	# The hearth is there before anything else, saved game or not: it is part of
	# the place, not something you made. So is the plot the house goes on, staked
	# out and waiting: a house with nothing built is that.
	_place_fire(World.HEARTH)
	_found_house(World.PLOT)
	# Told what it may not work out for itself, and kept as a child so it goes
	# with the scene.
	_village.entities = _entities
	_village.player = _player
	_village.clock = _clock
	_village.tracks = _tracks
	_village.room_for = _room_for_folk
	_village.open = func(cell: Vector2i) -> bool: return _walkable(cell) and not _blocked(cell)
	_village.footprint = _footprint
	_village.kind_at = _prop_kind
	_village.ground = _step_at
	_player.climb.ground = _step_at
	_village.door = Grid.world_to_cell(_house.position + House.OUTSIDE)
	_village.dialogue = _dialogue
	_village.raining = func() -> bool: return _weather.kind == Weather.RAIN
	add_child(_village)
	_player.get_node("Camera2D").add_child(_weather)
	_streamer.entities = _entities
	_streamer.player = _player
	_streamer.clock = _clock
	_streamer.walls = _walls
	_streamer.shoals = _shoals
	_streamer.kind_at = _prop_kind
	_streamer.taken = func(cell: Vector2i) -> bool:
		return _crops.has(cell) or _fires.has(cell) or _placed.has(cell) or _covered(cell)
	_streamer.untouched = func(cell: Vector2i) -> bool:
		return not (_worked.has(cell) or _tilled.has(cell) or _crops.has(cell)
			or _fires.has(cell) or _placed.has(cell) or _covered(cell))
	_streamer.decked = func(cell: Vector2i) -> bool: return _decks.has(cell)
	_streamer.fires = func() -> Array: return _fires.values()
	_streamer.moved = func() -> Dictionary: return _fished
	_streamer.wire = _wire_prop
	_streamer.oaks = func() -> bool:
		return _village.state(Folk.ELDER) >= Folk.HOUSED
	add_child(_streamer)
	# Under the entities, so he is drawn over the floor.
	_rooms = Interior.build_all()
	for kind: int in _rooms:
		add_child(_rooms[kind])
		move_child(_rooms[kind], _entities.get_index())
	# The caves too, and their mouths in the crags.
	for number in Cave.MOUTHS.size():
		_caves[number] = Cave.dig(number)
		add_child(_caves[number])
		move_child(_caves[number], _entities.get_index())
		_entities.add_child(Cave.mouth(number))
	# The cook keeps his fire in: it is what he cooks on.
	_rooms[House.CANTINA].lit = true
	_clock.phase_changed.connect(_hud.show_phase)
	# Every two minutes, and at dawn after a night slept through, which is often
	# enough for something that takes a day.
	_clock.phase_changed.connect(func(_phase: int) -> void: _regrow())
	_clock.phase_changed.connect(func(_phase: int) -> void: _spring_trap())
	# Deferred, so that at dawn the day turns over first (`_on_day_changed`:
	# the village eaten, nothing brought home yet) and they set off knowing it.
	_clock.phase_changed.connect(_village.send, CONNECT_DEFERRED)
	_village.brought.connect(_on_brought)
	_village.led.connect(_on_led)
	_clock.phase_changed.connect(_warn_short)
	# Bees are out in the day only. Theirs is a flag rather than a question,
	# because there are as many of them as there are flowers with bees in view.
	_clock.phase_changed.connect(func(phase: int) -> void:
		Bees.out = not Clock.PHASES[phase]["night"])
	# The fire in a villager's room burns while they are in for the night.
	_clock.phase_changed.connect(func(phase: int) -> void:
		for room: Interior in _rooms.values():
			if room.burns_at_night():
				room.lit = Clock.PHASES[phase]["night"])
	_clock.day_changed.connect(_on_day_changed)
	_clock.announce()
	_hud.tool_picked.connect(_hold)
	_hud.item_picked.connect(func() -> void: _hold(_bag.item))
	_craft.tool_picked.connect(_hold)
	_bench.craft_requested.connect(_on_craft_requested)
	_craft.seed_picked.connect(_sow_with)
	_craft.dish_picked.connect(_take_dish)
	_craft.work_picked.connect(_take_up)
	_craft.store_all.connect(_store_all)
	_craft.mission_tracked.connect(func(id: int) -> void:
		_tracking = id
		_refresh_craft())
	_show_tools()
	_show_seeds()
	_refresh_craft()
	_quit.save_requested.connect(func() -> void: _slots.open_to_save(_title, _slot))
	_quit.help_requested.connect(_help.open)
	_slots.chosen.connect(_save)
	_slots.retitled.connect(func(slot: int, title: String) -> void:
		if slot == _slot:
			_title = title)
	for resource in _bag.carried:
		_show_stock(resource)
	if SaveGame.resume != SaveGame.NEW:
		_slot = SaveGame.resume
		SaveGame.resume = SaveGame.NEW
		_load(SaveGame.read(_slot))
	else:
		_wake()


func _process(_delta: float) -> void:
	# Spoken to, he listens: no walking and no keys until they are done.
	_player.listening = _village.speaking()
	# The village's panel says what the stores hold now, whatever emptied or
	# filled them - a heap, a price, a building - not what they held at dawn.
	# It rebuilds only when something changed.
	_hud.show_village(_upkeep(), _in_stores(), _upset, _tomorrow())
	if _crossing:
		return
	Cursor.point(_pointer())
	_show_ghost()
	# A work clicked down out of reach: set down once he is beside it, or
	# forgotten if he went elsewhere.
	if _set_at != NOWHERE and not _player.following() and _free():
		var at := _set_at
		_set_at = NOWHERE
		if _beside(at) and _can_set(at):
			_set_down(at)
	if _cave:
		if _cave.leaving(_player.position):
			_leave_cave()
			return
		_aim(_player_cell())
		_name_action()
		return
	if _indoors:
		if _room.leaving(_player.position):
			_go_out()
			return
		var host := _village.host
		# The heap lights up when the key would put what you carry on it, the way
		# a tree lights up when it would fell it: otherwise a store is a corner of
		# a picture you would have to be told about. And it wins over the one
		# who works here, whose bench is never far from it.
		_room.store_lit = not _storable().is_empty()
		# And it is as full as it is: spending what is in it, anywhere, empties it.
		_room.fill(_heap_of(_inside_of))
		if host:
			host.highlight(not _room.store_lit and _village.ahead(true) == host)
		# Quiet while he is talking: the two balloons hang in the same place.
		_room.ask(_room.near_hearth(_player.position) and not _says.busy(), RELIGHT)
		_name_action()
		# At his own hearth for the first time: what lighting it is for, and,
		# once it burns, what it lets him do.
		if _room.kind == House.HOME and _room.at_hearth(_player.position):
			_thought.think(&"dormir_casa" if _room.lit else &"hogar")
		return
	if not _building:
		for building: House in _all:
			if building.at_door(_player.position):
				_go_in(building)
				return
		for number in Cave.MOUTHS.size():
			if _player.position.distance_to(Cave.mouth_spot(number)) < Cave.ENTER:
				_enter_cave(number)
				return
	_village.tend(_building)
	_watch_offer()
	_tend_bear()
	var beckoning := _beckoning()
	for who: int in _village.folk:
		_village.folk[who].beckons = who in beckoning
	if _hearth_due and not (_building or _handing or _resting or _player.walking_to()):
		_hearth_due = false
		if _thought.think(&"cansado"):
			_show_hearth()
	var cell := _player_cell()
	_aim(cell)
	_name_action()
	_see_through(cell)
	_mark_plot(cell)
	_mark_reach(cell)
	# A cold fire near you asks for its wood; a burning one, the first time you
	# come back to one, says over itself what a night beside it is worth - the
	# fire's to explain, not his to think.
	var beside: Campfire = null
	for fire: Campfire in _fires.values():
		var near := fire.position.distance_to(_player.position) < FIRE_ASKS
		fire.ask(not _building and near, RELIGHT)
		if near and fire.lit():
			beside = fire
	if _plinth:
		_plinth.ask(not _building
			and _plinth.position.distance_to(_player.position) < Statue.ASKS)
	if not beside:
		_left_fire = true
	elif _left_fire:
		var line: Array = _thought.learn(&"junto_al_fuego")
		if not line.is_empty():
			beside.say(line)
	for building: House in _all:
		# Not while building it: walking round it is walking behind it, and the
		# roof fading in and out on the way round is not something to watch.
		building.show_inside(building.covers(cell) and not _building)
		var wanted := building.needs()
		var shown := building == _showing
		# What a building still wants is always up over it, from wherever it can
		# be seen: a list you had to walk back to read was a list you forgot.
		# Only the one going up says nothing, because it has everything.
		building.ask(shown or not (_building and building == _site))
		# The plot nobody has started on pulses while you carry something for it,
		# and while the camera has gone over to show it to you.
		building.beckon(shown or building.next_stage() == 0 and building.given.is_empty()
			and not _building and _carries_any(wanted))

	# Turning on the spot changes what the key would act on, so it counts as
	# arriving somewhere new - and it has to, because a solid tree is a tree you
	# can only ever face. Pressed up against one, your cell never changes again.
	var look := _player.facing_step()
	if cell == _cell and look == _look:
		return
	if cell != _cell:
		_look_around(cell)
	_cell = cell
	_look = look
	var zone := World.zone_at(cell)
	# Somewhere too small to be a place - a brook - is the place either side.
	if World.ZONES[zone].get("quiet", false) and _zone >= 0:
		zone = _zone
	if zone != _zone:
		_zone = zone
		# Asked rather than remembered, because the jukebox already ignores
		# being asked for what it is playing.
		_jukebox.play(World.ZONES[zone]["music"])
	var chunk := _chunk_of(cell)
	if chunk != _chunk:
		_chunk = chunk
		_stream()
	_notice(cell)


## The points he walks through to get to `point`: round what is in the way
## (`Route`), as near as he can get if he cannot get there, and in through the
## door of a finished building clicked on. Indoors straight there - a room is
## one open floor - and never asking `World`, which does not know rooms.
func _way_to(point: Vector2) -> Array[Vector2]:
	var straight: Array[Vector2] = [point]
	if _cave:
		var open := func(cell: Vector2i) -> bool:
			return _cave.walkable(cell) and not Harvestable.blocks(_prop_kind(cell))
		return Route.points(_player.position,
			Route.find(_player_cell(), Grid.world_to_cell(point), open), point, open)
	if _indoors:
		return straight
	var to := Grid.world_to_cell(point)
	if to == _player_cell():
		return straight
	var stand := func(cell: Vector2i) -> bool:
		return _walkable(cell) and not _blocked(cell)
	var way := Route.points(_player.position, Route.find(_player_cell(), to, stand),
		point, stand)
	for building: House in _all:
		if building.finished() and building.blocks(to):
			way.append(building.position + building.row()["door"].get_center())
	return way


func _go_out() -> void:
	...


## Into a cave, behind a blink like a door: the ground put away as for a
## room, the cave's rock stood up where it has not been quarried (or has come
## back), and the camera free to follow him round it, stopped at its rock.
func _enter_cave(number: int) -> void:
	_crossing = true
	await _hud.blink()
	_indoors = true
	_cave = _caves[number]
	_weather.indoors = true
	_hud.show_minimap(false)
	_ground.visible = false
	_ground.process_mode = Node.PROCESS_MODE_DISABLED
	for cell: Vector2i in _cave.rocks():
		var kind := _prop_kind(cell)
		if kind != Harvestable.GONE and not _streamer.props.has(cell):
			_streamer.place(cell, kind)
	_player.position = _cave.arrival()
	_player.face(Vector2.UP)
	_cave.enter(_player)
	var camera: Camera2D = _player.get_node("Camera2D")
	var view := _cave.view()
	camera.limit_left = int(view.position.x)
	camera.limit_top = int(view.position.y)
	camera.limit_right = int(view.end.x)
	camera.limit_bottom = int(view.end.y)
	camera.reset_smoothing()
	_thought.think(&"cueva")
	_crossing = false


## And out at its mouth, the world streamed back round him - which lets the
## cave's rocks go, since no square of the world has them in.
func _leave_cave() -> void:
	_crossing = true
	await _hud.blink()
	_indoors = false
	_weather.indoors = false
	_hud.show_minimap(true)
	_ground.visible = true
	_ground.process_mode = Node.PROCESS_MODE_INHERIT
	_player.position = Cave.outside(_cave.index)
	_cave.leave()
	_cave = null
	_player.face(Vector2.DOWN)
	_stream()
	_limit_camera()
	_player.get_node("Camera2D").reset_smoothing()
	_crossing = false


## Listens to a prop the streamer has brought in.
func _wire_prop(prop: Harvestable, cell: Vector2i) -> void:
	prop.gathered.connect(_on_gathered.bind(Grid.cell_to_world(cell)))
	prop.found.connect(_on_found.bind(prop))
	# Both of these write down what the world can no longer tell you: what this
	# cell has turned into, and that it is empty now.
	prop.became.connect(func(next: int) -> void:
		# What it was, read before it is overwritten: by the time `became` arrives
		# the prop has already changed, so asking the prop would compare the new
		# kind with itself and the walls would never come down.
		var was := _prop_kind(cell)
		_worked[cell] = next
		var wait: float = Harvestable.KINDS[next]["after"]
		if wait > 0.0:
			_regrows[cell] = _clock.now() + wait
		# A tree that has just become a log is a wall that has to come down. The
		# walls are otherwise only rebuilt when you cross a chunk, which would
		# leave you shoving at the ghost of something you had already felled.
		if Harvestable.blocks(was) != Harvestable.blocks(next):
			_streamer.retrunk(cell))
	prop.emptied.connect(func() -> void:
		_worked[cell] = Harvestable.GONE
		# A cave's rock is there again in a few days: it is rock all the way.
		if Cave.holding(cell) >= 0:
			_regrows[cell] = _clock.now() + Cave.REGROWS
		_streamer.forget(cell))


## Grows back whatever has waited long enough. Through the prop when it is
## standing near you, so it is seen to change and `became` writes it down; straight
## into `_worked` when it is not, and the stream finds it grown when you return.
## Fish come back to a shoal fished out long enough ago, too, seen next time the
## water is streamed.
func _regrow() -> void:
	var now := _clock.now()
	for cell: Vector2i in _fished.keys():
		if now - _fished[cell][1] >= FISH_BACK:
			_fished.erase(cell)
	for cell: Vector2i in _regrows.keys():
		if _regrows[cell] > now:
			continue
		_regrows.erase(cell)
		var number := Cave.holding(cell)
		if number >= 0:
			# Back to what the cave was dug with, and stood up if he is in it.
			_worked.erase(cell)
			if _cave and _cave.index == number and not _streamer.props.has(cell):
				_streamer.place(cell, _prop_kind(cell))
			continue
		var prop: Harvestable = _streamer.props.get(cell)
		if prop:
			prop.grow_back()
		else:
			_worked[cell] = Harvestable.KINDS[_worked[cell]]["becomes"]


## What stands on a cell now: what you made of it, or what the world grew there.
## Asked as a question first rather than `_worked.get(cell, World.prop_at(cell))`,
## which works out the world's answer even when it is not wanted - and this is
## asked from inside every villager's path search.
func _prop_kind(cell: Vector2i) -> int:
	if _worked.has(cell):
		return _worked[cell]
	var number := Cave.holding(cell)
	if number >= 0:
		return _caves[number].rock_at(cell)
	return World.prop_at(cell)


## What the action key would do right now, and the word for it: `[verb,
## Callable]`, or empty for nothing. The one place that decides, read by the key
## (`_on_gather_requested`) and by the button that names it (`_name_action`), so
## the word on the button is never a guess at what the key will do - it is the
## same answer, asked twice. The questions are asked in the order things win:
## whoever is in front of you before anything on the ground, because you would
## not pick a pebble up while somebody is talking to you.
func _intent() -> Array:
	if _cave:
		return _intent_in_cave()
	if _indoors:
		return _intent_indoors()
	# Offered to take you on their errand: the key is yes.
	if _offered >= 0 and _village.folk.has(_offered) \
			and _village.folk[_offered].position.distance_to(_player.position) <= Village.FORGET:
		return ["Ir con %s" % Folk.KINDS[_offered]["name"], _accept_errand.bind(_offered)]
	var person := _village.ahead(false)
	if person:
		return ["Hablar con %s" % Folk.KINDS[person.who]["name"], _talk.bind(person)]
	var errand := _find_at_hand()
	if errand >= 0:
		return [Errand.KINDS[_errands[errand]["find"]]["verb"], _pick_find.bind(errand)]
	var bone := _bone_at_hand()
	if bone != Errand.NOWHERE:
		return ["Recoger hueso", _pick_bone.bind(bone)]
	if _plinth and _statue["carried"] > 0 \
			and _plinth.position.distance_to(_player.position) < Statue.REACH:
		return ["Poner huesos", _give_bones]
	var body := _carcass_at_hand()
	if body:
		return ["Recoger carne", _pick_meat.bind(body)]
	if _bag.held == Toolkit.SPEAR and _bag.tools.get(Toolkit.SPEAR, 0) > 0:
		var prey := _prey()
		if prey:
			return [Toolkit.KINDS[Toolkit.SPEAR]["verb"], _hunt.bind(prey)]
	var cell := _player_cell()
	# A building at hand that still has something to put up: the same key that
	# works the land builds on it - handing over what it wants, or, with
	# nothing missing, putting it up.
	var site := _site_at_hand()
	if site:
		var giving := site.needs().keys().any(func(resource: StringName) -> bool:
			return _bag.stock().get(resource, 0) > 0)
		return ["Entregar" if giving else "Construir", _build.bind(site)]
	# A ripe plant: it is standing on a cell nothing else can be on, so there is
	# nothing to be ambiguous about.
	var crop: Crop = _crops.get(cell)
	if crop and crop.ripe():
		return ["Cosechar", _harvest.bind(cell, crop)]
	# A cold hearth underfoot or just ahead. Before the props, because a fire sits
	# on a cell nothing else can be on, and before the tool in your hands, because
	# lighting a new fire beside a dead one is not what anybody means.
	var cold := _cold_fire(cell)
	if cold:
		return ["Encender", _relight.bind(cold)]
	# Something you set down, just ahead: the axe takes it down again, and
	# otherwise it does what it is for - a sign is read, a bench sat on.
	var ahead := cell + _player.facing_step()
	var work: Work = _placed.get(ahead)
	if work:
		if _bag.held == Toolkit.AXE and _bag.tools.get(Toolkit.AXE, 0) > 0 \
				and work.kind != Work.TRAP:
			return ["Desmontar", _take_down.bind(ahead)]
		if Work.KINDS[work.kind]["verb"] != "":
			return [Work.KINDS[work.kind]["verb"], _use_work.bind(work)]
	var at := _target(cell)
	var prop: Harvestable = _streamer.props.get(at)
	if prop and prop.workable():
		# A tree or a rock without the tool for it is not felled or quarried but
		# beaten at with your fists, and the key says so.
		if Harvestable.KINDS[prop.kind]["action"] == Player.SWING \
				and _bag.helping(prop.kind) == Toolkit.NONE:
			return ["Golpear", _work.bind(at)]
		return [Harvestable.KINDS[prop.kind]["verb"], _work.bind(at)]
	# Nothing to work, so where you are and what is in your hands decide what
	# the key means. One key for all of it, because what he can do is always
	# plain from where he is.
	# A dish in your hands is eaten, wherever you are - but not when full, which
	# would be throwing it away.
	if _bag.held == Bag.DISH and _bag.dishes.has(_bag.eating) and _energy < MAX_ENERGY:
		return ["Comer", _eat.bind(_bag.eating)]
	# Beside a burning fire, you lie down to sleep.
	if _fire_near(cell):
		return ["Dormir", _sleep]
	# A work in your hands goes down on the cell you face.
	if _can_set(ahead):
		return ["Poner %s" % Work.KINDS[_bag.placing]["name"].to_lower(), _set_down.bind(ahead)]
	var held := _bag.held if _bag.tools.get(_bag.held, 0) > 0 else Toolkit.NONE
	# The hoguera goes in the ground.
	if held == Toolkit.FIRE:
		return [Toolkit.KINDS[held]["verb"], _light_fire.bind(cell)]
	# The rod casts a line.
	if held == Toolkit.ROD and _water_near(cell):
		return [Toolkit.KINDS[held]["verb"], _cast.bind(cell)]
	# An open furrow takes the seed in your hands, and the hoe breaks new ground.
	if _bag.held == Bag.GRAIN and _tilled.has(cell) and not _crops.has(cell):
		return ["Sembrar", _sow.bind(cell)]
	if held == Toolkit.HOE and not _tilled.has(cell) and _sowable(cell):
		return [Toolkit.KINDS[held]["verb"], _till.bind(cell)]
	# ...and smooths over a furrow with nothing in it.
	if held == Toolkit.HOE and _tilled.has(cell) and not _crops.has(cell):
		return ["Allanar", _untill.bind(cell)]
	# On a bank, it lays a bridge.
	if not _bridge_from(cell).is_empty():
		return ["Puente", _lay_bridge.bind(cell)]
	return []


func _heap_of(building: House) -> Dictionary:
	...


## In a cave the key quarries what is ahead, and a dish in your hands is
## eaten; there is nothing else down there.
func _intent_in_cave() -> Array:
	var at := _target(_player_cell())
	var prop: Harvestable = _streamer.props.get(at)
	if prop and prop.workable():
		if Harvestable.KINDS[prop.kind]["action"] == Player.SWING \
				and _bag.helping(prop.kind) == Toolkit.NONE:
			return ["Golpear", _work.bind(at)]
		return [Harvestable.KINDS[prop.kind]["verb"], _work.bind(at)]
	if _bag.held == Bag.DISH and _bag.dishes.has(_bag.eating) and _energy < MAX_ENERGY:
		return ["Comer", _eat.bind(_bag.eating)]
	return []


## The village's finished buildings whose stores would take something you
## carry, building -> what of it: only in the village or in one of its rooms,
## because "Guardar todo" is going home, not a pocket that reaches the stores
## from the far end of the map.
func _homes() -> Dictionary:
	if not (_room or not _indoors and World.in_clearing(_player_cell())):
		return {}
	var out := {}
	for building: House in _all:
		if not building.finished():
			continue
		var keeps := (building.row()["stores"] as Array).filter(func(what: StringName) -> bool:
			return _bag.has_for(what))
		if not keeps.is_empty():
			out[building] = keeps
	return out


## Writes the game into the slot picked, under the name given, and says
## whether it took.
##
## Everything here is something this script already owns, which is the whole
## reason saving is short: what you carry and have made, what you did to the map
## (`_worked`, the furrows, what is growing back), what you built, where you are,
## and what time it is. What is *not* here is everything the world can answer
## again - the trees nobody felled, the river, the villagers at home - because
## asking again gives the same answer.
func _save(slot: int, title: String) -> void:
	var crops := {}
	for cell: Vector2i in _crops:
		var crop: Crop = _crops[cell]
		crops[cell] = [crop.kind] + crop.growth()
	var fires := {}
	for cell: Vector2i in _fires:
		fires[cell] = _fires[cell].nights()
	var bridges := []
	for bridge in _bridges:
		bridges.append([bridge.cells, bridge.step])
	var data := _bag.save()
	data.merge({
		# Indoors is not a place in the world, so a game saved there is saved at
		# the door.
		"at": _outside() if _indoors else _player.position,
		"heading": _player.heading(),
		"energy": _energy,
		"worked": _worked, "regrows": _regrows, "tilled": _tilled.keys(),
		"crops": crops, "fires": fires, "bridges": bridges,
		"house": _saved_building(_house),
		"sites": _saved_sites(),
		"clock": _clock.moment(), "said": _thought.said(),
		"lessons": _village.lessons, "seen_map": _seen_map,
		"hearth": _rooms[House.HOME].lit,
		"errands": _errands, "errand_done": _errand_done, "turned_down": _turned_down,
		"bear": _bear,
		"statue": _statue,
		"fed_day": _fed_day, "upset": _upset, "short_of": _short_of,
		"gathered": _village.gathered,
		"heard": _village.heard, "told_on": _told_on,
		"weather": _weather.kind,
		"placed": _placed.keys().reduce(func(out: Dictionary, cell: Vector2i) -> Dictionary:
			out[cell] = [_placed[cell].kind, _placed[cell].across, _placed[cell].flip]
			return out, {}),
	})
	if not SaveGame.write(slot, data, title):
		_quit.say("No se ha podido guardar.")
		return
	_slot = slot
	_title = title
	_quit.say("Guardada en el hueco %d." % (slot + 1))


## Where he is in the world while he is in a room or a cave: at its door.
func _outside() -> Vector2:
	if _cave:
		return Cave.outside(_cave.index)
	return _inside_of.position + House.OUTSIDE
```
<!-- /código -->

Y el pensamiento al entrar, y una pregunta más en las instrucciones:

<!-- código: scripts/thought.gd -->
**`scripts/thought.gd`** (cambios)

```gdscript
## Every thought the game has, in roughly the order you meet them.
##
## Each is thought in pictures, `draws` - `Bubble.GLYPHS`, left to right - and
## its `text` is only what they mean, for whoever reads this table: he has no
## words to think them in.
const HINTS := {
	&"mala_noche": {"says": "Vaya noche he pasado... Tres días huyendo de la crecida que se llevó mi campamento, y otra noche al raso. Dormiría mejor en una casa.",
		"draws": [&"tired", &"arrow", &"house"]},
	&"fuego": {"says": "Este fuego arde y no hay nadie a su lado. Alguien lo aviva cada noche... pero ¿quién?",
		"draws": [&"fire"]},
	&"casa": {"says": "Agua cerca, leña de sobra y un fuego que no se apaga. Creo que este es un buen lugar para asentarme y construir mi casa.",
		"draws": [&"plot", &"arrow", &"house"]},
	&"golpear_wood": {"says": "Si lo golpeo fuerte {gather}, seguro que me da madera.",
		"draws": [&"fist", &"arrow", &"wood"], "key": &"gather", "word": "Golpear"},
	&"golpear_stone": {"says": "Si la golpeo fuerte {gather}, seguro que me da piedra.",
		"draws": [&"fist", &"arrow", &"stone"], "key": &"gather", "word": "Golpear"},
	&"empezar": {"says": "Con estos materiales puedo empezar a construir {gather}.",
		"draws": [&"bag", &"arrow", &"plot"], "key": &"gather", "word": "Entregar"},
	&"mapa": {"says": "Me estoy alejando mucho. Miraré el mapa {map} para no perderme.",
		"draws": [preload("res://assets/ui/icon_map.png")], "key": &"map"},
	&"cueva": {"says": "Qué oscuro. Aquí dentro la roca esconde obsidiana y piedra para picar {gather}.",
		"draws": [&"pick", &"arrow", &"obsidian", &"plus", &"stone"]},
	&"cimientos": {"says": "Ya tengo para el suelo. Lo llevo al sitio marcado y lo entrego {gather}.",
		"draws": [&"stone", &"plus", &"wood", &"arrow", &"plot"]},
	&"cansado": {"says": "Estoy agotado. Tengo que dormir {gather} junto a una hoguera: la del pueblo siempre arde.",
		"draws": [&"tired", &"arrow", &"fire", &"plus", &"sleep"]},
	&"junto_al_fuego": {"draws": [&"fire", &"plus", &"sleep", &"arrow", &"full"],
		"text": "Durmiendo junto al fuego las recupero todas."},
	&"casa_hecha": {"says": "Esto ya sí que es una casa. Ahora podré descansar dentro.",
		"draws": [&"house"]},
	&"dentro": {"says": "Aquí dentro estoy a cubierto. Si enciendo el hogar {gather}, podré descansar.",
		"draws": [&"fire", &"plus", &"house", &"arrow", &"sleep"]},
	&"hogar": {"says": "Con un poco de madera enciendo el fuego {gather}.",
		"draws": [&"wood", &"arrow", &"fire"], "key": &"gather", "word": "Encender"},
	&"dormir_casa": {"says": "Durmiendo {gather} junto al fuego, bajo mi techo, recupero todas las fuerzas.",
		"draws": [&"house", &"plus", &"sleep", &"arrow", &"full"], "key": &"gather",
		"word": "Dormir"},
	&"comer": {"says": "Cuando me falten fuerzas, lo cojo del inventario {craft} y me lo como {gather}.",
		"draws": [preload("res://assets/ui/icon_dish_3.png"), &"arrow", &"energy"],
		"key": &"craft"},
	&"obras": {"says": "Lo que me hace Ruma lo llevo en el inventario {craft}: lo cojo y lo pongo {gather} donde quiera. Con el hacha lo desmonto.",
		"draws": [&"bag", &"arrow", &"plot"],
		"key": &"craft"},
	&"valla": {"says": "La valla la giro con {rotate} o con la rueda del ratón, y la pongo {gather} donde la veo.",
		"draws": [&"wood", &"arrow", &"plot"], "key": &"gather", "word": "Poner valla"},
}
```
<!-- /código -->

<!-- código: scripts/instructions.gd -->
**`scripts/instructions.gd`** (cambios)

```gdscript
## What the game does not say on its own, or says once and you missed: a
## question and its answer, a row each, under the second tab. It is the one
## place that explains how a thing works rather than which key does it, so it
## is written for somebody stuck, in the order they are likely to get stuck.
const FAQ := [
	["¿Cómo giro una valla?",
		"Coge la valla del inventario (I) para llevarla en las manos. Con la R o la rueda del ratón da la vuelta a los cuatro lados de la casilla; la sombra verde dice dónde irá, y la pones con la E o con el clic derecho. Con el hacha la vuelves a recoger."],
	["¿Cómo llegan los demás personajes?",
		"Urko llega cuando terminas tu casa. Cada vez que alguien te enseña su herramienta, al rato viene el siguiente: Tarsa, Ameka, Bruk, Ruma y Dako. Brak, el cocinero, llega después de tu primera cosecha. Siempre vienen a tu puerta: si no aparecen, vuelve a casa."],
	["¿Qué quiere decir la admiración sobre alguien?",
		"Que tiene algo para ti: un oficio que enseñarte, un encargo o una tarea. La admiración también sale en el mapa y en el minimapa."],
	["¿Cómo hago un encargo?",
		"Cuando un vecino tiene un encargo, te pide algo nuevo para su oficio, como tejo, obsidiana o lino, y te ofrece llevarte. Pulsa la E (Ir con...) y te acompaña hasta allí en ese momento; si te quedas atrás, te espera. Allí te espera también mientras lo coges, y se lo das sin volver al pueblo. Si te vas sin aceptar, te lo vuelve a pedir al día siguiente. Los encargos no salen en el mapa: el camino te lo enseña él."],
	["¿Para qué hablo con los vecinos?",
		"Para conocerlos. Cada día que hablas con alguien que ya vive en el pueblo te cuenta un poco más de su historia, y tú le contestas; cuando no le queda nada que contar, te dice lo que le pasa por la cabeza, según el tiempo o la hora. Al pasar a su lado te saludan, de uno en uno, cuando acaban su trabajo charlan entre ellos, y al atardecer, junto a la hoguera, cuentan historias si te sientas cerca."],
	["¿Cómo aprendo a hacer herramientas?",
		"Habla con quien la enseña: te dice qué materiales necesita. Vuelve con ellos y dáselos con la E. Después te pedirá ayuda con su casa, y en su banco te hará las herramientas que sabe."],
	["¿Cómo levanto un edificio?",
		"Acércate a su solar: el tablón dice lo que falta. Con la E le das lo que lleves (también lo que tengas en los almacenes) y, cuando no falte nada, otra E lo levanta."],
	["¿Cómo come el pueblo?",
		"Cada vecino con casa gasta algo de los almacenes, nunca de tu mochila: madera y piedra por cada casa en pie; pescado, carne y algo del campo por cada vecino. Se cobra al amanecer. El marcador junto al reloj dice lo que se come al día y, entre paréntesis, lo que hay guardado; haz clic en él para ver todos los almacenes. Si mañana va a faltar algo, el marcador lo pone en rojo con un aviso, y al atardecer te lo digo."],
	["¿Qué traen los vecinos al pueblo?",
		"Cada uno trae cinco cargas al día de lo suyo (menos, y más despacio, si el pueblo pasa hambre): Urko y Ruma madera, Tarsa piedra, Ameka pescado, Bruk hierba y Dako carne. Cada carga sale en el marcador del pueblo con un +1. Después pasean, van al estanque o charlan."],
	["¿Por qué hay una nube sobre los vecinos?",
		"El pueblo está enfadado: dos amaneceres seguidos faltó algo en los almacenes. El primero sólo se queda descontento y trabaja más despacio; enfadado trabaja aún menos, no da encargos ni te ayuda a construir. Llena lo que falta: el primer amanecer en que coman todo, se les pasa."],
	["¿Cómo guardo cosas en un almacén?",
		"Entra en el edificio terminado y pulsa la E junto al montón cuando se ilumine. Lo guardado se gasta igual que lo de la mochila, en cualquier sitio."],
	["¿Por qué no me cabe más en la mochila?",
		"La mochila tiene 8 huecos, y en cada uno cabe una pila de hasta 20 de una sola cosa: material, semilla, cosecha, plato, obra o hallazgo. En el pueblo, el botón Guardar todo del inventario lleva cada cosa a su almacén; lo guardado se gasta igual que lo de la mochila. Bruk te cose sacos con más: 16 y luego 24."],
	["Me he quedado sin fuerzas.",
		"Duerme con la E junto a una hoguera encendida (la del pueblo nunca se apaga) o en tu casa con el hogar encendido. Comer un plato de Brak o sentarte en un banco también te devuelve fuerzas."],
	["¿Cómo siembro?",
		"Con la azada ara una casilla de la llanura o de la marisma. Coge el grano (el 7, o desde el inventario) y pulsa la E sobre el surco. Los cultivos crecen con los días, también mientras duermes."],
	["¿Cómo cruzo el río?",
		"Por los vados, donde el agua cubre poco, o tendiendo un puente con la E desde la orilla: cada casilla cuesta madera."],
	["¿Dónde está cada vecino?",
		"En el minimapa son puntos ocres, y en el mapa (M) se ven enteros. De noche duermen en casa."],
	["¿Hay cuevas?",
		"Tres, al pie de los riscos grandes: entras andando por la boca. Dentro está oscuro y los pasillos son un laberinto; en los fondos sin salida hay rocas y obsidiana que picar (mejor con el pico). Lo que picas vuelve a estar a los tres días. Para salir, vuelve al pasillo por el que entraste, donde entra la luz del día."],
	["¿Llueve?",
		"Cada día hay una posibilidad entre diez de que llueva, hasta el amanecer siguiente. El reloj lo dice. Por ahora la lluvia no cambia nada más."],
]
```
<!-- /código -->
