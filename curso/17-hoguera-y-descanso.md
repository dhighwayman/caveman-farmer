# 17. La hoguera, el descanso y la espera

Dormir era gratis. Pulsabas `R` en cualquier parte, la pantalla parpadeaba y
amanecías. Esta lección le pone un precio y un sitio:

- Una **hoguera** que se fabrica en el taller, se lleva en la mano y se deja
  encendida en el suelo con `E`.
- **Sin hoguera al lado no se duerme.** Con hoguera recuperas el 60%; con hoguera
  **y un techo** encima, el día entero.
- Y las dos acciones que eran un golpe y no lo son: **sentarse a dormir** y
  **esperar a que pique**. Cuatro fotogramas a diez por segundo están bien para un
  hachazo; para el sueño y para la espera hacen falta otra velocidad y otra hoja.

## Por qué la hoguera

El refugio de la lección 13 daba dos cosas a la vez: un techo y la única manera de
dormir bien. Con un mundo cincuenta veces más grande eso se rompe: la cantera está
a cuatro minutos de andar de tu casa, y si dormir solo se puede hacer en casa,
media mañana se va en el camino de vuelta.

La hoguera parte eso en dos. **Dormir** necesita fuego, que es barato y se lleva
puesto, así que puedes acampar en la ciénaga. **Dormir bien** necesita un techo
sobre el fuego, que sigue estando en un solo sitio. La casa no pierde su razón de
ser: pasa de ser un requisito a ser una mejora, y de paso el mundo grande se puede
recorrer.

## Se pone con la tecla que ya había

La hoguera ya era una fila en `Toolkit.KINDS` desde la lección 12, con el hueco
`1` de la barra rápida y un icono, y sin nada que hacer. Ahora hace esto:

```gdscript
	FIRE: {"name": "Hoguera", "costs": {&"wood": 3, &"herb": 1},
		"uses": 1, "helps": Harvestable.GONE, "acts": Player.PLANT,
		"icon": preload("res://assets/ui/icon_fire.png")},
```

Tres columnas dicen todo lo que hace falta. `uses` vale **1**, porque su único
«trabajo» es que la dejes en el suelo: al hacerlo se gasta y desaparece de tus
manos. Y `acts` es `Player.PLANT`, la misma cuclilla con la que hundes una
semilla, porque es exactamente el gesto.

Y no lleva tecla nueva. Con la hoguera en la mano, `E` la planta:

```gdscript
	if not prop or not prop.workable():
		if _held == Toolkit.FIRE:
			_light_fire(cell)
		elif _held == Toolkit.ROD and _water_near(cell):
			_cast(cell)
		return
```

Es el mismo truco que ya hacía la caña en la lección 14: **lo que llevas en las
manos decide lo que significa esa tecla**. Por eso ni pescar ni encender fuego han
necesitado una tecla propia, y la tabla de teclas del menú puede listar `E` tres
veces sin mentir.

## La hoguera, dibujada

Crea `scripts/campfire.gd`. Dibujada, y por la misma razón que los círculos de los
peces: **un fuego no es una forma, es un movimiento**. Un sprite de cuatro
fotogramas de llama hace un bucle, y un bucle cuyo periodo se ve deja de parecer
fuego. Tres lenguas, cada una respirando a un ritmo distinto, no se vuelven a
juntar nunca:

```gdscript
const BEAT := [3.1, 4.3, 5.7]
```

Lo que **sí** son formas son las piedras del hogar y los dos leños cruzados, y van
dibujadas como formas. Son lo que dice *dónde está* el fuego cuando las llamas
están bajas. El orden importa: el resplandor primero (debajo de todo, para que las
llamas se asienten en él), luego los leños, las brasas, las lenguas y **al final
las piedras**, que tapan la base de las llamas y es lo que hace que el fuego se lea
como ardiendo *dentro* del corro y no encima.

Un detalle de motor: `process_mode = Node.PROCESS_MODE_ALWAYS`. El taller pausa el
árbol, y un fuego congelado detrás de un menú parece un error.

### Tres cosas que hubo que desaprender

La primera hoguera parecía un broche prendido en la hierba, y las tres razones
sirven para cualquier cosa que dibujes en este juego.

**Un disco de alfa constante tiene borde.** El resplandor era un `draw_circle` con
un 13% de opacidad, y sobre hierba plana se le veía el canto: un círculo amarillo
recortado. Ahora son seis círculos concéntricos cuya opacidad cae al cuadrado
hacia fuera, y así no hay ningún borde que ver. A esa opacidad el bandeado no se
nota y cuesta lo mismo.

**Seis piedras iguales en una elipse perfecta son un collar.** Un hombre no coloca
piedras cada 72 grados ni las elige todas del mismo tamaño. Son una tabla corta de
piedras deliberadamente desiguales, cada una con una línea clara arriba y una
oscura abajo — que es todo lo que hace falta para redondear un rectángulo de cuatro
píxeles.

**Y las de detrás iban dibujadas encima del fuego.** Esta es la que más se notaba
sin saber por qué. El corro se parte por la mitad: las piedras cuya `y` queda por
encima del centro se dibujan **antes** que las llamas y el resto **después**. Eso
es lo único que convierte un adorno en un hogar con algo ardiendo dentro.

Y una cuarta, de las llamas: una lengua que acaba en punta es un pincho, y tres
pinchos son una corona. Dejando dos píxeles de ancho arriba se redondea, que a este
tamaño es todo lo que «redondeado» puede significar.

Y una cosa que es regla de juego y no de dibujo: la hoguera aguanta **tres
noches**. Una hoguera eterna es una dirección postal; tres noches es un campamento
— suficiente para desescombrar una esquina del mapa y volver, no suficiente para
olvidar que la pusiste.

**`scripts/campfire.gd`**

```gdscript
class_name Campfire
extends Node2D

## A fire, lit where you put it, and the only place you can sleep.
##
## Drawn rather than sprited, for the reason the shoals are: a fire is not a
## shape, it is a movement. A four-frame sprite of a flame loops, and a loop you
## can see the period of stops looking like fire; three tongues each breathing on
## a different beat never repeat. The stones and the logs around it are shapes and
## are drawn as shapes, and they are what say where the fire *is* when the flames
## are low.
##
## Three things had to be unlearned to stop it looking like a brooch. The glow was
## one flat disc, and a circle of constant alpha on flat grass has a visible rim;
## it is now rings that fall off quadratically, which has no edge to see. The
## stones sat on a perfect ellipse at one size, which reads as a necklace rather
## than as stones - they are a short table of deliberately uneven ones now. And
## every stone was drawn last, so the ones *behind* the fire covered the flames:
## the ring is split, the back half goes down before the fire and the front half
## after, which is the only thing here that makes it a hearth with something
## burning in it.
##
## It is a node in `Entities` like the hut and the props, so the Y sort puts you
## behind it when you are north of it, and it holds one number: how many more
## nights it will burn.

## Emitted when the last night burns out and the node is about to go away.
signal died

## How many nights one fire lasts. Three, so a fire is a small camp rather than a
## permanent address: enough to work a corner of the map out and come back, not
## enough to forget you ever built one.
const NIGHTS := 3

## The hearth: where each stone sits on the ring, and how big it is. A table of
## uneven ones rather than a loop round a circle, because five stones a man pushed
## into place are not at 72 degree intervals and are not the same size. Angles are
## clockwise from the right, and the ring is squashed vertically because the whole
## game is seen from a high three quarters.
const RING := Vector2(12.0, 5.5)
const STONES := [
	{"at": 0.12, "size": Vector2(6.0, 5.0)},
	{"at": 0.30, "size": Vector2(5.0, 4.0)},
	{"at": 0.46, "size": Vector2(6.0, 4.0)},
	{"at": 0.62, "size": Vector2(4.0, 4.0)},
	{"at": 0.78, "size": Vector2(5.0, 5.0)},
	{"at": 0.94, "size": Vector2(4.0, 3.0)},
]

## The flames: how many tongues, how tall the tallest gets, how much of that is
## the flicker, and how fast each one breathes.
const TONGUES := 3
const FLAME_H := 15.0
const FLICKER := 4.0
const BEAT := [3.1, 4.3, 5.7]

## How wide a tongue is at the bottom and at the top. A tongue that narrows to a
## point is a spike, and three spikes are a crown; leaving two pixels up there
## rounds it off, which at this size is all "rounded" can mean.
const TONGUE_BASE := 4.5
const TONGUE_TIP := 1.0

const STONE := Color(0.64, 0.62, 0.59)
const STONE_LIT := Color(0.82, 0.74, 0.62)
const STONE_DARK := Color(0.33, 0.31, 0.30)
const LOG := Color(0.36, 0.24, 0.15)
const LOG_LIT := Color(0.60, 0.38, 0.19)
const EMBER := Color(1.00, 0.45, 0.12)
const FLAME_OUTER := Color(0.94, 0.44, 0.11)
const FLAME := Color(1.00, 0.74, 0.22)
const FLAME_CORE := Color(1.00, 0.96, 0.76)

## The light it throws: how far it reaches, how strong it is at the middle, and in
## how many rings it fades out. Six is enough that the banding is invisible at
## this alpha and few enough to be free.
const GLOW_REACH := 30.0
const GLOW := Color(1.00, 0.60, 0.22)
const GLOW_ALPHA := 0.15
const GLOW_RINGS := 6

## Which cell it stands on. Set it before adding the node to the tree.
var cell := Vector2i.ZERO

var _nights := NIGHTS
var _time := 0.0


func _ready() -> void:
	# Always, so a fire keeps flickering behind the workshop screen. It costs
	# nothing and a frozen fire under a paused menu looks broken.
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


## How many nights are left in it. Zero never happens: the fire frees itself.
func nights() -> int:
	return _nights


## Burns one night. The fire is what makes sleeping possible, so it is also what
## makes sleeping cost something other than the night itself.
func burn() -> void:
	_nights -= 1
	if _nights <= 0:
		died.emit()
		queue_free()


## Back to front, which is the whole of why it reads as a hearth: the light, the
## stones behind it, what is burning, and then the stones in front of it.
func _draw() -> void:
	var breath := 1.0 + sin(_time * 2.7) * 0.05
	_glow(breath)
	_ring(true)

	# The two logs, crossed. Wider than the flames are, so they still say what is
	# burning when the fire is at the bottom of its breath.
	draw_rect(Rect2(Vector2(-10.0, -2.0), Vector2(20.0, 4.0)), LOG)
	draw_rect(Rect2(Vector2(-10.0, -2.0), Vector2(20.0, 1.0)), LOG_LIT)
	draw_rect(Rect2(Vector2(-3.0, -7.0), Vector2(5.0, 11.0)), LOG)

	# The embers, which are what stays bright between two beats of the flames.
	draw_rect(Rect2(Vector2(-6.0, -3.0), Vector2(12.0, 3.0)), EMBER)

	for i in TONGUES:
		_tongue(i, breath)

	_ring(false)


## The light, as rings that fade out quadratically. One disc of constant alpha has
## a rim you can see on flat ground, which is exactly what a fire does not have.
func _glow(breath: float) -> void:
	for i in GLOW_RINGS:
		var at := float(GLOW_RINGS - i) / GLOW_RINGS
		draw_circle(Vector2(0.0, -2.0), GLOW_REACH * at * breath,
			Color(GLOW, GLOW_ALPHA * (1.0 - at) * (1.0 - at)))


## Half the hearth: the stones above the middle line before the fire is drawn, the
## ones below it after.
func _ring(behind: bool) -> void:
	for stone in STONES:
		var angle: float = stone["at"] * TAU
		var at := Vector2(cos(angle) * RING.x, sin(angle) * RING.y + 1.0)
		if (at.y < 0.5) != behind:
			continue
		var size: Vector2 = stone["size"]
		var box := Rect2(at - size * 0.5, size)
		draw_rect(box, STONE)
		# Lit along the top from the fire beside it and dark underneath, which is
		# what rounds a four-pixel rectangle into a stone.
		draw_rect(Rect2(box.position, Vector2(size.x, 1.0)), STONE_LIT)
		draw_rect(Rect2(Vector2(box.position.x, box.end.y - 1.0),
			Vector2(size.x, 1.0)), STONE_DARK)


## One tongue of flame: a narrow trapezoid whose tip breathes, leaning the way the
## last one did not, with a darker one behind it and a pale core inside. Two of
## them would pulse together; three on periods that do not divide into each other
## take long enough to come back into step that it never reads as a loop.
func _tongue(i: int, breath: float) -> void:
	var lean := (float(i) / (TONGUES - 1) - 0.5) * 8.0
	var tall: float = (FLAME_H - absf(lean) * 0.4
		+ sin(_time * BEAT[i] + i) * FLICKER) * breath
	var base := Vector2(lean, -2.0)

	for shape in [[TONGUE_BASE + 1.0, tall, FLAME_OUTER],
			[TONGUE_BASE, tall - 2.0, FLAME],
			[TONGUE_BASE * 0.4, tall * 0.45, FLAME_CORE]]:
		var wide: float = shape[0]
		var high: float = shape[1]
		var tip := maxf(TONGUE_TIP, wide * 0.2)
		draw_colored_polygon(PackedVector2Array([
			base + Vector2(-wide, 0.0),
			base + Vector2(wide, 0.0),
			base + Vector2(lean * 0.35 + tip, -high),
			base + Vector2(lean * 0.35 - tip, -high)]), shape[2])
```

