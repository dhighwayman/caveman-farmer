# 12. Energía y el paso del tiempo

Dos conceptos que se apoyan uno en el otro. La **energía** pone precio al trabajo:
talar un árbol cansa, recoger un leño casi no. Y el **tiempo** hace que ese precio
importe, porque el día se acaba.

El día son ocho momentos de dos minutos: dieciséis minutos de reloj. Y no es solo
un contador — el mundo entero cambia de color según la hora.

## El reloj es el que tiñe el mundo

Empezamos por el tiempo, porque es lo que más se ve.

**Escena `main.tscn` → clic derecho en `Main` → Añadir nodo hijo → `CanvasModulate`**,
renómbralo **`Clock`** y súbelo al principio de la lista de hijos.

Un `CanvasModulate` multiplica el color de **todo el canvas al que pertenece**. Eso
es exactamente un ciclo día/noche en un juego sin cielo: no hay que iluminar nada,
basta con teñir. Y como el HUD y el diálogo de salir viven en sus propios
`CanvasLayer`, se quedan fuera del tinte y siguen legibles a medianoche sin hacer
nada especial.

Por eso el reloj no *tiene* un `CanvasModulate`: el reloj **es** un
`CanvasModulate`. Teñir es la mitad de su trabajo.

Añádele un script, guárdalo como `scripts/clock.gd`:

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


func _advance() -> void:
	_phase = (_phase + 1) % PHASES.size()
	phase_changed.emit(_phase)
	if _phase == 0:
		_day += 1
		day_changed.emit(_day)
```

**La tabla `PHASES`** es el equivalente de `KINDS` en la lección 11: los ocho
momentos no son ocho comportamientos, son ocho filas de datos. Nombre, color del
mundo, y si hay luna en el cielo.

**El `lerp` es lo que vende el efecto.** Sin él, cada dos minutos el mundo daría un
salto de color y parecería un fallo. Interpolando entre el momento actual y el
siguiente, el atardecer *cae* en vez de aparecer.

**`announce()` merece una explicación**, porque es un tropiezo clásico de Godot: el
`_ready` de un hijo se ejecuta **antes** que el de su padre. Si el reloj anunciara
su primer momento desde `_ready`, `main.gd` todavía no se habría conectado y el
grito se perdería. Así que el reloj se calla hasta que le preguntan.

**El día avanza cuando la fase vuelve a 0.** El contador de días sale gratis de dar
la vuelta al ciclo.

## Dibujar el reloj

Un reloj prehistórico no tiene agujas. Este es un anillo de ocho piedras con el sol
o la luna dentro, y se **dibuja**, igual que el recuadro de la casilla activa de la
lección 5. Dibujarlo en vez de usar una imagen tiene una ventaja concreta: no puede
desincronizarse de `Clock.PHASES`.

**`scripts/clock_dial.gd`**, para un `Control`:

**`scripts/clock_dial.gd`**

```gdscript
extends Control

## The eight moments drawn as a ring of stones, with the sun or the moon inside.
##
## Drawn rather than a sprite, for the same reason the tile highlight is: it is
## eight squares and two circles, and a script that draws them cannot go out of
## step with `Clock.PHASES` the way a hand-made image would.

const RADIUS := 13.0
const PIP := 3.0
const PIP_NOW := 5.0
const DISC := 5.0

const STONE := Color(0.36, 0.31, 0.25)
const STONE_NOW := Color(1.00, 0.93, 0.72)
const SUN := Color(1.00, 0.83, 0.32)
const MOON := Color(0.84, 0.88, 1.00)
const MOON_DARK := Color(0.33, 0.36, 0.52)

var _phase := 0
var _night := false


func show_phase(phase: int, night: bool) -> void:
	_phase = phase
	_night = night
	queue_redraw()


