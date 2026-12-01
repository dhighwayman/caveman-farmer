# 15. Fuego y sueño

Al terminar esta lección, en el claro arde una hoguera que nunca se apaga, la
misma junto a la que despiertas. Con **E** a su lado, el cavernícola se tumba, se
duerme, la pantalla se funde a negro y vuelve con el amanecer del día siguiente
y la energía recuperada: entera si duermes bajo el techo de tu casa, un 60 % si
duermes al raso. Sin fuego al lado no hay manera de dormir. Cuando se queda sin
fuerzas, piensa que le hace falta una hoguera; y la primera vez que vuelve a un
fuego encendido después de alejarse del primero, es el fuego el que le dice, en
un bocadillo sobre las llamas, que durmiendo junto a él se recuperan fuerzas.

## La hoguera

`assets/campfire.png` son cuatro filas de PixelLab, cada una un momento de la
vida de un fuego: prendiendo, ardiendo, en brasas y apagado. La hoguera del
claro sólo usa las dos primeras: prende una vez y arde para siempre.

Crea `scripts/campfire.gd`. Es un nodo que se dibuja a sí mismo, como la casa, y
va en `Entities` para que el orden en Y te ponga detrás cuando estás al norte de
él. Su cabecera describe ya la hoguera tal como será al final del curso, con sus
noches contadas y su leña; de momento sólo arde.

<!-- código: scripts/campfire.gd -->
**`scripts/campfire.gd`**

```gdscript
class_name Campfire
extends Node2D

## A fire, lit where you put it, and the only place you can sleep.
##
## It was drawn - three tongues of flame each breathing on its own beat, a ring
## of stones split so the back half went down before the fire and the front half
## after - and the reason was that a fire is a movement rather than a shape: a
## four-frame sprite of a flame loops, and a loop you can see the period of stops
## looking like fire. PixelLab's is nine frames drawn as nine different moments,
## sparks and all, and at this rate the eye does not catch it coming round. What
## the drawing did that a sprite cannot is still drawn: the **light** it throws,
## which breathes on a beat of its own, so the two never come back into step.
##
## Four rows, each a moment of a fire's life: catching, burning, embers and out:
## a ring of blackened stones round the ash. The embers are drawn but not used:
## a fire burns one night, so it is never on its last of several.
##
## It is a node in `Entities` like the hut and the props, so the Y sort puts you
## behind it when you are north of it, and it holds one number: how many more
## nights it will burn. Zero is not gone. A fire used to free itself on its last
## night, and the hearth you had built went with it; now it goes out and stays
## where you put it, a ring of stones that a little wood brings back.
##
## A fire is a place you made, and the stones are the part that took making. That
## is why lighting it again costs less than a new one: the ring is already there,
## and what has burned away is the wood.

## How far over its base its balloon ends, in pixels: above the stones, about
## where the flames would be.
const ASK_ABOVE := 34.0

## The fire, from PixelLab through `pixellab.py objects`: catching, burning and
## embers, nine frames each, and the cold hearth, one; all standing on their base
## `BASE` pixels down the cell.
const SHEET := preload("res://assets/campfire.png")
const CATCHING := 0
const BURNING := 1
const EMBERS := 2
const OUT := 3
const ROWS := 4
const FRAMES := 9
const FPS := 9.0
const BASE := 43.0

## The ring of stones, which is the part of the fire that is on the ground: its
## middle from the node, and its width, which is the whole frame. The opening
## shot reads both to land its painted fire on this one. `FOOTPRINT` is what
## blocks the way, from the node: the ring's back stones down to a little past its
## front ones, wider than it is deep like the ring seen from above. A box rather
## than a rock's disc, because a disc you meet off-centre slides you round it, and
## it has to reach past the front stones or your feet slip along them and your
## body walks through the flames.
const RING := Vector2(0.0, -13.0)
const WIDTH := 42.0
const FOOTPRINT := Rect2(-18.0, -22.0, 36.0, 26.0)

## The light it throws: how far it reaches, how strong it is at the middle, and in
## how many rings it fades out. Six is enough that the banding is invisible at
## this alpha and few enough to be free.
const GLOW_REACH := 30.0
const GLOW := Color(1.00, 0.60, 0.22)
const GLOW_ALPHA := 0.15
const GLOW_RINGS := 6

## Which cell it stands on. Set it before adding the node to the tree.
var cell := Vector2i.ZERO

## The hearth in the clearing, `World.HEARTH`: it was burning before you woke
## and it never goes out, which is what makes it the middle of the place rather
## than one more camp. Set before adding the node to the tree.
var everlasting := false

var _time := 0.0
## The balloon over it.
var _balloon: Speech


func _ready() -> void:
	# Always, so a fire keeps flickering behind the workshop screen. It costs
	# nothing and a frozen fire under a paused menu looks broken.
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Already roaring: nobody saw it catch.
	if everlasting:
		_time = float(FRAMES) / FPS
	_balloon = Speech.new()
	_balloon.above = ASK_ABOVE
	add_child(_balloon)


## Says something over itself, once: a row of pictograms.
func say(signs: Array) -> void:
	_balloon.say([signs])


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


## Back to front, which is the whole of why it reads as a hearth: the light, the
## stones behind it, what is burning, and then the stones in front of it.
func _draw() -> void:
	var size := SHEET.get_size() / Vector2(FRAMES, ROWS)
	_glow(1.0 + sin(_time * 2.7) * 0.05)
	var row := BURNING
	var frame := int(_time * FPS)
	if frame < FRAMES:
		row = CATCHING
	draw_texture_rect_region(SHEET, Rect2(Vector2(-size.x * 0.5, -BASE), size),
		Rect2(Vector2(frame % FRAMES, row) * size, size))


func _glow(breath: float) -> void:
	for i in GLOW_RINGS:
		var at := float(GLOW_RINGS - i) / GLOW_RINGS
		draw_circle(Vector2(0.0, -2.0), GLOW_REACH * at * breath,
			Color(GLOW, GLOW_ALPHA * (1.0 - at) * (1.0 - at)))
```
<!-- /código -->