## Las acciones que no son golpes

`Player.ACTIONS` tenía dos columnas: en qué hoja se dibuja la fila y cuál es. Le
faltaban cuatro para poder hacer algo que no fuera pegar.

| Columna | Qué dice |
| --- | --- |
| `sheet` | Cuál de las **tres** hojas |
| `row` | Qué fila de ella |
| `fps` | A qué velocidad se reproduce |
| `loops` | Cuántas veces se repite la fila |
| `holds` | Cuánto se queda quieto el último fotograma después |
| `lands` | Qué fotograma es el que cuenta |
| `then` | En qué acción desemboca al acabar |

Las seis acciones de antes llevan `fps` 10, `loops` 1, `holds` ninguno, `lands` 2
y `then` ninguna, que es lo que ya hacían. Las dos nuevas usan el resto:

```gdscript
	REST: {"sheet": LONG, "row": 0, "fps": 3.5, "loops": 1, "holds": 6,
		"lands": ACTION_FRAMES, "then": -1},
	WAIT: {"sheet": LONG, "row": 1, "fps": 5.0, "loops": 3, "holds": NO_HOLD,
		"lands": ACTION_FRAMES, "then": -1},
```

### Una fila que es un ciclo y una fila que es una historia

`loops` y `holds` son la misma idea de «que dure más» por dos caminos distintos, y
equivocarse de columna se ve a la primera. Aquí se hizo mal primero, así que vale
la pena contarlo:

La primera versión puso `loops: 3` a las dos filas. La de pescar quedó bien,
porque **es un ciclo**: sus cuatro fotogramas están dibujados para que el cuarto
lleve al primero, que es literalmente lo que pedía el prompt. La de dormir quedó
ridícula, porque **es una historia**: de pie, en cuclillas, sentado, dormido. Al
repetirla, el cavernícola se levantaba y se volvía a sentar tres veces seguidas.

Una fila así no se repite: se reproduce una vez y **se queda** en el último
fotograma, que es un hombre dormido. Eso es `holds`, y hay que acordarse de pinzar
el índice o la espera daría la vuelta al principio de la fila:

```gdscript
	_sheet.frame = int(step["row"]) * ACTION_FRAMES \
		+ mini(frame, playing - 1) % ACTION_FRAMES
```

Y `lands` valiendo `ACTION_FRAMES` significa «esto llega al final», que para
dormirse es literal: el momento que cuenta es cuando acaba la fila y empieza la
espera — se duerme, y **entonces** pasa la noche.

### La cadena

`then` es lo que convierte lanzar el sedal en lanzar el sedal *y esperar*:

```gdscript
	CAST: {"sheet": TOOL, "row": 2, "fps": 10.0, "loops": 1,
		"lands": ACTION_FRAMES, "then": WAIT},
```

Al terminar `CAST`, `_animate_action` no para: arranca `WAIT` y sigue. Para todo
lo demás sigue siendo **una sola acción**, porque de la cadena entera sale
exactamente un `action_hit`, y sale al final:

```gdscript
	if step["then"] == NONE and not _landed \
			and frame >= total - ACTION_FRAMES + int(step["lands"]):
		_landed = true
		action_hit.emit()
```

Solo el final de una cadena «llega». Un lanzamiento no es el momento en que se
pesca nada.

Y eso arregla, sin tocar `main.gd`, algo que chirriaba desde la lección 14: el pez
aparecía en el contador en el instante en que el sedal tocaba el agua. Ahora el
`await _player.action_hit` de `_cast` se resuelve cuando la caña da el tirón, tres
segundos después, con la línea en el agua entre medias.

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

## Pixels per second.
@export var speed := 120.0
## What is left of that pace once you are worn out.
@export var tired_pace := 0.6
## Walk cycle frames per second.
@export var walk_fps := 12.0


## How fast he breathes standing still, in radians a second.
##
## The walk sheet has no idle frame and the character used to freeze solid the
## instant you let go of the key, which is the stiffest thing on the screen - more
## than the cycle itself, because a still image reads as a bug and a plain cycle
## only reads as plain. One pixel up and down is enough to fix it and costs no art.
@export var breath := 2.1

## Which row of the walk sheet each way of facing is drawn on. Three rows and four
## directions, because sideways is drawn once and mirrored — and only sideways: the
## front and back rows are not symmetrical, and flipping the hide slung over one
## shoulder would swap it every other step.
##
## Note that the side row is not a profile. The caveman was drawn from a high three
## quarters from the start, facing the camera, and the action sheets are drawn to
## match, so "sideways" here means turned rather than in silhouette.
const SIDE := 0
const FRONT := 1
const BACK := 2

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

## Which of the three sheets a row is drawn on.
const BARE := 0
const TOOL := 1
const LONG := 2

## Frames per row of every sheet, and how many frames into a row the hands land.
const ACTION_FRAMES := 4
const IMPACT := 2

## No hold: the action ends on the last frame of its last loop.
const NO_HOLD := 0

## Everything an action differs in.
##
## `sheet` and `row` are where it is drawn; `fps` how fast it plays, `loops` how
## many times the row repeats, `holds` how long the last frame stays up after
## that, `lands` which frame of the last loop is the one that counts, and `then`
## what it runs into when it is over.
##
## `loops` and `holds` are the difference between a row that is a cycle and a row
## that is a story, and getting them the wrong way round shows immediately. The
## wait for a bite is four frames of him breathing, drawn to lead back into the
## first, so it repeats. Sitting down to sleep is four frames of *going* to sleep:
## repeating it stands him back up and sits him down again, three times. It plays
## once and then holds the last frame, which is a man asleep.
##
## Three sheets rather than one because the generator's canvas is what caps how
## tall the character can be drawn: twelve frames of him fit on a sheet and
## twenty-four come back at half the detail. They also came back with different
## cell heights, which is why each is its own sprite with its own offset.
##
## The last three columns are what the two slow actions needed. Every row of the
## first two sheets is four frames of a blow landing, and four frames at ten a
## second is the right length for a blow. Resting and waiting for a bite are four
## frames of *time passing*: played at a third of the speed, repeated, and landing
## at the end rather than in the middle. `then` is what turns a cast into a cast
## followed by a wait - one action as far as everything else is concerned, because
## exactly one `action_hit` still comes out of it.
const ACTIONS := {
	SWING: {"sheet": BARE, "row": 0, "fps": 10.0, "loops": 1, "holds": NO_HOLD,
		"lands": IMPACT, "then": -1},
	PICK: {"sheet": BARE, "row": 1, "fps": 10.0, "loops": 1, "holds": NO_HOLD,
		"lands": IMPACT, "then": -1},
	PLANT: {"sheet": BARE, "row": 2, "fps": 10.0, "loops": 1, "holds": NO_HOLD,
		"lands": IMPACT, "then": -1},
	CHOP: {"sheet": TOOL, "row": 0, "fps": 10.0, "loops": 1, "holds": NO_HOLD,
		"lands": IMPACT, "then": -1},
	MINE: {"sheet": TOOL, "row": 1, "fps": 10.0, "loops": 1, "holds": NO_HOLD,
		"lands": IMPACT, "then": -1},
	CAST: {"sheet": TOOL, "row": 2, "fps": 10.0, "loops": 1, "holds": NO_HOLD,
		"lands": ACTION_FRAMES, "then": WAIT},
	REST: {"sheet": LONG, "row": 0, "fps": 3.5, "loops": 1, "holds": 6,
		"lands": ACTION_FRAMES, "then": -1},
	WAIT: {"sheet": LONG, "row": 1, "fps": 5.0, "loops": 3, "holds": NO_HOLD,
		"lands": ACTION_FRAMES, "then": -1},
}