func _draw() -> void:
	var middle := (size * 0.5).round()

	for i in Clock.PHASES.size():
		# Start at the top and run clockwise, so the ring reads like a dial.
		var angle := TAU * i / Clock.PHASES.size() - PI * 0.5
		var side := PIP_NOW if i == _phase else PIP
		var at := middle + Vector2(cos(angle), sin(angle)) * RADIUS
		# Round to whole pixels, or a 3-pixel stone lands on half a pixel and
		# comes out grey and four wide.
		draw_rect(Rect2((at - Vector2(side, side) * 0.5).round(), Vector2(side, side)),
			STONE_NOW if i == _phase else STONE)

	if _night:
		draw_circle(middle, DISC, MOON)
		# A darker disc, offset, leaves a lit crescent. Cheaper than a mask, and
		# it does not need to know what colour the panel behind it is.
		draw_circle(middle + Vector2(2.0, -1.0), DISC - 1.0, MOON_DARK)
	else:
		draw_circle(middle, DISC, SUN)
		for i in 4:
			var angle := TAU * i / 4.0 + PI * 0.25
			var dir := Vector2(cos(angle), sin(angle))
			draw_line((middle + dir * 7.0).round(), (middle + dir * 9.0).round(),
				SUN, 1.0)
```

**El redondeo a píxeles enteros** de `at` no es cosmético. Una piedra de 3 píxeles
que cae en una coordenada .5 se dibuja gris y de 4 de ancho, y en pixel art eso
canta.

**La luna es un disco claro con otro más oscuro encima**, desplazado. Deja un
creciente iluminado, cuesta dos líneas y no necesita saber de qué color es el panel
que tiene detrás — que es translúcido, así que "pintar un mordisco del color del
fondo" no habría funcionado.

## La barra de energía

Lo mismo: un `Control` que se dibuja.

**`scripts/energy_bar.gd`**

```gdscript
extends Control

## How much work is left in you, as a bar that empties.

const BORDER := Color(0.48, 0.40, 0.29)
const BACK := Color(0.16, 0.13, 0.10)
const FULL := Color(0.44, 0.76, 0.36)
const LOW := Color(0.82, 0.28, 0.24)

## Below this fraction the bar turns red, before you run out rather than after.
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

**El `floorf`** evita que una barra casi llena se salga de su propio borde por un
píxel de redondeo.

**El umbral `WARN`** pone la barra en rojo *antes* de quedarte sin energía, no
después. Un aviso que llega cuando ya no puedes hacer nada no es un aviso.

**`deny()`** es la pieza que hace que el sistema se entienda: cuando pulsas `E` y no
pasa nada, la barra pega un destello rojo. Sin eso, quedarse sin energía se parece
mucho a un juego roto.

## El HUD crece

La escena del HUD pasa a tener dos paneles: el de la izquierda con los contadores
**y la barra**, y uno nuevo arriba a la derecha con el reloj.

```
HUD                     (CanvasLayer)
├── Panel                (PanelContainer, arriba izquierda)
│   └── Box               (VBoxContainer)
│       ├── Counters       (HBoxContainer)  los tres de la lección 11
│       └── Energy         (Control)        energy_bar.gd, alto mínimo 7
└── Clock                (PanelContainer, arriba derecha)
    └── Box               (HBoxContainer)
        ├── Dial           (Control)        clock_dial.gd, mínimo 32x32
        └── Text           (VBoxContainer)
            ├── Day         (Label)
            └── Moment      (Label)
```

Para anclar `Clock` arriba a la derecha: *Anchors Preset* → **Top Right**, y en
*Grow Direction Horizontal* pon **Begin**. Eso último es lo que hace que el panel
crezca hacia la izquierda al ensancharse su contenido, en vez de salirse de la
pantalla.

**`scenes/hud.tscn`**

```
[gd_scene load_steps=7 format=3]

[ext_resource type="Script" path="res://scripts/hud.gd" id="1_hud"]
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
```

**`scripts/hud.gd`**

