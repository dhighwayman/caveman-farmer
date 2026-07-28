# 10. Las animaciones del cavernícola

Hasta ahora el cavernícola solo andaba, y trabajar era instantáneo: pulsabas `E` y
el árbol caía. En esta lección aprende a **golpear**, **agacharse a coger** y
**sembrar**, y el juego cambia más de lo que parece.

Lo interesante no son los sprites. Es que la animación pasa a ser **el reloj**: el
efecto ocurre en el fotograma en que las manos llegan, no cuando pulsas la tecla.

## Tres animaciones para seis situaciones

Las seis cosas que se pueden hacer no necesitan seis animaciones:

| Animación | Sirve para |
| --- | --- |
| **swing** | golpear un árbol, romper una mena |
| **pick** | recoger madera, recoger piedras, coger hierbas |
| **plant** | sembrar |

Golpeas lo que está de pie y te agachas por lo que está tirado. `assets/player_act.png`
son doce fotogramas en una rejilla de **4 columnas × 3 filas**, una fila por
animación y en ese orden.

## Dos sprites, no uno

Aquí hay un problema real que conviene ver antes de escribir código.

El ciclo de andar se ancló por la **cabeza**, porque al caminar los pies se mueven y
la cabeza es el punto quieto. Pero al agacharse pasa lo contrario: la cabeza baja y
son **los pies** los que no se mueven. Son dos anclajes distintos, así que las dos
hojas salen del importador con celdas de tamaño distinto (24×36 la de andar, 34×40
la de acciones) y con `offset` distinto.

La solución es no elegir: **un `Sprite2D` por hoja**, cada uno con su textura, su
rejilla y su `offset`, y se enciende el que toque. Sale más barato que forzar a las
dos hojas a compartir geometría, y no hay ningún salto al cambiar de estado.

Abre `player.tscn`:

1. Renombra el `Sprite2D` que ya tienes a **`Walk`**.
2. Añade otro `Sprite2D` hermano, llámalo **`Act`**, y en el *Inspector*:

| Propiedad | Valor |
| --- | --- |
| Visible | *desmarcado* |
| Texture | `assets/player_act.png` |
| Hframes | `4` |
| Vframes | `3` |
| Offset | `(0, -20)` |

`Vframes = 3` no es nuevo — la hoja de andar ya venía en tres filas — pero aquí
numera otra cosa: el fotograma 0 es el primero de *swing*, el 4 el primero de
*pick* y el 8 el primero de *plant*. De ahí sale toda la aritmética del script.

Y fíjate en que **las dos hojas tienen tres filas por motivos distintos**: en
`Walk` son tres puntos de vista del mismo paso, y en `Act` son tres acciones
distintas. La rejilla es la misma herramienta contando cosas que no se parecen,
que es justo por lo que conviene un `Sprite2D` para cada una.

## El script del jugador

**`scripts/player.gd`**