## Not doing anything in particular. Also what a tool with no gesture of its own
## puts in `Toolkit.KINDS[…]["acts"]`, and what `ACTIONS[…]["then"]` holds for an
## action that runs into nothing.
const NONE := -1

## Set from `main.gd` when the energy bar goes red. All it does here is slow you
## down; what you can no longer *do* while tired is priced where the prices are.
var tired := false

@onready var _walk: Sprite2D = $Walk
@onready var _sheets: Array[Sprite2D] = [$Act, $ActTool, $ActLong]

var _walk_time := 0.0
var _breath_time := 0.0
var _action := NONE
var _action_time := 0.0
var _landed := false
## Which walk row is showing, and the last way he turned. They are kept apart
## because they answer different questions: the row is where he is going now, and
## the flip is the last *sideways* he faced - which is what the actions use, since
## they only exist turned.
var _row := FRONT
var _facing_left := false
## Whichever of the three action sheets the current action is playing on.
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
		_walk.frame = _row * _walk.hframes + int(_walk_time) % _walk.hframes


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
		total += (ACTION_FRAMES * step["loops"] + step["holds"]) / step["fps"]
		action = step["then"]
	return total


func _begin(action: int) -> void:
	_action = action
	_breath_time = 0.0
	_walk.position.y = 0.0
	_action_time = 0.0
	_landed = false
	_walk.visible = false
	for sheet in _sheets:
		sheet.visible = false
	_sheet = _sheets[ACTIONS[action]["sheet"]]
	_sheet.visible = true
	_sheet.frame = ACTIONS[action]["row"] * ACTION_FRAMES


func _animate_action(delta: float) -> void:
	var step: Dictionary = ACTIONS[_action]
	_action_time += delta * step["fps"]
	var frame := int(_action_time)
	var playing: int = ACTION_FRAMES * step["loops"]
	var total: int = playing + int(step["holds"])

	# The frame that counts, measured from the start of the last loop - so it is
	# the moment the row ends and the hold begins, not the end of the hold. He
	# falls asleep and *then* the night passes. Only the end of a chain lands: a
	# cast is not the moment anything is caught.
	if step["then"] == NONE and not _landed \
			and frame >= playing - ACTION_FRAMES + int(step["lands"]):
		_landed = true
		action_hit.emit()

	if frame >= total:
		if step["then"] != NONE:
			_begin(step["then"])
			return
		_action = NONE
		_sheet.visible = false
		_walk.visible = true
		_walk.frame = 0
		return

	# Every sheet is four columns wide and `frame` counts across then down, so a
	# row starts at its number times four - and a loop is the frame modulo four.
	# Clamped first, or the hold would wrap round to the start of the row and he
	# would stand back up to sleep.
	_sheet.frame = int(step["row"]) * ACTION_FRAMES \
		+ mini(frame, playing - 1) % ACTION_FRAMES


## Remembers which way he last turned, and points every sprite that way. The walk
## sheet only obeys it on the side row — mirroring the front or the back would move
## the hide to the other shoulder — while the action sheets always do, because they
## are only drawn turned.
func _face(left: bool) -> void:
	_facing_left = left
	_walk.flip_h = left and _row == SIDE
	for sheet in _sheets:
		sheet.flip_h = left


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("plant"):
		plant_requested.emit()
	elif event.is_action_pressed("gather"):
		gather_requested.emit()
```

### Respirar quieto

Mientras estamos en `player.gd`, lo más rígido de la pantalla no era ninguna de
las animaciones: era que al soltar la tecla el cavernícola **se queda congelado**.
La hoja de andar no tiene fotograma de reposo y no hace falta que lo tenga.

```gdscript
		_walk.position.y = roundf((sin(_breath_time * breath) - 1.0) * 0.5)
```

Un píxel arriba y abajo, y sale gratis. Un fotograma fijo se lee como un fallo; un
ciclo de andar corriente solo se lee como corriente.

Lo importante es el `roundf`: **un píxel entero o ninguno**. A esta escala medio
píxel no es un movimiento más pequeño, es un sprite borroso — que es exactamente la
razón por la que el proyecto está en escalado entero desde la lección 1.

### La tercera hoja

En `scenes/player.tscn`, con `Player` seleccionado, añade un hijo `Sprite2D`
llamado `ActLong` y ponlo **justo después** de `ActTool`:

| Propiedad | Valor |
| --- | --- |
| `Texture` | `assets/player_long.png` |
| `Hframes` | 4 |
| `Vframes` | **2** |
| `Offset` | `(0, -20)` |
| `Visible` | desmarcado |

Dos filas y no tres, porque son dos acciones. El `offset` es la mitad de la altura
de celda que imprime el importador — aquí la celda salió de 34x40, así que -20 — y
por eso cada hoja tiene el suyo en vez de compartir uno.

Y en el script, las tres hojas dejan de ser dos variables sueltas y pasan a ser un
array, para que `sheet` sea un índice:

```gdscript
@onready var _sheets: Array[Sprite2D] = [$Act, $ActTool, $ActLong]
```

**`scenes/player.tscn`**

```
[gd_scene load_steps=7 format=3]

[ext_resource type="Script" path="res://scripts/player.gd" id="1_player"]
[ext_resource type="Texture2D" path="res://assets/player_walk.png" id="2_player_tex"]
[ext_resource type="Texture2D" path="res://assets/player_act.png" id="3_player_act"]
[ext_resource type="Texture2D" path="res://assets/player_tool.png" id="4_player_tool"]
[ext_resource type="Texture2D" path="res://assets/player_long.png" id="5_player_long"]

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

[node name="ActTool" type="Sprite2D" parent="."]
visible = false
texture = ExtResource("4_player_tool")
hframes = 4
vframes = 3
offset = Vector2(0, -21)

[node name="ActLong" type="Sprite2D" parent="."]
visible = false
texture = ExtResource("5_player_long")
hframes = 4
vframes = 2
offset = Vector2(0, -20)

[node name="CollisionShape2D" type="CollisionShape2D" parent="."]
shape = SubResource("CircleShape2D_1")

[node name="Camera2D" type="Camera2D" parent="."]
zoom = Vector2(1, 1)
position_smoothing_enabled = true
position_smoothing_speed = 8.0
```

## Dormir

`_on_rest_requested` es donde se juntan las tres cosas:

```gdscript
	var fire := _fire_near(_player_cell())
	if not fire:
		_hud.deny_energy()
		_thought.think(&"sin_hoguera")
		return
	if not _player.act(Player.REST):
		return
```

El fuego tiene que estar a **una casilla**: te tumbas a su lado o no te tumbas. Y
la negativa hace dos cosas, porque una tecla muerta y una negativa se ven igual:
la barra de energía parpadea, y el cavernícola dice qué le falta.

Después, el orden importa:

```gdscript
	await _player.action_hit
	fire.burn()
	await _hud.blink()
```

Se sienta, se acomoda y se duerme; **entonces** se va la pantalla. El corte de
antes llegaba un tercio de segundo después de la tecla, y eso se leía como una
teletransportación en vez de como quedarse dormido.

`fire.burn()` gasta una de las tres noches, y si era la última la hoguera se
apaga y se libera ella sola avisando con su señal `died`.

### El techo sigue valiendo para algo

```gdscript
	_energy = MAX_ENERGY if indoors else int(MAX_ENERGY * ROUGH_SLEEP)
```

`indoors` es «hay casa terminada y estás dentro de ella». Como el fuego hay que
tenerlo al lado, dormir entero quiere decir **la hoguera encendida dentro de la
choza**, que es exactamente la imagen que se buscaba. Y si duermes al raso, el
cavernícola lo dice una vez.

## Las cinco frases que faltaban

`HINTS` se completa con las de dormir, y cada una se dispara en el sitio que ya
sabía la respuesta:

| Frase | Dónde |
| --- | --- |
| `cansado` | `_spend`, la única función por la que sale energía |
| `hoguera_mano` | `_hold`, cuando coges la hoguera de la barra |
| `hoguera_puesta` | `_light_fire`, al plantarla |
| `sin_hoguera` | `_on_rest_requested`, en la negativa |
| `al_raso` | `_on_rest_requested`, al despertar sin techo |

La de `cansado` es la que pedía la lección: la primera vez que te quedas sin
fuerzas, y solo la primera, el cavernícola piensa en la hoguera. Y está en
`_spend` porque **el único sitio del juego por donde se va la energía es el único
que puede darse cuenta de que se ha acabado**.

## El arte nuevo

Una hoja de ocho fotogramas, `assets/player_long.png`: cuatro de sentarse hasta
quedarse dormido y cuatro de esperar con la caña, en bucle. El prompt está en el
apéndice. Se importa así:

```
python3 tools/import_art.py long art_src/long.png
```

La hoguera y el puente no llevan arte: se dibujan.

## Compruébalo

Pulsa F5.

1. Talar hasta quedarte sin fuerzas. En cuanto la barra se pone roja, el
   cavernícola piensa en la hoguera.
2. Pulsa `R` ahí mismo: no pasa nada, la barra parpadea y te dice por qué.
3. Abre el taller con `I` y hazte la hoguera (3 madera y 1 hierba). Entra sola en
   la mano.
4. Pulsa `E` en suelo despejado: se agacha, y al levantarse hay un fuego
   encendido, con sus piedras y sus tres llamas moviéndose cada una a su ritmo.
   La ranura `1` se queda vacía.
5. Pulsa `R` a su lado: se sienta, se acurruca, se duerme **una vez** — no tres —
   y se queda dormido un momento antes de que se vaya la pantalla. Amaneces con el
   60%.
6. Repítelo tres noches: a la tercera la hoguera se apaga y desaparece.
7. Levanta la casa, pon una hoguera dentro y duerme: amaneces al 100%.
8. Con la caña en la orilla, pulsa `E` donde burbujea: lanza, se queda quieto con
   el sedal en el agua un rato, y el pez aparece al final.
9. Suelta las teclas y míralo parado: respira.

## Ficheros al terminar

**`scripts/campfire.gd`**

```gdscript
class_name Campfire
extends Node2D