```gdscript
extends CanvasLayer

## Everything drawn over the world: what you carry, what you have left in you,
## and where the day is.

@onready var _counts := {
	&"wood": $Panel/Box/Counters/Wood/Count,
	&"stone": $Panel/Box/Counters/Stone/Count,
	&"herb": $Panel/Box/Counters/Herb/Count,
}
@onready var _energy: Control = $Panel/Box/Energy
@onready var _dial: Control = $Clock/Box/Dial
@onready var _day: Label = $Clock/Box/Text/Day
@onready var _moment: Label = $Clock/Box/Text/Moment


func show_amount(resource: StringName, amount: int) -> void:
	var label: Label = _counts[resource]
	label.text = str(amount)
	# Flash it back down from bright: a number ticking up in a corner is easy
	# to miss while you are looking at your feet.
	var tween := create_tween()
	tween.tween_property(label, "modulate", Color.WHITE, 0.3).from(Color(2.0, 1.8, 0.6))


func show_energy(amount: int, most: int) -> void:
	_energy.show_level(amount, most)


func deny_energy() -> void:
	_energy.deny()


func show_phase(phase: int) -> void:
	_moment.text = Clock.PHASES[phase]["name"]
	_dial.show_phase(phase, Clock.PHASES[phase]["night"])


func show_day(day: int) -> void:
	_day.text = "Día %d" % day
```

El HUD sigue sin decidir nada: recibe números y los pinta. Fíjate en que
`show_phase` saca el nombre y la luna de `Clock.PHASES`, no de una copia propia.

## Pagar por trabajar

