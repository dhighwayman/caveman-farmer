# 18. Las herramientas en las manos

Llevas tres lecciones con un hacha que no se ve. Funciona —un árbol cuesta 2 de
energía en vez de 4— pero el cavernícola talla el tronco a puñetazos igual que
antes, y la única señal de que llevas algo es una casilla resaltada en la barra
rápida. Un descuento no es una herramienta.

Esta lección es la única de todo el curso que **necesita arte nuevo**: tres filas
más de animación, una por herramienta que hace algo. Está todo en el apéndice, con
el prompt entero y el modelo con el que salió.

## Dos hojas, no seis filas

La reacción natural es ampliar `player_act.png` de tres filas a seis. No sale bien,
y la razón no es de diseño sino del generador: devuelve lienzos de unos 1024x1024,
y ahí caben doce fotogramas con el personaje dibujado a 260 píxeles de alto. Con
veinticuatro se queda en 130, que es la mitad de detalle justo antes de reducirlo
a 34 píxeles. Dos encargos de doce salen mejor que uno de veinticuatro.

Así que el arte nuevo es un fichero aparte:

```
python3 tools/import_art.py tools art_src/acciones_herramienta.png 38
```

Si no quieres generar nada, copia `assets/player_tool.png` del juego terminado
igual que copiaste el resto en la lección 0, y sáltate el apartado siguiente.

Ese `38` es el único número que hay que afinar. `frame_h` es la altura del
fotograma **más alto** de la hoja, y el más alto aquí es el del hacha en lo más
alto del gesto. El personaje llegó dibujado más grande que en la primera hoja
—318 píxeles de estirada frente a 259—, así que el 36 de `actions` lo habría dejado
un 6% más bajo que el de andar. Con 38 su altura de pie sale 34, exactamente la del
ciclo de andar.

Es un ajuste que se hace mirando dos números, no a ojo:

```
frame cell = 40x42, 4 columns, 3 rows -> offset = (0, -21), 17 colours
```

**Fíjate en la celda: 40x42, no 34x40.** Las dos hojas no coinciden, y eso decide
lo siguiente.

## Un `Sprite2D` por hoja

En `scenes/player.tscn`, junto a `Walk` y `Act`, añade un tercer `Sprite2D`
llamado `ActTool`:

| Propiedad | Valor |
| --- | --- |
| Texture | `assets/player_tool.png` |
| Hframes | 4 |
| Vframes | 3 |
| Offset | `(0, -21)` |
| Visible | desactivado |

Es la misma decisión de la lección 13, por la misma razón y por tercera vez: **un
`Sprite2D` por hoja**. Cada hoja sale del importador con su celda y su `offset`,
aquí 40x42 contra los 34x40 de la de acciones, y un sprite que cambiara de textura
tendría que cambiar de offset en el mismo instante. Un píxel de desajuste ahí es un
cavernícola que pega un salto al empezar a talar.

Con un nodo por hoja, el offset va puesto en la escena y no hay nada que recordar.
Y los tres dicen lo mismo: `-18` con celda de 36, `-20` con celda de 40, `-21` con
celda de 42. En los tres casos los pies caen en `y = 0`.

## Seis acciones, una tabla

En `player.gd`, las tres acciones pasan a seis y dejan de ser «la fila número
tal»:

```gdscript
const SWING := 0
const PICK := 1
const PLANT := 2
const CHOP := 3
const MINE := 4
const CAST := 5

const ACTIONS := {
	SWING: {"tool": false, "row": 0},
	PICK: {"tool": false, "row": 1},
	PLANT: {"tool": false, "row": 2},
	CHOP: {"tool": true, "row": 0},
	MINE: {"tool": true, "row": 1},
	CAST: {"tool": true, "row": 2},
}
```

Hasta ahora el número de la acción **era** su fila, y por eso no hacía falta tabla.
Con dos hojas eso se acaba: `CHOP` es 3 y vive en la fila 0 de la otra hoja. En
cuanto un número deja de valer para dos cosas, se escribe la correspondencia — que
es el mismo criterio por el que `Harvestable.KINDS` existe.

Y `act` elige hoja antes de elegir fotograma:

```gdscript
	_walk.visible = false
	_sheet = _act_tool if ACTIONS[action]["tool"] else _act
	_sheet.visible = true
	_sheet.frame = ACTIONS[action]["row"] * ACTION_FRAMES
```

`_sheet` es «la hoja que está sonando». Guardarla ahorra volver a preguntar en cada
fotograma y, sobre todo, garantiza que la que se apaga al terminar es la misma que
se encendió.