## A fire, lit where you put it, and the only place you can sleep.
##
## Drawn rather than sprited, for the reason the shoals are: a fire is not a
## shape, it is a movement. A four-frame sprite of a flame loops, and a loop you
## can see the period of stops looking like fire; three tongues each breathing on
## a different beat never repeat. The stones and the logs around it are shapes and
## are drawn as shapes, and they are what say where the fire *is* when the flames
## are low.
##
## Three things had to be unlearned to stop it looking like a brooch. The glow was
## one flat disc, and a circle of constant alpha on flat grass has a visible rim;
## it is now rings that fall off quadratically, which has no edge to see. The
## stones sat on a perfect ellipse at one size, which reads as a necklace rather
## than as stones - they are a short table of deliberately uneven ones now. And
## every stone was drawn last, so the ones *behind* the fire covered the flames:
## the ring is split, the back half goes down before the fire and the front half
## after, which is the only thing here that makes it a hearth with something
## burning in it.
##
## It is a node in `Entities` like the hut and the props, so the Y sort puts you
## behind it when you are north of it, and it holds one number: how many more
## nights it will burn.

## Emitted when the last night burns out and the node is about to go away.
signal died

## How many nights one fire lasts. Three, so a fire is a small camp rather than a
## permanent address: enough to work a corner of the map out and come back, not
## enough to forget you ever built one.
const NIGHTS := 3

## The hearth: where each stone sits on the ring, and how big it is. A table of
## uneven ones rather than a loop round a circle, because five stones a man pushed
## into place are not at 72 degree intervals and are not the same size. Angles are
## clockwise from the right, and the ring is squashed vertically because the whole
## game is seen from a high three quarters.
const RING := Vector2(12.0, 5.5)
const STONES := [
	{"at": 0.12, "size": Vector2(6.0, 5.0)},
	{"at": 0.30, "size": Vector2(5.0, 4.0)},
	{"at": 0.46, "size": Vector2(6.0, 4.0)},
	{"at": 0.62, "size": Vector2(4.0, 4.0)},
	{"at": 0.78, "size": Vector2(5.0, 5.0)},
	{"at": 0.94, "size": Vector2(4.0, 3.0)},
]

## The flames: how many tongues, how tall the tallest gets, how much of that is
## the flicker, and how fast each one breathes.
const TONGUES := 3
const FLAME_H := 15.0
const FLICKER := 4.0
const BEAT := [3.1, 4.3, 5.7]

## How wide a tongue is at the bottom and at the top. A tongue that narrows to a
## point is a spike, and three spikes are a crown; leaving two pixels up there
## rounds it off, which at this size is all "rounded" can mean.
const TONGUE_BASE := 4.5
const TONGUE_TIP := 1.0

const STONE := Color(0.64, 0.62, 0.59)
const STONE_LIT := Color(0.82, 0.74, 0.62)
const STONE_DARK := Color(0.33, 0.31, 0.30)
const LOG := Color(0.36, 0.24, 0.15)
const LOG_LIT := Color(0.60, 0.38, 0.19)
const EMBER := Color(1.00, 0.45, 0.12)
const FLAME_OUTER := Color(0.94, 0.44, 0.11)
const FLAME := Color(1.00, 0.74, 0.22)
const FLAME_CORE := Color(1.00, 0.96, 0.76)

## The light it throws: how far it reaches, how strong it is at the middle, and in
## how many rings it fades out. Six is enough that the banding is invisible at
## this alpha and few enough to be free.
const GLOW_REACH := 30.0
const GLOW := Color(1.00, 0.60, 0.22)
const GLOW_ALPHA := 0.15
const GLOW_RINGS := 6

## Which cell it stands on. Set it before adding the node to the tree.
var cell := Vector2i.ZERO

var _nights := NIGHTS
var _time := 0.0


func _ready() -> void:
	# Always, so a fire keeps flickering behind the workshop screen. It costs
	# nothing and a frozen fire under a paused menu looks broken.
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


## How many nights are left in it. Zero never happens: the fire frees itself.
func nights() -> int:
	return _nights


## Burns one night. The fire is what makes sleeping possible, so it is also what
## makes sleeping cost something other than the night itself.
func burn() -> void:
	_nights -= 1
	if _nights <= 0:
		died.emit()
		queue_free()


## Back to front, which is the whole of why it reads as a hearth: the light, the
## stones behind it, what is burning, and then the stones in front of it.
func _draw() -> void:
	var breath := 1.0 + sin(_time * 2.7) * 0.05
	_glow(breath)
	_ring(true)

	# The two logs, crossed. Wider than the flames are, so they still say what is
	# burning when the fire is at the bottom of its breath.
	draw_rect(Rect2(Vector2(-10.0, -2.0), Vector2(20.0, 4.0)), LOG)
	draw_rect(Rect2(Vector2(-10.0, -2.0), Vector2(20.0, 1.0)), LOG_LIT)
	draw_rect(Rect2(Vector2(-3.0, -7.0), Vector2(5.0, 11.0)), LOG)

	# The embers, which are what stays bright between two beats of the flames.
	draw_rect(Rect2(Vector2(-6.0, -3.0), Vector2(12.0, 3.0)), EMBER)

	for i in TONGUES:
		_tongue(i, breath)

	_ring(false)


## The light, as rings that fade out quadratically. One disc of constant alpha has
## a rim you can see on flat ground, which is exactly what a fire does not have.
func _glow(breath: float) -> void:
	for i in GLOW_RINGS:
		var at := float(GLOW_RINGS - i) / GLOW_RINGS
		draw_circle(Vector2(0.0, -2.0), GLOW_REACH * at * breath,
			Color(GLOW, GLOW_ALPHA * (1.0 - at) * (1.0 - at)))


## Half the hearth: the stones above the middle line before the fire is drawn, the
## ones below it after.
func _ring(behind: bool) -> void:
	for stone in STONES:
		var angle: float = stone["at"] * TAU
		var at := Vector2(cos(angle) * RING.x, sin(angle) * RING.y + 1.0)
		if (at.y < 0.5) != behind:
			continue
		var size: Vector2 = stone["size"]
		var box := Rect2(at - size * 0.5, size)
		draw_rect(box, STONE)
		# Lit along the top from the fire beside it and dark underneath, which is
		# what rounds a four-pixel rectangle into a stone.
		draw_rect(Rect2(box.position, Vector2(size.x, 1.0)), STONE_LIT)
		draw_rect(Rect2(Vector2(box.position.x, box.end.y - 1.0),
			Vector2(size.x, 1.0)), STONE_DARK)


## One tongue of flame: a narrow trapezoid whose tip breathes, leaning the way the
## last one did not, with a darker one behind it and a pale core inside. Two of
## them would pulse together; three on periods that do not divide into each other
## take long enough to come back into step that it never reads as a loop.
func _tongue(i: int, breath: float) -> void:
	var lean := (float(i) / (TONGUES - 1) - 0.5) * 8.0
	var tall: float = (FLAME_H - absf(lean) * 0.4
		+ sin(_time * BEAT[i] + i) * FLICKER) * breath
	var base := Vector2(lean, -2.0)

	for shape in [[TONGUE_BASE + 1.0, tall, FLAME_OUTER],
			[TONGUE_BASE, tall - 2.0, FLAME],
			[TONGUE_BASE * 0.4, tall * 0.45, FLAME_CORE]]:
		var wide: float = shape[0]
		var high: float = shape[1]
		var tip := maxf(TONGUE_TIP, wide * 0.2)
		draw_colored_polygon(PackedVector2Array([
			base + Vector2(-wide, 0.0),
			base + Vector2(wide, 0.0),
			base + Vector2(lean * 0.35 + tip, -high),
			base + Vector2(lean * 0.35 - tip, -high)]), shape[2])
```

**`scripts/toolkit.gd`**

```gdscript
class_name Toolkit
extends RefCounted

## The five things you can make, what they cost and how they are drawn.
##
## Same shape as `Harvestable.KINDS`: the tools differ only in what they take out
## of the bag, how many jobs they survive and which job they make cheaper, so one
## table covers all five and there is nothing to keep in sync. A kind's number is
## also its place in the quick bar, which is what makes `1`-`5` work without a
## lookup table of its own - a fifth tool is a row here and one more line in the
## input map, and nothing else anywhere.

## No tool: an empty pair of hands.
const NONE := -1

const FIRE := 0
const AXE := 1
const PICK := 2
const ROD := 3
const HOE := 4

## What the right tool takes off the price of a job. Half, because energy is the
## only real currency in the game: halving it is reason enough to carry an axe,
## and still leaves bare hands as a way to work.
const DISCOUNT := 0.5