En `harvestable.gd`, la tabla `KINDS` gana una columna. Talar cuesta 4 por golpe,
romper mena 5, y recoger cualquier cosa del suelo 1:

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
## `energy` what one of those hits takes out of you, `gives`/`amount` what the
## last hit hands over, `becomes` what it leaves behind, and `after` how long
## that takes to happen on its own.
##
## Felling costs and picking up barely does, which is what makes the two-step
## loop - tree, then log - read as work followed by reward.
const KINDS := {
	TREE: {"hits": 3, "energy": 4, "gives": &"", "amount": 0, "becomes": WOOD, "after": 0.0},
	WOOD: {"hits": 1, "energy": 1, "gives": &"wood", "amount": 2, "becomes": GONE, "after": 0.0},
	ORE: {"hits": 4, "energy": 5, "gives": &"", "amount": 0, "becomes": STONE, "after": 0.0},
	STONE: {"hits": 1, "energy": 1, "gives": &"stone", "amount": 2, "becomes": GONE, "after": 0.0},
	BUSH: {"hits": 1, "energy": 1, "gives": &"herb", "amount": 1, "becomes": PICKED_BUSH, "after": 0.0},
	PICKED_BUSH: {"hits": 0, "energy": 0, "gives": &"", "amount": 0, "becomes": BUSH, "after": 25.0},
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

**`workable()`** es nuevo y hace falta por un detalle fino: hay que saber si queda
algo por hacer **antes** de cobrar el esfuerzo. Sin él, dar a `E` sobre un arbusto
ya pelado te costaría energía a cambio de nada.

## Y en main.gd

Las constantes, la variable y el reloj:

```gdscript
## A day's worth of work. Everything else is priced against this number: with a
## tree at 4 a hit, a full day fells about eight of them.
const MAX_ENERGY := 100

## What pushing a seed into the soil takes out of you.
const PLANT_ENERGY := 2
```

```gdscript
@onready var _clock: Clock = $Clock

var _energy := MAX_ENERGY
```

Al final de `_ready`:

```gdscript
	_clock.phase_changed.connect(_hud.show_phase)
	_clock.day_changed.connect(_on_day_changed)
	_clock.announce()
```

**`_clock.phase_changed.connect(_hud.show_phase)`** conecta una señal directamente a
un método del HUD, sin función intermedia en `main`. Cuando lo único que hay que
hacer es reenviar el dato, escribir `func _on_phase_changed(p): _hud.show_phase(p)`
es ruido.

Y el resto:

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
@onready var _player: CharacterBody2D = $Entities/Player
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


func _player_cell() -> Vector2i:
	return Grid.world_to_cell(_player.position)


func _on_plant_requested() -> void:
	var cell := _player_cell()
	if not Grid.in_bounds(cell, GRID_SIZE) or _crops.has(cell) or _props.has(cell):
		return
	if not _spend(PLANT_ENERGY):
		return

	_tiles[cell].texture = TILLED

	var crop := CropScene.instantiate()
	crop.position = Grid.cell_to_world(cell)
	_entities.add_child(crop)
	_crops[cell] = crop


func _on_gather_requested() -> void:
	var prop: Harvestable = _props.get(_player_cell())
	# Asked before paying: a stripped bush must not cost anything to poke at.
	if not prop or not prop.workable():
		return
	if _spend(Harvestable.KINDS[prop.kind]["energy"]):
		prop.hit()


## Pays for an action. False if there is not enough left, and then nothing
## happens at all - the bar is what explains why.
func _spend(amount: int) -> bool:
	if amount > _energy:
		_hud.deny_energy()
		return false
	_energy -= amount
	_hud.show_energy(_energy, MAX_ENERGY)
	return true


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

**`_spend` devuelve un bool y todo el mundo lo comprueba.** Es el único sitio donde
se resta energía y el único que decide si una acción se permite, así que no hay
forma de olvidarse de cobrar.

**El día repone la energía**, y eso es provisional a propósito. Comer y dormir
vendrán después; mientras tanto la noche es lo que te recupera, que además encaja
con el tema. Cuando lleguen, esa línea se va.

## Compruébalo

Pulsa **F5**.

Arriba a la izquierda, la barra verde llena bajo los contadores. Arriba a la
derecha, el anillo de ocho piedras con el sol y «Día 1 / Amanecer».

Tala un árbol: la barra baja de tres bocados de 4. Recoge el leño: baja 1. Sigue
trabajando hasta agotarte y pulsa `E` otra vez — **no pasa nada y la barra pega un
destello rojo**.

Ahora espera. A los dos minutos el mundo se vuelve blanco de mediodía y la piedra
encendida del anillo avanza una posición. A los ocho, el sol se cambia por una luna
y todo se tiñe de azul. Mira el HUD mientras: **no se oscurece**, porque está en su
propia capa.

A los dieciséis minutos vuelve a ser de día, el contador dice «Día 2» y la barra
está llena otra vez.

Si no quieres esperar dieciséis minutos, baja `SECONDS_PER_PHASE` a `5.0` un rato.

## Ficheros al terminar

Los ocho de arriba, más `scenes/main.tscn` con el reloj dentro:

**`scenes/main.tscn`**

```
[gd_scene load_steps=7 format=3]

[ext_resource type="Script" path="res://scripts/main.gd" id="1_main"]
[ext_resource type="Script" path="res://scripts/highlight.gd" id="2_highlight"]
[ext_resource type="PackedScene" path="res://scenes/player.tscn" id="3_player"]
[ext_resource type="PackedScene" path="res://scenes/quit_dialog.tscn" id="4_quit"]
[ext_resource type="PackedScene" path="res://scenes/hud.tscn" id="5_hud"]
[ext_resource type="Script" path="res://scripts/clock.gd" id="6_clock"]

[node name="Main" type="Node2D"]
script = ExtResource("1_main")

[node name="Clock" type="CanvasModulate" parent="."]
script = ExtResource("6_clock")

[node name="Ground" type="Node2D" parent="."]

[node name="Highlight" type="Node2D" parent="."]
script = ExtResource("2_highlight")

[node name="Entities" type="Node2D" parent="."]
y_sort_enabled = true

[node name="Player" parent="Entities" instance=ExtResource("3_player")]

[node name="HUD" parent="." instance=ExtResource("5_hud")]

[node name="QuitDialog" parent="." instance=ExtResource("4_quit")]
```

## Y ahora qué

Los dos conceptos que faltan para cerrar el bucle ya tienen su sitio preparado:

- **Comer.** `_energy += n` y un contador de comida que baje. La hierba y las bayas
  ya se recogen.
- **Dormir.** Saltar a la fase 0 y reponer. Sustituiría la línea provisional de
  `_on_day_changed`.
- **Cansancio que se note al andar.** `speed` por un factor según la energía, y el
  cavernícola se arrastra al final del día.
- **Que de noche no se pueda trabajar.** `Clock.PHASES[phase]["night"]` ya está ahí.