`IMPACT` sigue valiendo 2 para las seis filas. No es suerte: las seis se
encargaron describiendo el fotograma 3 como el que llega. En la fila de la caña,
«llegar» es el momento en que sale el sedal.

## Qué animación toca: una columna más en `Toolkit`

Aquí está la decisión de la lección. La animación **no** la elige el prop ni el
jugador: la elige la herramienta, y por eso va en la tabla de herramientas.

```gdscript
	AXE: {"name": "Hacha", "costs": {&"wood": 1, &"stone": 2},
		"uses": 30, "helps": Harvestable.TREE, "acts": Player.CHOP},
```

Léelo entero y verás la frase completa: el hacha cuesta 1 madera y 2 piedra, dura
30 trabajos, **sirve para los árboles** y **se usa así**. El hacha sigue sin saber
talar. Sabe que un `TREE` le cuesta la mitad y que el gesto es ese.

La hoguera lleva `Player.NONE`, igual que lleva `Harvestable.GONE` en `helps`: la
misma pareja de «no encaja con nada» que hace que una herramienta sin oficio no
necesite ningún caso especial en ningún sitio.

Y en `main.gd`, dos líneas donde antes había una:

```gdscript
	var helping := _helping_tool(prop.kind)
	var cost: int = recipe["energy"]
	var action: int = recipe["action"]
	if helping != Toolkit.NONE:
		cost = maxi(1, roundi(cost * Toolkit.DISCOUNT))
		action = Toolkit.KINDS[helping]["acts"]
```

**El descuento y la animación se deciden juntos**, y eso no es casualidad: son la
misma pregunta. `_helping_tool` ya devolvía `NONE` con las manos vacías, con la
herramienta equivocada o con una rota, así que las tres cosas siguen dando el gesto
a puño limpio sin un solo `if` nuevo. Talar con el pico en la mano se ve exactamente
como talar sin nada, que es lo que es.

Pescar hace lo mismo, sin ternario porque ahí solo hay una herramienta posible:

```gdscript
	if not _has_energy(CAST_ENERGY) or not _player.act(Toolkit.KINDS[Toolkit.ROD]["acts"]):
```

Antes decía `Player.PICK`: lanzabas la caña con la animación de recoger un tronco
del suelo.

## El fallo que solo se ve con un hacha en la mano

Con la animación puesta, la primera prueba fue decepcionante: se veía la cabeza del
hacha asomando por un lado del tronco **y nada más**. El cavernícola talaba detrás
del árbol.

No lo había roto esta lección. La casilla activa es la que pisas, así que para
talar tienes que estar *dentro* del árbol, y entonces los dos sprites comparten
`y`. El `y_sort` ordena por `y`, y cuando hay empate decide **el orden de los
hijos**: los props se añaden después que el jugador, así que ganaba el árbol. A
puñetazos apenas se notaba; con una herramienta que quieres enseñar, tapa justo lo
que has ido a mirar.

Se arregla poniendo al jugador el último:

```gdscript
func _stand_in_front() -> void:
	_entities.move_child(_player, -1)
```

Lo importante es por qué esto **no** rompe el resto de la profundidad: solo cambia
los empates. Cualquier cosa que esté de verdad por delante tiene la `y` mayor y
sigue dibujándose encima. Y en un empate, «estás delante de lo que estás pisando»
es siempre la respuesta buena.

Hay que llamarlo cada vez que aparece una entidad nueva después del arranque: al
fundar la casa y al plantar. Son las dos únicas, porque props y linde se construyen
en `_ready` antes de la llamada.

## Compruébalo

Pulsa **F5** y entra al campo.

1. Tala un árbol a mano. Es el gesto de siempre, los dos puños arriba, y **se te ve
   entero por delante del tronco**.
2. Craftea un hacha (`I`, y `2` para cogerla) y tala otro. Gesto distinto: baja el
   hacha de arriba abajo y la clava a la altura de la rodilla. Y cuesta la mitad.
3. Con el hacha todavía en la mano, rompe una roca. Vuelve a ser el gesto a puño
   limpio, porque el hacha no sirve ahí — y eso es exactamente lo que se ve.
4. Craftea el pico (`3`) y rompe la roca. Ahora sí: el gesto del pico.
5. Coge la caña (`4`), vete a la orilla, y lanza sobre unas burbujas. Ya no recoge
   nada del suelo: echa la caña y sale el sedal.
6. Planta algo y quédate quieto encima. El brote se dibuja **detrás** de ti.