## Everything the four differ in. `costs` is what making one takes out of your
## bag, `uses` how many jobs it survives before it breaks, `helps` which
## harvestable it halves the energy of — `Harvestable.GONE` for the two that help
## with no harvestable at all — and `acts` how the caveman moves while using it.
##
## The hoguera is the odd one and says something about the shape: it survives one
## "job", because its job is being put down. Carrying it and pressing the gather
## key plants it in the ground and it is gone from your hands, which is the same
## trick the rod pulled - what is in your hands decides what that key means - and
## it is why lighting a fire needed no key of its own either.
##
## `acts` is the whole reason a tool is visible at all. The axe still does not know
## how to chop: it knows that a `TREE` costs half and that it is swung *like this*,
## and `Player` owns what that looks like. `Player.NONE` is the same "matches
## nothing" value `helps` uses, for the one tool with no job of its own yet.
const KINDS := {
	FIRE: {"name": "Hoguera", "costs": {&"wood": 3, &"herb": 1},
		"uses": 1, "helps": Harvestable.GONE, "acts": Player.PLANT,
		"icon": preload("res://assets/ui/icon_fire.png")},
	AXE: {"name": "Hacha", "costs": {&"wood": 1, &"stone": 2},
		"uses": 30, "helps": Harvestable.TREE, "acts": Player.CHOP,
		"icon": preload("res://assets/ui/icon_axe.png")},
	PICK: {"name": "Pico", "costs": {&"wood": 1, &"stone": 2},
		"uses": 30, "helps": Harvestable.ORE, "acts": Player.MINE,
		"icon": preload("res://assets/ui/icon_pick.png")},
	ROD: {"name": "Caña", "costs": {&"wood": 1, &"herb": 1},
		"uses": 25, "helps": Harvestable.GONE, "acts": Player.CAST,
		"icon": preload("res://assets/ui/icon_rod.png")},
	HOE: {"name": "Azada", "costs": {&"wood": 2, &"stone": 2},
		"uses": 40, "helps": Harvestable.GONE, "acts": Player.PLANT,
		"icon": preload("res://assets/ui/icon_hoe.png")},
}

## What to call each resource when a recipe is read out.
const RESOURCES := {&"wood": "madera", &"stone": "piedra", &"herb": "hierba"}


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
## These four used to be drawn here out of lines and triangles, on the grounds that
## a shape built from the table cannot fall out of step with it. What changed is
## that the tools stopped being icons: the caveman now holds them, drawn, in
## `player_tool.png`, and a line-drawn axe with a blade next to a sprite swinging a
## blunt stone mallet is exactly the falling out of step that reasoning was meant
## to prevent. So the picture comes from the same generated art as the sprite, and
## the table holds it in a column like everything else.
##
## Centred rather than stretched, because the icons are imported at the size the
## slot shows them: 22x20 after padding, the same in the quick bar and in the
## workshop. `alpha` is what lets an empty slot show a ghost of the tool it is
## waiting for.
static func draw_icon(canvas: CanvasItem, kind: int, box: Rect2,
		alpha := 1.0) -> void:
	var icon: Texture2D = KINDS[kind]["icon"]
	canvas.draw_texture(icon,
		(box.position + (box.size - icon.get_size()) * 0.5).round(),
		Color(1.0, 1.0, 1.0, alpha))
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

## Pixels per second.
@export var speed := 120.0
## What is left of that pace once you are worn out.
@export var tired_pace := 0.6
## Walk cycle frames per second.
@export var walk_fps := 12.0


## How fast he breathes standing still, in radians a second.
##
## The walk sheet has no idle frame and the character used to freeze solid the
## instant you let go of the key, which is the stiffest thing on the screen - more
## than the cycle itself, because a still image reads as a bug and a plain cycle
## only reads as plain. One pixel up and down is enough to fix it and costs no art.
@export var breath := 2.1

## Which row of the walk sheet each way of facing is drawn on. Three rows and four
## directions, because sideways is drawn once and mirrored — and only sideways: the
## front and back rows are not symmetrical, and flipping the hide slung over one
## shoulder would swap it every other step.
##
## Note that the side row is not a profile. The caveman was drawn from a high three
## quarters from the start, facing the camera, and the action sheets are drawn to
## match, so "sideways" here means turned rather than in silhouette.
const SIDE := 0
const FRONT := 1
const BACK := 2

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

## Which of the three sheets a row is drawn on.
const BARE := 0
const TOOL := 1
const LONG := 2

## Frames per row of every sheet, and how many frames into a row the hands land.
const ACTION_FRAMES := 4
const IMPACT := 2

## No hold: the action ends on the last frame of its last loop.
const NO_HOLD := 0

## Everything an action differs in.
##
## `sheet` and `row` are where it is drawn; `fps` how fast it plays, `loops` how
## many times the row repeats, `holds` how long the last frame stays up after
## that, `lands` which frame of the last loop is the one that counts, and `then`
## what it runs into when it is over.
##
## `loops` and `holds` are the difference between a row that is a cycle and a row
## that is a story, and getting them the wrong way round shows immediately. The
## wait for a bite is four frames of him breathing, drawn to lead back into the
## first, so it repeats. Sitting down to sleep is four frames of *going* to sleep:
## repeating it stands him back up and sits him down again, three times. It plays
## once and then holds the last frame, which is a man asleep.
##
## Three sheets rather than one because the generator's canvas is what caps how
## tall the character can be drawn: twelve frames of him fit on a sheet and
## twenty-four come back at half the detail. They also came back with different
## cell heights, which is why each is its own sprite with its own offset.
##
## The last three columns are what the two slow actions needed. Every row of the
## first two sheets is four frames of a blow landing, and four frames at ten a
## second is the right length for a blow. Resting and waiting for a bite are four
## frames of *time passing*: played at a third of the speed, repeated, and landing
## at the end rather than in the middle. `then` is what turns a cast into a cast
## followed by a wait - one action as far as everything else is concerned, because
## exactly one `action_hit` still comes out of it.
const ACTIONS := {
	SWING: {"sheet": BARE, "row": 0, "fps": 10.0, "loops": 1, "holds": NO_HOLD,
		"lands": IMPACT, "then": -1},
	PICK: {"sheet": BARE, "row": 1, "fps": 10.0, "loops": 1, "holds": NO_HOLD,
		"lands": IMPACT, "then": -1},
	PLANT: {"sheet": BARE, "row": 2, "fps": 10.0, "loops": 1, "holds": NO_HOLD,
		"lands": IMPACT, "then": -1},
	CHOP: {"sheet": TOOL, "row": 0, "fps": 10.0, "loops": 1, "holds": NO_HOLD,
		"lands": IMPACT, "then": -1},
	MINE: {"sheet": TOOL, "row": 1, "fps": 10.0, "loops": 1, "holds": NO_HOLD,
		"lands": IMPACT, "then": -1},
	CAST: {"sheet": TOOL, "row": 2, "fps": 10.0, "loops": 1, "holds": NO_HOLD,
		"lands": ACTION_FRAMES, "then": WAIT},
	REST: {"sheet": LONG, "row": 0, "fps": 3.5, "loops": 1, "holds": 6,
		"lands": ACTION_FRAMES, "then": -1},
	WAIT: {"sheet": LONG, "row": 1, "fps": 5.0, "loops": 3, "holds": NO_HOLD,
		"lands": ACTION_FRAMES, "then": -1},
}

## Not doing anything in particular. Also what a tool with no gesture of its own
## puts in `Toolkit.KINDS[…]["acts"]`, and what `ACTIONS[…]["then"]` holds for an
## action that runs into nothing.
const NONE := -1

## Set from `main.gd` when the energy bar goes red. All it does here is slow you
## down; what you can no longer *do* while tired is priced where the prices are.
var tired := false

@onready var _walk: Sprite2D = $Walk
@onready var _sheets: Array[Sprite2D] = [$Act, $ActTool, $ActLong]

var _walk_time := 0.0
var _breath_time := 0.0
var _action := NONE
var _action_time := 0.0
var _landed := false
## Which walk row is showing, and the last way he turned. They are kept apart
## because they answer different questions: the row is where he is going now, and
## the flip is the last *sideways* he faced - which is what the actions use, since
## they only exist turned.
var _row := FRONT
var _facing_left := false
## Whichever of the three action sheets the current action is playing on.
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
		_walk.frame = _row * _walk.hframes + int(_walk_time) % _walk.hframes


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
		total += (ACTION_FRAMES * step["loops"] + step["holds"]) / step["fps"]
		action = step["then"]
	return total


func _begin(action: int) -> void:
	_action = action
	_breath_time = 0.0
	_walk.position.y = 0.0
	_action_time = 0.0
	_landed = false
	_walk.visible = false
	for sheet in _sheets:
		sheet.visible = false
	_sheet = _sheets[ACTIONS[action]["sheet"]]
	_sheet.visible = true
	_sheet.frame = ACTIONS[action]["row"] * ACTION_FRAMES


func _animate_action(delta: float) -> void:
	var step: Dictionary = ACTIONS[_action]
	_action_time += delta * step["fps"]
	var frame := int(_action_time)
	var playing: int = ACTION_FRAMES * step["loops"]
	var total: int = playing + int(step["holds"])

	# The frame that counts, measured from the start of the last loop - so it is
	# the moment the row ends and the hold begins, not the end of the hold. He
	# falls asleep and *then* the night passes. Only the end of a chain lands: a
	# cast is not the moment anything is caught.
	if step["then"] == NONE and not _landed \
			and frame >= playing - ACTION_FRAMES + int(step["lands"]):
		_landed = true
		action_hit.emit()

	if frame >= total:
		if step["then"] != NONE:
			_begin(step["then"])
			return
		_action = NONE
		_sheet.visible = false
		_walk.visible = true
		_walk.frame = 0
		return

	# Every sheet is four columns wide and `frame` counts across then down, so a
	# row starts at its number times four - and a loop is the frame modulo four.
	# Clamped first, or the hold would wrap round to the start of the row and he
	# would stand back up to sleep.
	_sheet.frame = int(step["row"]) * ACTION_FRAMES \
		+ mini(frame, playing - 1) % ACTION_FRAMES


## Remembers which way he last turned, and points every sprite that way. The walk
## sheet only obeys it on the side row — mirroring the front or the back would move
## the hide to the other shoulder — while the action sheets always do, because they
## are only drawn turned.
func _face(left: bool) -> void:
	_facing_left = left
	_walk.flip_h = left and _row == SIDE
	for sheet in _sheets:
		sheet.flip_h = left


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("plant"):
		plant_requested.emit()
	elif event.is_action_pressed("gather"):
		gather_requested.emit()