- **`everlasting`** es la hoguera del claro (`World.HEARTH`): ya ardía antes de
  que despertaras, que es lo que la hace el centro del lugar y no un campamento
  más. Empieza ya en plena llama: nadie la vio prender. Cualquier otra hoguera
  empieza en el primer fotograma de prender y pasa a arder cuando se acaba.
- **La luz se dibuja**, en `_glow`: seis círculos naranjas cada vez más
  transparentes, que respiran a un ritmo propio (un seno), distinto del de las
  llamas, para que los dos no vuelvan a coincidir nunca y no se vea el bucle.
- **`FOOTPRINT`** es lo que corta el paso: una caja algo más ancha que honda,
  como el círculo visto desde arriba, que llega un poco por delante de las
  piedras de delante para que no se te cuelen los pies entre ellas y el cuerpo
  atraviese las llamas.
- **Habla.** En `_ready` se hace un `Speech` (el bocadillo de la lección 13),
  `_balloon`, que acaba `ASK_ABOVE` píxeles sobre su base, a la altura de las
  llamas; `say(signs)` dice una fila de pictogramas una vez. Un fuego que explica
  para qué sirve lo explica él, sobre sí mismo.
- `process_mode` es *Always* para que siga titilando detrás de los menús que
  pausan el juego.

En `scripts/streamer.gd`, `fires` pregunta qué hogueras hay y `stream` levanta la
pared de cada una que cae dentro del cuadrado vivo (`add_fire_wall`); el
comentario de `taken` ya cuenta las hogueras.

<!-- código: scripts/streamer.gd -->
**`scripts/streamer.gd`** (cambios)

