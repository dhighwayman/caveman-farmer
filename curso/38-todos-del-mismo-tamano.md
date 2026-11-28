# 38. Todos del mismo tamaño

El cavernícola medía 58 píxeles de alto sobre casillas de 32: casi dos casillas.
Los aldeanos que dibuja `make_villagers.py` miden 34. Y son de la misma especie,
así que un adulto tiene que medir lo mismo que otro. En esta lección él y los
aldeanos pasan a dibujarse en el **mismo lienzo de PixelLab, de 48 píxeles**, y
miden lo mismo porque los dibuja la misma herramienta al mismo tamaño.

## Por qué no encoger la hoja

Lo primero que se prueba es reducir `player_walk.png` al 75 %. Se puede, y la
silueta aguanta, pero los ojos se emborronan y el contorno pierde trozos: en pixel
art, hacer más pequeño un dibujo es quitarle píxeles, y quien decide cuáles es un
promedio. Volver a pedirlo en un lienzo más pequeño deja que PixelLab decida qué
rasgos caben. Escalar el `Sprite2D` en el juego tampoco sirve: un sprite reducido
en pantalla parpadea al moverse.

Entre 48 y 32, 48. A 32 la cabeza tendría unos diez píxeles y la cara serían dos
puntos y una barba; el hacha y el pico, palitos de dos píxeles.

## El arte

En PixelLab, tres personajes nuevos, modo v3, **tamaño 48**, ocho direcciones:

- **El cavernícola**, con la misma descripción de siempre.
- **Ameka** y **Bruk**, con la misma descripción cambiando lo que los distingue
  (pelo, piel, ropa, complexión) y conservando lo que los hace de la misma especie:
  cabeza de un tercio de la altura, ceño, nariz grande, piernas cortas y gruesas,
  descalzos, colores planos, contorno oscuro, vista de tres cuartos.

Los tres andan con la plantilla **`walking-8-frames`**, y el cavernícola lleva
además las mismas ocho acciones de la lección 35, pedidas otra vez con las mismas
palabras. Se descomprimen en `art_src/pixellab/caveman48`, `ameka48` y `bruk48`, y
las hojas salen con los mismos comandos de siempre:

```bash
python3 tools/pixellab.py art_src/pixellab/caveman48 Walking player_walk.png \
 east south-east south south-west west north-west north north-east
python3 tools/pixellab.py actions art_src/pixellab/caveman48 player_actions.png \
 raises,bends,crouches,axe,pick,holds_a_long,kneels,stands_still \
 east south-east south south-west west north-west north north-east
python3 tools/pixellab.py art_src/pixellab/ameka48 Walking villager_00.png \
 east south-east south south-west west north-west north north-east
python3 tools/pixellab.py art_src/pixellab/bruk48 Walking villager_01.png \
 east south-east south south-west west north-west north north-east
```

Los tres miden unos 45 píxeles. Los comandos imprimen el `offset`: (0, -23) para
el paso y (0, -22) para las acciones.

## De pie: un número en vez de ocho

`Player.STANDING` era una lista con un fotograma por dirección, elegido a ojo,
porque el paso anterior se animó dirección por dirección y cada una ponía las
piernas juntas donde quería. La plantilla `walking-8-frames` empieza **todas** las
direcciones con el personaje en reposo, tal como se dibujó. Así que el fotograma 0
es la postura de pie en las ocho filas, y en las de todos los aldeanos, porque
andan con la misma plantilla. `STANDING` pasa a ser `0`, y `villager.gd` lo lee
de `Player` en vez de tener el suyo.

Los pasos (`FOOTFALLS`) se mueven con él: el fotograma 0 es estar quieto, y la
zancada es más larga dos fotogramas después, en el 2 y en el 6.

## La zancada encoge con él

Lo que decide que los pies no patinen es cuánto avanza por fotograma del ciclo.
Con las piernas más cortas, a la misma velocidad patinaría. La velocidad no se
toca (el mundo sigue siendo igual de grande), y `walk_fps` sube de 9 a 11.

## Cuándo golpea cada acción

Las acciones nuevas tienen nueve fotogramas como antes, pero cada una lleva otro
ritmo, así que `lands` se vuelve a leer de los dibujos: los puños bajan en el 5,
el hacha y el pico en el 7. Coger y plantar siguen en el 5.

## Los aldeanos, en ocho filas

La hoja de un aldeano era de tres filas (lado, frente, espalda) y el lado se
volteaba para la izquierda. Ahora es la misma hoja de ocho filas que el paso del
jugador, en el mismo orden, así que el aldeano se gira igual que él: el ángulo del
paso, dividido por un octavo de vuelta, **es** la fila. Ya no se voltea nada.

