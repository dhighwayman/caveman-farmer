# 14. Pensar en dibujos

Al terminar esta lección, el cavernícola cae en la cuenta de las cosas. La
primera vez que tiene delante un árbol o una roca, piensa que golpeándolo le
dará madera o piedra; la primera vez que llega al solar con algo que pide, que
puede empezar a construir. Y la primera vez que llevas en la bolsa lo bastante para el suelo de la casa, el
mundo se frena un instante, suena un leve aviso y arriba de la pantalla aparece
una losa de roca con cinco pictogramas, unida a él por tres puntos: piedra, más,
madera, flecha, parcela. «Ya llevo para el suelo: va allí, en el sitio marcado.»
No lo vuelve a pensar nunca.

Piensa en los mismos dibujos que la lección anterior usaba para los bocadillos
de la casa. Las palabras llegarán en la lección 19, cuando aprenda a decir en
voz alta lo que ahora sólo piensa.

## Los pensamientos

Crea `scripts/thought.gd`. Dos reglas lo sostienen:

- **Un pensamiento es una fila** de `HINTS`. Cada fila tiene `draws`, los
  pictogramas de `Bubble.GLYPHS` de izquierda a derecha, y `says`, lo mismo en
  palabras, que de momento no se enseña: en la lección 19 aprenderá a decir en
  voz alta las filas que la tienen. Hasta entonces es lo que significan los
  dibujos, para quien lee la tabla (las que nunca se dirán llevan `text` en su
  lugar). El `{gather}` de algunas frases es la tecla de acción, que se
  escribirá dentro llegado el momento. Añadir un pensamiento es una fila aquí y
  una línea en el sitio de `main.gd` que ya sabe que ha llegado el momento. Por
  ahora hay cuatro: `golpear_wood` y `golpear_stone` (puño, flecha, madera o
  piedra), `empezar` (bolsa, flecha, solar) y `cimientos`; irán llegando más,
  cada uno en su lección.
- **Una vez y nunca más.** `think(id)` recuerda lo que ya ha pensado y devuelve
  si era nuevo, para que quien llama pueda probar varios por orden de
  importancia y quedarse con el primero que lo era.

<!-- código: scripts/thought.gd -->
**`scripts/thought.gd`**