Si en el paso 3 ves el gesto del hacha, `"acts"` se está leyendo sin comprobar
`helping`.

## Ficheros al terminar

**`scenes/player.tscn`**

```
[gd_scene load_steps=6 format=3]

[ext_resource type="Script" path="res://scripts/player.gd" id="1_player"]
[ext_resource type="Texture2D" path="res://assets/player_walk.png" id="2_player_tex"]
[ext_resource type="Texture2D" path="res://assets/player_act.png" id="3_player_act"]
[ext_resource type="Texture2D" path="res://assets/player_tool.png" id="4_player_tool"]

[sub_resource type="CircleShape2D" id="CircleShape2D_1"]
radius = 4.0

[node name="Player" type="CharacterBody2D"]
y_sort_enabled = true
motion_mode = 1
script = ExtResource("1_player")

[node name="Walk" type="Sprite2D" parent="."]
texture = ExtResource("2_player_tex")
hframes = 8
offset = Vector2(0, -18)

[node name="Act" type="Sprite2D" parent="."]
visible = false
texture = ExtResource("3_player_act")
hframes = 4
vframes = 3
offset = Vector2(0, -20)

[node name="ActTool" type="Sprite2D" parent="."]
visible = false
texture = ExtResource("4_player_tool")
hframes = 4
vframes = 3
offset = Vector2(0, -21)

[node name="CollisionShape2D" type="CollisionShape2D" parent="."]
shape = SubResource("CircleShape2D_1")

[node name="Camera2D" type="Camera2D" parent="."]
zoom = Vector2(1, 1)
position_smoothing_enabled = true
position_smoothing_speed = 8.0
```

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
## What is left of that pace once you are worn out.
@export var tired_pace := 0.6
## Walk cycle frames per second.
@export var walk_fps := 12.0
## Action frames per second. Four frames at 10 makes an action last 0.4 s.
@export var act_fps := 10.0

## The six actions: three bare-handed and three with a tool in his hands.
const SWING := 0
const PICK := 1
const PLANT := 2
const CHOP := 3
const MINE := 4
const CAST := 5

## Which sheet each action is drawn from and which row of it.
##
## Two files rather than six rows of one, because the generator's canvas is what
## caps how tall the character can be drawn: twelve frames of him fit on one, and
## twenty-four come back at half the detail. They also came back with different
## cell heights, which is why each sheet is its own sprite with its own offset
## instead of one sprite swapping textures.
const ACTIONS := {
	SWING: {"tool": false, "row": 0},
	PICK: {"tool": false, "row": 1},
	PLANT: {"tool": false, "row": 2},
	CHOP: {"tool": true, "row": 0},
	MINE: {"tool": true, "row": 1},
	CAST: {"tool": true, "row": 2},
}

## Frames per action, and which of them is the one that lands. The same for all
## six, because all six rows were drawn to that description - for the rod, the
## frame that lands is the one where the line goes out.
const ACTION_FRAMES := 4
const IMPACT := 2

## Not doing anything in particular. Also what a tool with no job of its own puts
## in `Toolkit.KINDS[…]["acts"]`.
const NONE := -1

## Set from `main.gd` when the energy bar goes red. All it does here is slow you
## down; what you can no longer *do* while tired is priced where the prices are.
var tired := false

@onready var _walk: Sprite2D = $Walk
@onready var _act: Sprite2D = $Act
@onready var _act_tool: Sprite2D = $ActTool

var _walk_time := 0.0
var _action := NONE
var _action_time := 0.0
var _landed := false
## Whichever of the two action sheets the current action is playing on.
var _sheet: Sprite2D = null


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

	if not is_zero_approx(input.x):
		_face(input.x < 0.0)

	if input == Vector2.ZERO:
		_walk_time = 0.0
		_walk.frame = 0
	else:
		# Wind the cycle down with the pace, or a tired caveman would trudge
		# along scrubbing his legs at full speed.
		_walk_time += delta * walk_fps * (pace / speed)
		_walk.frame = int(_walk_time) % _walk.hframes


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
	_sheet = _act_tool if ACTIONS[action]["tool"] else _act
	_sheet.visible = true
	_sheet.frame = ACTIONS[action]["row"] * ACTION_FRAMES
	return true


func _animate_action(delta: float) -> void:
	_action_time += delta * act_fps
	var step := int(_action_time)

	if step >= IMPACT and not _landed:
		_landed = true
		action_hit.emit()

	if step >= ACTION_FRAMES:
		_action = NONE
		_sheet.visible = false
		_walk.visible = true
		_walk.frame = 0
		return

	# Both sheets are four columns by three rows and `frame` counts across then
	# down, so a row starts at its number times four.
	_sheet.frame = ACTIONS[_action]["row"] * ACTION_FRAMES + step


