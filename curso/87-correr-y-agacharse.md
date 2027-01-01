# 87. Correr y agacharse

Hasta ahora el cavernícola solo sabía andar. En esta lección aprende dos
maneras más de moverse:

- **Correr** (`Mayús`, mientras la tengas pulsada): casi el doble de rápido.
  Gasta **aguante**, una barra nueva que se vacía corriendo y se rellena sola
  poco después de parar. También gasta un poco de energía.
- **Ir agachado** (`C`, para agacharse y para levantarse): despacio, pero los
  animales no te ven hasta tenerte muy cerca.

Y aparece algo de lo que hace falta huir: el **homoterio**, un gran felino de
colmillos de sable. Cada día ronda un sitio distinto, lejos del pueblo. No se
puede cazar, y si te ve te persigue. Es más rápido que tu paso, pero más lento
que tu carrera.

Las dos teclas, `run` y `sneak`, ya están en el mapa de entrada desde la
lección 0.

## El arte

Las dos maneras de andar son animaciones v3 de PixelLab del cavernícola, de
nueve fotogramas y ocho direcciones, como sus paseos: `run_v3` ("running
fast, leaning forward") y `sneak_v3` ("sneaking slowly in a low crouch").
Hay que añadirlas a la exportación local `art_src/pixellab/caveman48`
(carpetas y entradas de `metadata.json`), nunca descargarla de nuevo. Cada
una es una hoja aparte, sin herramienta en las manos y sin saco:

```bash
python3 tools/pixellab.py art_src/pixellab/caveman48 run_v3 player_run.png east south-east south south-west west north-west north north-east
python3 tools/pixellab.py art_src/pixellab/caveman48 sneak_v3 player_sneak.png east south-east south south-west west north-west north north-east
```

El homoterio es un personaje *pro* de PixelLab: cuadrúpedo, con la plantilla
de león, a 92 píxeles y con el estilo del oso. Tiene tres bloques de ocho
filas: quieto, andando (`walk-8-frames`) y corriendo (`running-8-frames`):

```bash
python3 tools/pixellab.py art_src/pixellab/homotherium92 rotations,walk,run critter_homotherium.png east south-east south south-west west north-west north north-east
```

Las barras llevan ahora iconos pequeños de 16 píxeles, también de PixelLab
(`assets/ui/bar_energy.png`, `bar_stamina.png`). Los pictogramas grandes
ganan seis más al final de `glyphs.png`: `stamina`, `hunger`, `roast_meat`,
`roast_fish`, `drowsy` y `paws`. Aquí se usan dos, para los pensamientos
nuevos; los demás servirán para el hambre y el sueño.

<!-- código: scripts/bubble.gd -->
**`scripts/bubble.gd`** (cambios)

```gdscript
const GLYPHS := [&"house", &"wood", &"stone", &"herb", &"plot", &"arrow", &"plus",
	&"axe", &"pick", &"hoe", &"rod", &"fire", &"sleep", &"energy", &"full", &"tired",
	&"spear", &"meat", &"hello", &"bag", &"store", &"fist", &"oak", &"obsidian", &"flax", &"resin",
	&"yew", &"stamina", &"hunger", &"roast_meat", &"roast_fish", &"drowsy", &"paws"]
```
<!-- /código -->

## Tres maneras de andar

`Player.GAITS` es una tabla más, una fila por manera de andar:

- `pace`: cuántas veces su `speed`.
- `cycle`: cuántas veces el ritmo de las piernas. La zancada de la carrera es
  más larga, así que sus piernas giran más despacio de lo que diría su
  velocidad.
- `sheet` y `offset`: la hoja en la que anda y dónde quedan sus pies.

`_gait_for` decide la manera de andar cada fotograma. Corre si `run` está
pulsada, se mueve y `may_run`. Va agachado si se agachó con `sneak`, y si no,
anda. `_go_as` cambia de hoja. Al correr o agachado no lleva el saco, porque
la capa del saco se dibujó sobre el paseo.

`may_run` y `winded` no son del jugador. Los pone `main.gd`, que es quien
lleva la cuenta del aguante.

<!-- código: scripts/player.gd -->
**`scripts/player.gd`** (cambios)

```gdscript
@export var tired_pace := 0.6
## And once you are out of breath (`winded`): the walk drags until it is back.
@export var winded_pace := 0.8


const WALKS := 7

## The three ways he goes, a row each: the walk, a run (`run` held, while
## `may_run`) and creeping along crouched (`sneak`, pressed to start and to
## stop), which animals see from much closer (`Critter.SNEAK_SIGHT`). `pace` is
## times his `speed`, `cycle` times the walk's `walk_fps` on top of the pace -
## a run's stride is longer, so its legs turn over slower than the pace alone
## says. A gait with a `sheet` walks in it, eight headings of PixelLab `v3`
## (`run_v3`, `sneak_v3`), bare-handed and with no sack: whatever he carries
## comes back in his hands when he walks again. `offset` stands it on its feet.
const WALKING := 0
const RUNNING := 1
const SNEAKING := 2
const GAITS := {
	WALKING: {"pace": 1.0, "cycle": 1.0},
	RUNNING: {"pace": 1.9, "cycle": 0.75, "offset": -27.0,
		"sheet": preload("res://assets/player_run.png")},
	SNEAKING: {"pace": 0.55, "cycle": 1.0, "offset": -25.0,
		"sheet": preload("res://assets/player_sneak.png")},
}
## How he is going now, moving or not.
var gait := WALKING
## Set from `main.gd`, which keeps the stamina: whether he has the breath and
## the strength left to run, and whether he is so out of breath the walk drags.
var may_run := true
var winded := false
## Whether he has crouched down to creep (`sneak`): he stays down until the
## key again, or a run.
var _crouched := false
## The walk sheet as the scene has it, for going back to it after a run.
var _plain: Texture2D
var _plain_rows := 0
var _plain_offset := 0.0


func _ready() -> void:
	_plain = _walk.texture
	_plain_rows = _walk.vframes
	_plain_offset = _walk.offset.y
	_walk.frame_changed.connect(_wear_sack)
	_pack()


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
	if still or listening:
		input = Vector2.ZERO
		_route.clear()
	if input != Vector2.ZERO:
		_route.clear()

	_go_as(_gait_for(input))
	var pace: float = speed * GAITS[gait]["pace"]
	if gait == WALKING:
		pace *= (tired_pace if tired else 1.0) * (winded_pace if winded else 1.0)
	var got_there := false
	var routed := _goal == NOWHERE and _steer(pace * delta)
	if routed:
		input = (_route[0] - position).normalized()
	# Only on his own feet: a walk the game takes for him goes round a house.
	var lift := 0.0
	if _goal == NOWHERE and input != Vector2.ZERO:
		var climbing := climb.step(position, input, delta)
		pace *= climbing.x
		lift = climbing.y
	if _goal != NOWHERE:
		pace *= _hurry
		# Straight there, through whatever is in the way: the way round a house
		# is clear by the time there is a house, and a walk the game takes for
		# you must not be able to get stuck on a tree.
		var way := _goal - position
		if way.length() <= pace * delta:
			position = _goal
			_goal = NOWHERE
			input = Vector2.ZERO
			got_there = true
		else:
			input = way.normalized()
			position += input * pace * delta
	else:
		var was := position
		velocity = input * pace
		move_and_slide()
		if routed:
			_stuck = _stuck + delta if position.distance_to(was) < pace * delta * 0.25 else 0.0
			if _stuck > STUCK:
				_route.clear()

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
		_walk.position.y = -lift
		# Wind the cycle down with the pace, or a tired caveman would trudge
		# along scrubbing his legs at full speed.
		# In the air the legs hold their stride.
		if not climb.airborne():
			_walk_time += delta * walk_fps * (pace / speed) * GAITS[gait]["cycle"]
		var step := STANDING + 1 + int(_walk_time) % (WALK_FRAMES - 1)
		if climb.landed:
			stepped.emit()
		_walk.frame = _walk_row() * _walk.hframes + step
		# Only on the frame it *changes* to a footfall, or a slow tired walk would
		# fire the same step several frames running.
		if step != _last_step and step in FOOTFALLS:
			stepped.emit()
		_last_step = step
	# Last, so that whoever was waiting can start an action straight away without
	# this frame's walking drawing over it.
	if got_there:
		arrived.emit()


## The sack's frame for the walk's. Over him, as PixelLab drew it, except when he
## faces us: then it is behind him, because over him its strap crosses the arms
## that hold a tool, which the layer was drawn without. Sideways it has to be
## over him, or the hide on his back shows through it like a hole.
func _wear_sack() -> void:
	for i in _sacks.size():
		var sack := _sacks[i]
		sack.visible = _blocks[i] != NONE and gait == WALKING
		if sack.visible:
			sack.frame = (_blocks[i] * HEADINGS + _heading) * sack.hframes \
				+ _walk.frame % _walk.hframes
			sack.show_behind_parent = _heading in SACK_BEHIND


## Which row of the walk sheet: the block for what is in his hands, then the
## heading. A run or a creep has a sheet of its own, one block.
func _walk_row() -> int:
	if gait != WALKING:
		return _heading
	return (holding + 1) * HEADINGS + _heading


## The gait the keys ask for: a run while `run` is held and he may, the
## creep while crouched, else the walk. A walk the game takes him on is a walk.
func _gait_for(input: Vector2) -> int:
	if Input.is_action_just_pressed("sneak") and not still and not listening:
		_crouched = not _crouched
	if _goal != NOWHERE:
		return WALKING
	if Input.is_action_pressed("run") and may_run and input != Vector2.ZERO:
		_crouched = false
		return RUNNING
	return SNEAKING if _crouched else WALKING


## Whether he is running right now: what spends the stamina, in `main.gd`.
func running() -> bool:
	return gait == RUNNING


## Whether he is creeping: what animals ask before they see him.
func sneaking() -> bool:
	return gait == SNEAKING


## Into a gait's sheet, or back to the walks.
func _go_as(next: int) -> void:
	if next == gait:
		return
	gait = next
	var sheet: Texture2D = GAITS[gait].get("sheet", _plain)
	# Back to the first frame before the rows change, or it points past the
	# end of a shorter sheet.
	_walk.frame = 0
	_walk.texture = sheet
	_walk.vframes = HEADINGS if GAITS[gait].has("sheet") else _plain_rows
	_walk.offset.y = GAITS[gait].get("offset", _plain_offset)
	_wear_sack()
```
<!-- /código -->

## El aguante

`_breathe` se llama al principio de cada `_process`:

- Corriendo, el aguante baja `RUN_DRAIN` por segundo, y cada `RUN_COST`
  segundos se va un punto de energía.
- Parado o andando, el aguante vuelve a `CATCH_BREATH` por segundo, pero solo
  cuando lleva `BREATHER` segundos sin correr.
- Si se vacía, está sin aliento (`_blown`): no puede volver a correr hasta
  recuperar `BLOWN_UNTIL` del aguante.
- Por debajo de `WINDED_BELOW`, hasta el paso normal es más lento.
- Cansado, sin energía de sobra, tampoco puede correr.

No se guarda: al cargar una partida, el aguante está lleno.

El panel de la energía (`Vigor`) pasa a ser una rejilla de barras
(`Vigor/Bars`), cada una con su icono pequeño. `EnergyBar` sirve para todas:
`icon` es su dibujo y `fill`, su color. La del aguante es azul. Como se pide
en cada fotograma, solo se redibuja cuando cambia.

<!-- código: scripts/energy_bar.gd -->
**`scripts/energy_bar.gd`** (cambios)

```gdscript
const GAP := 4.0
## The width of a small icon's column.
const ICON := 14.0

## A small picture to draw beside it instead of the bolt, and the colour it
## fills with: since the stamina came (lesson 87) every bar is one of a row of
## these, each with its own 16-pixel icon (`assets/ui/bar_*.png`), the energy's
## the bolt again, so they fit together under one panel.
@export var icon: Texture2D
@export var fill := FULL


func show_level(amount: int, most: int) -> void:
	var level := 0.0 if most <= 0 else clampf(float(amount) / most, 0.0, 1.0)
	# Asked every frame for the stamina: drawn again only when it moved.
	if level != _level:
		_level = level
		queue_redraw()


func _draw() -> void:
	var glyph := Bubble.GLYPH
	if icon:
		# A column of its own, as wide as the widest icon, so the bars in a
		# column start together whatever the picture beside them.
		glyph = Vector2(ICON, icon.get_height())
		draw_texture(icon, ((Vector2(ICON, size.y) - icon.get_size()) * 0.5).round())
	else:
		draw_texture_rect_region(Bubble.SIGNS, Rect2(Vector2(0.0, roundf((size.y - glyph.y) * 0.5)), glyph),
			Rect2(Vector2(Bubble.GLYPHS.find(&"energy") * glyph.x, 0.0), glyph))
	var gap := GAP * (0.5 if icon else 1.0)
	var bar := Rect2(glyph.x + gap, roundf((size.y - BAR) * 0.5),
		size.x - glyph.x - gap, BAR)
	draw_rect(bar, BACK)
	# Floor the width so a nearly-full bar never spills over its own border.
	var inner := bar.size - Vector2(2.0, 2.0)
	draw_rect(Rect2(bar.position + Vector2.ONE, Vector2(floorf(inner.x * _level), inner.y)),
		LOW if _level <= WARN else fill)
	draw_rect(bar, BORDER, false, 1.0)
```
<!-- /código -->

<!-- código: scenes/hud.tscn -->
**`scenes/hud.tscn`**

```ini
[gd_scene load_steps=11 format=3]

[ext_resource type="Script" path="res://scripts/hud.gd" id="1_hud"]
[ext_resource type="Script" path="res://scripts/tool_row.gd" id="7_row"]
[ext_resource type="Script" path="res://scripts/key_pad.gd" id="9_pad"]
[ext_resource type="Script" path="res://scripts/minimap.gd" id="14_mini"]
[ext_resource type="Script" path="res://scripts/energy_bar.gd" id="5_energy"]
[ext_resource type="Script" path="res://scripts/clock_dial.gd" id="6_dial"]
[ext_resource type="Script" path="res://scripts/village_panel.gd" id="20_village"]
[ext_resource type="Texture2D" path="res://assets/ui/bar_energy.png" id="21_bar_energy"]
[ext_resource type="Texture2D" path="res://assets/ui/bar_stamina.png" id="22_bar_stamina"]

[sub_resource type="StyleBoxEmpty" id="StyleBoxEmpty_do"]

[node name="HUD" type="CanvasLayer"]
script = ExtResource("1_hud")

[node name="Short" type="Label" parent="."]
visible = false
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

[node name="Upkeep" type="PanelContainer" parent="."]
script = ExtResource("20_village")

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

[node name="Bar" type="HBoxContainer" parent="Hotbar/Rows"]
layout_mode = 2
theme_override_constants/separation = 10

[node name="Hands" type="HBoxContainer" parent="Hotbar/Rows/Bar"]
layout_mode = 2
script = ExtResource("7_row")
holds = 1

[node name="Slots" type="HBoxContainer" parent="Hotbar/Rows/Bar"]
layout_mode = 2
theme_override_constants/separation = 4
script = ExtResource("7_row")

[node name="Seeds" type="HBoxContainer" parent="Hotbar/Rows/Bar"]
layout_mode = 2
theme_override_constants/separation = 4
script = ExtResource("7_row")
holds = 2

[node name="Vigor" type="PanelContainer" parent="."]

[node name="Bars" type="GridContainer" parent="Vigor"]
layout_mode = 2
size_flags_vertical = 4
theme_override_constants/h_separation = 8
theme_override_constants/v_separation = 2
columns = 1

[node name="Energy" type="Control" parent="Vigor/Bars"]
custom_minimum_size = Vector2(64, 16)
layout_mode = 2
script = ExtResource("5_energy")
icon = ExtResource("21_bar_energy")

[node name="Breath" type="Control" parent="Vigor/Bars"]
custom_minimum_size = Vector2(64, 16)
layout_mode = 2
script = ExtResource("5_energy")
icon = ExtResource("22_bar_stamina")
fill = Color(0.42, 0.66, 0.86, 1)

[node name="Do" type="PanelContainer" parent="."]
anchors_preset = 3
anchor_left = 1.0
anchor_top = 1.0
anchor_right = 1.0
anchor_bottom = 1.0
offset_left = -4.0
offset_top = -4.0
offset_right = -4.0
offset_bottom = -4.0
grow_horizontal = 0
grow_vertical = 0
theme_override_styles/panel = SubResource("StyleBoxEmpty_do")

[node name="Keys" type="BoxContainer" parent="Do"]
layout_mode = 2
script = ExtResource("9_pad")
pad = &"do"

[node name="Mini" type="PanelContainer" parent="."]
anchors_preset = 2
anchor_top = 1.0
anchor_bottom = 1.0
offset_left = 4.0
offset_top = -4.0
offset_right = 4.0
offset_bottom = -4.0
grow_vertical = 0

[node name="Map" type="Control" parent="Mini"]
layout_mode = 2
mouse_filter = 2
script = ExtResource("14_mini")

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

<!-- código: scripts/hud.gd -->
**`scripts/hud.gd`** (cambios)

```gdscript
@onready var _energy: EnergyBar = $Vigor/Bars/Energy
@onready var _breath: EnergyBar = $Vigor/Bars/Breath


func show_energy(amount: int, most: int) -> void:
	...


## How much breath is left for running, 0 to 1 (`main.gd`'s stamina).
func show_stamina(part: float) -> void:
	_breath.show_level(roundi(part * 100.0), 100)
```
<!-- /código -->

## El homoterio

El homoterio es una fila más de `Critter.KINDS`, `HOMOTHERIUM`. Tiene
`stalks`, que lo hace comportarse en `_stalk` y no como un conejo:

- Pasea alrededor de su guarida a `PROWL`, sin alejarse más de `ROAM`
  casillas, y descansa entre un paseo y otro.
- Si te ve a menos de `SIGHT`, te persigue a `CHASE` y gira tras de ti.
- Si te alejas más de `LOSES`, te ha perdido y vuelve a su guarida.
- Si te alcanza, `mauled`, y te deja en paz durante `SATED` segundos.

`moves` dice cuántos bloques de movimiento tiene su hoja (dos: andar y
correr). Por eso `pin` cuenta ahora las filas de cada hoja.

Su guarida no se guarda en la partida, porque se calcula a partir del día:
`Critter.lair(day)` siembra un generador con el número del día y elige una
casilla transitable, sin nada encima, fuera de los caminos y a `LAIR_FAR`
casillas del fuego. Mañana estará en otra parte, y al cargar la partida sigue
en el mismo sitio.

Agachado, todo bicho te ve más tarde: `_sees` multiplica su distancia de
vista por `SNEAK_SIGHT`. Vale para el conejo, la ardilla, el oso y el
homoterio. Así, agachado, también es más fácil acercarse a cazar.

<!-- código: scripts/critter.gd -->
**`scripts/critter.gd`** (cambios)

```gdscript
const BEAR := 2
## The homotherium lives nowhere the world says either: `main.gd` keeps its lair
## (`_prowler`), somewhere new every dawn, and it is never hunted at all.
const HOMOTHERIUM := 3
```

**`scripts/critter.gd`** (cambios)

```gdscript
## Everything the kinds differ in. `zones` is where they live and `share` how many
## cells in ten thousand there have one; `speed` how fast it runs, in pixels a
## second while its feet are off the ground; `climbs` whether it heads for its
## tree. `sheet` is a PixelLab character at 32 pixels, `pixellab.py <export>
## rotations,<move> ...`: eight rows of it standing, one per heading in
## `Player`'s order, then eight rows of the move. `air` is the part of each pass
## of the move it is airborne for, which is the only part it travels in: the
## rabbit's is a `v3` hop drawn whole - it gathers itself, leaps and sits back up
## - so it goes nowhere while crouching or settling; the squirrel's is a gallop,
## off the ground throughout. `meat` is what one gives a hunter, and `shadow`
## the size of its shadow, for one bigger than a rabbit. One that `charges`
## does not run from you at all: it goes for you (`CHARGE`).
const KINDS := {
	RABBIT: {"name": "conejo", "zones": [World.LLANADA, World.PARAMO, World.MARISMA],
		"share": 30, "speed": 230.0, "climbs": false, "air": Vector2(0.25, 0.75),
		"lift": 9.0, "meat": 2, "sheet": preload("res://assets/critter_rabbit.png")},
	SQUIRREL: {"name": "ardilla", "zones": [World.BOSQUE],
		"share": 60, "speed": 125.0, "climbs": true, "air": Vector2(0.0, 1.0),
		"lift": 4.0, "meat": 1, "sheet": preload("res://assets/critter_squirrel.png")},
	BEAR: {"name": "oso", "zones": [], "share": 0, "speed": 70.0, "climbs": false,
		"air": Vector2(0.0, 1.0), "lift": 1.0, "meat": 0, "shadow": Vector2(22.0, 7.0),
		"charges": true, "sheet": preload("res://assets/critter_bear.png"),
		"mauls": "¡Ay! Menudo zarpazo. Mejor no acercarme a su guarida mientras él esté dentro."},
	HOMOTHERIUM: {"name": "homoterio", "zones": [], "share": 0, "speed": PROWL, "climbs": false,
		"air": Vector2(0.0, 1.0), "lift": 1.0, "meat": 0, "shadow": Vector2(24.0, 7.0),
		"stalks": true, "moves": 2, "sheet": preload("res://assets/critter_homotherium.png"),
		"mauls": "¡Ay! Ese colmillo... Si lo veo otra vez, a correr {run}, o agachado {sneak} para que no me vea."},
}


const HIT := 22.0
## Creeping (`Player.sneaking`), you are seen this much closer: everything here
## that runs from you or goes for you looks with its eyes, and a crouched man
## among the grass is not much to look at.
const SNEAK_SIGHT := 0.3
## The homotherium (`stalks`): it pads about its lair at `PROWL`, within `ROAM`
## cells of it, resting `LOUNGE` between walks; within `SIGHT` of you it gives
## chase at `CHASE` - faster than your walk, slower than your run
## (`Player.GAITS`) - turning after you as you go, and past `LOSES` it has lost
## you and goes back. Once it has had you it leaves you be for `SATED`.
const PROWL := 42.0
const ROAM := 5
const LOUNGE := Vector2(2.0, 6.0)
const SIGHT := 210.0
const CHASE := 165.0
const LOSES := 380.0
const SATED := 30.0
const WALK_FPS := 9.0
const LAIR_FAR := 45.0


var _charge := -1.0
## The homotherium's: where it is walking to (`Vector2.INF` for resting there),
## how long it rests yet, whether it is after you, how long it lets you be, and
## how far through its stride.
var _goal := Vector2.INF
var _lounge := 0.0
var _chasing := false
var _sated := 0.0
var _pad := 0.0


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = KINDS[kind]["sheet"]
	_sprite.hframes = FRAMES
	_sprite.vframes = Player.HEADINGS * (1 + KINDS[kind].get("moves", 1))
	add_child(_sprite)
	_heading = World.roll(home, 4001) % Player.HEADINGS
	_fidget = randf_range(FIDGET.x, FIDGET.y)
	_show()


func _process(delta: float) -> void:
	if KINDS[kind].get("stalks", false):
		_stalk(delta)
		return
	if _charge >= 0.0:
		_charging(delta)
		return
	if _running:
		_run(delta)
		return
	var near: bool = watch and watch.position.distance_to(position) \
		< _sees(CHARGE if KINDS[kind].get("charges", false) else SCARE)
	if near and KINDS[kind].get("charges", false):
		_charge = 0.0
		_head((watch.position - position).normalized())
		_sprite.frame_coords = Vector2i(0, _heading)
		_stand()
		return
	if near:
		_bolt()
		return
	# Sitting: now and then it turns to look somewhere else.
	_fidget -= delta
	if _fidget <= 0.0:
		_fidget = randf_range(FIDGET.x, FIDGET.y)
		_heading = posmod(_heading + (1 if randf() < 0.5 else -1), Player.HEADINGS)
		_show()


func _charging(delta: float) -> void:
	...


## How far it sees you from: `reach`, or much less while you creep.
func _sees(reach: float) -> float:
	return reach * (SNEAK_SIGHT if watch is Player and watch.sneaking() else 1.0)


## The homotherium's day: padding about its lair and resting, until it sees
## you; then after you, until it has you, or you have got away.
func _stalk(delta: float) -> void:
	_sated -= delta
	var to_you: Vector2 = watch.position - position if watch else Vector2.INF
	if _chasing:
		if to_you.length() > LOSES:
			_chasing = false
			_goal = Grid.cell_to_world(home)
		else:
			_head(to_you.normalized())
			if to_you.length() < HIT:
				_chasing = false
				_sated = SATED
				_goal = Grid.cell_to_world(home)
				mauled.emit()
				return
			_pace(CHASE, 2, RUN_FPS, delta)
			return
	if _sated <= 0.0 and to_you.length() < _sees(SIGHT):
		_chasing = true
		_goal = Vector2.INF
		return
	if _goal == Vector2.INF:
		_sprite.frame_coords = Vector2i(0, _heading)
		_stand()
		_lounge -= delta
		if _lounge <= 0.0:
			var cell := home + Vector2i(randi_range(-ROAM, ROAM), randi_range(-ROAM, ROAM))
			if World.walkable(cell):
				_goal = Grid.cell_to_world(cell)
		return
	var way := _goal - position
	if way.length() < 4.0:
		_goal = Vector2.INF
		_lounge = randf_range(LOUNGE.x, LOUNGE.y)
		return
	_head(way.normalized())
	_pace(PROWL, 1, WALK_FPS, delta)


## A step of `speed` along its heading, its legs in block `block` of the sheet:
## nowhere it cannot stand, where a walk gives up and a chase waits at the edge.
func _pace(speed: float, block: int, fps: float, delta: float) -> void:
	_pad += delta * fps
	_sprite.frame_coords = Vector2i(int(_pad) % FRAMES, Player.HEADINGS * block + _heading)
	_stand()
	var next := position + _away * speed * delta
	if World.walkable(Grid.world_to_cell(next)):
		position = next
	elif not _chasing:
		_goal = Vector2.INF


## Where the homotherium has its lair on `day`: somewhere new every dawn,
## anywhere you can walk at least `LAIR_FAR` cells from the hearth, worked out
## from the day alone - asking again, after a load, finds it in the same place.
static func lair(day: int) -> Vector2i:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([day, &"homoterio"])
	for i in Errand.TRIES:
		var cell := Vector2i(rng.randi_range(World.BORDER, World.SIZE.x - World.BORDER),
			rng.randi_range(World.BORDER, World.SIZE.y - World.BORDER))
		if Vector2(cell - World.START).length() >= LAIR_FAR and World.walkable(cell) \
				and World.prop_at(cell) == Harvestable.GONE and not World.on_road(cell):
			return cell
	return Errand.NOWHERE


## Whether it is after you: what the game plays its warning on.
func chasing() -> bool:
	return _chasing


func _run(delta: float) -> void:
	_run_time += delta
	_spurt -= delta
	if _spurt <= 0.0:
		# Sitting between spurts, looking. You coming closer cuts it short.
		if _spurt <= -_sit \
				or (watch and watch.position.distance_to(position) < _sees(SCARE) * 0.5):
			_hop()
		_sprite.frame_coords = Vector2i(0, _heading)
		_stand()
		_sprite.position.y = 0.0
	elif _aloft():
		var next: Vector2 = position + _away * KINDS[kind]["speed"] * delta
		# Into the water is the one way it will not go: it turns along the bank,
		# and the clock keeps running, so one cornered on a spit of sand still goes.
		if refuge == Vector2.INF and not World.walkable(Grid.world_to_cell(next)):
			_head(_away.rotated(PI * 0.5 * (1.0 if randf() < 0.5 else -1.0)))
		else:
			position = next
		_show()
	else:
		_show()
	var there := refuge != Vector2.INF and position.distance_to(refuge) < 6.0
	if refuge == Vector2.INF and _offstage():
		set_process(false)
		fled.emit()
		queue_free()
	elif there or _run_time >= BOLT:
		set_process(false)
		var fade := create_tween()
		if there:
			# Up the trunk: it rises as it goes.
			fade.parallel().tween_property(_sprite, "position:y", -22.0, FADE)
		fade.parallel().tween_property(self, "modulate:a", 0.0, FADE)
		await fade.finished
		fled.emit()
		queue_free()


## The same for any sprite showing a kind's sheet - the bear in a trap too.
static func pin(sprite: Sprite2D, of: int) -> void:
	var rows := sprite.vframes
	var height := sprite.texture.get_height() / rows
	if not _feet.has(of):
		var sheet := sprite.texture.get_image()
		var gaps := []
		for row in rows:
			var used := sheet.get_region(Rect2i(0, row * height, sheet.get_width(), height)) \
				.get_used_rect()
			gaps.append(height - used.end.y if used.has_area() else 0)
		_feet[of] = gaps
	sprite.offset.y = -height * 0.5 + _feet[of][sprite.frame_coords.y]
```
<!-- /código -->

En `main.gd`, `_tend_prowler` hace con el homoterio lo que `_tend_bear` hace
con el oso:

- Lo pone en su guarida cuando te acercas a `PROWLS` casillas.
- Lo quita cuando te alejas a más de `PROWL_GONE`, si no te persigue, y al
  amanecer, porque la guarida cambia.
- La primera vez que te persigue, piensa `homoterio`: que corra o que se
  agache.

`_mauled` sirve ya para los dos animales. Recibe al que ha atacado, y su
frase sale de la fila de cada uno (`mauls`).

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
const TIRED_BELOW := EnergyBar.WARN

## Breath, for running (`Player.RUNNING`): `STAMINA` of it, `RUN_DRAIN` gone a
## second of running, coming back at `CATCH_BREATH` a second once he has
## stopped for `BREATHER`. Run dry, he cannot run again until it is back to
## `BLOWN_UNTIL` of it, and below `WINDED_BELOW` even the walk drags
## (`Player.winded_pace`). A run also wears on the day: a point of energy every
## `RUN_COST` seconds of it, and none left to spare (tired) is no running at all.
const STAMINA := 100.0
const RUN_DRAIN := 22.0
const CATCH_BREATH := 16.0
const BREATHER := 0.8
const BLOWN_UNTIL := 0.3
const WINDED_BELOW := 0.25
const RUN_COST := 4.0
## How near its lair you come before the homotherium is there (in cells), and
## how far off it is let go again, when it is not after you.
const PROWLS := 26
const PROWL_GONE := 40


var _bear_shy := 0.0
## The breath left for running, how long until it starts coming back, whether
## he ran it dry, and how long he has run since the last point of energy it
## cost. Not saved: a load finds him rested.
var _stamina := STAMINA
var _breather := 0.0
var _blown := false
var _run_spent := 0.0
## The homotherium prowling round today's lair (`Critter.lair`), while you are
## near it; nothing about it is saved, since the lair is the day's.
var _prowler: Critter = null


func _process(_delta: float) -> void:
	# Spoken to, he listens: no walking and no keys until they are done.
	_player.listening = _village.speaking()
	_breathe()
	# The village's panel says what the stores hold now, whatever emptied or
	# filled them - a heap, a price, a building - not what they held at dawn.
	# It rebuilds only when something changed.
	_hud.show_village(_upkeep(), _in_stores(), _upset, _tomorrow())
	if _crossing:
		return
	Cursor.point(_pointer())
	_show_ghost()
	# A work clicked down out of reach: set down once he is beside it, or
	# forgotten if he went elsewhere.
	if _set_at != NOWHERE and not _player.following() and _free():
		var at := _set_at
		_set_at = NOWHERE
		if _beside(at) and _can_set(at):
			_set_down(at)
	if _cave:
		if _cave.leaving(_player.position):
			_leave_cave()
			return
		_aim(_player_cell())
		_name_action()
		return
	if _indoors:
		if _room.leaving(_player.position):
			_go_out()
			return
		var host := _village.host
		# The heap lights up when the key would put what you carry on it, the way
		# a tree lights up when it would fell it: otherwise a store is a corner of
		# a picture you would have to be told about. And it wins over the one
		# who works here, whose bench is never far from it.
		_room.store_lit = not _storable().is_empty()
		# And it is as full as it is: spending what is in it, anywhere, empties it.
		_room.fill(_heap_of(_inside_of))
		if host:
			host.highlight(not (_room.store_lit or host.sleeping) and _village.ahead(true) == host)
		# Quiet while he is talking: the two balloons hang in the same place.
		_room.ask(_room.near_hearth(_player.position) and not _says.busy(), RELIGHT)
		_name_action()
		# At his own hearth for the first time: what lighting it is for, and,
		# once it burns, what it lets him do.
		if _room.kind == House.HOME and _room.at_hearth(_player.position):
			_thought.think(&"dormir_casa" if _room.lit else &"hogar")
		return
	if not _building:
		for building: House in _all:
			if building.at_door(_player.position):
				_go_in(building)
				return
		for number in Cave.MOUTHS.size():
			if _player.position.distance_to(Cave.mouth_spot(number)) < Cave.ENTER:
				_enter_cave(number)
				return
	_village.tend(_building)
	_watch_offer()
	_tend_bear()
	_tend_prowler()
	var beckoning := _beckoning()
	for who: int in _village.folk:
		_village.folk[who].beckons = who in beckoning
	if _hearth_due and not (_building or _handing or _resting or _player.walking_to()):
		_hearth_due = false
		if _thought.think(&"cansado"):
			_show_hearth()
	var cell := _player_cell()
	_aim(cell)
	_name_action()
	_see_through(cell)
	_mark_plot(cell)
	_mark_reach(cell)
	# A cold fire near you asks for its wood; a burning one, the first time you
	# come back to one, says over itself what a night beside it is worth - the
	# fire's to explain, not his to think.
	var beside: Campfire = null
	for fire: Campfire in _fires.values():
		var near := fire.position.distance_to(_player.position) < FIRE_ASKS
		fire.ask(not _building and near, RELIGHT)
		if near and fire.lit():
			beside = fire
	if _plinth:
		_plinth.ask(not _building
			and _plinth.position.distance_to(_player.position) < Statue.ASKS)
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
		var shown := building == _showing
		# What a building still wants is always up over it, from wherever it can
		# be seen: a list you had to walk back to read was a list you forgot.
		# Only the one going up says nothing, because it has everything.
		building.ask(shown or not (_building and building == _site))
		# The plot nobody has started on pulses while you carry something for it,
		# and while the camera has gone over to show it to you.
		building.beckon(shown or building.next_stage() == 0 and building.given.is_empty()
			and not _building and _carries_any(wanted))

	# Turning on the spot changes what the key would act on, so it counts as
	# arriving somewhere new - and it has to, because a solid tree is a tree you
	# can only ever face. Pressed up against one, your cell never changes again.
	var look := _player.facing_step()
	if cell == _cell and look == _look:
		return
	if cell != _cell:
		_look_around(cell)
	_cell = cell
	_look = look
	var zone := World.zone_at(cell)
	# Somewhere too small to be a place - a brook - is the place either side.
	if World.ZONES[zone].get("quiet", false) and _zone >= 0:
		zone = _zone
	if zone != _zone:
		_zone = zone
		# Asked rather than remembered, because the jukebox already ignores
		# being asked for what it is playing.
		_jukebox.play(World.ZONES[zone]["music"])
	var chunk := _chunk_of(cell)
	if chunk != _chunk:
		_chunk = chunk
		_stream()
	_notice(cell)


func _tired() -> bool:
	...


## Breath: spent running, back by itself a moment after he stops, and what it
## lets him do next - run or not, walk at his pace or drag.
func _breathe() -> void:
	var delta := get_process_delta_time()
	if _player.running():
		_stamina = maxf(_stamina - RUN_DRAIN * delta, 0.0)
		_breather = BREATHER
		_run_spent += delta
		if _run_spent >= RUN_COST:
			_run_spent -= RUN_COST
			_spend(mini(1, _energy))
		if _stamina <= 0.0:
			_blown = true
			_thought.think(&"sin_aliento")
	else:
		_breather -= delta
		if _breather <= 0.0:
			_stamina = minf(_stamina + CATCH_BREATH * delta, STAMINA)
	if _blown and _stamina >= STAMINA * BLOWN_UNTIL:
		_blown = false
	_player.may_run = not _blown and not _tired() and _stamina > 0.0
	_player.winded = _stamina < STAMINA * WINDED_BELOW
	_hud.show_stamina(_stamina / STAMINA)


## The bear at its den while it is free: there when you are not too close to
## see it arrive, and not for a while after it has run off from you.
func _tend_bear() -> void:
	if _bear.get("stage", -1) != Bear.HUNTING or _beast or _clock.now() < _bear_shy:
		return
	var den: Vector2i = _bear["den"]
	if Vector2(_player_cell() - den).length() < Critter.SCARE / Grid.TILE_SIZE.x * 1.5:
		return
	_beast = Critter.new()
	_beast.kind = Critter.BEAR
	_beast.home = den
	_beast.watch = _player
	_beast.position = Grid.cell_to_world(den)
	_beast.fled.connect(func() -> void:
		_beast = null
		_bear_shy = _clock.now() + Bear.SHY)
	_beast.mauled.connect(_mauled.bind(_beast))
	_entities.add_child(_beast)
	_stand_in_front()


## The homotherium round today's lair while you are near it: there when you
## come within `PROWLS` cells, let go past `PROWL_GONE` unless it is after you,
## and at a new lair at dawn. The first time it gives chase, he knows to run.
func _tend_prowler() -> void:
	var lair := Critter.lair(_day)
	if _prowler and not is_instance_valid(_prowler):
		_prowler = null
	if _prowler:
		if _prowler.chasing():
			_thought.think(&"homoterio")
		elif _prowler.home != lair \
				or _player.position.distance_to(_prowler.position) > PROWL_GONE * Grid.TILE_SIZE.x:
			_prowler.queue_free()
			_prowler = null
		return
	if lair == Errand.NOWHERE or Vector2(_player_cell() - lair).length() > PROWLS:
		return
	_prowler = Critter.new()
	_prowler.kind = Critter.HOMOTHERIUM
	_prowler.home = lair
	_prowler.watch = _player
	_prowler.position = Grid.cell_to_world(lair)
	_prowler.mauled.connect(_mauled.bind(_prowler))
	_entities.add_child(_prowler)
	_stand_in_front()


## The bear or the homotherium has you: a blow that costs `Bear.MAUL` energy
## and throws you back the way it came, as far as there is ground to land on.
func _mauled(by: Critter) -> void:
	if not is_instance_valid(by):
		return
	var away := (_player.position - by.position).normalized()
	_spend(mini(Bear.MAUL, _energy))
	_hud.deny_energy()
	_sound.play(&"golpe")
	_player.move_and_collide(away * Bear.THROWN)
	var flash := _player.create_tween()
	flash.tween_property(_player, "modulate", Color.WHITE, 0.4).from(Color(2.2, 0.6, 0.5))
	_says.say([[KeyPad.keyed(Critter.KINDS[by.kind]["mauls"]), &"energy"]])
```
<!-- /código -->

<!-- código: scripts/thought.gd -->
**`scripts/thought.gd`** (cambios)

```gdscript
## Every thought the game has, in roughly the order you meet them.
##
## Each is thought in pictures, `draws` - `Bubble.GLYPHS`, left to right - and
## its `text` is only what they mean, for whoever reads this table: he has no
## words to think them in.
const HINTS := {
	&"mala_noche": {"says": "Vaya noche he pasado... Tres días huyendo de la crecida que se llevó mi campamento, y otra noche al raso. Dormiría mejor en una casa.",
		"draws": [&"tired", &"arrow", &"house"]},
	&"fuego": {"says": "Este fuego arde y no hay nadie a su lado. Alguien lo aviva cada noche... pero ¿quién?",
		"draws": [&"fire"]},
	&"casa": {"says": "Agua cerca, leña de sobra y un fuego que no se apaga. Creo que este es un buen lugar para asentarme y construir mi casa.",
		"draws": [&"plot", &"arrow", &"house"]},
	&"golpear_wood": {"says": "Si lo golpeo fuerte {gather}, seguro que me da madera.",
		"draws": [&"fist", &"arrow", &"wood"], "key": &"gather", "word": "Golpear"},
	&"golpear_stone": {"says": "Si la golpeo fuerte {gather}, seguro que me da piedra.",
		"draws": [&"fist", &"arrow", &"stone"], "key": &"gather", "word": "Golpear"},
	&"empezar": {"says": "Con estos materiales puedo empezar a construir {gather}.",
		"draws": [&"bag", &"arrow", &"plot"], "key": &"gather", "word": "Entregar"},
	&"mapa": {"says": "Me estoy alejando mucho. Miraré el mapa {map} para no perderme.",
		"draws": [preload("res://assets/ui/icon_map.png")], "key": &"map"},
	&"homoterio": {"says": "¡Un homoterio! Corre {run}, que a la carrera no me alcanza; agachado {sneak} no me ve hasta tenerme encima.",
		"draws": [&"paws", &"arrow", &"stamina"]},
	&"sin_aliento": {"says": "Sin aliento. Andando lo recupero; hasta entonces, nada de correr.",
		"draws": [&"stamina", &"arrow", &"tired"]},
	&"cueva": {"says": "Qué oscuro. Aquí dentro la roca esconde obsidiana y piedra para picar {gather}.",
		"draws": [&"pick", &"arrow", &"obsidian", &"plus", &"stone"]},
	&"cimientos": {"says": "Ya tengo para el suelo. Lo llevo al sitio marcado y lo entrego {gather}.",
		"draws": [&"stone", &"plus", &"wood", &"arrow", &"plot"]},
	&"cansado": {"says": "Estoy agotado. Tengo que dormir {gather} junto a una hoguera: la del pueblo siempre arde.",
		"draws": [&"tired", &"arrow", &"fire", &"plus", &"sleep"]},
	&"junto_al_fuego": {"draws": [&"fire", &"plus", &"sleep", &"arrow", &"full"],
		"text": "Durmiendo junto al fuego las recupero todas."},
	&"casa_hecha": {"says": "Esto ya sí que es una casa. Ahora podré descansar dentro.",
		"draws": [&"house"]},
	&"dentro": {"says": "Aquí dentro estoy a cubierto. Si enciendo el hogar {gather}, podré descansar.",
		"draws": [&"fire", &"plus", &"house", &"arrow", &"sleep"]},
	&"hogar": {"says": "Con un poco de madera enciendo el fuego {gather}.",
		"draws": [&"wood", &"arrow", &"fire"], "key": &"gather", "word": "Encender"},
	&"dormir_casa": {"says": "Durmiendo {gather} junto al fuego, bajo mi techo, recupero todas las fuerzas.",
		"draws": [&"house", &"plus", &"sleep", &"arrow", &"full"], "key": &"gather",
		"word": "Dormir"},
	&"comer": {"says": "Cuando me falten fuerzas, lo cojo del inventario {craft} y me lo como {gather}.",
		"draws": [preload("res://assets/ui/icon_dish_3.png"), &"arrow", &"energy"],
		"key": &"craft"},
	&"obras": {"says": "Lo que me hace Ruma lo llevo en el inventario {craft}: lo cojo y lo pongo {gather} donde quiera. Con el hacha lo desmonto.",
		"draws": [&"bag", &"arrow", &"plot"],
		"key": &"craft"},
	&"valla": {"says": "La valla la giro con {rotate} o con la rueda del ratón, y la pongo {gather} donde la veo.",
		"draws": [&"wood", &"arrow", &"plot"], "key": &"gather", "word": "Poner valla"},
}
```
<!-- /código -->

## Las instrucciones

Las dos teclas nuevas van a la lista de teclas, y dos preguntas nuevas a la
de preguntas.

<!-- código: scripts/instructions.gd -->
**`scripts/instructions.gd`**

```gdscript
extends CanvasLayer

## The keys, from the menu, and the questions somebody stuck asks (`FAQ`). A table rather than a paragraph, and the table is
## data, so adding a key is a line here and nothing else.
##
## It is no longer where you learn them, though - that is `thought.gd`, which
## tells you about a key at the moment it would be useful. This is the reference
## you come back to. `E` is one line: what it does depends on where you are and
## what you hold, and the action button always says it, so listing every case
## here was a second copy of that button that could only fall out of step.

## Every key and what it does, in the order you meet them.
const KEYS := [
	["WASD / flechas", "Andar por el mundo"],
	["Mayús", "Correr, mientras la tengas pulsada (gasta aguante)"],
	["C", "Agacharse y andar a hurtadillas, o volver a andar"],
	["Clic izquierdo", "Ir hasta allí"],
	["Clic derecho", "Actuar, como la E, sobre lo que tengas al lado"],
	["E", "Actuar: lo que diga el botón de acción, abajo a la derecha"],
	["0 - 7", "Coger de la barra: manos vacías, una herramienta o el grano"],
	["M", "Mirar el mapa del mundo y dónde estás"],
	["I", "Abrir el inventario: personaje, mochila y semillas"],
	["R / rueda", "Girar la valla que llevas en las manos"],
	["Esc", "Volver al menú, o cerrar lo que esté abierto"],
]

## What the game does not say on its own, or says once and you missed: a
## question and its answer, a row each, under the second tab. It is the one
## place that explains how a thing works rather than which key does it, so it
## is written for somebody stuck, in the order they are likely to get stuck.
const FAQ := [
	["¿Cómo giro una valla?",
		"Coge la valla del inventario (I) para llevarla en las manos. Con la R o la rueda del ratón da la vuelta a los cuatro lados de la casilla; la sombra verde dice dónde irá, y la pones con la E o con el clic derecho. Con el hacha la vuelves a recoger."],
	["¿Cómo llegan los demás personajes?",
		"Urko llega cuando terminas tu casa. Cada vez que alguien te enseña su herramienta, al rato viene el siguiente: Tarsa, Ameka, Bruk, Ruma y Dako. Brak, el cocinero, llega después de tu primera cosecha. Siempre vienen a tu puerta: si no aparecen, vuelve a casa."],
	["¿Qué quiere decir la admiración sobre alguien?",
		"Que tiene algo para ti: un oficio que enseñarte, un encargo o una tarea. La admiración también sale en el mapa y en el minimapa."],
	["¿Cómo hago un encargo?",
		"Cuando un vecino tiene un encargo, te pide algo nuevo para su oficio, como tejo, obsidiana o lino, y te ofrece llevarte. Pulsa la E (Ir con...) y te acompaña hasta allí en ese momento; si te quedas atrás, te espera. Allí te espera también mientras lo coges, y se lo das sin volver al pueblo. Si te vas sin aceptar, te lo vuelve a pedir al día siguiente. Los encargos no salen en el mapa: el camino te lo enseña él."],
	["¿Para qué hablo con los vecinos?",
		"Para conocerlos. Cada día que hablas con alguien que ya vive en el pueblo te cuenta un poco más de su historia, y tú le contestas; cuando no le queda nada que contar, te dice lo que le pasa por la cabeza, según el tiempo o la hora. Al pasar a su lado te saludan, de uno en uno, cuando acaban su trabajo charlan entre ellos, y al atardecer, junto a la hoguera, cuentan historias si te sientas cerca."],
	["¿Cómo aprendo a hacer herramientas?",
		"Habla con quien la enseña: te dice qué materiales necesita. Vuelve con ellos y dáselos con la E. Después te pedirá ayuda con su casa, y en su banco te hará las herramientas que sabe."],
	["¿Cómo levanto un edificio?",
		"Acércate a su solar: el tablón dice lo que falta. Con la E le das lo que lleves (también lo que tengas en los almacenes) y, cuando no falte nada, otra E lo levanta."],
	["¿Cómo come el pueblo?",
		"Cada vecino con casa gasta algo de los almacenes, nunca de tu mochila: madera y piedra por cada casa en pie; pescado, carne y algo del campo por cada vecino. Se cobra al amanecer. El marcador junto al reloj dice lo que se come al día y, entre paréntesis, lo que hay guardado; haz clic en él para ver todos los almacenes. Si mañana va a faltar algo, el marcador lo pone en rojo con un aviso, y al atardecer te lo digo."],
	["¿Qué traen los vecinos al pueblo?",
		"Cada uno trae cinco cargas al día de lo suyo (menos, y más despacio, si el pueblo pasa hambre): Urko y Ruma madera, Tarsa piedra, Ameka pescado, Bruk hierba y Dako carne. Cada carga sale en el marcador del pueblo con un +1. Después pasean, van al estanque o charlan."],
	["¿Por qué hay una nube sobre los vecinos?",
		"El pueblo está enfadado: dos amaneceres seguidos faltó algo en los almacenes. El primero sólo se queda descontento y trabaja más despacio; enfadado trabaja aún menos, no da encargos ni te ayuda a construir. Llena lo que falta: el primer amanecer en que coman todo, se les pasa."],
	["¿Cómo guardo cosas en un almacén?",
		"Entra en el edificio terminado y pulsa la E junto al montón cuando se ilumine. Lo guardado se gasta igual que lo de la mochila, en cualquier sitio."],
	["¿Por qué no me cabe más en la mochila?",
		"La mochila tiene 8 huecos, y en cada uno cabe una pila de hasta 20 de una sola cosa: material, semilla, cosecha, plato, obra o hallazgo. En el pueblo, el botón Guardar todo del inventario lleva cada cosa a su almacén; lo guardado se gasta igual que lo de la mochila. Bruk te cose sacos con más: 16 y luego 24."],
	["Me he quedado sin fuerzas.",
		"Duerme con la E junto a una hoguera encendida (la del pueblo nunca se apaga) o en tu casa con el hogar encendido. Comer un plato de Brak o sentarte en un banco también te devuelve fuerzas."],
	["¿Cómo siembro?",
		"Con la azada ara una casilla de la llanura o de la marisma. Coge el grano (el 7, o desde el inventario) y pulsa la E sobre el surco. Los cultivos crecen con los días, también mientras duermes."],
	["¿Cómo cruzo el río?",
		"Por los vados, donde el agua cubre poco, o tendiendo un puente con la E desde la orilla: cada casilla cuesta madera."],
	["¿Dónde está cada vecino?",
		"En el minimapa son puntos ocres, y en el mapa (M) se ven enteros. De noche duermen en casa."],
	["¿Cómo corro y para qué sirve ir agachado?",
		"Con Mayús pulsada corres casi el doble de rápido, pero gastas aguante (la barra azul del pie) y algo de energía. Se recupera solo poco después de parar; si la vacías, no puedes correr hasta que vuelva un poco, y andas más despacio. Cansado no se puede correr. Con la C te agachas y andas despacio: los animales, el oso y el homoterio no te ven hasta tenerte muy cerca."],
	["¿Qué es el homoterio?",
		"Un gran felino de colmillos de sable que cada día ronda un sitio distinto, lejos del pueblo. No se puede cazar: si te ve, te persigue, más rápido de lo que andas pero más despacio de lo que corres. Corre o pásale agachado. Si te alcanza, el zarpazo cuesta energía."],
	["¿Hay cuevas?",
		"Tres, al pie de los riscos grandes: entras andando por la boca. Dentro está oscuro y los pasillos son un laberinto; en los fondos sin salida hay rocas y obsidiana que picar (mejor con el pico). Lo que picas vuelve a estar a los tres días. Para salir, vuelve al pasillo por el que entraste, donde entra la luz del día."],
	["¿Llueve?",
		"Cada día hay una posibilidad entre diez de que llueva, hasta el amanecer siguiente. El reloj lo dice. Por ahora la lluvia no cambia nada más."],
]

const KEY_TONE := Color(1.00, 0.87, 0.55)
## How wide an answer is wrapped, and how tall the list of questions may grow
## before it scrolls.
const FAQ_WIDTH := 520.0
const FAQ_TALL := 330.0
## The tabs' pictures, PixelLab's like the menu's: a handprint on a stone for
## the keys, a question mark cut in one for the questions.
const TAB_ICONS := [preload("res://assets/ui/icon_menu_keys.png"),
	preload("res://assets/ui/icon_menu_faq.png")]

@onready var _table: GridContainer = $Center/Panel/Box/Table
@onready var _back: Button = $Center/Panel/Box/Back

var _was_focused: Control = null
## The two tabs, the keys and the questions, and the list under the second.
var _tabs: HBoxContainer
var _faq: ScrollContainer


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
	_build_faq()
	_show(false)


## The tabs over the table and the questions under it, built here rather than
## in the scene: they are a list of rows like the keys.
func _build_faq() -> void:
	var box := _table.get_parent()
	_tabs = HBoxContainer.new()
	_tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	_tabs.add_theme_constant_override("separation", 8)
	for tab: Array in [["Teclas", false], ["Preguntas", true]]:
		var button := Button.new()
		button.text = tab[0]
		button.icon = TAB_ICONS[int(tab[1])]
		button.toggle_mode = true
		button.pressed.connect(_show.bind(tab[1]))
		_tabs.add_child(button)
	box.add_child(_tabs)
	box.move_child(_tabs, _table.get_index())
	_faq = ScrollContainer.new()
	_faq.custom_minimum_size = Vector2(FAQ_WIDTH + 16.0, FAQ_TALL)
	_faq.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 3)
	for row: Array in FAQ:
		var question := Label.new()
		question.text = row[0]
		question.modulate = KEY_TONE
		list.add_child(question)
		var answer := Label.new()
		answer.text = row[1]
		answer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		answer.custom_minimum_size.x = FAQ_WIDTH
		list.add_child(answer)
		list.add_child(Control.new())
	_faq.add_child(list)
	box.add_child(_faq)
	box.move_child(_faq, _table.get_index() + 1)


## One tab or the other: the keys, or the questions.
func _show(questions: bool) -> void:
	_table.visible = not questions
	_faq.visible = questions
	_faq.scroll_vertical = 0
	for i in _tabs.get_child_count():
		var button: Button = _tabs.get_child(i)
		button.set_pressed_no_signal(i == int(questions))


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
	_show(false)
	_back.grab_focus()


func close() -> void:
	visible = false
	if _was_focused:
		_was_focused.grab_focus()
```
<!-- /código -->

## Pruébalo

Sal del claro con `Mayús` pulsada y mira cómo baja la barra azul. Si la
vacías, ni corres ni andas a tu paso hasta que se rellene un poco. Agáchate
con `C`: verás que te acercas mucho más a un conejo antes de que salga
corriendo. Y si en tus paseos te topas con el homoterio, corre.