```gdscript
## Whether a cell has something of yours on it that no prop can share: a fire,
## a building.
var taken: Callable


var untouched: Callable
## Every fire there is.
var fires: Callable


## Lets go of what has left the square and brings in what has come into it, in
## one pass: walls a row of runs at a time, and in the same row every prop and
## animal.
func stream(live: Rect2i) -> void:
	for cell: Vector2i in props.keys():
		if not live.has_point(cell):
			props[cell].queue_free()
			props.erase(cell)
	for home: Vector2i in critters.keys():
		if not live.has_point(home):
			critters[home].queue_free()
			critters.erase(home)
	for old in walls.get_children():
		walls.remove_child(old)
		old.free()
	trunks.clear()

	var homes := []
	var now := clock.now()
	for y in range(live.position.y, live.end.y):
		var open := false
		var run := 0
		for x in range(live.position.x, live.end.x + 1):
			var cell := Vector2i(x, y)
			# One past the edge always counts as walkable, which is what closes
			# a run that reaches the far side.
			var inside := x < live.end.x
			var solid: bool = inside and not World.walkable(cell)
			if solid and not open:
				open = true
				run = x
			elif not solid and open:
				open = false
				_add_wall(run, x, y)
			if not inside:
				continue
			if not props.has(cell) and not taken.call(cell):
				var kind: int = kind_at.call(cell)
				if kind != Harvestable.GONE:
					_add_prop(cell, kind)
			if not critters.has(cell):
				var animal := World.critter_at(cell)
				if animal != Critter.NONE \
						and now - fled.get(cell, -Critter.HIDES) >= Critter.HIDES \
						and untouched.call(cell):
					homes.append([cell, animal])

	# Animals after props, because a squirrel's tree may be further down the
	# square than its home.
	for home: Array in homes:
		_add_critter(home[0], home[1])
	for cell: Vector2i in props:
		_add_trunk(cell)
	# Fires too, lit or cold: a ring of stones is something you walk round.
	for fire: Campfire in fires.call():
		if live.has_point(fire.cell):
			add_fire_wall(fire)
	entities.move_child(player, -1)


func retrunk(cell: Vector2i) -> void:
	...


## A fire's ring of stones, which blocks the way from the moment it is laid.
func add_fire_wall(fire: Campfire) -> void:
	walls.add_child(Grid.box(Rect2(fire.position + Campfire.FOOTPRINT.position,
		Campfire.FOOTPRINT.size)))
```
<!-- /código -->

## Fundido a negro

En `scenes/hud.tscn`, añade al final, como hijo de `HUD`, un **`ColorRect`**
llamado **`Fade`** con *Anchors Preset* `Full Rect`, *Mouse → Filter* `Ignore` y
color negro totalmente transparente `(0, 0, 0, 0)`. Al ir el último, tapa todo
lo demás.

<!-- código: scenes/hud.tscn -->
**`scenes/hud.tscn`**