func _face(left: bool) -> void:
	_walk.flip_h = left
	_act.flip_h = left
	_act_tool.flip_h = left


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("plant"):
		plant_requested.emit()
	elif event.is_action_pressed("gather"):
		gather_requested.emit()
```

**`scripts/toolkit.gd`**

```gdscript
class_name Toolkit
extends RefCounted

## The four things you can make, what they cost and how they are drawn.
##
## Same shape as `Harvestable.KINDS`: the tools differ only in what they take out
## of the bag, how many jobs they survive and which job they make cheaper, so one
## table covers all four and there is nothing to keep in sync. A kind's number is
## also its place in the quick bar, which is what makes `1`-`4` work without a
## lookup table of its own.

## No tool: an empty pair of hands.
const NONE := -1

const FIRE := 0
const AXE := 1
const PICK := 2
const ROD := 3

## What the right tool takes off the price of a job. Half, because energy is the
## only real currency in the game: halving it is reason enough to carry an axe,
## and still leaves bare hands as a way to work.
const DISCOUNT := 0.5

## Everything the four differ in. `costs` is what making one takes out of your
## bag, `uses` how many jobs it survives before it breaks, `helps` which
## harvestable it halves the energy of — `Harvestable.GONE` for the two whose job
## is not in the game yet — and `acts` how the caveman moves while using it.
##
## `acts` is the whole reason a tool is visible at all. The axe still does not know
## how to chop: it knows that a `TREE` costs half and that it is swung *like this*,
## and `Player` owns what that looks like. `Player.NONE` is the same "matches
## nothing" value `helps` uses, for the one tool with no job of its own yet.
const KINDS := {
	FIRE: {"name": "Hoguera", "costs": {&"wood": 1, &"herb": 1},
		"uses": 20, "helps": Harvestable.GONE, "acts": Player.NONE},
	AXE: {"name": "Hacha", "costs": {&"wood": 1, &"stone": 2},
		"uses": 30, "helps": Harvestable.TREE, "acts": Player.CHOP},
	PICK: {"name": "Pico", "costs": {&"wood": 1, &"stone": 2},
		"uses": 30, "helps": Harvestable.ORE, "acts": Player.MINE},
	ROD: {"name": "Caña", "costs": {&"wood": 1, &"herb": 1},
		"uses": 25, "helps": Harvestable.GONE, "acts": Player.CAST},
}

## What to call each resource when a recipe is read out.
const RESOURCES := {&"wood": "madera", &"stone": "piedra", &"herb": "hierba"}

## The tones the four are drawn in.
const HANDLE := Color(0.55, 0.38, 0.22)
const HEAD := Color(0.70, 0.70, 0.66)
const FLAME := Color(0.94, 0.52, 0.18)
const EMBER := Color(1.00, 0.84, 0.36)
const CORD := Color(0.86, 0.87, 0.80)


## A bill of materials as one line of text: "1 madera + 2 piedra". Takes the costs
## rather than a kind, because the house's building stages are priced in the same
## materials and there is no reason for them to be read out differently.
static func bill(costs: Dictionary) -> String:
	var parts := PackedStringArray()
	for resource in costs:
		parts.append("%d %s" % [costs[resource], RESOURCES[resource]])
	return " + ".join(parts)


## Whether a bag holds enough. Lives here rather than in each of the places that
## ask, so a greyed-out button and the refusal behind it can never disagree.
static func can_pay(carried: Dictionary, costs: Dictionary) -> bool:
	for resource in costs:
		if carried.get(resource, 0) < costs[resource]:
			return false
	return true


static func cost_text(kind: int) -> String:
	return bill(KINDS[kind]["costs"])


static func affordable(carried: Dictionary, kind: int) -> bool:
	return can_pay(carried, KINDS[kind]["costs"])