```

**`scripts/thought.gd`**

```gdscript
extends CanvasLayer

## What the caveman works out for himself, once each.
##
## The game had a table of keys on the menu, which is where a manual goes and not
## where anybody reads one. This is the same knowledge delivered where it is
## useful: the first time he stands under a tree he thinks about how to fell it,
## the first time he has felled one by hand he thinks about an axe, and the first
## time he cannot keep his eyes open he thinks about fire. Nothing is explained
## before it can be done.
##
## Three rules hold it together:
##
## - **A hint is a row.** `HINTS` is the whole script of the tutorial. Adding one
##   is a line here plus the one place in `main.gd` that knows the moment has
##   arrived, which is always a place that already knew.
## - **Once, ever.** `think` remembers what it has said, and returns whether it
##   actually said it - so the caller can try several in order of importance and
##   stop at the first that was news.
## - **He thinks, he does not instruct.** Every line is first person. "Pulsa E
##   para talar" is a tooltip; "si me pongo debajo y pulso E puedo tirarlo" is a
##   man working something out, and it teaches the same key.
##
## The zones are not in this table: their line lives in `World.ZONES` next to
## everything else about them, and arrives here through `think` as text.

## Every thought the game has, in roughly the order you meet them.
const HINTS := {
	&"sembrar": "Tierra blanda y sin nada encima. Con Espacio puedo hundir aquí una semilla.",
	&"talar": "Un árbol. Si me pongo justo debajo y pulso E, lo tiro a golpes.",
	&"recoger": "Eso está en el suelo. Con E lo recojo, y apenas cansa.",
	&"taller": "Ya llevo encima para hacer algo con ello. Con la I abro el taller y veo qué me sale de lo que traigo.",
	&"hacha": "A puñetazos, un árbol se lleva media mañana. Con un hacha de piedra costaría la mitad: 1 madera y 2 piedra en el taller, que se abre con la I.",
	&"con_hacha": "Con el hacha en la mano. Me pongo en el árbol, pulso E, y cada golpe cuesta la mitad.",
	&"mena": "Una mena. Se puede romper a pedradas con E, pero deja el día hecho polvo.",
	&"pico": "La piedra no se rompe con las manos. Un pico: 1 madera y 2 piedra en el taller.",
	&"con_pico": "Con el pico, la mena cede a la mitad de esfuerzo. E encima de ella.",
	&"cansado": "No me tengo en pie. Tengo que dormir, y para dormir hace falta una hoguera: 3 madera y 1 hierba en el taller.",
	&"hoguera_mano": "La hoguera en la mano. Con E la dejo encendida donde esté.",
	&"hoguera_puesta": "Ya arde. Pulsando R a su lado duermo hasta el amanecer. Le quedan tres noches.",
	&"sin_hoguera": "Aquí no pego ojo. Me hace falta una hoguera encendida al lado.",
	&"al_raso": "Dormir al raso es dormir a medias. Con un techo sobre el fuego amanecería entero.",
	&"mar": "El mar abierto. Aquí abajo los peces tienen que ser mucho más grandes que en el río.",
	&"rio": "El río. Debajo se mueve algo, pero con las manos no saco nada. Una caña: 1 madera y 1 hierba.",
	&"con_cana": "Con la caña. Desde la arena, donde el agua burbujea, pulso E y echo el sedal.",
	&"vado": "Piedras que asoman. Por aquí se cruza el río sin nadar.",
	&"puente": "Si junto madera puedo tender un puente desde la orilla con la B, y cruzar por donde me convenga.",
	&"refugio": "Con piedra y madera de sobra, aquí mismo podría levantar un refugio con la B.",
}

## How long a thought stays up: a little to read the words, and a little more per
## letter. A short line and a long one get the same time to be noticed and
## different time to be read.
const LINGER := 2.6
const PER_LETTER := 0.045
const FADE := 0.3

## The beat. For a third of a second the world runs at a sixth of its speed while
## the bubble arrives, and then it does not.
##
## Fading a panel in at the top of the screen is easy to walk straight past, and
## a hint you walked past is a hint that did not happen. Something *stopping* is
## not: the eye goes to it before you have decided to look. Short enough that it
## reads as a beat rather than as the game hanging, and not a full stop, because
## freezing solid looks like a crash and stopping short of it looks deliberate.
##
## `Engine.time_scale` rather than `get_tree().paused`, and that is the whole
## reason this is safe: the tree's pause has an owner - the workshop takes it and
## the workshop gives it back - and a second thing pausing and unpausing
## underneath it would hand the workshop a running game. Nothing else in the
## codebase touches the time scale, so there is nobody to disagree with.
const BEAT := 0.32
const BEAT_SCALE := 0.15

## How long the bubble takes to float up into place.
const POP := 0.26

@onready var _bubble: Bubble = $Bubble

var _said := {}
var _queue: Array[String] = []
var _busy := false


func _ready() -> void:
	_bubble.modulate.a = 0.0


func _exit_tree() -> void:
	# A thought still inside its beat when the scene changes would leave the whole
	# engine running at a sixth speed, on the menu and for ever.
	Engine.time_scale = 1.0


## Thinks something, unless it has already been thought. Returns whether it was
## news, so a caller with several things it could point out can try them in order
## and stop at the first one that landed.
##
## `text` is for thoughts whose words belong somewhere else - the zones keep
## theirs in `World.ZONES` - and an empty one means look the id up in `HINTS`.
func think(id: StringName, text := "") -> bool:
	if _said.has(id):
		return false
	var words: String = text if not text.is_empty() else HINTS.get(id, "")
	if words.is_empty():
		return false
	_said[id] = true
	_queue.append(words)
	if not _busy:
		_speak()
	return true


## Whether something has been thought already. Asked by the few triggers that
## want to wait until an earlier hint has landed before offering the next one.
func known(id: StringName) -> bool:
	return _said.has(id)


func _speak() -> void:
	if _queue.is_empty():
		_busy = false
		return
	_busy = true
	var words: String = _queue.pop_front()
	_bubble.show_text(words)
	_bubble.pop = 0.0

	_hold_the_world()
	var up := create_tween()
	# Real seconds, not game seconds: the bubble has to arrive *during* the beat
	# rather than be slowed down by it, which would leave it still sliding into
	# place once the world was moving again.
	up.set_ignore_time_scale(true)
	up.tween_property(_bubble, "modulate:a", 1.0, FADE)
	up.parallel().tween_property(_bubble, "pop", 1.0, POP) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	await _real(LINGER + words.length() * PER_LETTER).timeout
	var down := create_tween()
	down.set_ignore_time_scale(true)
	down.tween_property(_bubble, "modulate:a", 0.0, FADE)
	await down.finished
	_speak()


func _hold_the_world() -> void:
	Engine.time_scale = BEAT_SCALE
	# Two thoughts are always a whole `LINGER` apart, so this can never be undone
	# early by the next one.
	await _real(BEAT).timeout
	Engine.time_scale = 1.0


## A timer in real seconds that keeps counting through a pause. Reading takes as
## long as it takes whatever the world is doing, and the beat has to end even if
## the workshop was opened during it.
func _real(seconds: float) -> SceneTreeTimer:
	return get_tree().create_timer(seconds, true, false, true)
```

**`scripts/instructions.gd`**

```gdscript
extends CanvasLayer

## The keys, from the menu. A table rather than a paragraph, and the table is
## data, so adding a key is a line here and nothing else.
##
## It is no longer where you learn them, though - that is `thought.gd`, which
## tells you about a key at the moment it would be useful. This is the reference
## you come back to, which is why it can afford to list the same key three times:
## `E` means something different with empty hands, with a rod and with a fire.