```gdscript
class_name Player
extends CharacterBody2D

signal plant_requested
signal gather_requested
## Emitted on the frame the hands land, so what the action does happens when it
## looks like it should.
signal action_hit

## Pixels per second.
@export var speed := 120.0
## Walk cycle frames per second.
@export var walk_fps := 12.0
## Action frames per second. Four frames at 10 makes an action last 0.4 s.
@export var act_fps := 10.0

## Which row of the walk sheet each way of facing is drawn on. Three rows and four
## directions, because sideways is drawn once and mirrored — and only sideways: the
## front and back rows are not symmetrical, and flipping the hide slung over one
## shoulder would swap it every other step.
const SIDE := 0
const FRONT := 1
const BACK := 2

## The three actions, in the order their rows sit in player_act.png.
const SWING := 0
const PICK := 1
const PLANT := 2

## Frames per action, and which of them is the one that lands.
const ACTION_FRAMES := 4
const IMPACT := 2

## Not doing anything in particular.
const NONE := -1

@onready var _walk: Sprite2D = $Walk
@onready var _act: Sprite2D = $Act

var _walk_time := 0.0
var _action := NONE
var _action_time := 0.0
var _landed := false
## Which walk row is showing, and the last way he turned. They are kept apart
## because they answer different questions: the row is where he is going now, and
## the flip is the last *sideways* he faced - which is what the actions use, since
## they only exist turned.
var _row := FRONT
var _facing_left := false


func _physics_process(delta: float) -> void:
	if _action != NONE:
		# Feet planted while working. An action you can stroll out of halfway
		# through does not read as effort.
		velocity = Vector2.ZERO
		move_and_slide()
		_animate_action(delta)
		return

	var input := Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down")
	).normalized()

	velocity = input * speed
	move_and_slide()

	# Sideways wins a diagonal. It has to win something, and it is the only one of
	# the three that also decides which way he will swing an axe.
	if not is_zero_approx(input.x):
		_row = SIDE
		_face(input.x < 0.0)
	elif not is_zero_approx(input.y):
		_row = FRONT if input.y > 0.0 else BACK
		_face(_facing_left)

	if input == Vector2.ZERO:
		_walk_time = 0.0
		_walk.frame = _row * _walk.hframes
	else:
		_walk_time += delta * walk_fps
		_walk.frame = _row * _walk.hframes + int(_walk_time) % _walk.hframes


## Starts a one-shot action, or returns false if one is already playing.
##
## That refusal does two jobs. Every action that starts runs to the end and
## emits exactly one `action_hit`, so whoever waits on it is never left hanging;
## and chopping cannot be sped up by hammering the key, because the animation is
## what sets the pace.
func act(action: int) -> bool:
	if _action != NONE:
		return false
	_action = action
	_action_time = 0.0
	_landed = false
	_walk.visible = false
	_act.visible = true
	_act.frame = action * ACTION_FRAMES
	return true


func _animate_action(delta: float) -> void:
	_action_time += delta * act_fps
	var step := int(_action_time)

	if step >= IMPACT and not _landed:
		_landed = true
		action_hit.emit()

	if step >= ACTION_FRAMES:
		_action = NONE
		_act.visible = false
		_walk.visible = true
		_walk.frame = 0
		return

	# The sheet is four columns by three rows and `frame` counts across then
	# down, so an action's row starts at its number times four.
	_act.frame = _action * ACTION_FRAMES + step


## Remembers which way he last turned, and points every sprite that way. The walk
## sheet only obeys it on the side row — mirroring the front or the back would move
## the hide to the other shoulder — while the action sheets always do, because they
## are only drawn turned.
func _face(left: bool) -> void:
	_facing_left = left
	_walk.flip_h = left and _row == SIDE
	_act.flip_h = left


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("plant"):
		plant_requested.emit()
	elif event.is_action_pressed("gather"):
		gather_requested.emit()
```

Vamos con lo que importa.

**`act()` devuelve un bool y rechaza mientras haya una acción en marcha.** Ese
rechazo hace dos trabajos a la vez, y los dos son importantes:

- Toda acción que empieza **llega al final y emite exactamente un `action_hit`**, así
  que quien esté esperando esa señal no se puede quedar colgado.
- Talar **no se acelera machacando la tecla**. El ritmo lo pone la animación.

**Los pies clavados durante la acción.** `velocity = Vector2.ZERO` mientras trabaja.
Una acción de la que puedes salir andando a mitad no se lee como esfuerzo.

**`_act.frame = _action * ACTION_FRAMES + step`** es la fila por cuatro más la
columna. Por eso las animaciones están numeradas 0, 1, 2 igual que sus filas en la
imagen: la constante *es* la fila.

**`IMPACT = 2`** es el fotograma en que las manos llegan, en las tres animaciones.
Que coincida no es casualidad, se pidió así al generar el arte.

**`_face()` voltea los dos sprites**, no solo el visible. Si solo volteara el
visible, terminar una acción mirando a la izquierda te dejaría andando hacia la
derecha.

### Girar es ahora dos cosas

En la lección 3, mirar a un lado era una línea suelta dentro de
`_physics_process`. Ahora hay dos sprites que voltear y, sobre todo, dos
preguntas distintas que se estaban contestando con la misma variable:

```gdscript
func _face(left: bool) -> void:
	_facing_left = left
	_walk.flip_h = left and _row == SIDE
	_act.flip_h = left
```

**La fila es hacia dónde vas; el reflejo es el último lado al que miraste.** No
son lo mismo en cuanto el personaje puede andar hacia arriba: la fila pasa a ser
`BACK`, pero si luego pulsas `E` tiene que golpear hacia algún lado, y el único
que tiene sentido es el último que elegiste.

De ahí el `and _row == SIDE`: la hoja de andar solo obedece al reflejo en su fila
de lado, mientras que la de acciones lo obedece siempre, porque **solo existe
girada**. No hay un cavernícola de espaldas dando un hachazo, y no lo habrá:
serían dieciocho filas de dibujo para una diferencia que dura cuatro fotogramas.

## Que el efecto llegue cuando llegan las manos

Esta es la parte que cambia cómo se siente el juego. En `harvestable.gd`, la tabla
gana una columna más: **con qué animación se trabaja cada cosa**.

**`scripts/harvestable.gd`**

