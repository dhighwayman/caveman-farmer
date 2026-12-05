# 10. Acciones

Hasta ahora el cavernícola sólo anda. Al terminar esta lección, con la tecla de
acción golpea un árbol hasta que cae y deja su tocón, rompe una roca a golpes,
recoge troncos y piedras sueltas y arranca la hierba de un matorral, que vuelve a
crecer al día siguiente. Lo que la tecla va a tocar se ilumina antes de pulsarla,
cada gesto suena a lo suyo y sus pasos suenan distinto en hierba, arena o piedra.

Todavía no se lleva nada: lo que suelta cada golpe se pierde. La energía que
cuesta y la bolsa donde va llegan en las dos lecciones siguientes.

## La hoja de acciones

Todas las acciones del cavernícola están en un solo dibujo,
`assets/player_actions.png`: nueve fotogramas de ancho y, hacia abajo, ocho filas
por acción, una por dirección en el mismo orden que las del andar (empezando por
el este y en el sentido de las agujas del reloj). Así, la fila de una acción es su
número por ocho más hacia dónde mira, y nada se refleja: cada dirección está
dibujada.

Abre `scenes/player.tscn` y añade, como hijo de `Player`, un **`Sprite2D`**
llamado **`Act`**:

| Propiedad | Valor |
| --- | --- |
| Visible | desactivado |
| Texture | `assets/player_actions.png` |
| Animation → Hframes | `9` |
| Animation → Vframes | `96` |
| Offset → Offset | `(0, -21)` |

El jugador tiene ahora dos sprites: `Walk` cuando anda y `Act` cuando hace algo.
Sólo uno está visible a la vez. Así queda la escena:

<!-- código: scenes/player.tscn -->
**`scenes/player.tscn`**

```ini
[gd_scene load_steps=5 format=3]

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
hframes = 9
vframes = 56
frame = 18
offset = Vector2(0, -26)

[node name="Act" type="Sprite2D" parent="."]
visible = false
texture = ExtResource("3_player_actions")
hframes = 9
vframes = 96
offset = Vector2(0, -21)

[node name="CollisionShape2D" type="CollisionShape2D" parent="."]
shape = SubResource("CircleShape2D_1")

[node name="Camera2D" type="Camera2D" parent="."]
zoom = Vector2(1, 1)
position_smoothing_enabled = true
position_smoothing_speed = 8.0
```
<!-- /código -->

## Las acciones del jugador

`scripts/player.gd` cambia mucho, así que va entero: sustituye el tuyo.

<!-- código: scripts/player.gd -->
**`scripts/player.gd`**