## Every key and what it does, in the order you meet them.
const KEYS := [
	["WASD / flechas", "Andar por el mundo"],
	["Espacio / Intro", "Sembrar en la casilla que pisas"],
	["E / F", "Talar, romper o recoger lo que hay en ella"],
	["1 - 4", "Coger o dejar una herramienta de la barra"],
	["E / F", "Con la caña, pescar donde el agua burbujea"],
	["E / F", "Con la hoguera, dejarla encendida en el suelo"],
	["B", "Levantar el refugio, o tender un puente desde la orilla"],
	["R", "Dormir hasta el amanecer, al lado de una hoguera"],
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
## upwards by signal.

const CropScene := preload("res://scenes/crop.tscn")
const PropScene := preload("res://scenes/prop.tscn")

## How much of the world is real at once, in cells to a chunk and chunks each way
## from the one you are standing in. Fifty by fifty cells, against a view of
## thirty by seventeen, so nothing is ever created or destroyed within sight.
##
## Keyed on the chunk rather than the cell on purpose: rebuilding every time you
## cross a cell is four times a second, and there is nothing to do most of those
## times. This way it happens once every ten cells and the work between is none.
const CHUNK := 10
const CHUNKS := 2

## Cells around the very first spot cleared of props, so the game does not begin
## with a tree drawn on top of you. It is written into `_worked` before anything
## is streamed in, which makes the clearing the first thing you ever changed about
## the world rather than a special case in the loop that builds it.
const CLEARING := 3

## A day's worth of work. Everything else is priced against this number: with a
## tree at 4 a hit, a full day fells about eight of them.
const MAX_ENERGY := 100

## What pushing a seed into the soil takes out of you, and what banking a fire up
## and getting it lit does.
const PLANT_ENERGY := 2
const FIRE_ENERGY := 3

## Below this fraction of your energy you are tired. It is the energy bar's own
## threshold rather than a number of this file's, so the red bar means exactly
## "cansado": you drag your feet, and you cannot swing at anything.
const TIRED_BELOW := EnergyBar.WARN

## What a night beside a fire in the open leaves you with, against a roof's full
## hundred. Generous on purpose - a fire is already the thing you cannot sleep
## without, so the roof has to be worth having and not worth needing.
const ROUGH_SLEEP := 0.6

## What a cast takes out of you, and how often the line comes back with something.
const CAST_ENERGY := 2
const CATCH_CHANCE := 70

## How near a shoal has to be, in cells, to cast at it. Two, measured from the
## bank, is the far row of a narrow river - so both rows are within reach and
## nothing beyond them is.
const SHOAL_REACH := 2

## How near a fire has to be to sleep by it. One cell: you lie down beside it, or
## you do not lie down.
const FIRE_REACH := 1

## A cell nobody is ever standing in, so that the first comparison against it
## always differs.
const NOWHERE := Vector2i(1 << 30, 1 << 30)

@onready var _ground: Node2D = $Ground
@onready var _entities: Node2D = $Entities
@onready var _player: Player = $Entities/Player
@onready var _walls: StaticBody2D = $Walls
@onready var _highlight: Node2D = $Highlight
@onready var _hud: CanvasLayer = $HUD
@onready var _clock: Clock = $Clock
@onready var _craft: CanvasLayer = $CraftMenu
@onready var _thought: CanvasLayer = $Thought
@onready var _shoals: Node2D = $Shoals

var _crops := {}  # Vector2i -> Node2D
var _props := {}  # Vector2i -> Harvestable, only the ones standing near you
## What the world no longer looks like: cell -> the kind that is there now, or
## `Harvestable.GONE` for nothing. The only record of your work on the map, and it
## holds one entry per cell you have actually touched rather than one per cell.
var _worked := {}
var _carried := {&"wood": 0, &"stone": 0, &"herb": 0, &"fish": 0}
var _tools := {}  # Toolkit kind -> uses left; only what you have actually made
var _held := Toolkit.NONE
var _energy := MAX_ENERGY
var _day := 1
var _house: House = null
var _fires := {}  # Vector2i -> Campfire
## The cells a bridge has laid a deck over. Water as far as `World` is concerned,
## and walkable as far as your feet are, which is the whole of what a bridge is.
var _decks := {}
var _resting := false
## Where the streaming last ran, and where the hints last looked. Both start
## nowhere, so that the first frame counts as arriving somewhere.
var _chunk := NOWHERE
var _cell := NOWHERE


func _ready() -> void:
	_player.position = Grid.cell_to_world(World.START)
	_player.plant_requested.connect(_on_plant_requested)
	_player.gather_requested.connect(_on_gather_requested)
	_clear_start()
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
	_highlight.visible = _walkable(cell)
	_highlight.position = Grid.cell_to_world(cell)
	if _house:
		_house.show_inside(_house.covers(cell))

	if cell == _cell:
		return
	_cell = cell
	var chunk := _chunk_of(cell)
	if chunk != _chunk:
		_chunk = chunk
		_stream()
	_notice(cell)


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


## Clears the props off the spot you wake up on, by writing them out of the world
## before the world is first asked.
func _clear_start() -> void:
	for y in range(-CLEARING, CLEARING + 1):
		for x in range(-CLEARING, CLEARING + 1):
			var cell := World.START + Vector2i(x, y)
			if Vector2(Vector2i(x, y)).length() <= CLEARING:
				_worked[cell] = Harvestable.GONE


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


func _chunk_of(cell: Vector2i) -> Vector2i:
	return Vector2i(floori(float(cell.x) / CHUNK), floori(float(cell.y) / CHUNK))


## Brings the square of world around you into being, and lets the rest go.
##
## Three things live in that square: the props you could reach, the walls that
## make water water, and the ripples that say where the fish are. None of them is
## saved, because `World` can always say what belongs there and `_worked` says
## what you did to it.
func _stream() -> void:
	var span := (CHUNKS * 2 + 1) * CHUNK
	var live := Rect2i((_chunk - Vector2i.ONE * CHUNKS) * CHUNK,
		Vector2i(span, span))
	_stream_props(live)
	_stream_walls(live)
	_stream_shoals(live)


func _stream_props(live: Rect2i) -> void:
	for cell in _props.keys():
		if not live.has_point(cell):
			_props[cell].queue_free()
			_props.erase(cell)

	for y in range(live.position.y, live.end.y):
		for x in range(live.position.x, live.end.x):
			var cell := Vector2i(x, y)
			if _props.has(cell) or _crops.has(cell) or _fires.has(cell):
				continue
			if _house and _house.covers(cell):
				continue
			var kind: int = _worked.get(cell, World.prop_at(cell))
			if kind != Harvestable.GONE:
				_add_prop(cell, kind)
	_stand_in_front()


## The walls, as one static body rebuilt from whatever water is nearby.
##
## There used to be four of them, ringing a square field. Water is not a ring any
## more - it is a river that wanders, a sea with a coast, and ponds in a marsh -
## so the walls are worked out from the ground instead of drawn round it. Not one
## body per cell, though: each row of unwalkable cells is merged into runs first,
## which turns the river into a handful of long rectangles rather than a thousand
## little ones.
func _stream_walls(live: Rect2i) -> void:
	for old in _walls.get_children():
		_walls.remove_child(old)
		old.free()

	for y in range(live.position.y, live.end.y):
		var open := false
		var run := 0
		for x in range(live.position.x, live.end.x + 1):
			# One past the edge always counts as walkable, which is what closes
			# a run that reaches the far side.
			var solid := x < live.end.x and not _walkable(Vector2i(x, y))
			if solid and not open:
				open = true
				run = x
			elif not solid and open:
				open = false
				_add_wall(run, x, y)


func _add_wall(from_x: int, to_x: int, y: int) -> void:
	var half := Grid.TILE_SIZE * 0.5
	var rect := Rect2(Grid.cell_to_world(Vector2i(from_x, y)) - half,
		Vector2((to_x - from_x) * Grid.TILE_SIZE.x, Grid.TILE_SIZE.y))
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var collider := CollisionShape2D.new()
	collider.shape = shape
	collider.position = rect.get_center()
	_walls.add_child(collider)


func _stream_shoals(live: Rect2i) -> void:
	var spots := []
	for y in range(live.position.y, live.end.y):
		for x in range(live.position.x, live.end.x):
			var cell := Vector2i(x, y)
			if not _decks.has(cell) and World.has_shoal(cell):
				spots.append(Grid.cell_to_world(cell))
	_shoals.show_spots(spots)


func _add_prop(cell: Vector2i, kind: int) -> void:
	var prop := PropScene.instantiate()
	prop.kind = kind
	prop.position = Grid.cell_to_world(cell) + World.prop_offset(cell)
	prop.gathered.connect(_on_gathered)
	# Both of these write down what the world can no longer tell you: what this
	# cell has turned into, and that it is empty now.
	prop.became.connect(func(next: int) -> void: _worked[cell] = next)
	prop.emptied.connect(func() -> void:
		_worked[cell] = Harvestable.GONE
		_props.erase(cell))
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


func _player_cell() -> Vector2i:
	return Grid.world_to_cell(_player.position)


## Whether your feet can be somewhere. `World` says what the ground is; this adds
## the one thing the ground does not know about, which is the planks you have laid
## over it.
func _walkable(cell: Vector2i) -> bool:
	return _decks.has(cell) or World.walkable(cell)


# --------------------------------------------------------------------------
# What he notices
# --------------------------------------------------------------------------

## Points out whatever is worth pointing out about where you have just walked.
##
## Called once per cell you step into, and in order of importance: `think`
## returns whether the thought was news, so the first thing he has not worked out
## yet is the only thing he says. Everything he could notice is something this
## file already knew - which is why the tutorial needed no state of its own.
func _notice(cell: Vector2i) -> void:
	var zone := World.zone_at(cell)
	if _thought.think(StringName("zona_%d" % zone),
			World.ZONES[zone]["thought"]):
		return
	if zone == World.VADO and _thought.think(&"vado"):
		return

	for step: Vector2i in _around(1):
		var prop: Harvestable = _props.get(cell + step)
		if prop and prop.workable() and _notice_prop(prop.kind):
			return

	if _notice_water(cell):
		return
	if World.sowable(cell) and not _props.has(cell) and not _crops.has(cell) \
			and _thought.think(&"sembrar"):
		return
	if Toolkit.can_pay(_carried, House.STAGES[House.FLOOR]["costs"]) \
			and _thought.think(&"refugio"):
		return


## What to think about a prop within arm's reach: how to work it if he has never
## worked one, how to work it *better* once he owns the tool for it.
func _notice_prop(kind: int) -> bool:
	if kind == Harvestable.TREE:
		return _thought.think(&"con_hacha") if _tools.has(Toolkit.AXE) \
			else _thought.think(&"talar")
	if kind == Harvestable.ORE:
		return _thought.think(&"con_pico") if _tools.has(Toolkit.PICK) \
			else _thought.think(&"mena")
	return _thought.think(&"recoger")


func _notice_water(cell: Vector2i) -> bool:
	var sea := false
	var fresh := false
	for step: Vector2i in _around(1):
		var zone := World.zone_at(cell + step)
		if zone == World.MAR:
			sea = true
		elif zone == World.RIO or zone == World.POZA:
			fresh = true
	if not sea and not fresh:
		return false
	if _tools.has(Toolkit.ROD) and _thought.think(&"con_cana"):
		return true
	if sea and _thought.think(&"mar"):
		return true
	if fresh and _thought.think(&"rio"):
		return true
	# Only once he knows what a river is for is a bridge worth thinking about.
	return fresh and _thought.known(&"rio") and _thought.think(&"puente")


## The offsets within `reach` cells, the cell itself included. Built rather than
## listed because the two callers want different reaches.
func _around(reach: int) -> Array:
	var steps := []
	for y in range(-reach, reach + 1):
		for x in range(-reach, reach + 1):
			steps.append(Vector2i(x, y))
	return steps


# --------------------------------------------------------------------------
# Working the land
# --------------------------------------------------------------------------

func _on_plant_requested() -> void:
	var cell := _player_cell()
	# Seed only takes where the table says it does, which is the plain and the
	# marsh. The world got fifty times bigger; the farm did not.
	if not World.sowable(cell) or _crops.has(cell) or _props.has(cell) \
			or _fires.has(cell):
		return
	# The house's floor is a floor. Nothing grows on it.
	if _house and _house.covers(cell):
		return
	if not _has_energy(PLANT_ENERGY) or not _player.act(Player.PLANT):
		return
	_spend(PLANT_ENERGY)

	await _player.action_hit

	_ground.till(cell)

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
		# Nothing to work underfoot, so what is in your hands decides what that
		# key means. The rod casts a line and the hoguera goes in the ground -
		# which is why neither fishing nor lighting a fire needed a key of its
		# own.
		if _held == Toolkit.FIRE:
			_light_fire(cell)
		elif _held == Toolkit.ROD and _water_near(cell):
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
	var bare := prop.kind

	# Wait for the hands to actually arrive. `act` refused a second action, so
	# exactly one `action_hit` is coming and this cannot be left waiting.
	await _player.action_hit

	# Look the prop up again rather than trusting the one from before the wait:
	# a tree that ran out of hits freed itself while the arms were in the air.
	var still: Harvestable = _props.get(cell)
	if still:
		still.hit()

	# Having done it the hard way is the moment to think about the easy way, and
	# only then: an axe suggested before the first tree is a manual. The test is
	# that the thing you were hitting is no longer what it was - a felled tree is
	# still a prop on that cell, it is a log now, so "is it gone" would never
	# fire for the one case this is for.
	var after: Harvestable = _props.get(cell)
	if helping == Toolkit.NONE and (not after or after.kind != bare):
		if bare == Harvestable.TREE:
			_thought.think(&"hacha")
		elif bare == Harvestable.ORE:
			_thought.think(&"pico")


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
	# The one place energy leaves is the one place that can notice you are spent,
	# and the first time it does is the one moment "you need a fire" is useful.
	_player.tired = _tired()
	if _tired():
		_thought.think(&"cansado")


## Whether the day has caught up with you.
func _tired() -> bool:
	return float(_energy) / MAX_ENERGY <= TIRED_BELOW


# --------------------------------------------------------------------------
# Fishing
# --------------------------------------------------------------------------

## Whether there is any water at all within casting distance - the test for
## whether pressing the key with a rod out was even an attempt at fishing.
func _water_near(cell: Vector2i) -> bool:
	for step: Vector2i in _around(SHOAL_REACH):
		if World.watery(cell + step):
			return true
	return false


## Whether any shoal is within casting distance. Asks the world cell by cell
## rather than keeping a list, which is what lets the sea be the size it is.
func _shoal_near(cell: Vector2i) -> bool:
	for step: Vector2i in _around(SHOAL_REACH):
		if not _decks.has(cell + step) and World.has_shoal(cell + step):
			return true
	return false


## Casts a line, if there is anything down there to cast at. Bare water is refused
## before a thing is spent, the same way a stripped bush is free to poke at: the
## ripples already said where the fish are, so this is a mistake the game can
## simply decline. It still flashes, or a refusal and a dead key would look
## identical.
##
## Unlike everything else that costs energy, a cast that *is* allowed can still
## come back with nothing - and that miss has to say something too, for the same
## reason. It says it later than it used to: the cast now runs into the wait for a
## bite, so the answer arrives when the rod twitches rather than the instant the
## line hits the water.
func _cast(cell: Vector2i) -> void:
	if not _shoal_near(cell):
		_hud.deny_catch()
		return
	if not _has_energy(CAST_ENERGY) \
			or not _player.act(Toolkit.KINDS[Toolkit.ROD]["acts"]):
		return
	_spend(CAST_ENERGY)
	_wear(Toolkit.ROD)

	await _player.action_hit

	if randi() % 100 < CATCH_CHANCE:
		_on_gathered(&"fish", 1)
	else:
		_hud.deny_catch()


# --------------------------------------------------------------------------
# Fire, shelter and sleep
# --------------------------------------------------------------------------

## Puts the fire you are carrying on the ground and lights it.
func _light_fire(cell: Vector2i) -> void:
	if not _walkable(cell) or _props.has(cell) or _crops.has(cell) \
			or _fires.has(cell):
		_hud.deny_materials()
		return
	if not _has_energy(FIRE_ENERGY) \
			or not _player.act(Toolkit.KINDS[Toolkit.FIRE]["acts"]):
		return
	_spend(FIRE_ENERGY)
	# Spent when the crouch is paid for, like every other tool: what you are
	# carrying is a hearth's worth of wood, and it stops being yours here.
	_wear(Toolkit.FIRE)

	await _player.action_hit

	var fire := Campfire.new()
	fire.cell = cell
	fire.position = Grid.cell_to_world(cell)
	fire.died.connect(func() -> void: _fires.erase(cell))
	_entities.add_child(fire)
	_stand_in_front()
	_fires[cell] = fire
	_thought.think(&"hoguera_puesta")


## The fire you could lie down beside, or null.
func _fire_near(cell: Vector2i) -> Campfire:
	for step: Vector2i in _around(FIRE_REACH):
		var fire: Campfire = _fires.get(cell + step)
		if fire:
			return fire
	return null


## Sleeps until dawn, beside a fire, because there is nowhere else to sleep.
##
## This is the one rule the night got: time no longer hands your energy back and
## neither does lying down on bare ground. A fire has to be burning next to you,
## it burns one of its nights for the trouble, and a roof over the two of you is
## what makes the difference between waking up whole and waking up most of the
## way there.
func _on_rest_requested() -> void:
	# The animation and the blink are both awaited, so guard against lying down
	# twice while they play.
	if _resting:
		return
	var fire := _fire_near(_player_cell())
	if not fire:
		_hud.deny_energy()
		_thought.think(&"sin_hoguera")
		return
	if not _player.act(Player.REST):
		return
	_resting = true

	var indoors := _house != null and _house.finished() \
		and _house.covers(_player_cell())

	# He sits down, settles, and falls asleep. Only then does the screen go: the
	# old cut came a third of a second after the key, which read as a teleport.
	await _player.action_hit
	fire.burn()
	await _hud.blink()

	_clock.skip_to_dawn()
	_energy = MAX_ENERGY if indoors else int(MAX_ENERGY * ROUGH_SLEEP)
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	_resting = false
	if not indoors:
		_thought.think(&"al_raso")


## Puts up the next stage of the shelter, founding one under your feet if there is
## not one yet - or lays a bridge, if you are standing on a bank with water in
## front of you. One key, because they are the same intention: make this place
## somewhere you can be.
func _on_build_requested() -> void:
	var cell := _player_cell()

	# The bank goes first. A house on the water's edge was never going to happen,
	# and a bridge from anywhere else cannot, so there is nothing to be ambiguous
	# about.
	if not (_house and _house.covers(cell)) and _lay_bridge(cell):
		return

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


## Lays planks over the water in front of you, and says whether that is what the
## key was for. Whichever of the four sides has water with land beyond it wins;
## on a bank there is only ever one.
func _lay_bridge(cell: Vector2i) -> bool:
	for step: Vector2i in World.AROUND:
		var span := Bridge.span(cell, step)
		if span.is_empty():
			continue
		if not _pay_for(Bridge.price(span)):
			# It was a bridge you were asking for, and you could not afford it.
			# Saying so is the answer; falling through to found a house on the
			# bank would not be.
			return true
		var bridge := Bridge.new()
		bridge.cells = span
		bridge.step = step
		# Under the entities and over the ground, which is exactly where a deck
		# belongs: you walk on it, and it never hides you.
		_ground.add_child(bridge)
		for deck: Vector2i in span:
			_decks[deck] = true
		# The walls were built when those cells were still water.
		_stream()
		return true
	return false


## Whether a house centred here would fit: on ground you can stand on, with
## nothing already standing, growing or burning on it.
func _room_for_house(centre: Vector2i) -> bool:
	for cell in House.footprint(centre):
		if not World.walkable(cell) or _props.has(cell) or _crops.has(cell) \
				or _fires.has(cell):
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
	_ground.lay_floor(House.footprint(centre))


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


# --------------------------------------------------------------------------
# What you carry and what you have made
# --------------------------------------------------------------------------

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
	if _held == Toolkit.FIRE:
		_thought.think(&"hoguera_mano")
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
		_hold(kind)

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
	# The moment the bag is worth opening is the moment something in it is worth
	# making, and this is the one function that watches the bag fill up.
	for kind in Toolkit.KINDS:
		if Toolkit.affordable(_carried, kind):
			_thought.think(&"taller")
			return
```

**`scenes/player.tscn`**

```
[gd_scene load_steps=7 format=3]

[ext_resource type="Script" path="res://scripts/player.gd" id="1_player"]
[ext_resource type="Texture2D" path="res://assets/player_walk.png" id="2_player_tex"]
[ext_resource type="Texture2D" path="res://assets/player_act.png" id="3_player_act"]
[ext_resource type="Texture2D" path="res://assets/player_tool.png" id="4_player_tool"]
[ext_resource type="Texture2D" path="res://assets/player_long.png" id="5_player_long"]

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

[node name="ActTool" type="Sprite2D" parent="."]
visible = false
texture = ExtResource("4_player_tool")
hframes = 4
vframes = 3
offset = Vector2(0, -21)

[node name="ActLong" type="Sprite2D" parent="."]
visible = false
texture = ExtResource("5_player_long")
hframes = 4
vframes = 2
offset = Vector2(0, -20)

[node name="CollisionShape2D" type="CollisionShape2D" parent="."]
shape = SubResource("CircleShape2D_1")

[node name="Camera2D" type="Camera2D" parent="."]
zoom = Vector2(1, 1)
position_smoothing_enabled = true
position_smoothing_speed = 8.0
```

## Y ahora qué

El juego tiene un mundo con sitios, un maestro que va por dentro y un día que se
cierra junto al fuego. Lo siguiente que pide, si sigues, es que las zonas tengan
cosas propias que recoger: juncos en la marisma, pedernal en la cantera, hongos en
la ciénaga. Y eso, con `Harvestable.KINDS` y la columna `finds` de cada zona, es
una fila en dos tablas.