```gdscript
class_name Harvestable
extends Node2D

## Anything in the field you can work on: trees and ore that take several hits,
## loose wood and stones you just pick up, and bushes you strip of herbs.
##
## The five of them behave the same way - take a hit, maybe hand something over,
## maybe turn into something else - so one script and one table covers them all.
## A kind's number is also its frame in props.png.

## Emitted when a hit hands something over.
signal gathered(resource: StringName, amount: int)
## Emitted when there is nothing left and the node is about to go away.
signal emptied

const TREE := 0
const WOOD := 1
const ORE := 2
const STONE := 3
const BUSH := 4
const PICKED_BUSH := 5

## What a kind turns into when it has nothing left to turn into.
const GONE := -1

## Everything the five differ in. `hits` is how many times you have to work it,
## `energy` what one of those hits takes out of you, `action` how the caveman
## goes about it, `gives`/`amount` what the last hit hands over, `becomes` what
## it leaves behind, and `after` how long that takes to happen on its own.
##
## Felling costs and picking up barely does, which is what makes the two-step
## loop - tree, then log - read as work followed by reward. And the six
## situations need only two animations: you swing at what is standing and stoop
## for what is lying about.
const KINDS := {
	TREE: {"hits": 3, "energy": 4, "action": Player.SWING,
		"gives": &"", "amount": 0, "becomes": WOOD, "after": 0.0},
	WOOD: {"hits": 1, "energy": 1, "action": Player.PICK,
		"gives": &"wood", "amount": 2, "becomes": GONE, "after": 0.0},
	ORE: {"hits": 4, "energy": 5, "action": Player.SWING,
		"gives": &"", "amount": 0, "becomes": STONE, "after": 0.0},
	STONE: {"hits": 1, "energy": 1, "action": Player.PICK,
		"gives": &"stone", "amount": 2, "becomes": GONE, "after": 0.0},
	BUSH: {"hits": 1, "energy": 1, "action": Player.PICK,
		"gives": &"herb", "amount": 1, "becomes": PICKED_BUSH, "after": 0.0},
	PICKED_BUSH: {"hits": 0, "energy": 0, "action": Player.PICK,
		"gives": &"", "amount": 0, "becomes": BUSH, "after": 25.0},
}

## Which of the five this one is. Set it before adding the node to the tree.
@export var kind := TREE

@onready var _sprite: Sprite2D = $Sprite2D

var _hits_left := 0
var _shake: Tween


func _ready() -> void:
	_take_shape()


## Whether there is anything left to do here. Asked before charging for the
## effort, so a stripped bush is free to walk over and poke at.
func workable() -> bool:
	return _hits_left > 0


## Works this prop once. False if there is nothing left to do here.
func hit() -> bool:
	if _hits_left <= 0:
		return false

	_hits_left -= 1
	_nudge()
	if _hits_left > 0:
		return true

	var recipe: Dictionary = KINDS[kind]
	if recipe["amount"] > 0:
		gathered.emit(recipe["gives"], recipe["amount"])
	_become(recipe["becomes"])
	return true


func _take_shape() -> void:
	_sprite.frame = kind
	_hits_left = KINDS[kind]["hits"]


func _become(next: int) -> void:
	if next == GONE:
		emptied.emit()
		queue_free()
		return

	kind = next
	_take_shape()

	# A stripped bush is the one kind that turns back into another one on its
	# own, without anybody hitting it.
	var wait: float = KINDS[kind]["after"]
	if wait > 0.0:
		await get_tree().create_timer(wait).timeout
		_become(KINDS[kind]["becomes"])


func _nudge() -> void:
	# A shove sideways and back, so a hit that does not finish the job still
	# reads as a hit. Killing the previous one keeps fast taps from fighting
	# over the same property and leaving the sprite off-centre.
	if _shake:
		_shake.kill()
	_sprite.position.x = 0.0
	_shake = create_tween()
	_shake.tween_property(_sprite, "position:x", 2.0, 0.05)
	_shake.tween_property(_sprite, "position:x", 0.0, 0.10)
```

Y `main.gd` deja de aplicar el efecto al pulsar. Ahora pide la animación, paga, y
**espera**:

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

## Rings of impassable ground drawn around the field. The world has no backdrop
## behind it, so the border is what the player sees past the edge - it only has
## to be wide enough to fill the view once the camera stops at its limits.
const BORDER := 8

## How much of that border is river before the forest closes in behind it.
const RIVER_WIDTH := 4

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

**`await _player.action_hit`** es lo que hace que el hachazo *cause* la caída del
árbol en vez de acompañarla. Y es seguro precisamente por el `act()` que rechaza:
como la acción que empezamos es la única en marcha, esa señal va a llegar.

**Buscar el recurso otra vez después del `await`** no es paranoia. Entre el inicio de
la animación y el impacto pasan 0,2 segundos, y en un caso concreto el nodo ya no
está: el golpe anterior lo dejó sin `hits`, se liberó, y `_props.erase(cell)` borró
la casilla. Guardar la referencia de antes y usarla después sería usar un nodo
liberado.