```gdscript
class_name Player
extends CharacterBody2D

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
## pixels a frame instead of nine. And then a quarter quicker again, both
## together, because crossing the plain had become a wait.
@export var speed := 105.0
## Walk cycle frames per second.
@export var walk_fps := 13.75
## Seconds per eighth of a turn. Turning round is four of them, so he comes about
## through the directions in between instead of snapping from one to its opposite.
@export var turn_step := 0.05

## The walk sheet's columns: him standing, then eight frames of stride.
##
## PixelLab's `walking-8-frames` template drew the far leg into the near one when
## he walked sideways, and lost whatever he carried on the far side - the axe
## going east or north was not there at all. The walks are now PixelLab's `v3`
## animation, told to keep both legs apart and the tool in his hand, which hands
## back the pose it started from as frame zero and the stride after it. So frame
## zero is the idle pose in every row (`STANDING`), and the cycle is the eight
## after it, looped without going back through the standing pose.
const WALK_FRAMES := 9
const STANDING := 0

## Which frames of the stride a foot lands on: two, half a cycle apart, because
## he has two feet.
const FOOTFALLS := [3, 7]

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

## The eleven actions: three bare-handed, five with a tool in his hands, and
## three that are not blows at all. Tilling came late and so is near the end:
## breaking ground used to borrow the crouch from sowing, which is a man pushing
## in a seed with his thumb, and the hoe is a tool you swing. Straining is him
## bent double with a full load, wiping his brow: what reaching for one more
## log does when he cannot carry another.
const SWING := 0
const PICK := 1
const PLANT := 2
const CHOP := 3
const MINE := 4
const CAST := 5
const REST := 6
const WAIT := 7
const TILL := 8
const STRAIN := 9

## The sheet every action is drawn on, from PixelLab through `pixellab.py
## actions`: nine frames across, and down it eight rows per action, one per
## heading in the same clockwise order as the walk - so an action's row is its
## number times eight plus where he is facing, and nothing is ever flipped. The
## three sheets there used to be were drawn sideways only and mirrored for the
## left; PixelLab drew every action from all eight sides, which is what lets him
## swing at a tree that is above him and be seen to. The three tool blows - axe,
## pick, hoe - are animated from the character holding that tool, the same one
## he walks with, so the tool he swings is the tool he carries; asked of the
## bare-handed character, each blow drew a tool of its own.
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
## up by the third frame and come down on the sixth, the axe is lifted for five and
## bites on the seventh, the pick on the fifth. So it is a column, read off the frames, and it is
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
		"lands": 6, "then": -1},
	MINE: {"fps": 16.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": 4, "then": -1},
	CAST: {"fps": 12.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": FRAMES, "then": WAIT},
	REST: {"fps": 6.0, "from": 0, "loops": 1, "holds": 6,
		"lands": FRAMES, "then": -1},
	WAIT: {"fps": 6.0, "from": 3, "loops": 2, "holds": NO_HOLD,
		"lands": FRAMES, "then": -1},
	TILL: {"fps": 14.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": 5, "then": -1},
	STRAIN: {"fps": 10.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": FRAMES, "then": -1},
}

## Not doing anything in particular. Also what a tool with no gesture of its own
## puts in `Toolkit.KINDS[…]["acts"]`, and what `ACTIONS[…]["then"]` holds for an
## action that runs into nothing.
const NONE := -1

## How many walks that sheet stacks: bare hands and the five tools.
const WALKS := 6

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

	var pace := speed
	velocity = input * pace
	move_and_slide()

	if input != Vector2.ZERO:
		_want = heading_of(input)
	_turn(delta)

	if input == Vector2.ZERO:
		_walk_time = 0.0
		_last_step = -1
		_walk.frame = _walk_row() * _walk.hframes + STANDING
		_breath_time += delta
		# A whole pixel or none. At this scale half a pixel is not a smaller
		# movement, it is a blurred sprite, and the screen is scaled by any
		# fraction, so nothing downstream would round it back.
		_walk.position.y = roundf((sin(_breath_time * breath) - 1.0) * 0.5)
	else:
		_breath_time = 0.0
		_walk.position.y = 0.0
		# Wind the cycle down with the pace, or a tired caveman would trudge
		# along scrubbing his legs at full speed.
		_walk_time += delta * walk_fps * (pace / speed)
		var step := STANDING + 1 + int(_walk_time) % (WALK_FRAMES - 1)
		_walk.frame = _walk_row() * _walk.hframes + step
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
		total += ((FRAMES - step["from"]) * step["loops"] + step["holds"]) \
			/ step["fps"]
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
	_act.frame = _frame_of(action, int(ACTIONS[action]["from"]))


## Which row of the walk sheet: the heading. The sheet stacks a walk for every
## tool after this first one, bare-handed (`WALKS`).
func _walk_row() -> int:
	return _heading


## Where an action starts on the sheet: its block of eight, then the heading.
func _row_of(action: int) -> int:
	return action * HEADINGS + _heading


## The sheet frame for the `index`th frame of an action's row.
func _frame_of(action: int, index: int) -> int:
	return _row_of(action) * FRAMES + index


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
		_walk.frame = _walk_row() * _walk.hframes + STANDING
		return

	# Clamped first, or the hold would wrap round to the start of the row and he
	# would stand back up to sleep.
	_act.frame = _frame_of(_action, first + mini(frame, playing - 1) % length)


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


## Which of the eight ways he faces, for a saved game.
func heading() -> int:
	return _heading


## How far round from straight ahead something can be and still count as in
## front of him, as a dot product: -0.2 is a little past side on. What the action
## key reaches (`main.gd`'s `_target`) and who it talks to (`Village.ahead`).
const AHEAD := -0.2


## Which of the eight headings a direction on screen is closest to. Everybody's
## sprite rows are in this order - him, the villagers, the animals - so it is the
## one sum all of them do.
static func heading_of(way: Vector2) -> int:
	return wrapi(roundi(way.angle() / (TAU / HEADINGS)), 0, HEADINGS)


## The direction he is facing, as a unit vector.
func facing() -> Vector2:
	return Vector2.from_angle(_heading * TAU / HEADINGS)


## Turns him at once to face a direction on screen, for the things he does at
## something rather than where the keys point: casting at a shoal. Both where he
## faces and where he wants to, or `_turn` would swing him straight back.
func face(toward: Vector2) -> void:
	if toward == Vector2.ZERO:
		return
	_heading = heading_of(toward)
	_want = _heading
	if toward.x != 0.0:
		_facing_left = toward.x < 0.0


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
	if event.is_action_pressed("gather"):
		gather_requested.emit()
```
<!-- /código -->

Lo nuevo, por partes:

- **Las acciones son constantes numeradas** (`SWING`, `PICK`, `PLANT`, `CHOP`...)
  y su número es su bloque en la hoja. Son diez; de momento sólo usarás dos:
  `SWING`, el golpe con los puños, y `PICK`, agacharse a coger algo. Las demás
  (talar con hacha, picar, pescar, dormir...) ya están en la tabla porque están en
  el dibujo, y cada una se irá usando en su lección.
- **`ACTIONS` es una tabla, no un sistema de animación.** Cada fila dice a qué
  velocidad se reproduce (`fps`), desde qué fotograma (`from`), cuántas veces se
  repite (`loops`), cuánto se queda en el último (`holds`), en qué fotograma
  «llega» el golpe (`lands`) y en qué otra acción continúa (`then`). `lands` es
  una columna porque cada animación de PixelLab va a su ritmo: los puños bajan en
  el sexto fotograma, el hacha muerde en el séptimo. Y es el fotograma en que la
  mano **llega**, no en el que empieza a bajar, porque es cuando debe saltar la
  astilla. `CAST`, `WAIT` y `REST` usan las demás columnas; las verás cuando lleguen.
- **`act(action)`** empieza una acción y devuelve `false` si ya hay otra en marcha.
  Esa negativa hace dos cosas: toda acción que empieza termina y emite exactamente
  una señal `action_hit`, así que quien la espera nunca se queda colgado; y talar
  no se acelera aporreando la tecla, porque es la animación la que marca el ritmo.
- **Mientras actúa no se mueve.** `_physics_process` empieza preguntando si hay una
  acción en curso: si la hay, pone la velocidad a cero, avanza la animación
  (`_animate_action`) y no lee el teclado. Una acción de la que puedes salir
  andando a la mitad no parece un esfuerzo.
- **`action_hit` se emite en el fotograma `lands`**, para que lo que hace la acción
  pase cuando parece que pasa.
- **`facing_step()`** dice a qué casilla vecina mira, contando las diagonales como
  de lado (una casilla tiene cuatro lados, no ocho).
- **`_unhandled_input`** convierte la tecla en una señal: `gather` (**E** o **F**)
  emite `gather_requested`. Es la única tecla de acción del juego: golpear, coger
  y, más adelante, construir y sembrar. El jugador no decide qué hacer con ella:
  sólo avisa, y `main.gd` mira qué hay delante y qué lleva en las manos.

`length_of` calcula cuánto dura una acción entera, cadena incluida; la usará el
sueño.

## Qué hace cada objeto

En `scripts/harvestable.gd`, cada fila de `KINDS` gana una columna `action`: cómo
se trabaja. Lo que está de pie (árboles y rocas) se golpea; lo que está por el
suelo (troncos, piedras, matorrales, tocones) se recoge. Con dos gestos basta para
los siete tipos. El golpe y el reparto de lo que suelta ya los hacía `hit()`
desde la lección 7: el árbol aguanta tres golpes (`hits`), al último cae sobre su
tocón (`becomes`) y la roca se desgasta golpe a golpe.

<!-- código: scripts/harvestable.gd -->
**`scripts/harvestable.gd`** (cambios)

```gdscript
## Everything they differ in. `hits` is how many times you have to work it,
## `energy` what one of those hits takes out of you, `action` how the caveman
## goes about it, `gives`/`amount` what every hit hands over (bare-handed: the
## right tool multiplies it, `Toolkit.YIELD`), `becomes` what
## it leaves behind, `after` how long that takes to happen on its own - in the
## clock's seconds, and counted by `main.gd`, see `_regrow` - and `solid` whether
## you can walk through it.
##
## Felling costs and picking up barely does, which is what makes the two-step
## loop - tree, then log - read as work followed by reward. And every one of
## them needs only one of two animations: you swing at what is standing and stoop
## for what is lying about.
##
## **A felled tree pays twice**, and that is where most of the wood in the game
## comes from: every blow hands over a log (two with the axe), and the stump it
## leaves is worth one more. Putting the bulk of it on the *tree* rather than on
## what lies about is what keeps a stray log in the grass worth picking up
## without making it the best source of timber in the world.
##
## `looks` is which rows of `LOOKS` it can be drawn as, and the cell picks one, so
## a wood is three kinds of tree without being three kinds of thing. A felled tree
## is a stump, and its `looks` are in the same order as the tree's - broadleaf,
## pine, oak - so the same `look` that chose the tree chooses its stump: the roots
## you were looking at a moment ago, sawn off. They are not drawn apart from the
## trees but cut out of them: each tree's first frame with everything above the
## trunk cleared, and only the sawn top asked of PixelLab, so every root is the
## tree's own pixel for pixel. A pile of logs lying about is `WOOD`.
##
## `chips` is what flies off each blow - a `Puff` row - and is wood off a trunk and
## grit off a rock, because a blow you can only hear is half a blow.
##
## `solid` is only true for the two things that take several blows, and that is
## not arbitrary either: those are the two that are **drawn standing up**. You can
## see that a tree occupies space, so being stopped by it is what you expect;
## being stopped by a stone lying flat on the ground is not.
##
## `verb` is what the action button says while it is the thing the key would
## work: the word for the job, which is why a tree is felled and a log only
## picked up.
##
## `girth` is how much of it stops you, as a radius in pixels round its base: the
## trunk, not the canopy, and the foot of the rock. It used to be the whole cell
## and a margin, which made a wood a wall - two trees side by side were one long
## box you could not slip between, when what the picture shows is two trunks with
## room for a man between them. Zero for everything you walk over.
const KINDS := {
	TREE: {"verb": "Talar", "hits": 3, "energy": 4, "action": Player.SWING,
		"gives": &"wood", "amount": 1, "becomes": STUMP, "after": 0.0,
		"solid": true, "girth": 7.0, "looks": [0, 1, 2], "chips": Puff.WOOD},
	WOOD: {"verb": "Recoger", "hits": 1, "energy": 1, "action": Player.PICK,
		"gives": &"wood", "amount": 1, "becomes": GONE, "after": 0.0,
		"solid": false, "girth": 0.0, "looks": [4], "chips": Puff.NONE},
	ORE: {"verb": "Picar", "hits": 4, "energy": 5, "action": Player.SWING,
		"gives": &"stone", "amount": 1, "becomes": STONE, "after": 0.0,
		"solid": true, "girth": 11.0, "looks": [5], "chips": Puff.STONE},
	STONE: {"verb": "Recoger", "hits": 1, "energy": 1, "action": Player.PICK,
		"gives": &"stone", "amount": 1, "becomes": GONE, "after": 0.0,
		"solid": false, "girth": 0.0, "looks": [6], "chips": Puff.NONE},
	BUSH: {"verb": "Recolectar", "hits": 1, "energy": 1, "action": Player.PICK,
		"gives": &"herb", "amount": 1, "becomes": PICKED_BUSH, "after": 0.0,
		"solid": false, "girth": 0.0, "looks": [7], "chips": Puff.NONE},
	PICKED_BUSH: {"verb": "", "hits": 0, "energy": 0, "action": Player.PICK,
		"gives": &"", "amount": 0, "becomes": BUSH, "after": Clock.DAY,
		"solid": false, "girth": 0.0, "looks": [8], "chips": Puff.NONE},
	STUMP: {"verb": "Arrancar", "hits": 1, "energy": 1, "action": Player.PICK,
		"gives": &"wood", "amount": 1, "becomes": GONE, "after": 0.0,
		"solid": false, "girth": 0.0, "looks": [3, 9, 10], "chips": Puff.NONE},
}
```
<!-- /código -->

## Los sonidos

Crea `scripts/sound.gd`. Es una tabla de clips (`CLIPS`, los `.wav` de
`assets/audio/sfx/`) y un puñado de reproductores. Los clips ya se recortaron y
normalizaron todos al mismo pico al importarlos, así que lo único que decide el
juego es **cuánto suena cada uno al lado de los demás**: la columna `db`. Los
pasos van trece decibelios por debajo del hacha a propósito: suenan dos veces por
segundo durante toda la partida, y lo que se oye siempre tiene que quedar debajo
de lo que se oye de vez en cuando.

Hay `VOICES` reproductores en anillo en vez de uno porque los sonidos se
solapan (un paso debajo de un hachazo) y uno solo cortaría el anterior. Y los
pasos varían un poco el tono cada vez (`WANDER`): el mismo clip dos veces por
segundo durante una hora deja de ser un sonido y se convierte en un metrónomo.

<!-- código: scripts/sound.gd -->
**`scripts/sound.gd`**

```gdscript
class_name Sound
extends Node

## The sound effects: a table of clips and a handful of players to put them on.
##
## Small because the work was done at import. `import_audio.py` trimmed the
## padding off, cut the footsteps down to one footstep and normalised every clip
## to the same peak, so what is left here is the one thing that is a *game*
## decision rather than a file property: **how loud each sound is next to the
## others**. That is the `db` column, and it is the whole reason the clips were
## normalised rather than left as they arrived - with every file at the same peak,
## this column is the only thing deciding the balance, and there is one place to
## change it.
##
## `VOICES` players in a ring, rather than one. Sounds overlap constantly - a
## footstep under an axe under the fire catching - and a single player would cut
## whatever was already going every time. Eight is more than ever happens at once
## and costs nothing when they are idle.

## Every sound the game makes, and how loud it is relative to the others.
##
## Two footsteps at -18 and an axe at -5 is a thirteen decibel gap on purpose: a
## step happens twice a second for the whole game and a tree falls now and then,
## and the thing you hear constantly has to sit under the thing you hear rarely or
## it is all you hear.
##
## `pensar` sits *under* the footsteps, at -21, and it is the only sound here that
## is not a thing happening in the world. Everything else is a hand hitting
## something; that one is the game speaking. It began at -13, next to the axe,
## which made having an idea about as loud as felling a tree - and unlike the axe
## it arrives with no warning, which is what made it startling rather than loud.
## A sound the interface makes has to be quieter than the world it interrupts.
const CLIPS := {
	&"talar": {"clip": preload("res://assets/audio/sfx/talar.wav"), "db": -5.0},
	&"picar": {"clip": preload("res://assets/audio/sfx/picar.wav"), "db": -6.0},
	&"golpe": {"clip": preload("res://assets/audio/sfx/golpe.wav"), "db": -8.0},
	&"recoger": {"clip": preload("res://assets/audio/sfx/recoger.wav"), "db": -9.0},
	&"sembrar": {"clip": preload("res://assets/audio/sfx/sembrar.wav"), "db": -9.0},
	&"lanzar": {"clip": preload("res://assets/audio/sfx/lanzar.wav"), "db": -8.0},
	&"pica": {"clip": preload("res://assets/audio/sfx/pica.wav"), "db": -6.0},
	&"hoguera": {"clip": preload("res://assets/audio/sfx/hoguera.wav"), "db": -6.0},
	&"craftear": {"clip": preload("res://assets/audio/sfx/craftear.wav"), "db": -7.0},
	&"construir": {"clip": preload("res://assets/audio/sfx/construir.wav"), "db": -6.0},
	&"negar": {"clip": preload("res://assets/audio/sfx/negar.wav"), "db": -10.0},
	&"pensar": {"clip": preload("res://assets/audio/sfx/pensar.wav"), "db": -21.0},
	&"paso_hierba": {"clip": preload("res://assets/audio/sfx/paso_hierba.wav"),
		"db": -18.0},
	&"paso_arena": {"clip": preload("res://assets/audio/sfx/paso_arena.wav"),
		"db": -18.0},
	&"paso_piedra": {"clip": preload("res://assets/audio/sfx/paso_piedra.wav"),
		"db": -17.0},
}

const VOICES := 8

## How much a clip's pitch is allowed to wander, up or down.
##
## Only the footsteps use it, and it is the difference between a game that has
## footsteps and a game that has a *tick*. The same twenty pixels of waveform
## played twice a second for an hour stops being a sound and becomes a metronome;
## six percent either way is not enough to hear as a change of pitch and is enough
## to stop the brain locking onto it.
const WANDER = 0.06

## Which clips get that treatment: the ones you hear hundreds of times.
const WANDERING = [&"paso_hierba", &"paso_arena", &"paso_piedra"]

var _voices: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	# Crafting something in the workshop makes a noise, and the workshop pauses
	# the tree.
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		voice.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(voice)
		_voices.append(voice)


## Makes a noise. Unknown names are ignored rather than an error, so a sound that
## has not been generated yet is silence instead of a crash - which is what lets
## the table be filled in one clip at a time.
func play(name: StringName) -> void:
	if not CLIPS.has(name):
		return
	var voice := _voices[_next]
	_next = (_next + 1) % VOICES
	voice.stream = CLIPS[name]["clip"]
	voice.volume_db = CLIPS[name]["db"]
	voice.pitch_scale = 1.0
	if name in WANDERING:
		voice.pitch_scale = randf_range(1.0 - WANDER, 1.0 + WANDER)
	voice.play()
```
<!-- /código -->

En `scenes/main.tscn`, añade como primer hijo de `Main` un nodo **`Node`** llamado
**`Sound`** y ponle el script `scripts/sound.gd`:

<!-- código: scenes/main.tscn -->
**`scenes/main.tscn`**

```ini
[gd_scene format=3 uid="uid://cunr3b5g8jare"]

[ext_resource type="Script" uid="uid://hexjxobnbboy" path="res://scripts/main.gd" id="1_main"]
[ext_resource type="PackedScene" path="res://scenes/player.tscn" id="3_player"]
[ext_resource type="PackedScene" path="res://scenes/hud.tscn" id="5_hud"]
[ext_resource type="Script" uid="uid://bg6t0pes637td" path="res://scripts/clock.gd" id="6_clock"]
[ext_resource type="Script" path="res://scripts/ground.gd" id="9_ground"]
[ext_resource type="Script" path="res://scripts/sound.gd" id="13_sound"]

[node name="Main" type="Node2D" unique_id=2028791780]
script = ExtResource("1_main")

[node name="Sound" type="Node" parent="."]
script = ExtResource("13_sound")

[node name="Clock" type="CanvasModulate" parent="." unique_id=1399128379]
script = ExtResource("6_clock")

[node name="Ground" type="Node2D" parent="." unique_id=530614623]
script = ExtResource("9_ground")

[node name="Walls" type="StaticBody2D" parent="."]

[node name="Entities" type="Node2D" parent="." unique_id=1318997843]
y_sort_enabled = true

[node name="Player" parent="Entities" unique_id=1660768600 instance=ExtResource("3_player")]

[node name="HUD" parent="." unique_id=918535596 instance=ExtResource("5_hud")]
```
<!-- /código -->

El HUD recibe el sonido de `main.gd` en vez de buscarlo por el árbol: un nodo que
rebusca en su padre a un primo es justo el acoplamiento que este proyecto evita.
Lo usará para el sonido de negarse; el comentario habla de cuatro funciones
`deny_` que irán llegando en las próximas lecciones.

<!-- código: scripts/hud.gd -->
**`scripts/hud.gd`** (cambios)

```gdscript
## Handed over by `main.gd` rather than looked up. The HUD is a sibling of the
## sound player, and a node that goes hunting through its parent for a cousin is
## the coupling this codebase spends its time avoiding - but every refusal in the
## game already passes through the four `deny_` functions below, so this is the
## one place the refusal noise belongs.
var _sound: Sound = null

func use_sound(sound: Sound) -> void:
	_sound = sound


func show_phase(phase: int) -> void:
	...
```
<!-- /código -->

## Lo que el mundo recuerda

Hasta ahora el `Streamer` traía los objetos y se olvidaba de ellos. Ahora
`main.gd` necesita escucharlos, así que el `Streamer` llama a `wire` con cada
objeto que trae. `retrunk` quita o pone el tronco que bloquea una casilla sin
reconstruir todas las paredes, y `forget` olvida un objeto que ya no existe.

<!-- código: scripts/streamer.gd -->
**`scripts/streamer.gd`** (cambios)

```gdscript
var untouched: Callable
## Called with each prop brought in and its cell, to listen to it.
var wire: Callable


func stream(live: Rect2i) -> void:
	...


## A felled tree's trunk out of the way, or a grown one back in it, without
## rebuilding the walls of the whole square round it.
func retrunk(cell: Vector2i) -> void:
	if trunks.has(cell):
		trunks[cell].queue_free()
		trunks.erase(cell)
	if props.has(cell):
		_add_trunk(cell)


## A prop that has gone from its cell for good: picked up, or burnt to nothing.
func forget(cell: Vector2i) -> void:
	props.erase(cell)


func _add_prop(cell: Vector2i, kind: int) -> void:
	var prop: Harvestable = PropScene.instantiate()
	prop.kind = kind
	prop.look = World.roll(cell, 6151)
	prop.position = Grid.cell_to_world(cell) + World.prop_offset(cell)
	wire.call(prop, cell)
	entities.add_child(prop)
	props[cell] = prop
```
<!-- /código -->

## main.gd

`scripts/main.gd` también va entero. Lo nuevo:

**`_worked`** es lo que has cambiado del mapa: casilla → lo que hay ahora. `World`
sabe qué *debería* haber en cada casilla, pero no qué le has hecho tú; sin esto,
talar un árbol, alejarte y volver te lo devolvería en pie. Tiene una entrada por
casilla que has tocado, no una por casilla del mundo. `_prop_kind` es la pregunta
completa, «lo que hiciste, o si no lo que el mundo puso», y es la que el
`Streamer` usa ahora como `kind_at`. Por eso también `untouched` deja de ser
siempre cierto: un conejo no vive donde talaste.

**`_wire_prop`** escucha cada objeto que trae el `Streamer`. Con `became`
apunta en `_worked` en qué se ha convertido la casilla y, si eso bloqueaba el paso
y ahora no (un árbol que es ya tocón), llama a `retrunk` para quitar la pared en
el acto; si no, empujarías el fantasma de un árbol talado hasta cruzar el
siguiente trozo. Con `emptied` apunta que la casilla está vacía.

**`_regrows`** es la otra mitad del mismo dato: hasta cuándo. Un matorral pelado
(`PICKED_BUSH`) tiene `after` de un día; al pelarlo se apunta cuándo vuelve a
crecer, y `_regrow`, en cada cambio de momento del día, hace crecer lo que ya ha
esperado bastante: a través del objeto si está en el cuadrado vivo, para que lo
veas cambiar, o directamente en `_worked` si no.

**`_target(cell)`** es la casilla a la que apunta la tecla de acción. Primero la
que pisas; si en ella no hay nada que trabajar, el objeto trabajable más cercano
del anillo de vecinas que esté a menos de `REACH` píxeles y no a tu espalda
(`Player.AHEAD`), contando lo que tienes delante como más cerca. Antes era sólo
la casilla de enfrente, y quedarte medio paso torcido convertía la tecla en una
tecla que no hacía nada.

**`_aim`** ilumina eso mismo, con el pulso cálido de `highlight`, y nada cuando no
hay nada. Usa el mismo `_target` que la tecla (`_intent`): si los dos no
coincidieran, el brillo mentiría sobre lo que hace la tecla. `_process` la llama
cada fotograma. Y girar sobre el sitio cuenta como llegar a una casilla nueva
(`_look`), porque pegado a un árbol tu casilla no cambia nunca; de momento sólo
decide cuándo sigue el resto de `_process`, pero lo que reaccione a dónde llegas
(los pensamientos, en la lección 14) lo necesitará.

**`_on_gather_requested`** es la tecla de acción, y no decide nada: le pregunta a
**`_intent`** qué haría la tecla ahora mismo y lo hace. `_intent` contesta con un
par, `[palabra, Callable]` —«Talar» y la función que tala—, o con nada. De
momento sólo tiene una respuesta, el objeto al que apunta `_target`, con la
palabra de su columna `verb`; las lecciones siguientes le irán poniendo
preguntas delante (una persona, un edificio, un fuego apagado...), por orden de
cuál gana. Separar la pregunta de la respuesta parece de más con una sola, pero
en la lección 30 el botón de acción de la pantalla dirá esa misma palabra, y un
botón que lee la misma respuesta que la tecla no puede mentir sobre lo que hará.

**`_work(at)`** es el trabajo en sí: se gira hacia el objeto si está al lado, pide
la acción de la fila (`act`) y **espera a `action_hit`** para golpear. Después de la espera vuelve a buscar el objeto en vez de fiarse del
de antes, porque un árbol al que no le quedaban golpes se ha liberado mientras
los brazos estaban en el aire. El sonido sale de `ACTION_SOUNDS`, que va por
gesto y no por herramienta: un puñetazo y un hachazo al mismo árbol son dos
ruidos distintos.

**`_on_stepped`** pone sonido a los pasos. El jugador sabe *cuándo* pisa, pero
no sobre qué; `main.gd` sí, y toca la columna `step` de la zona.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`**

```gdscript
extends Node2D

## Owns the world's state: what you carry, what you have made, what you have left
## in you, and everything you have changed about the map.
##
## What it no longer does is *build* the map. The field used to be 40x40 and was
## laid out cell by cell in `_ready()`; the world is now 280x280, which is fifty
## times the ground and about ninety-six thousand nodes if you keep doing that.
## So `World` answers what any cell is without being asked first, `ground.gd`
## draws the few hundred you can see, and this file keeps only two things around
## you: the props you could walk up to and the walls that stop you walking into
## water. Everything outside that square is forgotten, because asking again gives
## the same answer.
##
## The rules are unchanged, and still all here: this is the only place that spends
## energy, spends materials or mutates what you carry. Everything else reports
## upwards by signal. Two helpers it owns do sums and bookkeeping for it and
## nothing else: `Bag` (what you carry, store, have made and sow) and `Village`
## (where people are and how far each teacher's lesson has got). Neither decides
## anything that costs you.

## How much of the world is real at once, in cells to a chunk and chunks each way
## from the one you are standing in. Fifty by fifty cells, against a view of
## thirty by seventeen, so nothing is ever created or destroyed within sight.
##
## Keyed on the chunk rather than the cell on purpose: rebuilding every time you
## cross a cell is four times a second, and there is nothing to do most of those
## times. This way it happens once every ten cells and the work between is none.
const CHUNK := 10
const CHUNKS := 2

## Which noise each gesture makes. A table rather than an `if` on the tool,
## because the sound belongs to the *gesture*: chopping with an axe and hitting a
## trunk with your fists are the same job and two different noises, and it is
## `Player.ACTIONS` that already tells the two apart.
const ACTION_SOUNDS := {
	Player.SWING: &"golpe",
	Player.CHOP: &"talar",
	Player.MINE: &"picar",
	Player.PICK: &"recoger",
	Player.PLANT: &"sembrar",
	Player.TILL: &"sembrar",
}

## How far the action key reaches past the cell under your feet, in pixels from
## them to the middle of the cell; how far round it reaches is `Player.AHEAD`.
## See `_target`.
const REACH := 56.0

## A cell nobody is ever standing in, so that the first comparison against it
## always differs.
const NOWHERE := Vector2i(1 << 30, 1 << 30)

@onready var _ground: Node2D = $Ground
@onready var _entities: Node2D = $Entities
@onready var _player: Player = $Entities/Player
@onready var _walls: StaticBody2D = $Walls
@onready var _hud: CanvasLayer = $HUD
@onready var _clock: Clock = $Clock
@onready var _sound: Sound = $Sound

## What is real round him: props, animals, walls and ripples.
var _streamer := Streamer.new()
## What the world no longer looks like: cell -> the kind that is there now, or
## `Harvestable.GONE` for nothing. The only record of your work on the map, and it
## holds one entry per cell you have actually touched rather than one per cell.
var _worked := {}
## Cell -> the clock time (`Clock.now`) at which what is there grows back: a
## stripped bush, for now. Beside `_worked` rather than in it because it is the
## other half of the same fact - what is there, and until when - and the prop
## cannot keep it, since it is forgotten when you walk away. One entry per bush you
## have actually stripped, so walking it is never a walk over the world.
var _regrows := {}
## The props faded right now because he is behind them. Kept so the ones he steps
## out from behind can be brought back, which nothing else would notice.
var _veiled := {}
var _day := 1

## What is currently lit up, so it can be put back when you step off it.
var _lit: Node2D = null
## Where the streaming last ran, and where the hints last looked. Both start
## nowhere, so that the first frame counts as arriving somewhere.
var _chunk := NOWHERE
var _cell := NOWHERE
## Which way he was looking when the hints last ran.
var _look := Vector2i.ZERO


func _ready() -> void:
	_player.position = Grid.cell_to_world(World.START)
	_player.gather_requested.connect(_on_gather_requested)
	# He knows when a foot lands; this knows what it lands on.
	_player.stepped.connect(_on_stepped)
	_hud.use_sound(_sound)
	_limit_camera()
	# The flowers stand among everything else, sorted by their base; the ground
	# decides which there are, and puts them here.
	var flowers := Node2D.new()
	flowers.name = "Flowers"
	flowers.y_sort_enabled = true
	_entities.add_child(flowers)
	_ground.flowers = flowers
	_stand_in_front()
	_streamer.entities = _entities
	_streamer.player = _player
	_streamer.clock = _clock
	_streamer.walls = _walls
	_streamer.kind_at = _prop_kind
	_streamer.taken = func(_cell: Vector2i) -> bool:
		return false
	_streamer.untouched = func(cell: Vector2i) -> bool:
		return not _worked.has(cell)
	_streamer.wire = _wire_prop
	add_child(_streamer)
	_clock.phase_changed.connect(_hud.show_phase)
	# Every two minutes, and at dawn after a night slept through, which is often
	# enough for something that takes a day.
	_clock.phase_changed.connect(func(_phase: int) -> void: _regrow())
	# Bees are out in the day only. Theirs is a flag rather than a question,
	# because there are as many of them as there are flowers with bees in view.
	_clock.phase_changed.connect(func(phase: int) -> void:
		Bees.out = not Clock.PHASES[phase]["night"])
	_clock.day_changed.connect(_on_day_changed)
	_clock.announce()
	_wake()


## The first morning: he is beside the hearth, looking at it.
func _wake() -> void:
	_player.face(Vector2.RIGHT)


func _process(_delta: float) -> void:
	var cell := _player_cell()
	_aim(cell)
	_see_through(cell)

	# Turning on the spot changes what the key would act on, so it counts as
	# arriving somewhere new - and it has to, because a solid tree is a tree you
	# can only ever face. Pressed up against one, your cell never changes again.
	var look := _player.facing_step()
	if cell == _cell and look == _look:
		return
	_cell = cell
	_look = look
	var chunk := _chunk_of(cell)
	if chunk != _chunk:
		_chunk = chunk
		_stream()


func _limit_camera() -> void:
	# Stop the camera at the scenery's outer edge so the void beyond is never
	# visible, which is what lets the border stay narrow.
	var camera: Camera2D = _player.get_node("Camera2D")
	var margin := World.BORDER * Grid.TILE_SIZE
	var half := Grid.TILE_SIZE * 0.5
	var field := Rect2(Grid.cell_to_world(Vector2i.ZERO) - half,
		Vector2(World.SIZE) * Grid.TILE_SIZE)
	camera.limit_left = int(field.position.x - margin.x)
	camera.limit_top = int(field.position.y - margin.y)
	camera.limit_right = int(field.end.x + margin.x)
	camera.limit_bottom = int(field.end.y + margin.y)


## Lights up whatever the action key would act on, and nothing at all when the
## answer is nothing.
##
## The order is the same order `_on_gather_requested` resolves in, and that is not
## a coincidence: if the two disagreed, the highlight would be lying about what the
## key does.
##
## `_lit` is remembered because something that was brightened has to be put back,
## and the thing that brightened it is the only one who knows.
##
## There used to be a box round the cell under your feet as well, kept for the one
## case where the cell *was* the target: bare ground about to be sown. It is gone.
## The box was on screen the whole time you were walking, which made it furniture
## rather than information - and what it said, you already knew, because it was
## drawn around your own feet. Silence when there is nothing to act on is the
## louder signal.
func _aim(cell: Vector2i) -> void:
	var aim: Node2D = null
	var prop: Harvestable = _streamer.props.get(_target(cell))
	if prop and prop.workable():
		aim = prop

	if aim == _lit:
		return
	if _lit and is_instance_valid(_lit):
		_lit.highlight(false)
	_lit = aim
	if _lit:
		_lit.highlight(true)


## Fades whatever is drawn over him, and brings back what no longer is.
##
## Only what stands in front - a bigger `y` than his, which is exactly what the Y
## sort draws on top - and only where its paint lands on him: his feet, his middle
## or his head. The cells looked at are the ones a tree three cells tall planted
## below him could reach up from, so it is a dozen lookups a frame, never a sweep.
func _see_through(cell: Vector2i) -> void:
	var body := _player.global_position
	var points := [body + Vector2(0, -4), body + Vector2(0, -20), body + Vector2(0, -36)]
	var veiled := {}
	for dy in range(0, 3):
		for dx in range(-1, 2):
			var prop: Harvestable = _streamer.props.get(cell + Vector2i(dx, dy))
			if not prop or prop.global_position.y <= body.y:
				continue
			for point: Vector2 in points:
				if prop.covers(point):
					veiled[prop] = true
					break
	# Untyped: a prop that was streamed out while faded is a freed object here,
	# and a typed loop variable refuses to hold one.
	for prop in _veiled:
		if is_instance_valid(prop) and not veiled.has(prop):
			prop.veil(false)
	for prop: Harvestable in veiled:
		prop.veil(true)
	_veiled = veiled


## The cell the action key acts on.
##
## Underfoot first: you are standing on it, so there is nothing to be ambiguous
## about. Failing that, the nearest workable prop round you that you are more or
## less facing - not only the one square ahead. It used to be exactly that
## square, which meant standing *on* a pebble to pick it up and squarely in front
## of a tree to fell it, and a step that left you half a cell off was a key that
## did nothing. Now it is within `REACH` pixels of your feet and not behind you
## (`Player.AHEAD`), nearest first, with what is in front of you counting as nearer.
func _target(cell: Vector2i) -> Vector2i:
	var here: Harvestable = _streamer.props.get(cell)
	if here and here.workable():
		return cell
	var facing := _player.facing()
	var best := cell
	var nearest := INF
	for step: Vector2i in World.RING:
		var prop: Harvestable = _streamer.props.get(cell + step)
		if not prop or not prop.workable():
			continue
		var off := Grid.cell_to_world(cell + step) - _player.position
		var ahead := off.normalized().dot(facing)
		if off.length() > REACH or ahead < Player.AHEAD:
			continue
		var score := off.length() * (1.5 - ahead * 0.5)
		if score < nearest:
			nearest = score
			best = cell + step
	return best


func _on_stepped() -> void:
	_sound.play(World.ZONES[World.zone_at(_player_cell())]["step"])


func _chunk_of(cell: Vector2i) -> Vector2i:
	return Vector2i(floori(float(cell.x) / CHUNK), floori(float(cell.y) / CHUNK))


## Brings the square of world around you into being, and lets the rest go: the
## props you could reach, the animals among them, the walls that make water
## water, the ripples that say where the fish are (`Streamer`). None of them is
## saved, because `World` can always say what belongs there and `_worked` says
## what you did to it.
func _stream() -> void:
	var live := _live()
	_streamer.stream(live)


## The square of the world that is real right now.
func _live() -> Rect2i:
	var span := (CHUNKS * 2 + 1) * CHUNK
	return Rect2i((_chunk - Vector2i.ONE * CHUNKS) * CHUNK, Vector2i(span, span))


# --------------------------------------------------------------------------
# The world round him
# --------------------------------------------------------------------------

## Listens to a prop the streamer has brought in.
func _wire_prop(prop: Harvestable, cell: Vector2i) -> void:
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
		_streamer.forget(cell))


## Grows back whatever has waited long enough. Through the prop when it is
## standing near you, so it is seen to change and `became` writes it down; straight
## into `_worked` when it is not, and the stream finds it grown when you return.
func _regrow() -> void:
	var now := _clock.now()
	for cell: Vector2i in _regrows.keys():
		if _regrows[cell] > now:
			continue
		_regrows.erase(cell)
		var prop: Harvestable = _streamer.props.get(cell)
		if prop:
			prop.grow_back()
		else:
			_worked[cell] = Harvestable.KINDS[_worked[cell]]["becomes"]


## Puts the player last among the entities, which is the tie-break the Y sort uses
## when two things share a row.
##
## It matters because working something can mean standing *in* it - a crop, a
## bush, a fire - and both sprites then sit on the same `y`, where whoever was
## added last wins: a swing would happen behind a bush planted after you. Being last is the one place where "you are in front" is the right answer,
## and it costs nothing: anything genuinely below you still has the greater `y` and
## still draws in front.
func _stand_in_front() -> void:
	_entities.move_child(_player, -1)


func _player_cell() -> Vector2i:
	return Grid.world_to_cell(_player.position)


## What stands on a cell now: what you made of it, or what the world grew there.
## Asked as a question first rather than `_worked.get(cell, World.prop_at(cell))`,
## which works out the world's answer even when it is not wanted - and this is
## asked from inside every villager's path search.
func _prop_kind(cell: Vector2i) -> int:
	if _worked.has(cell):
		return _worked[cell]
	return World.prop_at(cell)


# --------------------------------------------------------------------------
# Working the land
# --------------------------------------------------------------------------

func _on_gather_requested() -> void:
	var intent := _intent()
	if not intent.is_empty():
		intent[1].call()


## What the action key would do right now, and the word for it: `[verb,
## Callable]`, or empty for nothing. The one place that decides, read by the key
## (`_on_gather_requested`) and by the button that names it (`_name_action`), so
## the word on the button is never a guess at what the key will do - it is the
## same answer, asked twice. The questions are asked in the order things win:
## whoever is in front of you before anything on the ground, because you would
## not pick a pebble up while somebody is talking to you.
func _intent() -> Array:
	var cell := _player_cell()
	var at := _target(cell)
	var prop: Harvestable = _streamer.props.get(at)
	if prop and prop.workable():
		return [Harvestable.KINDS[prop.kind]["verb"], _work.bind(at)]
	return []


## Works the prop at `at`: a blow, a pull, a stoop, whatever it takes.
func _work(at: Vector2i) -> void:
	var prop: Harvestable = _streamer.props.get(at)
	# Asked before paying: a stripped bush must not cost anything to poke at.
	if not prop or not prop.workable():
		return
	# Something beside you rather than under you: turn to it, so the blow lands
	# where he is looking.
	if at != _player_cell():
		_player.face(Grid.cell_to_world(at) - _player.position)
	var recipe: Dictionary = Harvestable.KINDS[prop.kind]
	var action: int = recipe["action"]
	if not _player.act(action):
		return

	# Wait for the hands to actually arrive. `act` refused a second action, so
	# exactly one `action_hit` is coming and this cannot be left waiting.
	await _player.action_hit

	# Look the prop up again rather than trusting the one from before the wait:
	# a tree that ran out of hits freed itself while the arms were in the air.
	var still: Harvestable = _streamer.props.get(at)
	if still:
		still.hit()
	# Whatever the swing was, the noise it makes is the gesture's rather than the
	# tool's - the axe and the bare fists both hit a tree, and they hit it
	# differently.
	_sound.play(ACTION_SOUNDS.get(action, &"golpe"))


# --------------------------------------------------------------------------
# What you carry and what you have made
# --------------------------------------------------------------------------

## A new day only turns the counter: energy comes back from sleeping, and where
## you sleep decides how much, because time passing is not rest.
func _on_day_changed(day: int) -> void:
	_day = day
	_hud.show_day(day)
```
<!-- /código -->

## Pruébalo

Pulsa **F5** y acércate a un árbol: se ilumina con un pulso. Pulsa **E** tres
veces: tres puñetazos, astillas en cada uno, y al tercero el árbol cae y deja su
tocón, que ya no te corta el paso. Pulsa **E** otra vez junto al tocón y lo
recoges. Haz lo mismo con una roca (cuatro golpes) y con un matorral, que se
queda pelado. Aporrear la tecla no acelera nada.

Aléjate, vuelve, y todo sigue como lo dejaste. Espera un día de juego y el
matorral vuelve a crecer. Escucha los pasos al pasar de la hierba a
la arena del vado, o a la piedra de la cantera.