```ini
[gd_scene load_steps=8 format=3]

[ext_resource type="Script" path="res://scripts/hud.gd" id="1_hud"]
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
custom_minimum_size = Vector2(0, 30)
layout_mode = 2
script = ExtResource("5_energy")

[node name="Short" type="Label" parent="Panel/Box"]
visible = false
layout_mode = 2
theme_override_colors/font_color = Color(1, 0.62, 0.5, 1)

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

[node name="Rows" type="VBoxContainer" parent="Hotbar"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Bag" type="HBoxContainer" parent="Hotbar/Rows"]
layout_mode = 2
theme_override_constants/separation = 12
alignment = 1

[node name="Wood" type="HBoxContainer" parent="Hotbar/Rows/Bag"]
layout_mode = 2
theme_override_constants/separation = 2

[node name="Icon" type="TextureRect" parent="Hotbar/Rows/Bag/Wood"]
layout_mode = 2
texture = ExtResource("2_wood")
stretch_mode = 3

[node name="Count" type="Label" parent="Hotbar/Rows/Bag/Wood"]
layout_mode = 2
text = "0/10"
vertical_alignment = 1

[node name="Stone" type="HBoxContainer" parent="Hotbar/Rows/Bag"]
layout_mode = 2
theme_override_constants/separation = 2

[node name="Icon" type="TextureRect" parent="Hotbar/Rows/Bag/Stone"]
layout_mode = 2
texture = ExtResource("3_stone")
stretch_mode = 3

[node name="Count" type="Label" parent="Hotbar/Rows/Bag/Stone"]
layout_mode = 2
text = "0/10"
vertical_alignment = 1

[node name="Herb" type="HBoxContainer" parent="Hotbar/Rows/Bag"]
layout_mode = 2
theme_override_constants/separation = 2

[node name="Icon" type="TextureRect" parent="Hotbar/Rows/Bag/Herb"]
layout_mode = 2
texture = ExtResource("4_herb")
stretch_mode = 3

[node name="Count" type="Label" parent="Hotbar/Rows/Bag/Herb"]
layout_mode = 2
text = "0/10"
vertical_alignment = 1

[node name="Fish" type="HBoxContainer" parent="Hotbar/Rows/Bag"]
layout_mode = 2
theme_override_constants/separation = 2

[node name="Icon" type="TextureRect" parent="Hotbar/Rows/Bag/Fish"]
layout_mode = 2
texture = ExtResource("8_fish")
stretch_mode = 3

[node name="Count" type="Label" parent="Hotbar/Rows/Bag/Fish"]
layout_mode = 2
text = "0/10"
vertical_alignment = 1

[node name="Fade" type="ColorRect" parent="."]
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
mouse_filter = 2
color = Color(0, 0, 0, 0)
```
<!-- /código -->

`blink()` en `scripts/hud.gd` lo lleva a negro en `BLINK` segundos y vuelve.
Sólo la bajada se espera (`await`): quien duerme se despierta con la pantalla a
oscuras, y la noche cae como un corte y no como un salto. La vuelta no se
espera; el mundo ya es la mañana siguiente y no hay por qué hacerte esperar para
andar por él.

<!-- código: scripts/hud.gd -->
**`scripts/hud.gd`** (cambios)

```gdscript
## How long the screen takes to go black when you lie down, and to come back.
const BLINK := 0.45

const GAIN := Color(2.0, 1.8, 0.6)


@onready var _moment: Label = $Clock/Box/Text/Moment
@onready var _fade: ColorRect = $Fade


func show_day(day: int) -> void:
	...


## Blinks the screen black and back. Awaited, so whoever is sleeping wakes up
## while the screen is dark and the night lands as a cut rather than as teleport.
func blink() -> void:
	var down := create_tween()
	down.tween_property(_fade, "color", Color(0.0, 0.0, 0.0, 1.0), BLINK)
	await down.finished
	# The way back is not awaited: the world is already the next morning, and
	# there is no reason to make you wait to walk around in it.
	create_tween().tween_property(_fade, "color", Color(0.0, 0.0, 0.0, 0.0), BLINK)
```
<!-- /código -->

## Un pensamiento y lo que dice el fuego

Dos filas nuevas en `HINTS` de `scripts/thought.gd`: `cansado` (cansado, flecha,
fuego) y `junto_al_fuego` (fuego, más, sueño, flecha, energía). El rayo del final
es el mismo que lleva la barra de energía desde la lección 13: lo que el fuego
devuelve es eso.

`cansado` se piensa, como todo lo de la lección anterior. `junto_al_fuego` no:
lo dice la hoguera en su bocadillo, porque para qué sirve un fuego es cosa del
fuego, no algo que él note. Pero tiene que seguir diciéndose una sola vez en toda
la partida, y es `thought.gd` quien lleva esa cuenta. Por eso llega `learn(id)`:
apunta la línea como sabida sin pensarla, y devuelve sus pictogramas si era nueva
o una lista vacía si no. Quien la dice es otro; la cuenta sigue en un solo sitio
y se guarda con las demás.