### Y el golpe que pasaba detrás del árbol

Con la animación puesta, la primera prueba decepciona: se ve al cavernícola
levantar los brazos, y en el fotograma que importa **desaparece detrás del
tronco**.

No lo ha roto esta lección. La casilla activa es la que pisas, así que para talar
tienes que estar *dentro* del árbol, y entonces los dos sprites comparten `y`. El
`y_sort` ordena por `y`, y cuando hay empate decide **el orden de los hijos**:
los recursos se añaden después que el jugador, así que ganaba el árbol. Mientras
el golpe era un cambio de fotograma apenas se notaba; ahora tapa justo lo que has
ido a mirar.

Se arregla poniendo al jugador el último:

```gdscript
func _stand_in_front() -> void:
	_entities.move_child(_player, -1)
```

Lo importante es por qué esto **no** rompe el resto de la profundidad: solo
cambia los empates. Cualquier cosa que esté de verdad por delante tiene la `y`
mayor y se sigue dibujando encima. Y en un empate, «estás delante de lo que estás
pisando» es siempre la respuesta buena.

Hay que llamarlo cada vez que aparece una entidad nueva: al construir el campo y
al plantar. Son las dos por ahora, y la lista crece de una en una.

**El orden `_has_energy` → `act` → `_spend`** también tiene su motivo. Antes `_spend`
comprobaba y cobraba de una vez, pero ahora hay dos formas de que la acción no
salga: sin energía, o con otra acción en marcha. Cobrar antes de saber si la
animación arranca te dejaría sin energía sin haber hecho nada, así que se separan la
pregunta y el pago.

## Importar la hoja

Un comando nuevo en la herramienta:

```
python3 tools/import_art.py actions art_src/acciones.png
```

Usa el anclaje por la base, no por la cabeza, por lo que decíamos al principio. Y
`frame_h` tiene una trampa que conviene entender: **escala el fotograma más alto**, y
el más alto aquí es el de los brazos en alto, no uno de pie. Así que el número no es
la altura del personaje. Se ajusta para que su altura **de pie** coincida con la de
la hoja de andar — si no, cambiaría de tamaño al empezar a trabajar.

## Compruébalo

Pulsa **F5**.

Ponte en un árbol y pulsa `E`: el cavernícola levanta los brazos y los baja, y el
árbol se sacude **cuando las manos llegan abajo**. Mantén `E` o machácala: no va más
rápido, y cada golpe cuesta su energía una sola vez.

Intenta andar a mitad de un golpe: no te mueves hasta que acaba.

Y mira dónde está el cavernícola mientras golpea: **por delante del tronco**, no
detrás. Si lo ves detrás, falta la llamada a `_stand_in_front`.

Sobre un leño se agacha en vez de golpear. Con `Espacio` en hierba libre se
arrodilla y planta. Y talando de izquierda a derecha, comprueba que al terminar sigue
mirando al lado que mirabas.

## Ficheros al terminar

**`scenes/player.tscn`**

```
[gd_scene load_steps=5 format=3]

[ext_resource type="Script" path="res://scripts/player.gd" id="1_player"]
[ext_resource type="Texture2D" path="res://assets/player_walk.png" id="2_player_tex"]
[ext_resource type="Texture2D" path="res://assets/player_act.png" id="3_player_act"]

[sub_resource type="CircleShape2D" id="CircleShape2D_1"]
radius = 4.0

[node name="Player" type="CharacterBody2D"]
y_sort_enabled = true
motion_mode = 1
script = ExtResource("1_player")

[node name="Walk" type="Sprite2D" parent="."]
texture = ExtResource("2_player_tex")
hframes = 8
vframes = 3
frame = 8
offset = Vector2(0, -18)

[node name="Act" type="Sprite2D" parent="."]
visible = false
texture = ExtResource("3_player_act")
hframes = 4
vframes = 3
offset = Vector2(0, -20)

[node name="CollisionShape2D" type="CollisionShape2D" parent="."]
shape = SubResource("CircleShape2D_1")

[node name="Camera2D" type="Camera2D" parent="."]
zoom = Vector2(1, 1)
position_smoothing_enabled = true
position_smoothing_speed = 8.0
```

## Y ahora qué

El sistema tiene sitio para más sin tocar su estructura:

- **Un hacha de piedra.** Otra hoja de acciones con el hacha en la mano y otra de
  andar a juego. `Act` cambia de textura y nada más.
- **Sonido en el impacto.** `action_hit` ya está emitida en el fotograma exacto.
- **Partículas al golpear.** Astillas en `SWING`, polvo en la mena. Mismo sitio.
- **Cuatro direcciones.** Es la ampliación grande: cuatro filas por animación en vez
  de una, y `_face()` pasa a elegir fila en vez de voltear.
