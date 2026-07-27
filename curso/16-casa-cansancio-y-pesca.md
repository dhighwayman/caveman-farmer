# 16. Cansarse, dormir, construir una casa y pescar

La lección anterior te dio herramientas. Esta le da al día un final y al campo un
sitio al que volver:

- Cuando te queda poca energía **te cansas**: andas más despacio y no puedes
  blandir nada.
- **Dormir** hasta el amanecer. Bajo un techo recuperas todo; a la intemperie,
  menos. Y el amanecer deja de regalarte la energía por el hecho de pasar.
- Una **casa** que se levanta en tres fases — suelo, paredes, tejado — pagando
  cada una con lo que llevas encima.
- **Peces en el río**, y una caña que por fin sirve para algo.

Son cuatro piezas y se apoyan unas en otras: talar cansa, cansado no talas,
dormir arregla eso, y dormir bien necesita una casa que cuesta madera y piedra
que hay que talar. Ese círculo es el juego.

## Cansarse

Empezamos por lo más pequeño, que además es lo que da sentido a todo lo demás.

La pregunta de diseño no es «¿a partir de cuánta energía me cargo?» sino **quién
sabe ese número**. La barra de energía ya se pone roja por debajo de un tercio
desde la lección 12. Si el cansancio empezara en otro punto, la barra estaría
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

## The three actions, in the order their rows sit in player_act.png.
const SWING := 0
const PICK := 1
const PLANT := 2

## Frames per action, and which of them is the one that lands.
const ACTION_FRAMES := 4
const IMPACT := 2

## Not doing anything in particular.
const NONE := -1

## Set from `main.gd` when the energy bar goes red. All it does here is slow you
## down; what you can no longer *do* while tired is priced where the prices are.
var tired := false

@onready var _walk: Sprite2D = $Walk
@onready var _act: Sprite2D = $Act

var _walk_time := 0.0
var _action := NONE
var _action_time := 0.0
var _landed := false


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


func _face(left: bool) -> void:
	_walk.flip_h = left
	_act.flip_h = left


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
justo los dos que se trabajan a golpes. Coger cosas del suelo, plantar y pescar
siguen funcionando, y eso es deliberado: **el cansancio tiene que estrecharte lo
que puedes hacer, no dejarte sin nada que hacer.**

## Dormir

El reloj lleva desde la lección 12 sabiendo pasar de un momento al siguiente.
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

**Y el amanecer deja de curarte.** En la lección 12 esta línea llevaba un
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

## What a counter flashes when it goes up, and what the fish counter flashes when
## the line comes back empty. Bright for a gain, cold for a miss - the same place
## on screen answering "did that work" either way.
const GAIN := Color(2.0, 1.8, 0.6)
const MISS := Color(0.45, 0.60, 0.85)
const SHORT := Color(2.0, 0.6, 0.5)