<!-- código: scripts/thought.gd -->
**`scripts/thought.gd`** (cambios)

```gdscript
## Every thought the game has, in roughly the order you meet them.
##
## Each is thought in pictures, `draws` - `Bubble.GLYPHS`, left to right - and
## its `text` is only what they mean, for whoever reads this table: he has no
## words to think them in.
const HINTS := {
	&"cimientos": {"draws": [&"stone", &"wood", &"arrow", &"plot"],
		"text": "Ya llevo para el suelo. Allí, en el sitio marcado, lo pongo con la E."},
	&"cansado": {"draws": [&"tired", &"arrow", &"fire"],
		"text": "No me tengo en pie. Me hace falta una hoguera."},
	&"junto_al_fuego": {"draws": [&"fire", &"plus", &"sleep", &"arrow", &"energy"],
		"text": "Durmiendo junto al fuego recupero fuerzas."},
}


func think(id: StringName) -> bool:
	...


## Marks a line as known without thinking it, for one said by something else - a
## fire saying what it is for, over itself. Returns its pictograms if it was
## news and nothing if not, so it is still said once ever and saved with the rest.
func learn(id: StringName) -> Array:
	if _said.has(id) or not HINTS.has(id):
		return []
	_said[id] = true
	return HINTS[id]["draws"]
```
<!-- /código -->

## Las hogueras en main.gd

`scripts/main.gd` va en tres bloques de cambios. En el primero, `_ready` pone
la hoguera del claro con `_place_fire(World.HEARTH)` antes que nada, partida
guardada o no: es parte del lugar, no algo que hayas hecho tú. `_fires` es casilla
→ hoguera, y como la casa, una casilla con fuego no da objetos ni animales.
`_place_fire` la crea, aparta las flores y, si el `Streamer` ya ha empezado, le
pone la pared al momento.

En `_process` está `junto_al_fuego`. `_left_fire` se pone a cierto en cuanto no
tienes ninguna hoguera a menos de `FIRE_ASKS` píxeles; cuando vuelves a una,
`_thought.learn` dice si la línea es nueva, y si lo es, esa hoguera (`beside`) la
dice con `say`. Despiertas junto a la hoguera, así que el momento
de entender para qué sirve un fuego es volver a él, no abrir los ojos.

<!-- código: scripts/main.gd FIRE_ASKS _left_fire _fires _ready _process _place_fire -->
**`scripts/main.gd`** (cambios)

```gdscript
const MAX_ENERGY := 200

## How close to a fire you are by it, in pixels: near enough for a cold one to
## ask you for its wood, and for a burning one to be the one you came back to.
const FIRE_ASKS := 80.0


var _site: House = null
## Whether he has been away from every burning fire since the game began: he
## wakes beside the hearth, and coming back to a fire is the moment to think
## what it is for - not the moment he opens his eyes.
var _left_fire := false
var _fires := {}  # Vector2i -> Campfire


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
	# The hearth is there before anything else, saved game or not: it is part of
	# the place, not something you made. So is the plot the house goes on, staked
	# out and waiting: a house with nothing built is that.
	_place_fire(World.HEARTH)
	_found_house(World.PLOT)
	_streamer.entities = _entities
	_streamer.player = _player
	_streamer.clock = _clock
	_streamer.walls = _walls
	_streamer.kind_at = _prop_kind
	_streamer.taken = func(cell: Vector2i) -> bool:
		return _fires.has(cell) or _covered(cell)
	_streamer.untouched = func(cell: Vector2i) -> bool:
		return not (_worked.has(cell) or _fires.has(cell) or _covered(cell))
	_streamer.fires = func() -> Array: return _fires.values()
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
	# A burning fire, the first time you come back to one, says over itself what
	# a night beside it is worth - the fire's to explain, not his to think.
	var beside: Campfire = null
	for fire: Campfire in _fires.values():
		if fire.position.distance_to(_player.position) < FIRE_ASKS:
			beside = fire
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
		building.ask(not _building and building.near(_player.position))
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


func _tired() -> bool:
	...


# --------------------------------------------------------------------------
# Fire, shelter and sleep
# --------------------------------------------------------------------------

## A fire on the ground at a cell, burning. Shared by lighting one and by loading
## a game that had one.
func _place_fire(cell: Vector2i) -> Campfire:
	var fire := Campfire.new()
	fire.cell = cell
	fire.position = Grid.cell_to_world(cell)
	fire.everlasting = cell == World.HEARTH
	_entities.add_child(fire)
	_stand_in_front()
	_fires[cell] = fire
	_ground.cover([cell])
	# Its stones block the way from now, not from the next time the square is
	# streamed. Before the first stream there are no walls to add it to.
	if _chunk != NOWHERE:
		_streamer.add_fire_wall(fire)
	return fire
```
<!-- /código -->

