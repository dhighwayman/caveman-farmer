# 13. Cansarse, dormir y construir una casa

La lección anterior te dio herramientas. Esta le da al día un final y al campo un
sitio al que volver:

- Cuando te queda poca energía **te cansas**: andas más despacio y no puedes
  blandir nada.
- **Dormir** hasta el amanecer. Bajo un techo recuperas todo; a la intemperie,
  menos. Y el amanecer deja de regalarte la energía por el hecho de pasar.
- Una **casa** que se levanta en tres fases — suelo, paredes, tejado — pagando
  cada una con lo que llevas encima, y que es lo primero del juego dibujado **de
  pie** en vez de visto desde arriba del todo.

Son tres piezas y se apoyan unas en otras: talar cansa, cansado no talas, dormir
arregla eso, y dormir bien necesita una casa que cuesta madera y piedra que hay
que talar. Ese círculo es el juego.

## Cansarse

Empezamos por lo más pequeño, que además es lo que da sentido a todo lo demás.

La pregunta de diseño no es «¿a partir de cuánta energía me cargo?» sino **quién
sabe ese número**. La barra de energía ya se pone roja por debajo de un tercio
desde la lección 9. Si el cansancio empezara en otro punto, la barra estaría
mintiendo: te avisaría de algo que no pasa, o pasaría algo de lo que no te avisa.

Así que el número no se copia, **se lee de la barra**. Para eso `energy_bar.gd`
necesita un nombre de clase:

**`scripts/energy_bar.gd`**

```gdscript
class_name EnergyBar
extends Control

## How much work is left in you, as a bar that empties.

const BORDER := Color(0.48, 0.40, 0.29)
const BACK := Color(0.16, 0.13, 0.10)
const FULL := Color(0.44, 0.76, 0.36)
const LOW := Color(0.82, 0.28, 0.24)

## Below this fraction the bar turns red, before you run out rather than after.
##
## `main.gd` reads it as the line where you are *tired*, rather than keeping a
## number of its own: a bar that goes red at one threshold while your legs give
## out at another would be a bar that lies.
const WARN := 0.35

var _level := 1.0


func show_level(amount: int, most: int) -> void:
	_level = 0.0 if most <= 0 else clampf(float(amount) / most, 0.0, 1.0)
	queue_redraw()


## Flashes red for "not enough". Nothing else on screen can explain why the axe
## did not swing, so the bar has to.
func deny() -> void:
	var tween := create_tween()
	tween.tween_property(self, "modulate", Color.WHITE, 0.35).from(Color(2.0, 0.5, 0.5))


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACK)
	# Floor the width so a nearly-full bar never spills over its own border.
	var inner := size - Vector2(2.0, 2.0)
	draw_rect(Rect2(Vector2.ONE, Vector2(floorf(inner.x * _level), inner.y)),
		LOW if _level <= WARN else FULL)
	draw_rect(Rect2(Vector2.ZERO, size), BORDER, false, 1.0)
```

Es el mismo `class_name` que ya llevan `Grid`, `Clock` y `Toolkit`. Añadirlo no
cambia nada de lo que hacía la barra; solo permite que otro script diga
`EnergyBar.WARN` en vez de repetir `0.35`.

Y en el jugador, el cansancio solo hace una cosa: pesar.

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
## Which walk row is showing, and the last way he turned. They are kept apart
## because they answer different questions: the row is where he is going now, and
## the flip is the last *sideways* he faced - which is what the actions use, since
## they only exist turned.
var _row := FRONT
var _facing_left := false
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
		# Wind the cycle down with the pace, or a tired caveman would trudge
		# along scrubbing his legs at full speed.
		_walk_time += delta * walk_fps * (pace / speed)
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


## Remembers which way he last turned, and points every sprite that way. The walk
## sheet only obeys it on the side row — mirroring the front or the back would move
## the hide to the other shoulder — while the action sheets always do, because they
## are only drawn turned.
func _face(left: bool) -> void:
	_facing_left = left
	_walk.flip_h = left and _row == SIDE
	_act.flip_h = left
	_act_tool.flip_h = left


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("plant"):
		plant_requested.emit()
	elif event.is_action_pressed("gather"):
		gather_requested.emit()
```

**`tired` es una variable que le ponen de fuera**, no algo que el jugador
calcule. El jugador no sabe cuánta energía tiene — eso vive en `main.gd`, que es
quien la cobra — y no le hace falta saberlo para arrastrar los pies.

**Fíjate en la línea del ciclo de andar.** Bajar la velocidad y dejar la
animación igual da un cavernícola que patina: mueve las piernas a toda prisa y
avanza despacio. Multiplicar los fotogramas por la misma fracción lo arregla, y
es el tipo de detalle que no se ve pero se nota.

Lo que **no** puedes hacer cansado se decide donde se deciden los precios, en
`main.gd`, y se decide con una sola comparación: si la acción del recurso es
`Player.SWING`, no. Eso cubre los árboles y las menas sin nombrarlos, porque son
justo los dos que se trabajan a golpes. Coger cosas del suelo y plantar siguen
funcionando, y eso es deliberado: **el cansancio tiene que estrecharte lo que
puedes hacer, no dejarte sin nada que hacer.** En la lección siguiente esa lista
gana una entrada más, y es la que mejor lo demuestra: pescar.

## Dormir

El reloj lleva desde la lección 9 sabiendo pasar de un momento al siguiente.
Ahora tiene que saber saltar a la mañana:

**`scripts/clock.gd`**

```gdscript
class_name Clock
extends CanvasModulate

## The day, as eight moments of two minutes each.
##
## It *is* a CanvasModulate rather than owning one: tinting the world is most of
## what a clock does in a game with no sky. A CanvasModulate only stains the
## canvas it belongs to, so sitting in the world layer it leaves the HUD and the
## quit dialog alone - they stay readable at midnight without any extra work.

signal phase_changed(phase: int)
signal day_changed(day: int)

const SECONDS_PER_PHASE := 120.0

## Every moment of the day: what to call it, what the world looks like then, and
## whether the sky has a moon in it.
##
## The night tints are dim but blue-shifted rather than merely dark - the blue
## channel stays about twice the red - which reads as moonlight instead of as a
## screen someone turned down. Midnight sits at a quarter of noon's brightness:
## unmistakably night, but you can still see what you are chopping.
const PHASES := [
	{"name": "Amanecer", "tint": Color(1.00, 0.84, 0.74), "night": false},
	{"name": "Mediodía", "tint": Color(1.00, 1.00, 1.00), "night": false},
	{"name": "Tarde", "tint": Color(1.00, 0.97, 0.90), "night": false},
	{"name": "Atardecer", "tint": Color(1.00, 0.76, 0.58), "night": false},
	{"name": "Anochecer", "tint": Color(0.58, 0.50, 0.62), "night": true},
	{"name": "Noche", "tint": Color(0.30, 0.34, 0.56), "night": true},
	{"name": "Medianoche", "tint": Color(0.20, 0.24, 0.46), "night": true},
	{"name": "Madrugada", "tint": Color(0.33, 0.37, 0.56), "night": true},
]

var _phase := 0
var _elapsed := 0.0
var _day := 1


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= SECONDS_PER_PHASE:
		_elapsed -= SECONDS_PER_PHASE
		_advance()

	# Slide towards the next moment's colour instead of cutting to it. Two
	# minutes is long enough that a jump would read as a bug, and the slide is
	# what makes dusk feel like dusk falling.
	var next := (_phase + 1) % PHASES.size()
	color = PHASES[_phase]["tint"].lerp(PHASES[next]["tint"],
		_elapsed / SECONDS_PER_PHASE)