## Draws a tool inside `box`, faded by `alpha`.
##
## Drawn rather than a sprite sheet for the same reason the clock dial is: four
## shapes made of lines and triangles cannot fall out of step with `KINDS` the
## way four hand-made images could. Every coordinate is a fraction of the box, so
## the same code draws the icon at whatever size the quick bar and the workshop
## ask for, and `alpha` is what lets an empty slot show a ghost of the tool it is
## waiting for.
static func draw_icon(canvas: CanvasItem, kind: int, box: Rect2,
		alpha := 1.0) -> void:
	match kind:
		FIRE:
			_line(canvas, box, Vector2(0.15, 0.86), Vector2(0.85, 0.70),
				HANDLE, 2.0, alpha)
			_line(canvas, box, Vector2(0.15, 0.70), Vector2(0.85, 0.86),
				HANDLE, 2.0, alpha)
			_poly(canvas, box, [Vector2(0.50, 0.10), Vector2(0.74, 0.44),
				Vector2(0.50, 0.66), Vector2(0.26, 0.44)], FLAME, alpha)
			_poly(canvas, box, [Vector2(0.50, 0.28), Vector2(0.63, 0.46),
				Vector2(0.50, 0.58), Vector2(0.37, 0.46)], EMBER, alpha)
		AXE:
			_line(canvas, box, Vector2(0.24, 0.90), Vector2(0.64, 0.26),
				HANDLE, 2.0, alpha)
			_poly(canvas, box, [Vector2(0.54, 0.34), Vector2(0.68, 0.08),
				Vector2(0.94, 0.22), Vector2(0.82, 0.46)], HEAD, alpha)
		PICK:
			_line(canvas, box, Vector2(0.30, 0.92), Vector2(0.58, 0.24),
				HANDLE, 2.0, alpha)
			# The head as two strokes meeting in the middle rather than a
			# polygon: a pick is a bar bent over the handle, and bending a line
			# is one point.
			_line(canvas, box, Vector2(0.12, 0.36), Vector2(0.56, 0.16),
				HEAD, 3.0, alpha)
			_line(canvas, box, Vector2(0.56, 0.16), Vector2(0.94, 0.34),
				HEAD, 3.0, alpha)
		ROD:
			_line(canvas, box, Vector2(0.14, 0.90), Vector2(0.82, 0.16),
				HANDLE, 2.0, alpha)
			_line(canvas, box, Vector2(0.82, 0.16), Vector2(0.70, 0.60),
				CORD, 1.0, alpha)
			canvas.draw_circle(
				(box.position + Vector2(0.70, 0.68) * box.size).round(),
				2.0, Color(CORD, CORD.a * alpha))


static func _line(canvas: CanvasItem, box: Rect2, from: Vector2, to: Vector2,
		colour: Color, width: float, alpha: float) -> void:
	# Rounded to whole pixels for the same reason the clock's stones are: a line
	# that lands on half a pixel comes out grey and a pixel wider.
	canvas.draw_line((box.position + from * box.size).round(),
		(box.position + to * box.size).round(),
		Color(colour, colour.a * alpha), width)


static func _poly(canvas: CanvasItem, box: Rect2, points: Array,
		colour: Color, alpha: float) -> void:
	var scaled := PackedVector2Array()
	for point in points:
		scaled.append((box.position + point * box.size).round())
	canvas.draw_colored_polygon(scaled, Color(colour, colour.a * alpha))
```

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
	_stand_in_front()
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
	_stand_in_front()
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
	# goes, so one refusal covers both. The right tool also changes how he goes
	# about it, so what you are holding is finally something you can see rather
	# than a number you have to remember.
	var helping := _helping_tool(prop.kind)
	var cost: int = recipe["energy"]
	var action: int = recipe["action"]
	if helping != Toolkit.NONE:
		cost = maxi(1, roundi(cost * Toolkit.DISCOUNT))
		action = Toolkit.KINDS[helping]["acts"]
	if not _has_energy(cost) or not _player.act(action):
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
	if not _has_energy(CAST_ENERGY) or not _player.act(Toolkit.KINDS[Toolkit.ROD]["acts"]):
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
	_stand_in_front()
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

## Y ahora qué

Las cuatro casillas de la barra rápida ya no son lo mismo: tres tienen gesto propio
y la cuarta, la hoguera, sigue siendo la única que no hace nada. Ahora se le nota
más, porque es la única que se coge y no cambia nada de lo que ves.

- **Cocinar.** Pescado + hoguera. Le falta gesto, y sería el primero que no va
  contra una casilla sino contra un objeto que llevas encima.
- **Que el desgaste se vea.** Una herramienta a punto de romperse se dibuja igual
  que una nueva. El número de usos ya está en `_tools`; lo que falta es decidir si
  eso se cuenta en la barra rápida o en cómo la sostiene.
- **Sonido.** Es lo único que le queda al golpe. `IMPACT` ya marca el fotograma
  exacto, así que hay un sitio evidente donde ponerlo y una sola línea que tocar.