`_spend` es el único sitio por donde sale energía, y por eso es el único que
puede darse cuenta de que se ha acabado: ahí se piensa `cansado`.

<!-- código: scripts/main.gd _spend -->
**`scripts/main.gd`** (cambios)

```gdscript
func _spend(amount: int) -> void:
	_energy -= amount
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	# The one place energy leaves is the one place that can notice you are spent.
	if _tired():
		_thought.think(&"cansado")
```
<!-- /código -->

## Dormir

Dormir no tiene tecla propia: es la de acción, `gather` (**E**). En
`_on_gather_requested`, cuando no hay nada que trabajar delante, la rama que antes
sólo volvía ahora mira si hay un fuego al lado (`_fire_near`) y, si lo hay, llama a
`_sleep`. Como todo lo demás que hace la tecla va antes, junto a un arbusto o un
árbol la tecla sigue trabajándolos; sólo con las manos libres de tarea te tumbas.
Un fuego cuenta si está a una casilla como mucho (`FIRE_REACH`: `_fire_near` mira
las casillas de `_around`).

`_sleep` es la única regla de la noche: el tiempo ya no devuelve la energía, ni
tumbarse en el suelo pelado. Vuelve a comprobar el fuego y hace parpadear la barra
de energía si no lo hay; desde la tecla de acción eso no pasa, porque sólo se llama
con un fuego al lado, pero así la regla está entera en un sitio. Con fuego:

1. Hace la acción `REST`, que se tumba, se acomoda y se duerme, y se queda en el
   último fotograma (`holds` en la tabla de acciones). `_resting` impide tumbarse
   dos veces mientras tanto.
2. Al llegar `action_hit`, que en esta acción es el final, funde a negro. La
   pantalla se va cuando ya está dormido, no al pulsar la tecla, que parecía un
   salto.
3. Con la pantalla negra, el reloj salta al amanecer (`skip_to_dawn`) y la
   energía sube: entera si la casa está acabada y estás dentro
   (`_house.inside`), y si no, hasta `ROUGH_SLEEP`, un 60 %. Nunca baja: una
   mala noche te llena hasta lo que permite el suelo, no te quita lo que te
   quedaba. El 60 % es generoso a propósito: el fuego ya es imprescindible, así
   que el techo tiene que merecer la pena, no ser obligatorio.

El comentario de `ROUGH_SLEEP` habla de «un techo de cien», de cuando la energía
máxima era 100; hoy es 200.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
const TIRED_BELOW := EnergyBar.WARN

## What a night beside a fire in the open leaves you with, against a roof's full
## hundred. Generous on purpose - a fire is already the thing you cannot sleep
## without, so the roof has to be worth having and not worth needing.
const ROUGH_SLEEP := 0.6