## Announces the current state to whoever has just connected. A child's `_ready`
## runs *before* its parent's, so emitting from `_ready` would shout the first
## moment of the first day into an empty room.
func announce() -> void:
	phase_changed.emit(_phase)
	day_changed.emit(_day)


## Sleeps the night off: jumps to the next dawn and says so.
##
## Always a day later, even if you lie down at dawn — you slept, and a night that
## did not pass would make "wake up" a lie. It emits the same two signals
## `_advance` does, so nothing downstream has to know a night was skipped rather
## than lived through.
func skip_to_dawn() -> void:
	_phase = 0
	_elapsed = 0.0
	_day += 1
	color = PHASES[_phase]["tint"]
	phase_changed.emit(_phase)
	day_changed.emit(_day)


func _advance() -> void:
	_phase = (_phase + 1) % PHASES.size()
	phase_changed.emit(_phase)
	if _phase == 0:
		_day += 1
		day_changed.emit(_day)
```

**`skip_to_dawn` emite las mismas dos señales que `_advance`.** Es lo que permite
que nadie más se entere de que la noche se ha saltado en vez de vivirse: el HUD
cambia el día y el momento igual, y el tinte del mundo se pone en el del amanecer
de golpe porque para eso está el fundido a negro.

**Siempre suma un día**, aunque te acuestes al amanecer. Has dormido; una noche
que no pasa convertiría «despertarse» en una mentira.

Y en `main.gd`, dormir es esto:

```gdscript
func _on_rest_requested() -> void:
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
```

**Se puede dormir en cualquier sitio**, y eso es una decisión, no una concesión.
Si solo se pudiera dormir bajo techo, una partida en la que te quedas sin energía
antes de tener casa sería una partida atascada: sin energía no talas, sin talar no
hay madera, sin madera no hay casa. A la intemperie recuperas el 60%, que es
bastante para seguir y poco para conformarte.

**Y el amanecer deja de curarte.** En la lección 9 esta línea llevaba un
comentario diciendo que era temporal:

```gdscript
	# Eating and sleeping are not in the game yet, so for now the night is what
	# restores you. When they arrive, this is the line that goes.
	_energy = MAX_ENERGY
```

Ha llegado el día. Se va, y con ella la idea de que el tiempo descansa por ti.
**Que pasen las horas no es dormir.**

El fundido lo pone el HUD:

**`scripts/hud.gd`**

```gdscript
extends CanvasLayer

## Everything drawn over the world: what you carry, what you have left in you,
## where the day is, and what is in your hands.

## Forwarded from the quick bar, so `main.gd` hears about a slot being clicked
## without having to know the HUD's node names.
signal tool_picked(kind: int)

## How long the screen takes to go black when you lie down, and to come back.
const BLINK := 0.45

## What a counter flashes when it goes up. A number ticking over in a corner is
## easy to miss while you are looking at your feet.
const GAIN := Color(2.0, 1.8, 0.6)
const SHORT := Color(2.0, 0.6, 0.5)

@onready var _counts := {
	&"wood": $Panel/Box/Counters/Wood/Count,
	&"stone": $Panel/Box/Counters/Stone/Count,
	&"herb": $Panel/Box/Counters/Herb/Count,
}
@onready var _energy: EnergyBar = $Panel/Box/Energy
@onready var _dial: Control = $Clock/Box/Dial
@onready var _day: Label = $Clock/Box/Text/Day
@onready var _moment: Label = $Clock/Box/Text/Moment
@onready var _hotbar: ToolRow = $Hotbar/Slots
@onready var _fade: ColorRect = $Fade


func _ready() -> void:
	_hotbar.tool_picked.connect(tool_picked.emit)


func show_amount(resource: StringName, amount: int) -> void:
	_flash(_counts[resource], GAIN)
	_counts[resource].text = str(amount)


func show_energy(amount: int, most: int) -> void:
	_energy.show_level(amount, most)


func deny_energy() -> void:
	_energy.deny()


## Flashes what a building stage wanted and did not get. The counters rather than
## the energy bar, because those are the numbers that were short - a refusal that
## points at the wrong thing is worse than a silent one.
func deny_materials() -> void:
	for resource in _counts:
		_flash(_counts[resource], SHORT)



func show_phase(phase: int) -> void:
	_moment.text = Clock.PHASES[phase]["name"]
	_dial.show_phase(phase, Clock.PHASES[phase]["night"])


func show_day(day: int) -> void:
	_day.text = "Día %d" % day


func show_tools(tools: Dictionary, held: int) -> void:
	_hotbar.show_tools(tools, held)


## Blinks the screen black and back. Awaited, so whoever is sleeping wakes up
## while the screen is dark and the night lands as a cut rather than as teleport.
func blink() -> void:
	var down := create_tween()
	down.tween_property(_fade, "color", Color(0.0, 0.0, 0.0, 1.0), BLINK)
	await down.finished
	# The way back is not awaited: the world is already the next morning, and
	# there is no reason to make you wait to walk around in it.
	create_tween().tween_property(_fade, "color", Color(0.0, 0.0, 0.0, 0.0), BLINK)


## Flashes a label back down from `tone`. A number ticking over in a corner is
## easy to miss while you are looking at your feet.
func _flash(label: Label, tone: Color) -> void:
	var tween := create_tween()
	tween.tween_property(label, "modulate", Color.WHITE, 0.3).from(tone)
```

**`blink()` espera la mitad y no espera la otra.** El `await` de la ida es lo que
hace que despiertes con la pantalla ya negra, así que la noche entra como un corte
y no como un teletransporte. La vuelta no se espera a propósito: cuando el mundo
ya es la mañana siguiente, no hay ninguna razón para tenerte parado mirando cómo
aclara.

**Las dos negativas están juntas y son distintas.** Que te falte energía enrojece
la barra; que te falten materiales enrojece los contadores. Una negativa que
señala al sitio equivocado es peor que el silencio, porque te manda a mirar donde
no está el problema.

## La casa, en tres fases

Ya sabes cómo va esto: los recursos son una tabla, los momentos del día son una
tabla, las herramientas son una tabla. Las fases de la casa también.

| Fase | Cuesta | Y de energía |
| --- | --- | --- |
| Suelo | 8 piedra + 2 madera | 10 |
| Paredes | 14 madera | 14 |
| Tejado | 10 hierba + 4 madera | 12 |

Los materiales no están repartidos al azar: **piedras debajo, troncos de pie,
paja encima**. Es lo que hace que puedas leer la tabla sin que nadie te la
explique, y de paso lo que convierte los arbustos — la única fuente renovable de
hierbas del juego — en el cuello de botella del tejado.

**Escena → Nueva escena** no hace falta esta vez: la casa es un `Node2D` con un
script, y `main.gd` la crea con `House.new()` igual que la barra rápida creaba sus
casillas.

**`scripts/house.gd`**

```gdscript
class_name House
extends Node2D