Cada aldeano tiene la celda que PixelLab necesitó para dibujarlo: un hombre ancho
ocupa más que una mujer delgada. Por eso el `offset` ya no está en la escena:
`villager.gd` lo calcula de la hoja, media celda hacia arriba, para que los pies
queden en el nodo.

Bruk entra en `Folk.KINDS`. Los otros dieciocho siguen esperando su dibujo.
`make_villagers.py` ya no dibuja encima de los que vienen de PixelLab
(`FROM_PIXELLAB`), porque su hoja de tres filas ya no cabría en el sprite.

## Los ficheros

**`scenes/player.tscn`**

```
[gd_scene load_steps=4 format=3]

[ext_resource type="Script" path="res://scripts/player.gd" id="1_player"]
[ext_resource type="Texture2D" path="res://assets/player_walk.png" id="2_player_tex"]
[ext_resource type="Texture2D" path="res://assets/player_actions.png" id="3_player_actions"]

[sub_resource type="CircleShape2D" id="CircleShape2D_1"]
radius = 4.0

[node name="Player" type="CharacterBody2D"]
y_sort_enabled = true
motion_mode = 1
script = ExtResource("1_player")

[node name="Walk" type="Sprite2D" parent="."]
texture = ExtResource("2_player_tex")
hframes = 8
vframes = 8
frame = 16
offset = Vector2(0, -23)

[node name="Act" type="Sprite2D" parent="."]
visible = false
texture = ExtResource("3_player_actions")
hframes = 9
vframes = 64
offset = Vector2(0, -22)

[node name="CollisionShape2D" type="CollisionShape2D" parent="."]
shape = SubResource("CircleShape2D_1")

[node name="Camera2D" type="Camera2D" parent="."]
zoom = Vector2(1, 1)
position_smoothing_enabled = true
position_smoothing_speed = 8.0
```

**`scenes/villager.tscn`**

```
[gd_scene load_steps=2 format=3]

[ext_resource type="Script" path="res://scripts/villager.gd" id="1_villager"]

[node name="Villager" type="Node2D"]
y_sort_enabled = true
script = ExtResource("1_villager")

[node name="Walk" type="Sprite2D" parent="."]
hframes = 8
vframes = 8
frame = 16
```

**`scripts/player.gd`**

```gdscript
class_name Player
extends CharacterBody2D

signal plant_requested
signal gather_requested
## Emitted on the frame the hands land, so what the action does happens when it
## looks like it should. For an action that runs into another one - a cast into
## the wait that follows it - this fires at the end of the last, which is what
## makes the fish arrive after the waiting rather than before it.
signal action_hit
## Emitted when a foot lands. The player knows *when* a step happens and nothing
## at all about what it happens on, so the noise is chosen by `main.gd`, which
## knows which zone you are in.
signal stepped

## Pixels per second.
##
## Slower than it was, so the walk is something you watch rather than a blur.
## It moves together with `walk_fps`: what decides whether his feet skate is how
## far he travels per frame of the cycle, and lowering one without the other is a
## man moonwalking or a man running on the spot. That distance is a stride, so it
## shrinks with him: drawn at 48 instead of 64 he covers the same ground on
## shorter legs, and the cycle runs faster to keep his feet planted - about eight
## pixels a frame instead of nine.
@export var speed := 84.0
## What is left of that pace once you are worn out.
@export var tired_pace := 0.6
## Walk cycle frames per second.
@export var walk_fps := 11.0
## Seconds per eighth of a turn. Turning round is four of them, so he comes about
## through the directions in between instead of snapping from one to its opposite.
@export var turn_step := 0.05

## Which frames of the eight-frame cycle a foot lands on. Two of eight, half a
## cycle apart, because he has two feet - and not the first, because the first is
## him standing (`STANDING`), and the stride is widest two frames later.
const FOOTFALLS := [2, 6]

## Which frame of the walk he stands on when he is not going anywhere.
##
## One number for every heading, where there used to be one per heading picked by
## eye. That sheet's walk was animated a direction at a time and put the pass
## wherever it liked; this one is PixelLab's `walking-8-frames` template, which
## starts every direction from the character standing at rest, feet together, the
## way he was drawn. So frame zero is the idle pose, in all eight rows - and in
## every villager's sheet too, because they walk on the same template.
const STANDING := 0

## How fast he breathes standing still, in radians a second.
##
## The walk sheet has no idle frame and the character used to freeze solid the
## instant you let go of the key, which is the stiffest thing on the screen - more
## than the cycle itself, because a still image reads as a bug and a plain cycle
## only reads as plain. One pixel up and down is enough to fix it and costs no art.
@export var breath := 2.1

## The eight ways he can face, clockwise from east - which is also the order of
## the walk sheet's rows, one heading per row.
##
## Eight rows and no mirroring. There used to be three, with the side row flipped
## for left, and the diagonals are why that stopped: a diagonal mirrored is the
## hide slung over the other shoulder, the same reason the front and back were
## never flipped. Every direction is drawn, so none has to be borrowed.
##
## Clockwise is load-bearing. Turning is adding or taking one, modulo eight, and
## the angle of the input divided by an eighth of a turn *is* the heading,
## because Godot's y points down the screen and so its angles already run
## clockwise from east.
const EAST := 0
const SOUTH_EAST := 1
const SOUTH := 2
const SOUTH_WEST := 3
const WEST := 4
const NORTH_WEST := 5
const NORTH := 6
const NORTH_EAST := 7
const HEADINGS := 8

## The eight actions: three bare-handed, three with a tool in his hands, and two
## that are not blows at all.
const SWING := 0
const PICK := 1
const PLANT := 2
const CHOP := 3
const MINE := 4
const CAST := 5
const REST := 6
const WAIT := 7

## The sheet every action is drawn on, from PixelLab through `pixellab.py
## actions`: nine frames across, and down it eight rows per action, one per
## heading in the same clockwise order as the walk - so an action's row is its
## number times eight plus where he is facing, and nothing is ever flipped. The
## three sheets there used to be were drawn sideways only and mirrored for the
## left; PixelLab drew every action from all eight sides, which is what lets him
## swing at a tree that is above him and be seen to.
const FRAMES := 9