## How near a fire has to be to sleep by it. One cell: you lie down beside it, or
## you do not lie down.
const FIRE_REACH := 1
```

**`scripts/main.gd`** (cambios)

```gdscript
var _resting := false
var _building := false


func _carries_any(wanted: Dictionary) -> bool:
	...


## The offsets within `reach` cells, the cell itself included. Built rather than
## listed because the two callers want different reaches.
func _around(reach: int) -> Array:
	var steps := []
	for y in range(-reach, reach + 1):
		for x in range(-reach, reach + 1):
			steps.append(Vector2i(x, y))
	return steps
```

**`scripts/main.gd`** (cambios)

```gdscript
func _on_gather_requested() -> void:
	var cell := _player_cell()
	# A building at hand that still has something to put up: the same key that
	# works the land builds on it.
	if _build():
		return
	var at := _target(cell)
	var prop: Harvestable = _streamer.props.get(at)
	# Asked before paying: a stripped bush must not cost anything to poke at.
	if not prop or not prop.workable():
		# Nothing to work underfoot: beside a burning fire, the key lies you
		# down to sleep - which is why sleeping needed no key of its own.
		if _fire_near(cell):
			_sleep()
		return

	# Something beside you rather than under you: turn to it, so the blow lands
	# where he is looking.
	if at != cell:
		_player.face(Grid.cell_to_world(at) - _player.position)
	var recipe: Dictionary = Harvestable.KINDS[prop.kind]
	# A bag full of what this gives: he reaches for it and cannot. Before the
	# energy, which a refusal must not cost.
	if _full(recipe["gives"]):
		return
	# Too worn out to swing at anything. Picking things up, planting and fishing
	# still work, which is what stops being tired from being a dead end.
	if recipe["action"] == Player.SWING and _tired():
		_hud.deny_energy()
		return
	var cost: int = recipe["energy"]
	var action: int = recipe["action"]
	if not _has_energy(cost) or not _player.act(action):
		return
	_spend(cost)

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


func _place_fire(cell: Vector2i) -> Campfire:
	...


## The fire you could lie down beside, or null. A cold hearth is not one.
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
func _sleep() -> void:
	# The animation and the blink are both awaited, so guard against lying down
	# twice while they play.
	if _resting:
		return
	var fire := _fire_near(_player_cell())
	if not fire:
		_hud.deny_energy()
		return
	if not _player.act(Player.REST):
		return
	_resting = true

	var indoors := _house.finished() and _house.inside(_player.position)

	# He sits down, settles, and falls asleep. Only then does the screen go: the
	# old cut came a third of a second after the key, which read as a teleport.
	await _player.action_hit
	await _hud.blink()

	_clock.skip_to_dawn()
	# Never less than you lay down with. A rough night tops you up to what bare
	# ground allows; it does not take away what an early night had left you.
	_energy = maxi(_energy, MAX_ENERGY if indoors else int(MAX_ENERGY * ROUGH_SLEEP))
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	_resting = false


func _build() -> bool:
	...
```
<!-- /código -->

## Pruébalo

Pulsa **F5**. Junto a ti arde la hoguera del claro, con su luz respirando. Pulsa
**E** lejos de ella, sin nada delante: no pasa nada.

Trabaja hasta cansarte: cuando la barra se pone roja, piensa cansado, flecha,
fuego. Vuelve a la hoguera; al acercarte, la hoguera dice en un bocadillo sobre
las llamas fuego, más, sueño, flecha, energía. Aléjate y vuelve: ya no lo repite. Pulsa **E** a su lado: se tumba, se duerme,
la pantalla se funde a negro y vuelve en el amanecer del día siguiente, con la barra al 60 %. Duerme otra
noche y otra: la hoguera del claro sigue ardiendo igual.

La barra llena queda para más adelante: hace falta dormir dentro de la casa
acabada, y la hoguera del claro está fuera. Eso llegará con la habitación de la
casa y su hogar.