## The shelter, put up in three goes: a stone floor, log walls, a thatch roof.
##
## Same shape as the props and the tools — the three stages are one behaviour with
## three sets of numbers, so `STAGES` is the whole design and how far down it you
## are is a single integer. Only a finished house is worth sleeping in, which is
## what makes the last stage feel like arriving somewhere.
##
## Walls and roof are drawn rather than sprited: a hut is a box and a pitched roof,
## and drawing it parametrically means the same code works whatever `SIZE` is.
##
## It is drawn **at an angle**, not from straight above, because everything else in
## the game is: the trees show their trunks, the caveman is seen from a high three
## quarters. A roof seen from directly overhead is a rectangle, and a rectangle with
## a seam down it reads as a crate however good the straw on it is. So the hut
## stands up: the footprint is where it meets the ground, the walls rise *up the
## screen* from their ground lines, and the roof spans from the back wall's top to
## the front wall's, overhanging both.

## How many cells on a side. Odd, so it can be centred on the cell you are
## standing on when you found it — you build the house around yourself.
const SIZE := 3

const FLOOR := 0
const WALLS := 1
const ROOF := 2
## Nothing left to build.
const DONE := 3

## What each stage takes out of your bag and out of you. The materials are the
## obvious ones — stones underfoot, logs standing up, straw overhead — which is
## what lets you read the costs without a legend, and the energy is priced so that
## no stage fits in a single tired afternoon.
const STAGES := [
	{"name": "Suelo", "costs": {&"stone": 8, &"wood": 2}, "energy": 10},
	{"name": "Paredes", "costs": {&"wood": 14}, "energy": 14},
	{"name": "Tejado", "costs": {&"herb": 10, &"wood": 4}, "energy": 12},
]

## The logs and the straw, imported from art_src/ by `import_art.py house`. Both
## are strips and tiles meant to repeat, which is why this node turns texture
## repeating on - a `draw_texture_rect` that tiles needs it.
const WALL_TEX := preload("res://assets/hut_wall.png")
const THATCH_TEX := preload("res://assets/hut_thatch.png")

const DOORWAY := Color(0.13, 0.10, 0.08)
const WALL_EDGE := Color(0.20, 0.13, 0.09)

## The front wall faces you and gets the light; the two sides turn away from it and
## the back wall is seen from the inside, in its own shade. Three values on the same
## logs are what make the box read as a box.
const WALL_FRONT := Color(1.00, 0.98, 0.94)
const WALL_SIDE := Color(0.74, 0.72, 0.72)
const WALL_BACK := Color(0.58, 0.58, 0.62)

## The far slope is tinted down and the near one left alone. The value break along
## the ridge is what makes the eye read a pitch - more than any amount of texture
## does, which is why the real straw still needs this.
## Both slopes are taken down a little from the straw's own brightness: the sheet
## came back a saturated gold that shouts next to the field's greens.
const ROOF_FAR := Color(0.58, 0.59, 0.64)
const ROOF_NEAR := Color(0.96, 0.93, 0.86)
const RIDGE := Color(0.34, 0.26, 0.15)
const EAVES_SHADE := Color(0.10, 0.12, 0.08, 0.35)

## What the near slope fades to at the eaves, and in how many steps. Thatch is laid
## in courses from the ridge down, so stepping the tone down the slope is both the
## shading and the courses - one flat tint over a hundred pixels of straw reads as a
## painted ramp however good the texture is.
const ROOF_EAVES := Color(0.72, 0.70, 0.68)
const COURSES := 4

## The pole along the ridge, and its lashings. Straight off the generated panel,
## and it earns its place: it is the one line that says the two slopes meet there
## rather than the roof simply changing colour.
const POLE := Color(0.44, 0.43, 0.41)
const POLE_DARK := Color(0.28, 0.27, 0.26)
const POLE_H := 4.0

## How tall the walls stand **up the screen** from the ground line they sit on, how
## thick the two side walls are seen almost edge-on, and the doorway they leave.
## The height is what the whole three-quarter reading rests on: at zero the hut is
## a floor plan again.
const WALL_H := 20.0
const WALL_THICK := 8.0
const DOOR := 20.0

## The roof, all measured from the walls it sits on. It overhangs the sides by
## `EAVES`, its ridge floats `RIDGE_RISE` above the back wall, and it narrows by
## `RIDGE_INSET` on the way up, which is the hip that stops it reading as a flat
## lid. `FAR_SLOPE` is the sliver of the back pitch you can still see over the
## ridge from this height - small, but it is what says there is another side.
const EAVES := 6.0
const RIDGE_RISE := 6.0
const RIDGE_INSET := 6.0
const FAR_SLOPE := 8.0
const FAR_INSET := 7.0

## How far down the front wall the eaves come. A few pixels, so the roof rests on
## the wall instead of hovering over it - and no more, because the rest of that
## wall is where the doorway is, and a house you cannot see the door of does not
## read as one.
const EAVES_DROP := 5.0
## How much of the roof is left standing while you are under it, so you can see
## yourself indoors, and how long it takes to get out of the way.
const ROOF_INSIDE := 0.25
const FADE := 0.18

## Which cell the house is centred on. Set it before adding the node to the tree.
var origin := Vector2i.ZERO

var _built := 0
var _roof := 1.0
var _roof_wanted := 1.0
var _fade: Tween


## Every cell a house centred here would cover. Static because the check for
## whether there is room has to happen *before* there is a house to ask.
static func footprint(centre: Vector2i) -> Array:
	var cells := []
	var reach := SIZE / 2
	for y in range(-reach, reach + 1):
		for x in range(-reach, reach + 1):
			cells.append(centre + Vector2i(x, y))
	return cells


func _ready() -> void:
	# Founding the house *is* laying its floor, so it arrives with one stage done.
	_built = 1
	# Without this, a tiled `draw_texture_rect` draws one stretched copy.
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED


## Which stage comes next, or `DONE`.
func next_stage() -> int:
	return _built if _built < STAGES.size() else DONE


func finished() -> bool:
	return _built >= STAGES.size()


func advance() -> void:
	_built += 1
	queue_redraw()


func covers(cell: Vector2i) -> bool:
	var away := cell - origin
	var reach := SIZE / 2
	return absi(away.x) <= reach and absi(away.y) <= reach


## Fades the roof while you are under it. Without this the house would be a place
## you can only be told you are inside of.
func show_inside(inside: bool) -> void:
	var wanted := ROOF_INSIDE if inside else 1.0
	if is_equal_approx(_roof_wanted, wanted):
		return
	_roof_wanted = wanted
	if _fade:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_method(_set_roof, _roof, wanted, FADE)


func _set_roof(value: float) -> void:
	_roof = value
	queue_redraw()


func _draw() -> void:
	var span := Vector2(SIZE, SIZE) * Grid.TILE_SIZE
	var plot := Rect2(-span * 0.5, span)
	if _built > WALLS:
		_draw_walls(plot)
	if _built > ROOF:
		_draw_roof(plot)


## The box, standing up. Each wall is drawn from the ground line it stands on and
## rises `WALL_H` up the screen from there, which is the whole of the trick: the
## back wall's ground line is the plot's far edge, so it climbs *out* of the
## footprint, and the front wall's is the near edge, so it climbs *into* it and
## hides the strip of floor closest to you. That difference is the depth.
func _draw_walls(plot: Rect2) -> void:
	# The two sides first, so the front wall's ends cover where they meet it.
	for side in [plot.position.x, plot.end.x - WALL_THICK]:
		_logs(Rect2(Vector2(side, plot.position.y - WALL_H),
			Vector2(WALL_THICK, plot.size.y + WALL_H)), WALL_SIDE)

	_logs(Rect2(Vector2(plot.position.x, plot.position.y - WALL_H),
		Vector2(plot.size.x, WALL_H)), WALL_BACK)

	# The front, in two pieces with the doorway between them.
	var gap := (plot.size.x - DOOR) * 0.5
	var front := plot.end.y - WALL_H
	_logs(Rect2(Vector2(plot.position.x, front), Vector2(gap, WALL_H)), WALL_FRONT)
	_logs(Rect2(Vector2(plot.end.x - gap, front), Vector2(gap, WALL_H)), WALL_FRONT)

	# The dark of the doorway, so the gap reads as a way in rather than as a
	# missing piece of wall. It stops short of the ground line, leaving a sill:
	# a doorway drawn to the very bottom looks like the wall is simply broken.
	draw_rect(Rect2(Vector2(plot.position.x + gap, front),
		Vector2(DOOR, WALL_H - 2.0)), DOORWAY)