@onready var _counts := {
	&"wood": $Panel/Box/Counters/Wood/Count,
	&"stone": $Panel/Box/Counters/Stone/Count,
	&"herb": $Panel/Box/Counters/Herb/Count,
	&"fish": $Panel/Box/Counters/Fish/Count,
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


## The line came back empty. Nothing changed, so the flash *is* the news.
func deny_catch() -> void:
	_flash(_counts[&"fish"], MISS)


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

**Las tres negativas están juntas y son distintas.** Que te falte energía enrojece
la barra; que te falten materiales enrojece los contadores; que la caña vuelva
vacía enfría el contador de pescado. Una negativa que señala al sitio equivocado
es peor que el silencio, porque te manda a mirar donde no está el problema.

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
## Walls and roof are drawn rather than sprited, for now: a hut seen from above is
## a frame, a band and a slope, and drawing it parametrically means the same code
## works whatever `SIZE` is.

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

## The far slope is tinted down and the near one left alone, because a thatch laid
## at one brightness is a crate seen from above. The value break along the ridge is
## what makes the eye read a pitch - more than any amount of texture does, which is
## why the real straw still needs this.
## Both slopes are taken down a little from the straw's own brightness: the sheet
## came back a saturated gold that shouts next to the field's greens.
const ROOF_FAR := Color(0.66, 0.67, 0.72)
const ROOF_NEAR := Color(0.92, 0.88, 0.80)
const RIDGE := Color(0.34, 0.26, 0.15)
const EAVES_SHADE := Color(0.10, 0.12, 0.08, 0.35)

## How thick the walls are drawn, and how wide the doorway they leave. The
## thickness is the wall strip's own height, so the logs land at the size they
## were drawn at instead of being squashed into a band that does not fit them.
const WALL_THICK := 12.0
const DOOR := 16.0

## How far the roof overhangs its walls, and how much of the front it leaves
## uncovered. That strip is the whole trick: a roof drawn over everything hides
## the doorway, and a house you cannot see the door of does not read as one. It
## has to clear `WALL_THICK`, or the front wall ends up half under the eaves.
const EAVES := 4.0
const FRONT := 14.0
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
		# Overhangs on three sides and stops short of the fourth, leaving the
		# front wall and its doorway in view.
		_draw_roof(Rect2(plot.position - Vector2(EAVES, EAVES),
			Vector2(plot.size.x + EAVES * 2.0, plot.size.y + EAVES - FRONT)))


## Four bands around the edge, with the bottom one broken for a doorway. Drawn as
## rectangles rather than one outlined rect because the gap is the whole point:
## a house you cannot walk out of the front of reads as a box.
func _draw_walls(walls: Rect2) -> void:
	var gap := (walls.size.x - DOOR) * 0.5
	for band in [
		Rect2(walls.position, Vector2(walls.size.x, WALL_THICK)),
		Rect2(walls.position, Vector2(WALL_THICK, walls.size.y)),
		Rect2(Vector2(walls.end.x - WALL_THICK, walls.position.y),
			Vector2(WALL_THICK, walls.size.y)),
		Rect2(Vector2(walls.position.x, walls.end.y - WALL_THICK),
			Vector2(gap, WALL_THICK)),
		Rect2(Vector2(walls.end.x - gap, walls.end.y - WALL_THICK),
			Vector2(gap, WALL_THICK)),
	]:
		draw_texture_rect(WALL_TEX, band, true)
		draw_rect(band, WALL_EDGE, false, 1.0)

	# The dark of the doorway, so the gap reads as a way in rather than as a
	# missing piece of wall.
	draw_rect(Rect2(Vector2(walls.position.x + gap, walls.end.y - WALL_THICK),
		Vector2(DOOR, WALL_THICK)), DOORWAY)


## Real straw, tiled, with the far slope tinted down. The texture runs its courses
## from ridge to eaves — vertically, seen from above — which is the one thing the
## first hand-drawn version got wrong: laid across, thatch reads as decking.
func _draw_roof(roof: Rect2) -> void:
	var ridge := roof.position.y + roof.size.y * 0.55
	var far := Rect2(roof.position, Vector2(roof.size.x, ridge - roof.position.y))
	var near := Rect2(Vector2(roof.position.x, ridge),
		Vector2(roof.size.x, roof.end.y - ridge))

	# A shadow on the ground under the eaves, so the roof sits above the wall
	# rather than being painted onto it.
	draw_rect(Rect2(Vector2(roof.position.x + 1.0, roof.end.y),
		Vector2(roof.size.x - 2.0, 3.0)), Color(EAVES_SHADE, EAVES_SHADE.a * _roof))

	draw_texture_rect(THATCH_TEX, far, true, Color(ROOF_FAR, _roof))
	draw_texture_rect(THATCH_TEX, near, true, Color(ROOF_NEAR, _roof))

	draw_line(Vector2(roof.position.x, ridge), Vector2(roof.end.x, ridge),
		Color(RIDGE, RIDGE.a * _roof), 2.0)
	draw_rect(roof, Color(RIDGE, RIDGE.a * _roof), false, 1.0)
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

Como los árboles, y por la misma razón que se explicaba en la lección 11: si las
paredes empujaran, habría que resolver qué pasa cuando te quedas dentro, y la
casilla activa sigue siendo la que pisas. Se atraviesan las paredes.

Es el punto más flojo de la lección y conviene decirlo en voz alta. Lo que hace
que la casa se sienta un sitio y no un dibujo es otra cosa: **el tejado se aparta
cuando estás debajo.** Un `Tween` sobre un `float` que el `_draw` mira, y de
repente estar dentro se ve.

### Dibujar un tejado

Aquí hay una lección que costó un intento. La primera versión pintaba el tejado
como un rectángulo con **líneas horizontales** de paja y una raya al medio. El
resultado no parecía una choza: parecía una tarima, o una caja de fruta vista
desde arriba.

Dos cosas lo arreglaron, y las dos son sobre cómo se lee un volumen en dos
dimensiones:

**La paja va en vertical.** Un tejado se cubre en hileras que bajan del caballete
al alero, y visto desde arriba eso son trazos **verticales**. Dibujarlos cruzados
es dibujar tablones.

**Dos tonos, no uno.** La vertiente de atrás se aparta de la luz y la de delante
la recibe; el salto de valor en el caballete es lo que hace que el ojo vea una
pendiente. Textura no: **contraste**. Con las dos vertientes del mismo color
puedes dibujar toda la paja del mundo y seguirá siendo una tapa plana.

Y un tercer detalle que no es de dibujo sino de lectura: **el tejado no cubre todo
el frente.** Deja asomar la última franja de pared, con su puerta. Un tejado que
tapa la casa entera esconde justo lo que la identifica como casa.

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

Va en `Entities`, que es el nodo con `y_sort_enabled` desde la lección 6, así que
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
que `_on_gather_requested` tiene desde la lección 12 con `act()`.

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

## Peces en el río

El río está ahí desde la lección 7 y no ha servido para nada más que para cerrar
el campo. Ahora tiene peces.

### Dónde están

Con el mismo truco del hash que reparte las flores y los recursos, sobre los dos
anillos de agua más cercanos:

```gdscript
const SHOAL_RINGS := [2, 3]
const SHOAL_CHANCE := 9
```

**Los dos más cercanos y no los cuatro**, porque la orilla es impasable: un banco
de peces en el anillo de fuera sería una promesa que la ribera no puede cumplir.
Y fijos por casilla en vez de sorteados, para que un tramo de orilla que aprendes
que es bueno **siga siendo bueno**.

### Que se vean

**`scripts/shoals.gd`**

```gdscript
extends Node2D

## Where the fish are, drawn as rings spreading on the water.
##
## Drawn rather than sprited because a shoal is not a shape, it is a movement —
## and because this is the one thing on screen that has to say "something is alive
## under there" without ever showing a fish. It is also what stops fishing from
## being a key you press anywhere along the bank: the river tells you where.

## Seconds a ring takes to spread out and fade, how many are spreading at once,
## and how far they get.
const PERIOD := 2.4
const RINGS := 3
const REACH := 11.0

const TONE := Color(0.80, 0.91, 0.96)

var _spots: Array[Vector2] = []
var _time := 0.0


func show_spots(spots: Array) -> void:
	_spots.assign(spots)
	set_process(not _spots.is_empty())
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	for i in _spots.size():
		for ring in RINGS:
			# Stagger by ring so each shoal always has one ring on its way out,
			# and by shoal so the whole river does not pulse in time.
			var age := fmod(_time / PERIOD + float(ring) / RINGS + i * 0.37, 1.0)
			draw_arc(_spots[i], REACH * age, 0.0, TAU, 16,
				Color(TONE, (1.0 - age) * 0.5), 1.0)
```

Ondas que se abren y se desvanecen, no peces. Es lo único de la pantalla que tiene
que decir «aquí abajo hay algo vivo» sin mostrar nunca un pez, y una imagen quieta
no puede decir eso.

**Los dos desfases del `fmod` son el truco entero.** Uno por anillo, para que cada
banco tenga siempre una onda de camino y no parpadee; y otro por banco, para que
el río no lata todo a la vez como un metrónomo.

Y es lo que convierte pescar en un **sitio** en vez de en un permiso: sin las
ondas, la caña sería una tecla que funciona en cualquier punto de la orilla y da
igual dónde te pongas.

### Pescar

Aquí hay una decisión de las que ahorran mucho trabajo. Pescar **no lleva tecla
propia**: es la `E` de siempre.

```gdscript
	var prop: Harvestable = _props.get(cell)
	if not prop or not prop.workable():
		if _held == Toolkit.ROD and _on_the_bank(cell):
			_cast(cell)
		return
```

Primero lo que pisas, y si ahí no hay nada que trabajar y llevas la caña en la
mano y estás en la orilla, entonces es un lanzamiento. **La prioridad hace que no
haya ambigüedad**: con un tronco a los pies recoges el tronco, y si no, pescas.

`_on_the_bank` es la última fila de hierba del campo. No es una regla inventada:
la ribera es impasable desde la lección 7, así que esa fila **es** lo más cerca
del agua que se puede estar.

Lanzar es lo único del juego que puede salir mal:

```gdscript
	var chance := CATCH_AT_SHOAL if _shoal_near(cell) else CATCH_ELSEWHERE
	if randi() % 100 < chance:
		_on_gathered(&"fish", 1)
	else:
		_hud.deny_catch()
```

75% junto a un banco, 20% en cualquier otro sitio. Y **el fallo tiene que decir
algo**, porque una caña rota y una caña que no pica se ven exactamente igual: no
pasa nada. De ahí el destello frío en el contador de pescado.

Fíjate también en que **pescar no cansa lo bastante para prohibírselo a un
cansado**. Al revés: es lo que se puede hacer cuando ya no puedes talar. Eso es lo
que convierte el cansancio en un cambio de plan y no en una pausa.

### El icono del pez

Los otros tres contadores salieron de `import_art.py icons`. Este no, y merece un
párrafo porque es el mismo tipo de decisión que el resto del arte:

**`tools/make_icons.py`**

```python
#!/usr/bin/env python3
"""Draws the HUD icons that no generated image gave us, into assets/ui/.

The other three counters came out of `import_art.py icons`, from art_src/. The
fish is here because asking a model for one 24x24 counter icon, keying out what
came back and fixing it is more work than placing 200 pixels — the same trade
`make_font.py` makes for its glyphs.

Written as one string per row, one character per pixel. Describing the shape as
geometry was tried first and abandoned: an ellipse and a wedge at this size come
out as a blob, because there are not enough pixels for a curve to be a curve.
Twenty rows you can read is better than a formula you cannot picture.

`import_art.py`'s `outline()` draws the border, which is why the art below is
22x22 and the file that lands is 24x24 — the outline grows it by one a side.

    python3 tools/make_icons.py            # write the PNGs
    python3 tools/make_icons.py preview    # print them as text instead

"""

import os
import sys

from import_art import ink_of, outline, write_png

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
UI = os.path.join(ROOT, "assets", "ui")

# Lit from above like every other sprite in the game: the pale belly along the
# bottom is what makes the fish read as round rather than as a leaf. Three flat
# bands and no ramp between them, because at this size a gradient is mud.
PALETTE = {
    ".": (0, 0, 0, 0),
    "d": (72, 130, 158, 255),    # back
    "s": (112, 178, 200, 255),   # flank
    "l": (176, 222, 234, 255),   # belly
    "e": (246, 250, 253, 255),   # eye
}

# Facing left, tail to the right. The fork in the tail is the one detail worth
# spending pixels on: it is what says "fish" rather than "pebble".
FISH = [
    "......................",
    "......................",
    "......................",
    "......................",
    "......................",
    "........ddd...........",
    "......ddddddd......ddd",
    "...ddddddddddd....dddd",
    "..ddddddddddddd..dddd.",
    ".sssesssssssssssss....",
    ".ssssssssssssssss.....",
    ".ssssssssssssssss.....",
    ".llllllllllllllllll...",
    "..lllllllllllll..llll.",
    "...lllllllllll....llll",
    "......lllllll......lll",
    "........lll...........",
    "......................",
    "......................",
    "......................",
    "......................",
    "......................",
]

ICONS = [("icon_fish", FISH)]


def to_frame(rows):
    width = len(rows[0])
    assert all(len(row) == width for row in rows), "rows are not the same length"
    return [[PALETTE[ch] for ch in row] for row in rows]


def preview(rows):
    """Prints the art back with the transparent pixels blanked, so a row that is
    one character out is visible instead of merely wrong."""
    for row in rows:
        print("  " + row.replace(".", " "))


def main():
    if len(sys.argv) > 1 and sys.argv[1] == "preview":
        for name, rows in ICONS:
            print(name)
            preview(rows)
        return
    for name, rows in ICONS:
        ink = ink_of([tone[:3] for key, tone in PALETTE.items() if key != "."])
        write_png(os.path.join(UI, name + ".png"), outline(to_frame(rows), ink))


if __name__ == "__main__":
    main()
```

Pedirle a un modelo un icono de 24x24, quitarle el fondo pintado y arreglar lo que
vuelva es más trabajo que **colocar doscientos píxeles**. Es exactamente la
cuenta que hace `make_font.py` con sus glifos.

Y se escribe como una rejilla de caracteres y no como geometría porque **la
geometría se probó primero y salió mal**: una elipse y una cuña a este tamaño dan
un borrón, porque no hay píxeles suficientes para que una curva sea una curva.
Veinte filas que puedes leer valen más que una fórmula que no puedes imaginarte.

De ahí también el modo `preview`: una fila con un carácter de más o de menos es un
fallo invisible en el fichero y evidente en la pantalla.

## Lo que se enteran los demás

El taller gana el pescado en la mochila y una línea con **lo que cuesta la
siguiente fase de la casa**. Esa línea existe porque una casa cuyo precio hay que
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
	&"fish": $Center/Panel/Box/Columns/Bag/Counters/Fish/Count,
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
## bag, `uses` how many jobs it survives before it breaks, and `helps` which
## harvestable it halves the energy of — `Harvestable.GONE` for the two whose job
## is not in the game yet.
const KINDS := {
	FIRE: {"name": "Hoguera", "costs": {&"wood": 1, &"herb": 1},
		"uses": 20, "helps": Harvestable.GONE},
	AXE: {"name": "Hacha", "costs": {&"wood": 1, &"stone": 2},
		"uses": 30, "helps": Harvestable.TREE},
	PICK: {"name": "Pico", "costs": {&"wood": 1, &"stone": 2},
		"uses": 30, "helps": Harvestable.ORE},
	ROD: {"name": "Caña", "costs": {&"wood": 1, &"herb": 1},
		"uses": 25, "helps": Harvestable.GONE},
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

Las instrucciones del menú principal se enteran solas de las teclas nuevas, porque
desde la lección 15 son una tabla:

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
	["E / F", "Con la caña, pescar desde la orilla del río"],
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

## What a cast takes out of you, and how often the line comes back with something
## - much better where the river ripples, or the ripples would be decoration.
const CAST_ENERGY := 2
const CATCH_AT_SHOAL := 75
const CATCH_ELSEWHERE := 20

## How near a shoal has to be, in cells, to count as fishing at it.
const SHOAL_REACH := 4

## Which of the border's rings hold fish, and roughly what fraction of them does,
## as a percentage. The two nearest rings only: a shoal you cannot reach from the
## last row of grass would be a promise the bank does not keep.
const SHOAL_RINGS := [2, 3]
const SHOAL_CHANCE := 9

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
			var noise := absi((cell.x * 45589) ^ (cell.y * 196613)) % 100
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
		if _held == Toolkit.ROD and _on_the_bank(cell):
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


## Whether you are standing somewhere you could cast from: the last row of grass
## before the bank. The bank itself is impassable, so this is as close to the
## water as anyone gets, and it is what makes "fish from the shore" a place rather
## than a permission.
func _on_the_bank(cell: Vector2i) -> bool:
	if not Grid.in_bounds(cell, GRID_SIZE):
		return false
	return (cell.x == 0 or cell.y == 0
		or cell.x == GRID_SIZE.x - 1 or cell.y == GRID_SIZE.y - 1)


## Whether any of the river's shoals is within casting distance.
func _shoal_near(cell: Vector2i) -> bool:
	for spot in _fishing:
		if absi(spot.x - cell.x) <= SHOAL_REACH and absi(spot.y - cell.y) <= SHOAL_REACH:
			return true
	return false


## Casts a line. Unlike everything else that costs energy, this one can come back
## with nothing - so the miss has to say something, or an empty line and a broken
## rod would look identical.
func _cast(cell: Vector2i) -> void:
	if not _has_energy(CAST_ENERGY) or not _player.act(Player.PICK):
		return
	_spend(CAST_ENERGY)
	_wear(Toolkit.ROD)

	await _player.action_hit

	var chance := CATCH_AT_SHOAL if _shoal_near(cell) else CATCH_ELSEWHERE
	if randi() % 100 < chance:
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

Lo que ha crecido, y por qué donde está:

**`_tired()` es una función y no una variable.** Se calcula de `_energy` cada vez
que se pregunta, así que no puede quedarse desfasada. Y `_spend()` es el único
sitio que se lo cuenta al jugador, porque `_spend()` es el único sitio por el que
la energía se va — la misma razón por la que era el único sitio que la cobraba.

**Abrir el taller y construir están en `main.gd`; cerrar el taller no.** Ya pasaba
en la lección 15 y sigue pasando: el taller pausa el árbol, y un nodo pausado no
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
7. Sal andando. El tejado se ve entero. Vuelve a entrar: **se aparta** y te ves
   dentro.
8. Pulsa `R` dentro. Amanece con la energía **al 100%**.
9. Craftea una caña (`I`, y `1`-`4` para cogerla), vete al borde del campo junto
   al río y busca las **ondas** en el agua. Pulsa `E` mirando al agua desde la
   última fila de hierba: unas veces sacas un pez y otras no. Lejos de las ondas,
   casi nunca.
10. Abre el taller: el pescado tiene su contador, y debajo de las recetas dice
    qué fase de la casa toca y lo que cuesta.

Si construyes la casa, duermes dentro y amaneces al 100% mientras el mismo `R` a
la intemperie te deja al 60%, está todo en su sitio.

## Ficheros al terminar

**`scenes/hud.tscn`**

```
[gd_scene load_steps=9 format=3]

[ext_resource type="Script" path="res://scripts/hud.gd" id="1_hud"]
[ext_resource type="Script" path="res://scripts/tool_row.gd" id="7_row"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_fish.png" id="8_fish"]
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

[node name="Fish" type="HBoxContainer" parent="Panel/Box/Counters"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Counters/Fish"]
layout_mode = 2
texture = ExtResource("8_fish")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Counters/Fish"]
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
[gd_scene load_steps=10 format=3]

[ext_resource type="Script" path="res://scripts/craft_menu.gd" id="1_craft"]
[ext_resource type="Script" path="res://scripts/tool_row.gd" id="2_row"]
[ext_resource type="Script" path="res://scripts/energy_bar.gd" id="3_energy"]
[ext_resource type="Texture2D" path="res://assets/player_walk.png" id="4_player"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_wood.png" id="5_wood"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_stone.png" id="6_stone"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_herb.png" id="7_herb"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_fish.png" id="8_fish"]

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

[node name="Fish" type="HBoxContainer" parent="Center/Panel/Box/Columns/Bag/Counters"]
layout_mode = 2
theme_override_constants/separation = 4

[node name="Icon" type="TextureRect" parent="Center/Panel/Box/Columns/Bag/Counters/Fish"]
layout_mode = 2
texture = ExtResource("8_fish")
stretch_mode = 3

[node name="Count" type="Label" parent="Center/Panel/Box/Columns/Bag/Counters/Fish"]
custom_minimum_size = Vector2(18, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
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
[ext_resource type="Script" uid="uid://ccjeygbke682l" path="res://scripts/shoals.gd" id="8_shoals"]

[node name="Main" type="Node2D" unique_id=2028791780]
script = ExtResource("1_main")

[node name="Clock" type="CanvasModulate" parent="." unique_id=1399128379]
script = ExtResource("6_clock")

[node name="Ground" type="Node2D" parent="." unique_id=530614623]

[node name="Shoals" type="Node2D" parent="." unique_id=1485892007]
script = ExtResource("8_shoals")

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
ahora hay pescado crudo en la mochila y una casa donde ponerla. Eso ya no es un
hueco: es una frase a medio terminar.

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