```gdscript
extends CanvasLayer

## What the caveman works out for himself, once each.
##
## Not a manual: a thing he notices about his own life, at the moment it is
## true. Waking with nothing, he wants a roof; carrying a floor's worth, he knows
## where it goes; a fire gone out, he knows it can be lit again.
##
## Two rules hold it together:
##
## - **A thought is a row.** `HINTS` is all of them. Adding one is a line here
##   plus the one place in `main.gd` that knows the moment has arrived, which is
##   always a place that already knew.
## - **Once, ever.** `think` remembers what it has said, and returns whether it
##   actually said it - so the caller can try several in order of importance and
##   stop at the first that was news.
##
## Some he says out loud: a row with `says` is spoken, in words and pictures, in
## a balloon over his own head (`use_voice`) rather than thought at the top of
## the screen. Those are the first times - the first tree, the first rock, the
## first load for the house, the first long walk - and a row with `key` as well
## lights up that key's button, the rest of the screen dark, so the line and the
## key it is about are one moment. For the action key, `word` says which of its
## jobs: it is lit only while its button says that.
##
## What somebody - or something - else says is theirs, `Speech`, over its head.

## Every thought the game has, in roughly the order you meet them.
##
## Each is thought in pictures, `draws` - `Bubble.GLYPHS`, left to right - and
## its `text` is only what they mean, for whoever reads this table: he has no
## words to think them in.
const HINTS := {
	&"golpear_wood": {"says": "Si lo golpeo fuerte {gather}, seguro que me da madera.",
		"draws": [&"fist", &"arrow", &"wood"]},
	&"golpear_stone": {"says": "Si la golpeo fuerte {gather}, seguro que me da piedra.",
		"draws": [&"fist", &"arrow", &"stone"]},
	&"empezar": {"says": "Con estos materiales puedo empezar a construir {gather}.",
		"draws": [&"bag", &"arrow", &"plot"]},
	&"cimientos": {"says": "Ya tengo para el suelo. Lo llevo al sitio marcado y lo entrego {gather}.",
		"draws": [&"stone", &"plus", &"wood", &"arrow", &"plot"]},
}

## How long a thought stays up: a little to notice it, and a second a picture to
## read it.
const LINGER := 2.6
const PER_SIGN := 1.0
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

## Handed over by `main.gd`, like the HUD's. A thought arriving is the one moment
## in the game that stops the world, and stopping the world silently is a lot to
## ask of two seconds of slow motion.
var _sound: Sound = null

var _said := {}
var _queue: Array[Dictionary] = []
var _busy := false


func _ready() -> void:
	_bubble.modulate.a = 0.0
	# Real-time timers keep a thought going through a pause; this keeps the node
	# that owns them going too.
	process_mode = Node.PROCESS_MODE_ALWAYS


func _exit_tree() -> void:
	# A thought still inside its beat when the scene changes would leave the whole
	# engine running at a sixth speed, on the menu and for ever.
	Engine.time_scale = 1.0


func use_sound(sound: Sound) -> void:
	_sound = sound


## Thinks something, unless it has already been thought. Returns whether it was
## news, so a caller with several things it could point out can try them in order
## and stop at the first one that landed.
func think(id: StringName) -> bool:
	if _said.has(id) or not HINTS.has(id):
		return false
	_said[id] = true
	_queue.append(HINTS[id])
	if not _busy:
		_speak()
	return true


## Everything thought so far, for a saved game to carry. Only the names: the lines
## themselves are the table's.
func said() -> Array:
	return _said.keys()


## Puts back what a saved game had already thought, so loading it does not tell
## you again what you worked out yesterday.
func remember(ids: Array) -> void:
	for id: StringName in ids:
		_said[id] = true


func _speak() -> void:
	if _queue.is_empty():
		_busy = false
		return
	_busy = true
	var next: Dictionary = _queue.pop_front()
	var signs: Array = next["draws"]
	_bubble.show_signs(signs)
	_bubble.pop = 0.0

	if _sound:
		_sound.play(&"pensar")
	_hold_the_world()
	var up := create_tween()
	# Real seconds, not game seconds: the bubble has to arrive *during* the beat
	# rather than be slowed down by it, which would leave it still sliding into
	# place once the world was moving again.
	up.set_ignore_time_scale(true)
	up.tween_property(_bubble, "modulate:a", 1.0, FADE)
	up.parallel().tween_property(_bubble, "pop", 1.0, POP) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	# A picture is read at a glance, but a row of them is a sentence: a second a
	# glyph.
	await _real(LINGER + signs.size() * PER_SIGN).timeout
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
<!-- /código -->

Lo que hace que se note:

- **Un compás de cámara lenta.** Durante `BEAT` segundos (un tercio) el mundo va
  a `BEAT_SCALE` de su velocidad mientras llega el bocadillo. Un cartel que
  aparece arriba se puede pasar de largo, y un aviso que pasaste de largo no ha
  ocurrido; algo que *se frena* no, porque la vista va a ello antes de decidir
  mirar. Sin llegar a parar del todo, porque congelarse parece un cuelgue.
- **`Engine.time_scale`, no la pausa del árbol.** La pausa tiene dueño (más
  adelante, el taller la coge y la devuelve) y una segunda cosa pausando y
  despausando por debajo le devolvería un juego en marcha. Y `_exit_tree` lo
  devuelve a 1 por si la escena cambia a media cámara lenta.
- **Tiempo real.** El bocadillo llega con un `Tween` que ignora la escala de
  tiempo, y los tiempos de lectura (`_real`) son temporizadores que siguen
  contando aunque el juego esté en pausa: leer cuesta lo que cuesta, haga lo que
  haga el mundo. Se queda `LINGER` segundos más uno por pictograma.
- **Una cola.** Si piensa dos cosas seguidas, la segunda espera a que la primera
  se vaya.

`said` y `remember` son para la partida guardada, que llega al final del curso:
así, al cargar, no vuelve a pensar lo que ya pensó ayer.

## La escena

Crea una escena nueva con un **`CanvasLayer`** como raíz, llamado **`Thought`**,
con *Layer* `5` (por encima del HUD) y el script `scripts/thought.gd`. Dentro, un
**`Control`** llamado **`Bubble`** con *Anchors Preset* `Full Rect`,
*Mouse → Filter* `Ignore` y el script `scripts/bubble.gd`. Guárdala como
`scenes/thought.tscn`.

<!-- código: scenes/thought.tscn -->
**`scenes/thought.tscn`**

```ini
[gd_scene load_steps=3 format=3]