func _logs(band: Rect2, tone: Color) -> void:
	draw_texture_rect(WALL_TEX, band, true, tone)
	draw_rect(band, WALL_EDGE, false, 1.0)


## Real straw over both pitches, the near one big and the far one a sliver above
## the ridge. The texture runs its courses from ridge to eaves - down the slope,
## which from here is down the screen - and that is the one thing the first
## hand-drawn version got wrong: laid across, thatch reads as decking.
func _draw_roof(plot: Rect2) -> void:
	var eaves_y := plot.end.y - WALL_H + EAVES_DROP
	var ridge_y := plot.position.y - WALL_H - RIDGE_RISE
	var eaves_x := plot.size.x * 0.5 + EAVES
	var ridge_x := plot.size.x * 0.5 - RIDGE_INSET

	# A shadow across the front wall under the eaves, so the roof sits on the wall
	# rather than being painted onto it.
	draw_rect(Rect2(Vector2(-eaves_x + 2.0, eaves_y), Vector2(eaves_x * 2.0 - 4.0, 3.0)),
		Color(EAVES_SHADE, EAVES_SHADE.a * _roof))

	# The sliver of the far pitch that clears the ridge from this height.
	_thatch(PackedVector2Array([
		Vector2(-ridge_x + FAR_INSET, ridge_y - FAR_SLOPE),
		Vector2(ridge_x - FAR_INSET, ridge_y - FAR_SLOPE),
		Vector2(ridge_x, ridge_y), Vector2(-ridge_x, ridge_y)]), ROOF_FAR)

	# The near pitch, in courses that darken towards the eaves.
	for course in COURSES:
		var from := float(course) / COURSES
		var to := float(course + 1) / COURSES
		var top_x := lerpf(ridge_x, eaves_x, from)
		var bottom_x := lerpf(ridge_x, eaves_x, to)
		_thatch(PackedVector2Array([
			Vector2(-top_x, lerpf(ridge_y, eaves_y, from)),
			Vector2(top_x, lerpf(ridge_y, eaves_y, from)),
			Vector2(bottom_x, lerpf(ridge_y, eaves_y, to)),
			Vector2(-bottom_x, lerpf(ridge_y, eaves_y, to))]),
			ROOF_NEAR.lerp(ROOF_EAVES, to))

	_draw_ridge_pole(ridge_x, ridge_y)

	var edge := Color(RIDGE, RIDGE.a * _roof)
	draw_line(Vector2(-eaves_x, eaves_y), Vector2(eaves_x, eaves_y), edge, 1.0)
	draw_line(Vector2(-ridge_x, ridge_y), Vector2(-eaves_x, eaves_y), edge, 1.0)
	draw_line(Vector2(ridge_x, ridge_y), Vector2(eaves_x, eaves_y), edge, 1.0)


## The ridge pole and the two lashings holding it down.
func _draw_ridge_pole(ridge_x: float, ridge_y: float) -> void:
	var pole := Rect2(Vector2(-ridge_x - 1.0, ridge_y - POLE_H * 0.5),
		Vector2(ridge_x * 2.0 + 2.0, POLE_H))
	draw_rect(pole, Color(POLE, _roof))
	# One dark line along the underside rather than an outline all round: a log lit
	# from above is a band of light with a shadow under it, and drawing the shadow
	# is what rounds it.
	draw_rect(Rect2(Vector2(pole.position.x, pole.end.y - 1.0),
		Vector2(pole.size.x, 1.0)), Color(POLE_DARK, _roof))
	for at in [-0.45, 0.0, 0.45]:
		draw_rect(Rect2(Vector2(ridge_x * at - 1.0, pole.position.y - 1.0),
			Vector2(2.0, POLE_H + 2.0)), Color(POLE_DARK, _roof))


## Straw over any shape, tiled at the size it was drawn. The UVs are normalised, so
## dividing by the texture's size is what stops one 32x32 tile being stretched over
## the whole roof - and taking them from the same origin for every piece is what
## makes the courses line up where two pitches meet.
func _thatch(points: PackedVector2Array, tone: Color) -> void:
	var size := THATCH_TEX.get_size()
	var uvs := PackedVector2Array()
	for point in points:
		uvs.append(point / size)
	draw_colored_polygon(points, Color(tone, _roof), uvs, THATCH_TEX)
```

**`footprint()` es `static`.** Tiene que serlo: la pregunta «¿cabe una casa aquí?»
se hace *antes* de que exista una casa a la que preguntárselo. Es el mismo motivo
por el que `Toolkit.can_pay` es estática.

**`SIZE` es impar** para que la casa se pueda centrar en la casilla que estás
pisando. Construyes la casa **a tu alrededor**, que es más natural que colocarla
delante y tener que adivinar hacia dónde crece.

**`_built` cuenta fases hechas, no fases pendientes.** Fundar la casa *es* echar
el suelo, así que nace con una hecha, y `next_stage()` traduce ese número a lo que
toca. Un solo entero para todo el estado de la casa.

### No tiene colisión

Como los árboles, y por la misma razón que se explicaba en la lección 8: si las
paredes empujaran, habría que resolver qué pasa cuando te quedas dentro, y la
casilla activa sigue siendo la que pisas. Se atraviesan las paredes.

Es el punto más flojo de la lección y conviene decirlo en voz alta. Lo que hace
que la casa se sienta un sitio y no un dibujo es otra cosa: **el tejado se aparta
cuando estás debajo.** Un `Tween` sobre un `float` que el `_draw` mira, y de
repente estar dentro se ve.

### Dibujarla de pie

Aquí hay una lección que costó dos intentos. La primera versión dibujaba la casa
**desde arriba del todo**: un rectángulo de piedra, un marco de troncos y encima
un rectángulo de paja partido por una raya. No parecía una choza. Parecía una
caja de fruta.

Y el problema no era la paja: era el punto de vista. Todo lo demás en este juego
está dibujado **en ángulo** — los árboles enseñan el tronco, el cavernícola se ve
en tres cuartos. Un tejado visto desde el cenit es un rectángulo, y un rectángulo
con una costura sigue siendo un rectángulo por buena que sea la textura.

Así que la casa se pone de pie. La regla que lo hace funcionar cabe en una frase:
**cada muro arranca de la línea de suelo que le toca y sube por la pantalla desde
ahí.**

```gdscript
	for side in [plot.position.x, plot.end.x - WALL_THICK]:
		_logs(Rect2(Vector2(side, plot.position.y - WALL_H),
			Vector2(WALL_THICK, plot.size.y + WALL_H)), WALL_SIDE)

	_logs(Rect2(Vector2(plot.position.x, plot.position.y - WALL_H),
		Vector2(plot.size.x, WALL_H)), WALL_BACK)