## No hold: the action ends on the last frame of its last loop.
const NO_HOLD := 0

## Everything an action differs in.
##
## `fps` is how fast it plays, `from` the first frame of its row that is played,
## `loops` how many times those frames repeat, `holds` how long the last frame
## stays up after that, `lands` which frame is the one that counts, and `then`
## what it runs into when it is over.
##
## `lands` was the same for every blow when every row was four frames - the
## third. PixelLab's are nine and each one is paced its own way: the fists are
## up by the third frame and come down on the sixth, the axe is wound up over the
## shoulder for four and bites on the eighth. So it is a column, read off the frames, and it is
## the frame the hands or the blade **arrive** rather than the one they start
## down on, because that is the frame the chip should fly off.
##
## `loops` and `holds` are the difference between a row that is a cycle and a row
## that is a story, and getting them the wrong way round shows immediately. The
## wait for a bite is him standing with the rod out, so it repeats - from the
## fourth frame, because the first three are him lifting the rod into place, and
## repeating those would have him put it down and pick it up again. Lying down to
## sleep is nine frames of *going* to sleep, played once, and then the last one,
## a man asleep, held.
##
## A `lands` of `FRAMES`, one past the last, is "when it is over": the three slow
## ones count at the end, not in the middle.
##
## `then` is what turns a cast into a cast followed by a wait - one action as far
## as everything else is concerned, because exactly one `action_hit` still comes
## out of it.
const ACTIONS := {
	SWING: {"fps": 16.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": 5, "then": -1},
	PICK: {"fps": 14.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": 5, "then": -1},
	PLANT: {"fps": 14.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": 5, "then": -1},
	CHOP: {"fps": 16.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": 7, "then": -1},
	MINE: {"fps": 16.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": 7, "then": -1},
	CAST: {"fps": 12.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": FRAMES, "then": WAIT},
	REST: {"fps": 6.0, "from": 0, "loops": 1, "holds": 6,
		"lands": FRAMES, "then": -1},
	WAIT: {"fps": 6.0, "from": 3, "loops": 2, "holds": NO_HOLD,
		"lands": FRAMES, "then": -1},
}

## Not doing anything in particular. Also what a tool with no gesture of its own
## puts in `Toolkit.KINDS[…]["acts"]`, and what `ACTIONS[…]["then"]` holds for an
## action that runs into nothing.
const NONE := -1

## Set from `main.gd` when the energy bar goes red. All it does here is slow you
## down; what you can no longer *do* while tired is priced where the prices are.
var tired := false

@onready var _walk: Sprite2D = $Walk
@onready var _act: Sprite2D = $Act

var _walk_time := 0.0
var _breath_time := 0.0
var _last_step := -1
var _action := NONE
var _action_time := 0.0
var _landed := false
## Where he is facing on screen, where the keys want him to face, and the last
## way he turned sideways. Three, because they answer three questions. `_want`
## jumps the moment the keys change and `_heading` follows it an eighth at a time.
## `_facing_left` is the last heading that had any left or right in it, which is
## what a diagonal counts as when it has to name a cell.
var _heading := SOUTH
var _want := SOUTH
var _turn_time := 0.0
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

	var pace := speed * (tired_pace if tired else 1.0)
	velocity = input * pace
	move_and_slide()

	if input != Vector2.ZERO:
		_want = wrapi(roundi(input.angle() / (TAU / HEADINGS)), 0, HEADINGS)
	_turn(delta)

	if input == Vector2.ZERO:
		_walk_time = 0.0
		_last_step = -1
		_walk.frame = _heading * _walk.hframes + STANDING
		_breath_time += delta
		# A whole pixel or none. At this scale half a pixel is not a smaller
		# movement, it is a blurred sprite - which is the same reason the game is
		# set to integer scaling in the first place.
		_walk.position.y = roundf((sin(_breath_time * breath) - 1.0) * 0.5)
	else:
		_breath_time = 0.0
		_walk.position.y = 0.0
		# Wind the cycle down with the pace, or a tired caveman would trudge
		# along scrubbing his legs at full speed.
		_walk_time += delta * walk_fps * (pace / speed)
		var step := int(_walk_time) % _walk.hframes
		_walk.frame = _heading * _walk.hframes + step
		# Only on the frame it *changes* to a footfall, or a slow tired walk would
		# fire the same step several frames running.
		if step != _last_step and step in FOOTFALLS:
			stepped.emit()
		_last_step = step


## Starts a one-shot action, or returns false if one is already playing.
##
## That refusal does two jobs. Every action that starts runs to the end and emits
## exactly one `action_hit` - counting whatever it runs into as part of itself -
## so whoever waits on it is never left hanging; and chopping cannot be sped up by
## hammering the key, because the animation is what sets the pace.
func act(action: int) -> bool:
	if _action != NONE:
		return false
	_begin(action)
	return true


## How long an action will take, in seconds, chain and all. `main.gd` asks so that
## the screen can start fading at the moment he actually falls asleep instead of
## at the moment he sits down.
static func length_of(action: int) -> float:
	var total := 0.0
	while action != NONE:
		var step: Dictionary = ACTIONS[action]
		total += ((FRAMES - step["from"]) * step["loops"] + step["holds"]) / step["fps"]
		action = step["then"]
	return total


func _begin(action: int) -> void:
	_action = action
	_breath_time = 0.0
	_walk.position.y = 0.0
	_action_time = 0.0
	_landed = false
	_walk.visible = false
	_act.visible = true
	_act.frame = _row_of(action) * FRAMES + int(ACTIONS[action]["from"])


## Where an action starts on the sheet: its block of eight, then the heading.
func _row_of(action: int) -> int:
	return action * HEADINGS + _heading


func _animate_action(delta: float) -> void:
	var step: Dictionary = ACTIONS[_action]
	_action_time += delta * step["fps"]
	var frame := int(_action_time)
	var first: int = step["from"]
	var length: int = FRAMES - first
	var playing: int = length * step["loops"]
	var total: int = playing + int(step["holds"])

	# The frame that counts, measured from the start of the last loop - so it is
	# the moment the row ends and the hold begins, not the end of the hold. He
	# falls asleep and *then* the night passes. Only the end of a chain lands: a
	# cast is not the moment anything is caught.
	if step["then"] == NONE and not _landed \
			and frame >= playing - length + int(step["lands"]) - first:
		_landed = true
		action_hit.emit()

	if frame >= total:
		if step["then"] != NONE:
			_begin(step["then"])
			return
		_action = NONE
		_act.visible = false
		_walk.visible = true
		_walk.frame = 0
		return

	# Clamped first, or the hold would wrap round to the start of the row and he
	# would stand back up to sleep.
	_act.frame = _row_of(_action) * FRAMES + first \
		+ mini(frame, playing - 1) % length


## Which way he is looking, as a step to the next cell.
##
## This is what a solid tree made necessary. The active cell used to be the one
## under his feet, full stop, and that worked because you could stand in
## everything; you cannot stand in a tree any more, so the thing he is about to
## work is the cell he is **facing**.
##
## A diagonal counts as sideways. It has to count as something, because a cell
## has four sides and not eight - and sideways is what the actions used to be
## drawn as, so it is what everything that was learned about felling was learned
## with. It also means he cannot fell a tree he is only touching at the corner.
## The actions are drawn diagonally now, so facing down and to the right he
## swings down and to the right, at the tree on his right: near enough that the
## blow still reads as landing on it.
func facing_step() -> Vector2i:
	if _heading == SOUTH:
		return Vector2i.DOWN
	if _heading == NORTH:
		return Vector2i.UP
	return Vector2i.LEFT if _facing_left else Vector2i.RIGHT


## Brings the heading one eighth of a turn closer to where the keys point.
##
## The first eighth is immediate and each one after it waits `turn_step`, so a
## small correction costs nothing and only a real about-face is seen to happen.
## A half turn has two ways round and takes the one past the camera: from east to
## west he turns to face you on the way, rather than showing you his back.
func _turn(delta: float) -> void:
	if _heading == _want:
		_turn_time = 0.0
		return
	_turn_time -= delta
	if _turn_time > 0.0:
		return
	_turn_time = turn_step
	var ahead := posmod(_want - _heading, HEADINGS)
	var way := 1 if ahead * 2 < HEADINGS else -1
	if ahead * 2 == HEADINGS:
		way = 1 if posmod(SOUTH - _heading, HEADINGS) * 2 < HEADINGS else -1
	_heading = posmod(_heading + way, HEADINGS)
	if _heading in [SOUTH_WEST, WEST, NORTH_WEST]:
		_facing_left = true
	elif _heading in [SOUTH_EAST, EAST, NORTH_EAST]:
		_facing_left = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("plant"):
		plant_requested.emit()
	elif event.is_action_pressed("gather"):
		gather_requested.emit()
```

**`scripts/villager.gd`**

```gdscript
class_name Villager
extends Node2D

## One of the twenty, wandering around where they live.
##
## Mounted exactly like the player - eight frames across, one row per heading
## down in `Player`'s clockwise order, feet on the node - because the sheets come
## out of the same PixelLab export, at the same 48-pixel canvas, as his. They are
## the same people as him, so they are the same size as him. What it does *not* share is the player's body: there is no physics
## here and no collider. A villager walks one whole cell at a time and only ever
## into a cell it has already asked about, so there is nothing for a collision
## to solve, and a wandering solid body is a thing that can pin you against a
## river. You can walk through them for now, which is the same answer a bush
## gets, and the day they have something to say is the day that is worth
## revisiting.
##
## The wander is the one thing in this game that is *not* derived from the cell
## it happens in. Everything `World` knows is a function so it can be forgotten
## and asked again; this is forgotten and not asked again, and that is fine,
## because nothing later has to agree with where somebody was standing. What it
## buys is that twenty villagers do not step in time with each other, which they
## would if their wander came out of the same seeded roll their homes do.

## Which frame of each row they stand on: the first, as for the player, because
## they walk on the same PixelLab template and it starts every direction at rest.
const STANDING := Player.STANDING

## The four cells a step can go to. Diagonals are left out on purpose: a
## villager that can move diagonally cuts corners round a pond, and the whole
## reason this never needs a path is that every step is one cell it has checked.
const STEPS := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]

## Slower than the player, and not by a little. They are not going anywhere, and
## anything close to his pace reads as twenty people with an errand.
@export var pace := 20.0
@export var walk_fps := 7.0
@export var breath := 1.7

## How long they stand about, once they have stopped.
@export var rest_min := 0.8
@export var rest_max := 3.5

## How often a step ends in standing still rather than another step, as a
## percentage. Low enough that they do get somewhere, high enough that they are
## not pacing.
const SETTLES := 45

var who := 0
var home := Vector2i.ZERO
## `main.gd`'s `_walkable`. Handed in rather than reached for, because whether a
## cell can be stood in depends on what the player has done to it - the planks
## over the river, the tree he felled - and that is `main.gd`'s to know.
var can_stand := Callable()

@onready var _sprite: Sprite2D = $Walk

var _cell := Vector2i.ZERO
var _row := Player.SOUTH
var _rest := 0.0
var _walk_time := 0.0
var _breath_time := 0.0


func _ready() -> void:
	_sprite.texture = Folk.sheet_of(who)
	# Feet on the node. Measured from the sheet rather than written in the scene,
	# because PixelLab cuts each person's cell to what they reach - a broad man is
	# a taller cell than a slight woman - and the cell's bottom edge is the floor.
	_sprite.offset.y = -_sprite.texture.get_height() / float(_sprite.vframes) / 2.0
	_cell = Grid.world_to_cell(position)
	_rest = randf_range(rest_min, rest_max)
	# Staggered on purpose: without it every villager in a village starts its
	# first step on the same frame and the place looks mechanical for as long as
	# it takes them to drift apart.
	_walk_time = randf() * _sprite.hframes
	_face(Player.SOUTH)


func _process(delta: float) -> void:
	var goal := Grid.cell_to_world(_cell)
	if position.is_equal_approx(goal):
		_stand(delta)
		return
	position = position.move_toward(goal, pace * delta)
	_walk_time += delta * walk_fps
	_sprite.frame = _row * _sprite.hframes \
		+ int(_walk_time) % _sprite.hframes
	_sprite.position.y = 0.0


## Standing still: breathe, and after a while decide where to go next.
func _stand(delta: float) -> void:
	position = Grid.cell_to_world(_cell)
	_sprite.frame = _row * _sprite.hframes + STANDING
	_breath_time += delta
	# A whole pixel or none, for the same reason the player's breath is: at this
	# scale half a pixel is not a smaller movement, it is a blurred sprite.
	_sprite.position.y = roundf((sin(_breath_time * breath) - 1.0) * 0.5)
	_rest -= delta
	if _rest <= 0.0:
		_pick()


## Where to put a foot next, or nowhere.
##
## One cell, one of four, and only if it is somewhere a person can stand and
## still within sight of home. Shuffled rather than scanned in order, or every
## villager blocked on its east side would walk south for ever.
func _pick() -> void:
	_rest = randf_range(rest_min, rest_max)
	if randi() % 100 < SETTLES:
		return
	var ways := STEPS.duplicate()
	ways.shuffle()
	for step: Vector2i in ways:
		var next: Vector2i = _cell + step
		if maxi(absi(next.x - home.x), absi(next.y - home.y)) > _roam():
			continue
		if can_stand.is_valid() and not can_stand.call(next):
			continue
		_cell = next
		_rest = 0.0
		_breath_time = 0.0
		# The heading is the angle of the step, exactly as it is for the player:
		# east, south, west and north are rows 0, 2, 4 and 6. Every direction is
		# drawn, so nothing is mirrored.
		_row = wrapi(roundi(Vector2(step).angle() / (TAU / Player.HEADINGS)),
			0, Player.HEADINGS)
		return
	# Boxed in on all four sides. Stand still and try again in a moment rather
	# than shoving at whatever it is: this is the case where a felled tree has
	# not grown back yet and the way out will open on its own.


func _roam() -> int:
	return Folk.KINDS[who]["roam"]


func _face(row: int) -> void:
	_row = row
	_sprite.frame = _row * _sprite.hframes + STANDING


## What this one is called. The roles are not written yet; when they are, this
## is what a bubble over their head will start with.
func who_is() -> String:
	return Folk.KINDS[who]["name"]
```

**`scripts/folk.gd`**

```gdscript
class_name Folk
extends RefCounted

## The people who live here, one row each.
##
## The tenth table, and it follows the same rule as the other nine: a person is
## a row, not a branch. A villager's *number* is also its sheet - villager 7 is
## `assets/villager_07.png` - which is the same correspondence a tool's number
## has with its place in the quick bar, so there is nothing to keep in sync
## between this table and a directory listing.
##
## There are two rows for now, and that is on purpose. Twenty placeholders drawn
## by a script are twenty people who all move like the same person; the real
## sheets are commissioned one at a time, from PixelLab at the player's own
## 48-pixel canvas so that a grown villager stands as tall as he does, and a
## villager joins the table when the art for that villager exists. The other nineteen are written out below
## rather than deleted, because the one column that had to be *measured* is
## already right in them.
##
## `home` is that column. A cell picked off the map by eye is a cell that turns
## out to be in the river, or inside a tree, or on top of a neighbour: each of
## the cells below was searched outwards from where the person was wanted until
## `World` agreed it was somewhere a person can stand, nothing is growing on it,
## and no one else is already there. They are written down rather than searched
## for at load because the answer cannot change while the world's numbers do not
## - which is the same bargain `World.FORDS` makes.
##
## `roam` is how far from home they will wander, and it is a column because it
## is genuinely different per person rather than a constant somebody would have
## to remember to special-case: a child does not leave the village, a hunter
## covers ground.
##
## `focus` is what they are for, and it is the one column nothing reads yet
## beyond the colour of the band they wear. The roles come later; this is where
## they will hang, and it is already what decided who lives where.
##
## Waiting on their art, with the cells already measured. Ten of them live
## within half a minute's walk of where you wake up and ten are out where their
## trade is - the quarry, the deep forest, the marsh - which is the split to
## keep as they come back: a village you can see all of at once is a village
## with nothing behind it.
##
##	2: {"name": "Cira", "home": Vector2i(199, 139), "focus": &"hierbas", "roam": 6},
##	3: {"name": "Dorn", "home": Vector2i(72, 84), "focus": &"madera", "roam": 4},
##	4: {"name": "Enna", "home": Vector2i(104, 164), "focus": &"campo", "roam": 5},
##	5: {"name": "Fesk", "home": Vector2i(98, 170), "focus": &"", "roam": 3},
##	6: {"name": "Gala", "home": Vector2i(101, 167), "focus": &"fuego", "roam": 2},
##	7: {"name": "Hurn", "home": Vector2i(112, 132), "focus": &"caza", "roam": 8},
##	8: {"name": "Ika", "home": Vector2i(96, 166), "focus": &"cuero", "roam": 4},
##	9: {"name": "Juno", "home": Vector2i(60, 72), "focus": &"madera", "roam": 5},
##	10: {"name": "Kesh", "home": Vector2i(103, 172), "focus": &"", "roam": 3},
##	11: {"name": "Lira", "home": Vector2i(175, 75), "focus": &"piedra", "roam": 5},
##	12: {"name": "Mok", "home": Vector2i(94, 170), "focus": &"cuero", "roam": 2},
##	13: {"name": "Nara", "home": Vector2i(106, 169), "focus": &"campo", "roam": 5},
##	14: {"name": "Odro", "home": Vector2i(99, 163), "focus": &"fuego", "roam": 3},
##	15: {"name": "Pila", "home": Vector2i(212, 159), "focus": &"hierbas", "roam": 6},
##	16: {"name": "Quel", "home": Vector2i(120, 150), "focus": &"caza", "roam": 8},
##	17: {"name": "Rhea", "home": Vector2i(93, 165), "focus": &"hierbas", "roam": 3},
##	18: {"name": "Suna", "home": Vector2i(100, 174), "focus": &"", "roam": 3},
##	19: {"name": "Turok", "home": Vector2i(207, 149), "focus": &"pesca", "roam": 4},
const KINDS := {
	0: {"name": "Ameka", "home": Vector2i(96, 126), "focus": &"pesca", "roam": 4},
	1: {"name": "Bruk", "home": Vector2i(168, 91), "focus": &"piedra", "roam": 5},
}


## The sheet a villager is drawn from. Built from the number rather than stored,
## for the same reason a crop's kind is its row in `crop.png`: a column
## holding a path that is always the number with a prefix on it is a column that
## can disagree with the number.
static func sheet_of(who: int) -> Texture2D:
	return load("res://assets/villager_%02d.png" % who)
```

**`scripts/chart.gd`**

```gdscript
class_name Chart
extends Control

## The world, small enough to see all of, with you on it.
##
## It used to *sample* the world: `World.zone_at` every `STEP` cells and the
## zone's `chart` colour, which was free, always correct, and honestly rather
## ugly - flat blocks of colour with stepped edges. It is a painting now, and that
## is a trade worth stating plainly rather than quietly:
##
## **What was lost.** The map was the same function the ground is, asked more
## coarsely, so moving the river moved the map. A painting is a second description
## of the world, and a second description can disagree with the first: change the
## geography and this is now a picture of a place that no longer exists. The
## appendix keeps the recipe for regenerating the reference the painting was made
## from, which turns redrawing it into a repeatable job rather than a guess.
##
## **What was kept, and it is the part that mattered.** Nothing on top of the map
## is in the painting. You, the house, the fires and the bridges are placed from
## world coordinates, so they stay exactly right however the map is drawn - which
## is also why the painting had to fill its square edge to edge, with no frame and
## no margin of its own. A decorative border would have shifted every cell inwards
## and put you in the wrong place on your own map.

## The painting, and the two numbers that place things on it.
##
## `STEP` and `ZOOM` no longer decide what the map looks like - they decide where
## a cell lands on it. Two and three means a cell is 1.5 pixels of map, so the
## whole 280 cell world is the 420 pixel square the painting was imported at. The
## painting is drawn at exactly its own size and never scaled: it is the one piece
## of art in this game that is not pixel art, and resampling a painting at draw
## time is how it goes soft.
const MAP := preload("res://assets/ui/map.png")
const STEP := 2
const ZOOM := 3

## What you have put on the map yourself, drawn over the terrain, and how far its
## dark outline sticks out past it.
##
## Everything drawn on top of the map got bigger and got an outline when the map
## became a painting. A three pixel brown square was perfectly findable on flat
## blocks of colour and disappears completely into painted grass - it is the same
## brown. The outline is what makes a mark a mark rather than a speck of terrain,
## whatever it happens to be sitting on.
const MARK := 4.0
const EDGE := 1.0

## You, drawn from the walk sheet rather than as a shape.
##
## It was a cross, and a cross is the honest answer while the map is flat blocks
## of colour: it is the one shape nothing in the world draws. On a painting it is
## a pen mark on a landscape, and it says where you are without saying that the
## thing there is *you*. The caveman himself says both, and there is no new art in
## it: the front row of the sheet he is already drawn with, standing still.
##
## The frame is taken from `Player` rather than written down again, because the
## pass pose was *measured* out of the sheet and a copy of that number here is a
## copy that goes stale the day the sheet is redrawn.
##
## Drawn at exactly its own size, like the painting and like the tool icons: a
## sprite resampled at draw time is the one thing on this screen that would look
## like a different game.
const YOU_SHEET := preload("res://assets/player_walk.png")

## Measured off the sheet rather than written down: eight frames of walk across,
## one row per heading down. It was written down once, as 26x36, and the map cut
## a sliver of the next frame into him the day the sheet was redrawn wider.
var _you_cell := YOU_SHEET.get_size() / Vector2(8, Player.HEADINGS)

## The shadow he stands on, and it is not decoration. The sprite is drawn *above*
## the point, because that is where a standing figure goes, so the only thing on
## the map that is actually at your cell is this: a dark smudge under his feet.
const SOLE := Vector2(9.0, 3.0)
const SHADOW := Color(0.07, 0.06, 0.05, 0.55)

const BACK := Color(0.09, 0.08, 0.06, 0.94)
const FRAME := Color(0.72, 0.62, 0.44)
const INK := Color(0.97, 0.94, 0.86)
const FADED := Color(0.97, 0.94, 0.86, 0.55)
const OUTLINE := Color(0.07, 0.06, 0.05)
const HOUSE := Color(0.85, 0.55, 0.30)
const FIRE := Color(1.00, 0.52, 0.16)
const BRIDGE := Color(0.62, 0.45, 0.27)

## The margin round the map inside its panel, and the room left under it for the
## two lines of text.
const PAD := 10.0
const FOOTER := 26.0

## How fast he breathes on the map, in radians a second. The marker used to blink
## for the same reason the player breathes: with this much detail painted behind
## it, the only thing that finds itself is the thing that moves. A figure that
## comes and goes reads as a fault, and one that bobs a pixel reads as a man
## standing there, so it is the same trick `Player.breath` plays and the same one
## pixel.
const BOB := 2.1

var _you := Vector2i.ZERO
var _house_at := []
var _fires := []
var _decks := []
var _time := 0.0


func _ready() -> void:
	set_process(false)


## Everything that is yours, handed over when the map is opened. Nothing is kept
## between openings, because `main.gd` is where all of it lives.
func show_world(you: Vector2i, house: Array, fires: Array, decks: Array) -> void:
	_you = you
	_house_at = house
	_fires = fires
	_decks = decks
	set_process(true)
	queue_redraw()


func rest() -> void:
	set_process(false)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var span := MAP.get_size()
	var panel := Rect2(((size - span) * 0.5).round()
		- Vector2(PAD, PAD), span + Vector2(PAD * 2.0, PAD * 2.0 + FOOTER))
	draw_rect(panel, BACK)
	draw_rect(panel, FRAME, false, 1.0)

	var at := panel.position + Vector2(PAD, PAD)
	draw_texture(MAP, at)

	for deck: Vector2i in _decks:
		_mark(at, deck, BRIDGE)
	for fire: Vector2i in _fires:
		_mark(at, fire, FIRE)
	for cell: Vector2i in _house_at:
		_mark(at, cell, HOUSE)
	_mark_you(at)

	var font := get_theme_default_font()
	var font_size := get_theme_default_font_size()
	var line := at + Vector2(0.0, span.y + 9.0 + font.get_ascent(font_size))
	draw_string(font, line, "Estoy en %s"
		% World.ZONES[World.zone_at(_you)]["name"],
		HORIZONTAL_ALIGNMENT_LEFT, span.x, font_size, INK)
	draw_string(font, line, "M o Esc para cerrar",
		HORIZONTAL_ALIGNMENT_RIGHT, span.x, font_size, FADED)


func _mark(at: Vector2, cell: Vector2i, tone: Color) -> void:
	var box := Rect2(at + Vector2(cell / STEP) * ZOOM
		- Vector2(MARK, MARK) * 0.5, Vector2(MARK, MARK))
	draw_rect(box.grow(EDGE), OUTLINE)
	draw_rect(box, tone)


## You, standing on the map where you are standing in the world.
##
## The shadow goes down at the true point and the figure above it, which is what
## lets the body be clamped into the panel without lying: walk to the top edge of
## the world and he leans down into the map rather than climbing out over the
## frame, while the smudge under him stays on the cell he is really on.
func _mark_you(at: Vector2) -> void:
	var middle := at + Vector2(_you / STEP) * ZOOM
	draw_rect(Rect2(middle - SOLE * 0.5, SOLE), SHADOW)

	var frame: int = Player.STANDING
	var cut := Rect2(Vector2(frame, Player.SOUTH) * _you_cell, _you_cell)
	# Whole pixels, always: half a pixel of offset resamples the sprite.
	var box := Vector2(middle.x - _you_cell.x * 0.5,
		middle.y - _you_cell.y + floor(sin(_time * BOB) + 1.0) - 1.0).round()
	box.y = maxf(box.y, at.y)
	draw_texture_rect_region(YOU_SHEET, Rect2(box, _you_cell), cut)
```

## Compruébalo

Arranca el juego y sube hacia el norte hasta Ameka, que vive junto al río. Mide lo mismo que
tú. Párate: el cavernícola se queda de pie con los pies juntos en las ocho
direcciones, sin quedarse a media zancada. Tala un árbol y mira que la astilla
salta cuando el hacha llega abajo.