[ext_resource type="Script" path="res://scripts/thought.gd" id="1_thought"]
[ext_resource type="Script" path="res://scripts/bubble.gd" id="2_bubble"]

[node name="Thought" type="CanvasLayer"]
layer = 5
script = ExtResource("1_thought")

[node name="Bubble" type="Control" parent="."]
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
mouse_filter = 2
script = ExtResource("2_bubble")
```
<!-- /código -->

`Bubble` cubre toda la pantalla y se centra él solo en `_draw`: un bocadillo que
cambia de tamaño cada vez que habla se pasaría la vida peleándose con un
contenedor. Ahora sí se usa su parte de dibujo: la losa de roca justo del ancho
de la fila, con las esquinas recortadas un píxel, y los tres puntos que bajan
hacia el cavernícola, que siempre está en el centro. Llega flotando unos píxeles
hacia arriba, los puntos aparecen uno tras otro y el marco destella y se asienta,
todo leído de un único número, `pop`, sin escalar nada: el pixel art escalado
a medias se emborrona.

Instánciala en `scenes/main.tscn` como hijo de `Main`, al final:

<!-- código: scenes/main.tscn -->
**`scenes/main.tscn`**

```ini
[gd_scene format=3 uid="uid://cunr3b5g8jare"]

[ext_resource type="Script" uid="uid://hexjxobnbboy" path="res://scripts/main.gd" id="1_main"]
[ext_resource type="PackedScene" path="res://scenes/player.tscn" id="3_player"]
[ext_resource type="PackedScene" path="res://scenes/hud.tscn" id="5_hud"]
[ext_resource type="Script" uid="uid://bg6t0pes637td" path="res://scripts/clock.gd" id="6_clock"]
[ext_resource type="Script" path="res://scripts/ground.gd" id="9_ground"]
[ext_resource type="PackedScene" path="res://scenes/thought.tscn" id="10_thought"]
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

[node name="Thought" parent="." instance=ExtResource("10_thought")]
```
<!-- /código -->

## Darse cuenta

En `scripts/main.gd`, `_ready` le pasa el sonido (el aviso es `pensar`, el sonido
más bajo de todos: el juego hablando tiene que sonar por debajo del mundo al que
interrumpe) y `_process` llama a `_notice` cada vez que llegas a una casilla
nueva o te giras.

<!-- código: scripts/main.gd _thought _ready _process -->
**`scripts/main.gd`** (cambios)

```gdscript
@onready var _clock: Clock = $Clock
@onready var _thought: CanvasLayer = $Thought


func _ready() -> void:
	_player.position = Grid.cell_to_world(World.START)
	_player.gather_requested.connect(_on_gather_requested)
	# He knows when a foot lands; this knows what it lands on.
	_player.stepped.connect(_on_stepped)
	_hud.use_sound(_sound)
	_thought.use_sound(_sound)
	_limit_camera()
	# The flowers stand among everything else, sorted by their base; the ground
	# decides which there are, and puts them here.
	var flowers := Node2D.new()
	flowers.name = "Flowers"
	flowers.y_sort_enabled = true
	_entities.add_child(flowers)
	_ground.flowers = flowers
	_stand_in_front()
	# The plot the house goes on is there before anything else, saved game or
	# not, staked out and waiting: a house with nothing built is that.
	_found_house(World.PLOT)
	_streamer.entities = _entities
	_streamer.player = _player
	_streamer.clock = _clock
	_streamer.walls = _walls
	_streamer.kind_at = _prop_kind
	_streamer.taken = func(cell: Vector2i) -> bool:
		return _covered(cell)
	_streamer.untouched = func(cell: Vector2i) -> bool:
		return not (_worked.has(cell) or _covered(cell))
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