```

El muro **trasero** apoya en el borde lejano del solar, así que se sale de él por
arriba. El **delantero** apoya en el borde cercano, así que se mete dentro y tapa
la franja de suelo más próxima a ti. Esa diferencia *es* la profundidad: no hay
proyección isométrica ni matemática de cámara, solo dos líneas de suelo
distintas.

Los tres muros van con la misma textura de troncos y **tres tonos**: el de
delante te mira y recibe la luz, los dos laterales se apartan de ella, y el de
atrás se ve por dentro. Tres valores sobre el mismo dibujo es lo que hace que una
caja se lea como una caja.

### El tejado, en hiladas y con viga

Sobre esos muros va un tejado que también tiene reglas propias:

**La paja baja del caballete al alero.** Un tejado se cubre en hileras que van
cuesta abajo, y desde aquí eso son trazos **verticales**. Dibujarlos cruzados es
dibujar tablones — fue el error de la primera versión y sigue siéndolo.

**Hiladas, no un tono plano.** La vertiente cercana mide más de cien píxeles de
alto; pintada de un solo color es una rampa. Se dibuja en cuatro bandas que se
oscurecen hacia el alero, y esas bandas son a la vez el sombreado y las hileras
de paja de verdad.

**Y una viga en el caballete.** Sale del panel de paja generado, que trae una
tranca gris atada con cuerdas, y se gana el sitio: es la única línea que dice que
ahí **se juntan dos vertientes** en vez de que el tejado cambie de color. Por
encima de ella asoma una franja estrecha y más oscura de la vertiente de atrás,
que es lo poco que se ve de ella desde esta altura.

Un detalle técnico que hace falta para todo esto: un trapecio no se puede pintar
con `draw_texture_rect`, que solo sabe de rectángulos. Se pinta con
`draw_colored_polygon`, y ahí hay una trampa que cuesta encontrar — **las UV van
normalizadas**:

```gdscript
func _thatch(points: PackedVector2Array, tone: Color) -> void:
	var size := THATCH_TEX.get_size()
	var uvs := PackedVector2Array()
	for point in points:
		uvs.append(point / size)
	draw_colored_polygon(points, Color(tone, _roof), uvs, THATCH_TEX)
```

Dividir el punto por el tamaño de la textura es lo que evita que un tile de 32x32
se estire sobre el tejado entero. Y tomar las UV **desde el mismo origen** en
todas las piezas es lo que hace que las hiladas casen donde se encuentran las dos
vertientes, en vez de partirse en la juntura.

Y un tercer detalle que no es de dibujo sino de lectura: **el alero no baja hasta
abajo.** Se queda unos píxeles por debajo del canto del muro delantero, lo justo
para que el tejado se apoye en él, y deja a la vista el resto de esa pared con su
puerta. Un tejado que tapa la casa entera esconde justo lo que la identifica como
casa.

### Fundar la casa

El suelo no se dibuja: **se cambian las casillas**, igual que plantar cambia la
hierba por tierra labrada. Y la textura ya la tienes — `assets/tile_rock.png` se
importó en su día y llevaba desde entonces sin usarse. Ese es el sentido de tener
tiles de sobra.

```gdscript
func _found_house(centre: Vector2i) -> void:
	_house = House.new()
	_house.origin = centre
	_house.position = Grid.cell_to_world(centre)
	_entities.add_child(_house)
	for cell in House.footprint(centre):
		_tiles[cell].texture = ROCK
```

Va en `Entities`, que es el nodo con `y_sort_enabled` desde la lección 4, así que
la casa se ordena con todo lo demás: si estás detrás, la pared te tapa; si estás
delante, la tapas tú. Eso sale gratis por estar en el sitio correcto.

### Pagar una fase

```gdscript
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
```

**Las dos mitades se comprueban antes de gastar ninguna.** Si cobrases los
materiales y luego descubrieras que no llegas de energía, la fase no se haría y la
madera ya no estaría: pagarías dos veces por el mismo tejado. Es el mismo cuidado
que `_on_gather_requested` tiene desde la lección 9 con `act()`.

Y **hay que estar dentro** para seguir construyendo. Una casa que se termina desde
el otro lado del campo es una entrada de menú, no un sitio.

### El arte

Las paredes y el tejado son **texturas de verdad**, y salieron de pedirle esto a un
generador de imágenes — tres piezas en una sola imagen, sin texto y sin fondo,
vistas desde arriba en la misma perspectiva ligera que los árboles del juego:

```
Top-down pixel art sprite sheet, three separate pieces in a row on a plain
flat background, no text, no labels:
1) a square patch of stone-slab hut floor,
2) a straight segment of stacked-log wall seen from above,
3) a straight segment of golden thatch roof seen from above.
Stone-age hut, hand-painted pixel art, warm earthy palette, soft top-down
lighting, each piece drawn as a tileable square, clear dark outlines.
```

**Las tres piezas en una imagen y no en tres**, porque `import_art.py` escala todos
los fotogramas de una hoja con **un factor común**, y es eso lo que mantiene las
proporciones entre ellas. En tres imágenes cada una se escalaría por su cuenta y la
pared acabaría midiendo lo mismo que el tejado.

El resultado se importa con un modo nuevo:

```
python3 tools/import_art.py house art_src/tu-imagen.png
```

Y de ahí salen `assets/tile_hut_floor.png`, `assets/hut_wall.png` y
`assets/hut_thatch.png`. Escribir ese modo dio **tres sorpresas**, y las tres
merecen contarse porque ninguna se ve venir leyendo el código.

**El fondo no era gris.** El importador quita el fondo aprendiendo los tonos del
borde y rellenando hacia dentro, pero solo acepta fondos **neutros** — y con razón,
porque es lo que devuelven los generadores casi siempre y es lo que protege los
marrones cálidos que hay *dentro* de los sprites. Esta hoja volvió sobre un gris
cálido, `(149, 137, 121)`, con 28 de diferencia entre canales. El test de
neutralidad lo rechazó, no se quitó nada, y la imagen entera llegó como un solo
panel.

La tentación es subir el umbral. Sería un error: ese mismo umbral es lo que evita
que el relleno se coma la piel del cavernícola o la corteza de los troncos en las
otras hojas. Así que en vez de aflojarlo, hay un keyer nuevo al lado que **mide** el
color del borde en vez de suponerlo:

```python
    base = [sorted(p[c] for p in border)[len(border) // 2] for c in range(3)]

    def is_backdrop(px):
        return px[3] != 0 and all(abs(px[c] - base[c]) <= tol for c in range(3))
```

Medir es mejor que suponer. Lo que no puede es ser lo de siempre sin reimportar
todo el arte del juego y revisarlo pieza por pieza.

**El caballete no funcionó.** El panel de la paja trae un palo largo por el medio,
que es justo lo que le da al tejado su cumbrera, y la idea era sacarlo como una
cuarta pieza girada 90 grados. Reducido a una tira de 32 píxeles, las ataduras de
paja que lo cruzan caen **cada ocho píxeles** y el palo se lee como una escalera.

Así que no se saca. En pantalla la cumbrera son dos píxeles de línea oscura entre
dos vertientes, y a ese tamaño una línea dibujada lo hace mejor que cualquier
textura. El dibujo no se desperdicia: es lo que te dice que el tejado *tiene*
cumbrera, y por eso la paja se recorta **a un lado** del palo y no a través de él.

**Y las motas negras.** El primer recorte de la paja salía salpicado de puntos
negros que luego se repetían por todo el tejado. Venían del contorno oscuro del
propio panel: el recorte llegaba justo al borde y el cuantizador se quedaba unos
cuantos de esos píxeles. Se arregla recortando más adentro, y es un fallo que solo
se ve **repitiendo la textura**, nunca mirando el fichero de 32x32.

De ahí que las tres piezas se comprueben tileadas 3x3 antes de darlas por buenas.

Con las texturas puestas, lo que queda de dibujo en `house.gd` es la **geometría y
los dos tonos**: `draw_texture_rect` con `tile = true` repite la paja y los troncos,
y las vertientes se tiñen distinto igual que antes. La lección del apartado
anterior sigue en pie, solo que ahora la aplica la paja de verdad en vez de unas
rayas.

Un detalle que muerde: `draw_texture_rect` con `tile = true` **no repite nada** si
el nodo no tiene el repetido de texturas activado. Es una línea en `_ready`:

```gdscript
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
```

Sin ella se dibuja una sola copia estirada, y cuesta un rato entender por qué la
paja parece derretida.

## Lo que se enteran los demás

El taller gana una línea con **lo que cuesta la siguiente fase de la casa**. Esa línea existe porque una casa cuyo precio hay que
adivinar es una casa que nadie construye:

**`scripts/craft_menu.gd`**

```gdscript
extends CanvasLayer

## The workshop: who you are, what you carry, and what you can make of it.
##
## One screen rather than three, because a character sheet, an inventory and a
## crafting bench all answer the same question — what have I got. It stops the
## world while it is open, like the quit dialog, and for the same reason: reading
## a list is not something to do while the day turns.
##
## The four recipe rows are built here rather than laid out in the scene, so
## `Toolkit.KINDS` decides how many there are.

signal craft_requested(kind: int)
signal tool_picked(kind: int)

const COST_TONE := Color(1.0, 1.0, 1.0, 0.65)

@onready var _counts := {
	&"wood": $Center/Panel/Box/Columns/Bag/Counters/Wood/Count,
	&"stone": $Center/Panel/Box/Columns/Bag/Counters/Stone/Count,
	&"herb": $Center/Panel/Box/Columns/Bag/Counters/Herb/Count,
}
@onready var _shelter: Label = $Center/Panel/Box/Columns/Bench/Shelter
@onready var _tools: ToolRow = $Center/Panel/Box/Columns/Bag/Tools
@onready var _recipes: VBoxContainer = $Center/Panel/Box/Columns/Bench/Recipes
@onready var _day: Label = $Center/Panel/Box/Columns/Who/Day
@onready var _energy: Control = $Center/Panel/Box/Columns/Who/Energy
@onready var _close: Button = $Center/Panel/Box/Footer/Close

var _buttons := {}  # Toolkit kind -> Button
var _was_focused: Control = null


func _ready() -> void:
	visible = false
	_close.pressed.connect(close)
	_tools.tool_picked.connect(tool_picked.emit)
	for kind in Toolkit.KINDS:
		_recipes.add_child(_build_recipe(kind))


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if not (event.is_action_pressed("craft") or event.is_action_pressed("ui_cancel")):
		return
	close()
	# Consumed, or the same Escape would go on to open the quit dialog.
	get_viewport().set_input_as_handled()


func open() -> void:
	_was_focused = get_viewport().gui_get_focus_owner()
	visible = true
	get_tree().paused = true
	# Focus the first thing you could actually make, so the keyboard works
	# without reaching for the mouse. Nothing to make: nothing to focus.
	for kind in _buttons:
		if not _buttons[kind].disabled:
			_buttons[kind].grab_focus()
			return
	_close.grab_focus()


func close() -> void:
	visible = false
	get_tree().paused = false
	if _was_focused:
		_was_focused.grab_focus()


## Everything on the screen at once, because everything on it comes from the same
## place and there is no point letting the halves drift apart.
func show_state(carried: Dictionary, tools: Dictionary, held: int,
		energy: int, most: int, day: int, house: House) -> void:
	for resource in _counts:
		_counts[resource].text = str(carried[resource])
	_tools.show_tools(tools, held)
	_day.text = "Día %d" % day
	_energy.show_level(energy, most)
	_shelter.text = _shelter_text(house)
	for kind in _buttons:
		# Greyed either because the bag is short, or because the one you carry is
		# already as good as new: a worn tool and a fresh one of the same kind is
		# not a choice worth having, so making one you own renews it instead.
		_buttons[kind].disabled = (not Toolkit.affordable(carried, kind)
			or tools.get(kind, 0) >= Toolkit.KINDS[kind]["uses"])


## What building the shelter would cost you next. The workshop is where you come
## to ask what you can afford, and a house you have to guess the price of is a
## house nobody builds.
static func _shelter_text(house: House) -> String:
	var stage := House.FLOOR if not house else house.next_stage()
	if stage == House.DONE:
		return "Terminado. Duerme dentro."
	return "%s: %s" % [House.STAGES[stage]["name"],
		Toolkit.bill(House.STAGES[stage]["costs"])]


func _build_recipe(kind: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)

	var icon := ToolSlot.new()
	icon.kind = kind
	icon.in_bar = false
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)

	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 0)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var title := Label.new()
	title.text = Toolkit.KINDS[kind]["name"]
	var cost := Label.new()
	cost.text = Toolkit.cost_text(kind)
	cost.modulate = COST_TONE
	text.add_child(title)
	text.add_child(cost)
	row.add_child(text)

	var button := Button.new()
	button.text = "Crear"
	button.custom_minimum_size.x = 52.0
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# `bind` is what lets four identical buttons share one handler: each carries
	# the kind it is for, so nothing has to work out which row was pressed.
	button.pressed.connect(craft_requested.emit.bind(kind))
	row.add_child(button)
	_buttons[kind] = button

	return row
```

Y de paso `Toolkit` se reordena un poco. `cost_text` y `affordable` trabajaban con
una herramienta; ahora las fases de la casa se pagan en los mismos materiales, así
que debajo de las dos hay una función que trabaja con **una factura**:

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
		"uses": 20, "helps": Harvestable.GONE, "acts": Player.NONE,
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

Las instrucciones del menú principal se enteran solas de las teclas nuevas, porque
desde la lección 12 son una tabla:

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

## Las teclas nuevas

**Proyecto → Ajustes del proyecto → Input Map**, dos acciones más:

| Acción | Tecla |
| --- | --- |
| `build` | `B` |
| `rest` | `R` |

## Y el que lo cobra todo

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
@onready var _craft: CanvasLayer = $CraftMenu

var _tiles := {}  # Vector2i -> Sprite2D
var _crops := {}  # Vector2i -> Node2D
var _props := {}  # Vector2i -> Harvestable
var _carried := {&"wood": 0, &"stone": 0, &"herb": 0}
var _tools := {}  # Toolkit kind -> uses left; only what you have actually made
var _held := Toolkit.NONE
var _energy := MAX_ENERGY
var _day := 1
var _house: House = null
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

Lo que ha crecido, y por qué donde está:

**`_tired()` es una función y no una variable.** Se calcula de `_energy` cada vez
que se pregunta, así que no puede quedarse desfasada. Y `_spend()` es el único
sitio que se lo cuenta al jugador, porque `_spend()` es el único sitio por el que
la energía se va — la misma razón por la que era el único sitio que la cobraba.

**Abrir el taller y construir están en `main.gd`; cerrar el taller no.** Ya pasaba
en la lección 12 y sigue pasando: el taller pausa el árbol, y un nodo pausado no
recibe teclas.

**`_resting` protege un `await`.** Entre que la pantalla empieza a fundirse y que
amanece pasa medio segundo en el que la `R` sigue respondiendo, y dos noches
solapadas darían dos días y una energía que depende de cuál acabe última.

## Compruébalo

Pulsa **F5** y entra al campo.

1. Tala y rompe cosas hasta que la barra de energía se ponga **roja**. En cuanto
   lo hace, el cavernícola **anda más despacio** y `E` sobre un árbol ya no hace
   nada: la barra parpadea en rojo y ahí se queda.
2. Con la barra roja, coge un tronco del suelo. **Eso sí funciona.**
3. Pulsa `R` en medio del campo. Fundido a negro, amanece, un día más, y la
   energía sube al **60%** — ya no estás cansado, pero tampoco nuevo.
4. Espera a que pase un día entero sin dormir (o mira el contador de días). La
   energía **no** se recupera sola.
5. Junta 8 piedras y 2 maderas, ponte en un claro y pulsa `B`. Aparece un suelo
   de piedra de 3x3 a tu alrededor.
6. Sin salirte de él, `B` otra vez con 14 maderas: paredes, con una puerta en la
   fila de abajo. Y otra vez con 10 hierbas y 4 maderas: tejado.
7. Sal andando y ponte **debajo** de la casa. Se ve entera y de pie: la pared de
   delante con su puerta, el tejado apoyado encima y la viga cruzando el
   caballete. Ponte **encima** y te tapa, como te taparía un árbol.
8. Vuelve a entrar: el tejado **se aparta** y te ves dentro.
9. Pulsa `R` dentro. Amanece con la energía **al 100%**.

Si construyes la casa, duermes dentro y amaneces al 100% mientras el mismo `R` a
la intemperie te deja al 60%, está todo en su sitio.

## Ficheros al terminar

**`scenes/hud.tscn`**

```
[gd_scene load_steps=8 format=3]