func _process(_delta: float) -> void:
	var cell := _player_cell()
	_aim(cell)
	_see_through(cell)
	for building: House in _all:
		# Not while building it: walking round it is walking behind it, and the
		# roof fading in and out on the way round is not something to watch.
		building.show_inside(building.covers(cell) and not _building)
		var wanted := building.needs()
		# What a building still wants is always up over it, from wherever it can
		# be seen: a list you had to walk back to read was a list you forgot.
		# Only the one going up says nothing, because it has everything.
		building.ask(not (_building and building == _site))
		# The plot nobody has started on pulses while you carry something for it.
		building.beckon(building.next_stage() == 0 and building.given.is_empty()
			and not _building and _carries_any(wanted))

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
	_notice(cell)
```
<!-- /código -->

`_notice` mira lo que vale la pena señalar, en orden de importancia. Los
pensamientos no tienen estado propio: todo lo que puede notar es algo que este
fichero ya sabía:

1. Lo que la tecla de acción tiene delante (`_target`) es un objeto que se
   golpea (`Player.SWING`): un árbol o una roca. Piensa `golpear_` más lo que da
   (`gives`), y como el nombre se construye con el material, la madera y la
   piedra son dos pensamientos distintos con una sola línea.
2. Está junto al solar de su casa (`_site_at_hand`), nadie le ha dado nada y
   lleva algo de lo que pide (`_carries_any`): `empezar`.
3. La casa está en el suelo, nadie le ha dado nada y la bolsa tiene lo que pide
   el suelo entero: `cimientos`. A la vez, la parcela late (`beckon`, de la
   lección anterior), así que el dibujo tiene adónde señalar.

Cada uno que resulta nuevo corta la función (`return`): un pensamiento cada vez.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
## Points out whatever is worth pointing out about where you have just walked.
##
## Called once per cell you step into, and in order of importance: `think`
## returns whether the thought was news, so the first thing he has not worked out
## yet is the only thing he says. Everything he could notice is something this
## file already knew - which is why the thoughts need no state of their own.
func _notice(cell: Vector2i) -> void:
	# The first tree and the first rock he could beat at with his fists: he says
	# what is in them, and the key that does it lights up.
	var prop: Harvestable = _streamer.props.get(_target(cell))
	if prop and prop.workable() and Harvestable.KINDS[prop.kind]["action"] == Player.SWING:
		if _thought.think(StringName("golpear_%s" % Harvestable.KINDS[prop.kind]["gives"])):
			return
	# The first time he is at the plot with something it wants.
	if _site_at_hand() == _house and _house.given.is_empty() and _carries_any(_house.needs()):
		if _thought.think(&"empezar"):
			return
	# A floor's worth in the bag is the moment to say where it goes. The plot
	# pulses as well (`_process`), so the picture has somewhere to point.
	if _house.next_stage() == House.FLOOR and _house.given.is_empty() \
			and Bag.enough(_bag.carried, _house.needs()):
		_thought.think(&"cimientos")


func _carries_any(wanted: Dictionary) -> bool:
	...
```
<!-- /código -->

## Pruébalo

Pulsa **F5** y acércate a un árbol: el mundo se frena un instante, suena un
aviso suave y arriba aparece la losa con un puño, una flecha y un tronco, con los
puntos bajando hacia ti. Con una roca, lo mismo con una piedra. Lleva un tronco
al solar: piensa bolsa, flecha, solar. Recoge piedras y madera; en cuanto la
bolsa tenga lo que pide el suelo, piensa piedra, más, madera, flecha y parcela.
Unos segundos después se desvanece. Sigue andando con la carga de una casilla
a otra: no lo vuelve a pensar.