[ext_resource type="Script" path="res://scripts/hud.gd" id="1_hud"]
[ext_resource type="Script" path="res://scripts/tool_row.gd" id="7_row"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_wood.png" id="2_wood"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_stone.png" id="3_stone"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_herb.png" id="4_herb"]
[ext_resource type="Script" path="res://scripts/energy_bar.gd" id="5_energy"]
[ext_resource type="Script" path="res://scripts/clock_dial.gd" id="6_dial"]

[node name="HUD" type="CanvasLayer"]
script = ExtResource("1_hud")

[node name="Panel" type="PanelContainer" parent="."]
offset_left = 4.0
offset_top = 4.0
offset_right = 4.0
offset_bottom = 4.0

[node name="Box" type="VBoxContainer" parent="Panel"]
layout_mode = 2
theme_override_constants/separation = 4

[node name="Counters" type="HBoxContainer" parent="Panel/Box"]
layout_mode = 2
theme_override_constants/separation = 10

[node name="Wood" type="HBoxContainer" parent="Panel/Box/Counters"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Counters/Wood"]
layout_mode = 2
texture = ExtResource("2_wood")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Counters/Wood"]
layout_mode = 2
text = "0"
vertical_alignment = 1

[node name="Stone" type="HBoxContainer" parent="Panel/Box/Counters"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Counters/Stone"]
layout_mode = 2
texture = ExtResource("3_stone")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Counters/Stone"]
layout_mode = 2
text = "0"
vertical_alignment = 1

[node name="Herb" type="HBoxContainer" parent="Panel/Box/Counters"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Counters/Herb"]
layout_mode = 2
texture = ExtResource("4_herb")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Counters/Herb"]
layout_mode = 2
text = "0"
vertical_alignment = 1

[node name="Energy" type="Control" parent="Panel/Box"]
custom_minimum_size = Vector2(0, 7)
layout_mode = 2
script = ExtResource("5_energy")

[node name="Clock" type="PanelContainer" parent="."]
anchors_preset = 1
anchor_left = 1.0
anchor_right = 1.0
offset_left = -4.0
offset_top = 4.0
offset_right = -4.0
offset_bottom = 4.0
grow_horizontal = 0

[node name="Box" type="HBoxContainer" parent="Clock"]
layout_mode = 2
theme_override_constants/separation = 6

[node name="Dial" type="Control" parent="Clock/Box"]
custom_minimum_size = Vector2(32, 32)
layout_mode = 2
script = ExtResource("6_dial")

[node name="Text" type="VBoxContainer" parent="Clock/Box"]
layout_mode = 2
theme_override_constants/separation = 2
alignment = 1

[node name="Day" type="Label" parent="Clock/Box/Text"]
layout_mode = 2
text = "Día 1"

[node name="Moment" type="Label" parent="Clock/Box/Text"]
layout_mode = 2
text = "Amanecer"

[node name="Hotbar" type="PanelContainer" parent="."]
anchors_preset = 7
anchor_left = 0.5
anchor_top = 1.0
anchor_right = 0.5
anchor_bottom = 1.0
offset_top = -4.0
offset_bottom = -4.0
grow_horizontal = 2
grow_vertical = 0

[node name="Slots" type="HBoxContainer" parent="Hotbar"]
layout_mode = 2
theme_override_constants/separation = 4
script = ExtResource("7_row")

[node name="Fade" type="ColorRect" parent="."]
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
mouse_filter = 2
color = Color(0, 0, 0, 0)
```

**`scenes/craft_menu.tscn`**

```
[gd_scene load_steps=9 format=3]

[ext_resource type="Script" path="res://scripts/craft_menu.gd" id="1_craft"]
[ext_resource type="Script" path="res://scripts/tool_row.gd" id="2_row"]
[ext_resource type="Script" path="res://scripts/energy_bar.gd" id="3_energy"]
[ext_resource type="Texture2D" path="res://assets/player_walk.png" id="4_player"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_wood.png" id="5_wood"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_stone.png" id="6_stone"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_herb.png" id="7_herb"]

[sub_resource type="AtlasTexture" id="AtlasTexture_portrait"]
atlas = ExtResource("4_player")
region = Rect2(0, 0, 24, 36)

[node name="CraftMenu" type="CanvasLayer"]
layer = 9
process_mode = 3
script = ExtResource("1_craft")

[node name="Dim" type="ColorRect" parent="."]
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
color = Color(0, 0, 0, 0.6)

[node name="Center" type="CenterContainer" parent="."]
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2

[node name="Panel" type="PanelContainer" parent="Center"]
layout_mode = 2

[node name="Box" type="VBoxContainer" parent="Center/Panel"]
layout_mode = 2
theme_override_constants/separation = 8

[node name="Title" type="Label" parent="Center/Panel/Box"]
layout_mode = 2
theme_override_font_sizes/font_size = 14
text = "Taller"
horizontal_alignment = 1

[node name="Columns" type="HBoxContainer" parent="Center/Panel/Box"]
layout_mode = 2
theme_override_constants/separation = 16
alignment = 1

[node name="Who" type="VBoxContainer" parent="Center/Panel/Box/Columns"]
layout_mode = 2
theme_override_constants/separation = 4

[node name="Heading" type="Label" parent="Center/Panel/Box/Columns/Who"]
layout_mode = 2
text = "Cavernícola"

[node name="Portrait" type="TextureRect" parent="Center/Panel/Box/Columns/Who"]
custom_minimum_size = Vector2(48, 72)
layout_mode = 2
texture = SubResource("AtlasTexture_portrait")
expand_mode = 1
stretch_mode = 5

[node name="Day" type="Label" parent="Center/Panel/Box/Columns/Who"]
layout_mode = 2
text = "Día 1"

[node name="Energy" type="Control" parent="Center/Panel/Box/Columns/Who"]
custom_minimum_size = Vector2(72, 7)
layout_mode = 2
script = ExtResource("3_energy")

[node name="Bag" type="VBoxContainer" parent="Center/Panel/Box/Columns"]
layout_mode = 2
theme_override_constants/separation = 4

[node name="Heading" type="Label" parent="Center/Panel/Box/Columns/Bag"]
layout_mode = 2
text = "Mochila"

[node name="Counters" type="VBoxContainer" parent="Center/Panel/Box/Columns/Bag"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Wood" type="HBoxContainer" parent="Center/Panel/Box/Columns/Bag/Counters"]
layout_mode = 2
theme_override_constants/separation = 4

[node name="Icon" type="TextureRect" parent="Center/Panel/Box/Columns/Bag/Counters/Wood"]
layout_mode = 2
texture = ExtResource("5_wood")
stretch_mode = 3

[node name="Count" type="Label" parent="Center/Panel/Box/Columns/Bag/Counters/Wood"]
custom_minimum_size = Vector2(18, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Name" type="Label" parent="Center/Panel/Box/Columns/Bag/Counters/Wood"]
layout_mode = 2
text = "madera"
vertical_alignment = 1

[node name="Stone" type="HBoxContainer" parent="Center/Panel/Box/Columns/Bag/Counters"]
layout_mode = 2
theme_override_constants/separation = 4

[node name="Icon" type="TextureRect" parent="Center/Panel/Box/Columns/Bag/Counters/Stone"]
layout_mode = 2
texture = ExtResource("6_stone")
stretch_mode = 3

[node name="Count" type="Label" parent="Center/Panel/Box/Columns/Bag/Counters/Stone"]
custom_minimum_size = Vector2(18, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Name" type="Label" parent="Center/Panel/Box/Columns/Bag/Counters/Stone"]
layout_mode = 2
text = "piedra"
vertical_alignment = 1

[node name="Herb" type="HBoxContainer" parent="Center/Panel/Box/Columns/Bag/Counters"]
layout_mode = 2
theme_override_constants/separation = 4

[node name="Icon" type="TextureRect" parent="Center/Panel/Box/Columns/Bag/Counters/Herb"]
layout_mode = 2
texture = ExtResource("7_herb")
stretch_mode = 3

[node name="Count" type="Label" parent="Center/Panel/Box/Columns/Bag/Counters/Herb"]
custom_minimum_size = Vector2(18, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Name" type="Label" parent="Center/Panel/Box/Columns/Bag/Counters/Herb"]
layout_mode = 2
text = "hierba"
vertical_alignment = 1

[node name="Name" type="Label" parent="Center/Panel/Box/Columns/Bag/Counters/Fish"]
layout_mode = 2
text = "pescado"
vertical_alignment = 1

[node name="ToolsHeading" type="Label" parent="Center/Panel/Box/Columns/Bag"]
layout_mode = 2
text = "Herramientas"

[node name="Tools" type="HBoxContainer" parent="Center/Panel/Box/Columns/Bag"]
layout_mode = 2
theme_override_constants/separation = 4
script = ExtResource("2_row")

[node name="Bench" type="VBoxContainer" parent="Center/Panel/Box/Columns"]
layout_mode = 2
theme_override_constants/separation = 4

[node name="Heading" type="Label" parent="Center/Panel/Box/Columns/Bench"]
layout_mode = 2
text = "Crafteo"

[node name="Recipes" type="VBoxContainer" parent="Center/Panel/Box/Columns/Bench"]
layout_mode = 2
theme_override_constants/separation = 4

[node name="ShelterHeading" type="Label" parent="Center/Panel/Box/Columns/Bench"]
layout_mode = 2
text = "Refugio"

[node name="Shelter" type="Label" parent="Center/Panel/Box/Columns/Bench"]
layout_mode = 2
text = "Sin empezar"

[node name="Footer" type="HBoxContainer" parent="Center/Panel/Box"]
layout_mode = 2
theme_override_constants/separation = 10

[node name="Hint" type="Label" parent="Center/Panel/Box/Footer"]
layout_mode = 2
size_flags_horizontal = 3
text = "1-4 coge una herramienta. Craftear una que ya llevas la deja nueva."
vertical_alignment = 1

[node name="Close" type="Button" parent="Center/Panel/Box/Footer"]
custom_minimum_size = Vector2(56, 0)
layout_mode = 2
text = "Cerrar"
```

**`scenes/main.tscn`**

```
[gd_scene format=3 uid="uid://cunr3b5g8jare"]

[ext_resource type="Script" uid="uid://hexjxobnbboy" path="res://scripts/main.gd" id="1_main"]
[ext_resource type="Script" uid="uid://br8dkad2hgwt0" path="res://scripts/highlight.gd" id="2_highlight"]
[ext_resource type="PackedScene" path="res://scenes/player.tscn" id="3_player"]
[ext_resource type="PackedScene" path="res://scenes/quit_dialog.tscn" id="4_quit"]
[ext_resource type="PackedScene" path="res://scenes/hud.tscn" id="5_hud"]
[ext_resource type="Script" uid="uid://bg6t0pes637td" path="res://scripts/clock.gd" id="6_clock"]
[ext_resource type="PackedScene" path="res://scenes/craft_menu.tscn" id="7_craft"]

[node name="Main" type="Node2D" unique_id=2028791780]
script = ExtResource("1_main")

[node name="Clock" type="CanvasModulate" parent="." unique_id=1399128379]
script = ExtResource("6_clock")

[node name="Ground" type="Node2D" parent="." unique_id=530614623]

[node name="Highlight" type="Node2D" parent="." unique_id=1404450633]
script = ExtResource("2_highlight")

[node name="Entities" type="Node2D" parent="." unique_id=1318997843]
y_sort_enabled = true

[node name="Player" parent="Entities" unique_id=1660768600 instance=ExtResource("3_player")]

[node name="HUD" parent="." unique_id=918535596 instance=ExtResource("5_hud")]

[node name="QuitDialog" parent="." unique_id=250188503 instance=ExtResource("4_quit")]
leaves_to = "res://scenes/menu.tscn"

[node name="CraftMenu" parent="." unique_id=2044189491 instance=ExtResource("7_craft")]
```

## Y ahora qué

La hoguera sigue siendo la única de las cuatro herramientas que no hace nada, y
ahora hay una casa donde poner algo de comer, y nada que poner. Eso ya no es un
hueco: es una frase a medio terminar, y la lección siguiente la acaba — el río
lleva agua desde la lección 5 y la caña sigue sin servir para nada.

- **Cocinar y comer.** Pescado + hoguera = algo que recupera energía sin tener que
  perder un día durmiendo. Es la pieza que convierte el pescado en comida y la
  hoguera en un mueble.
- **Que las paredes empujen.** Con un `StaticBody2D` por tramo y la puerta abierta,
  la casa pasa de dibujo a sitio. Lo que hay que resolver antes es qué le pasa a
  la casilla activa cuando ya no puedes pisar donde apuntas.
- **Más de una casa, o una más grande.** `SIZE` es una constante y `footprint()`
  no sabe cuánto vale, así que ampliar el refugio no toca el dibujo.
- **Guardar la partida.** Ahora sí duele cerrar: hay una casa. `_carried`,
  `_tools`, `_energy`, el día, y el `origin` y las fases de la casa. Ocho valores
  y un `JSON`.
