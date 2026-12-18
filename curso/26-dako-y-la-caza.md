# 26. Dako y la caza

Los conejos y las ardillas de la lección 9 sólo huyen. En esta lección llega Dako,
el cazador y el último de los maestros, que viene después de Ruma: te enseña la
lanza y te pide un ahumadero. Con la lanza en la mano, la tecla de acción (E) la
lanza hacia el animal más cercano; si acierta, te llevas su carne, un material nuevo que
va en la bolsa como los demás y que el ahumadero guarda.

## La lanza

La lanza es la sexta herramienta, `Toolkit.SPEAR`: madera y piedra, quince usos, no
abarata nada (`helps: Harvestable.GONE`) y se usa con un gesto nuevo,
`Player.THROW`. Su icono es `assets/ui/icon_spear.png`.

<!-- código: scripts/toolkit.gd -->
**`scripts/toolkit.gd`** (cambios)

```gdscript
const HOE := 4
const SPEAR := 5


## Everything the six differ in. `costs` is what making one takes out of your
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
##
## `sign` is its pictogram (`Bubble.GLYPHS`), for when somebody draws it.
##
## `verb` is the action button's word while it is the tool that decides what the
## key does: a rod in your hands and water near makes the key "Pescar".
##
## Nobody knows how to make any of them to begin with. Each is learnt from a
## person: a villager with a `teaches` column in `Folk.KINDS` shows him how, and
## after that it is made at their side (`main.gd`'s `_bench`). Which tools he
## knows is read off how far those lessons have got (`Village.taught`), so it is
## not kept twice.
const KINDS := {
	FIRE: {"name": "Hoguera", "verb": "Encender", "costs": {&"wood": 3, &"herb": 1},
		"uses": 1, "helps": Harvestable.GONE, "acts": Player.PLANT,
		"icon": preload("res://assets/ui/icon_fire.png"),
		"sign": &"fire"},
	AXE: {"name": "Hacha", "verb": "Talar", "costs": {&"wood": 1, &"stone": 2},
		"uses": 30, "helps": Harvestable.TREE, "acts": Player.CHOP,
		"icon": preload("res://assets/ui/icon_axe.png"),
		"sign": &"axe"},
	PICK: {"name": "Pico", "verb": "Picar", "costs": {&"wood": 1, &"stone": 2},
		"uses": 30, "helps": Harvestable.ORE, "acts": Player.MINE,
		"icon": preload("res://assets/ui/icon_pick.png"),
		"sign": &"pick"},
	ROD: {"name": "Caña", "verb": "Pescar", "costs": {&"wood": 1, &"herb": 1},
		"uses": 25, "helps": Harvestable.GONE, "acts": Player.CAST,
		"icon": preload("res://assets/ui/icon_rod.png"),
		"sign": &"rod"},
	HOE: {"name": "Azada", "verb": "Arar", "costs": {&"wood": 2, &"stone": 2},
		"uses": 40, "helps": Harvestable.GONE, "acts": Player.TILL,
		"icon": preload("res://assets/ui/icon_hoe.png"),
		"sign": &"hoe"},
	SPEAR: {"name": "Lanza", "verb": "Cazar", "costs": {&"wood": 2, &"stone": 1},
		"uses": 15, "helps": Harvestable.GONE, "acts": Player.THROW,
		"icon": preload("res://assets/ui/icon_spear.png"),
		"sign": &"spear"},
}
```
<!-- /código -->

El gesto ya está dibujado: las filas de lanzar están en `player_actions.png` desde
el principio, y la caminata con la lanza en la mano es el séptimo bloque de
`player_walk.png`. Así que en `Player` basta con una fila más en `ACTIONS` (echar
el brazo atrás y lanzar, catorce fotogramas por segundo, con el golpe en el sexto)
y con decir que la hoja de caminar tiene ahora siete caminatas (`WALKS`).

<!-- código: scripts/player.gd -->
**`scripts/player.gd`** (cambios)

```gdscript
const GIVE := 10
## Throwing the spear: drawn back over the shoulder and hurled.
const THROW := 11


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
##
## Three columns only the waking needs, and so optional: `plays` is another
## action's rows to borrow, `backwards` runs them from the last frame to the first,
## and `lead` holds that first frame before anything moves. Waking up is lying
## down to sleep in reverse, from a man asleep to a man standing, and the
## sleeping lasts a moment first, so you see him lying there before he stirs.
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
	GIVE: {"fps": 10.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": 4, "then": -1},
	THROW: {"fps": 14.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": 6, "then": -1},
	WAKE: {"fps": 6.0, "from": 0, "loops": 1, "holds": NO_HOLD,
		"lands": FRAMES, "then": -1, "plays": REST, "backwards": true, "lead": 9},
}


## How many walks that sheet stacks: bare hands and the six tools.
const WALKS := 7
```
<!-- /código -->

Con una herramienta más, las herramientas pasan a `1`-`6` y la semilla a `7`
(`SEED_KEY` vale ahora 7, y la acción `slot_7` ya está en el Input Map desde la
lección 1). Las manos siguen en el `0`.

<!-- código: scripts/tool_slot.gd -->
**`scripts/tool_slot.gd`** (cambios)

```gdscript
## The seed's, after the tools: six tools take `1` to `6`, so it is `7`.
const SEED_KEY := 7
```
<!-- /código -->

## La carne

La carne es un material más. `Bag.NAMES` le da nombre y `carried` la lleva siempre,
aunque sea a cero, porque el HUD enseña todos los materiales:

<!-- código: scripts/bag.gd -->
**`scripts/bag.gd`** (cambios)

```gdscript
## What to call each resource when a recipe is read out.
const NAMES := {&"wood": "madera", &"stone": "piedra", &"herb": "hierba",
	&"fish": "pescado", &"meat": "carne"}


## Material -> how many on your back. Always all five, even at nought, because
## the HUD shows all five.
var carried := {&"wood": 0, &"stone": 0, &"herb": 0, &"fish": 0, &"meat": 0}


## Material -> how many put away in a store: the carpentry's log stack, the
## stoneyard's blocks, the fish on the racks and the meat in the smokehouse.
var stored := {}
```
<!-- /código -->

Cada sitio que muestra materiales necesita su contador. En `scenes/hud.tscn` añade
un `HBoxContainer` **`Meat`** dentro de `Panel/Box/Counters` y otro dentro de
`Hotbar/Rows/Bag`, copiando los de `Fish`: un `TextureRect` **`Icon`** con
`assets/ui/icon_meat.png` y un `Label` **`Count`**. El de la barra empieza en
`0/10`.

<!-- código: scenes/hud.tscn -->
**`scenes/hud.tscn`**

```ini
[gd_scene load_steps=13 format=3]

[ext_resource type="Script" path="res://scripts/hud.gd" id="1_hud"]
[ext_resource type="Script" path="res://scripts/tool_row.gd" id="7_row"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_fish.png" id="8_fish"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_meat.png" id="12_meat"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_wood.png" id="2_wood"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_stone.png" id="3_stone"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_herb.png" id="4_herb"]
[ext_resource type="Script" path="res://scripts/energy_bar.gd" id="5_energy"]
[ext_resource type="Script" path="res://scripts/clock_dial.gd" id="6_dial"]
[ext_resource type="Texture2D" path="res://assets/ui/glyphs.png" id="13_glyphs"]

[sub_resource type="AtlasTexture" id="AtlasTexture_bag"]
atlas = ExtResource("13_glyphs")
region = Rect2(532, 0, 28, 30)

[sub_resource type="AtlasTexture" id="AtlasTexture_store"]
atlas = ExtResource("13_glyphs")
region = Rect2(560, 0, 28, 30)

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

[node name="Bag" type="HBoxContainer" parent="Panel/Box"]
layout_mode = 2
theme_override_constants/separation = 8

[node name="Sign" type="TextureRect" parent="Panel/Box/Bag"]
layout_mode = 2
texture = SubResource("AtlasTexture_bag")
stretch_mode = 3

[node name="Wood" type="HBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Wood"]
layout_mode = 2
texture = ExtResource("2_wood")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Bag/Wood"]
layout_mode = 2
text = "0/10"
vertical_alignment = 1

[node name="Stone" type="HBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Stone"]
layout_mode = 2
texture = ExtResource("3_stone")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Bag/Stone"]
layout_mode = 2
text = "0/10"
vertical_alignment = 1

[node name="Herb" type="HBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Herb"]
layout_mode = 2
texture = ExtResource("4_herb")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Bag/Herb"]
layout_mode = 2
text = "0/10"
vertical_alignment = 1

[node name="Fish" type="HBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Fish"]
layout_mode = 2
texture = ExtResource("8_fish")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Bag/Fish"]
layout_mode = 2
text = "0/10"
vertical_alignment = 1

[node name="Meat" type="HBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Meat"]
layout_mode = 2
texture = ExtResource("12_meat")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Bag/Meat"]
layout_mode = 2
text = "0/10"
vertical_alignment = 1

[node name="Store" type="HBoxContainer" parent="Panel/Box"]
visible = false
layout_mode = 2
theme_override_constants/separation = 8

[node name="Sign" type="TextureRect" parent="Panel/Box/Store"]
layout_mode = 2
texture = SubResource("AtlasTexture_store")
stretch_mode = 3

[node name="Wood" type="HBoxContainer" parent="Panel/Box/Store"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Store/Wood"]
layout_mode = 2
texture = ExtResource("2_wood")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Store/Wood"]
layout_mode = 2
text = "0"
vertical_alignment = 1

[node name="Stone" type="HBoxContainer" parent="Panel/Box/Store"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Store/Stone"]
layout_mode = 2
texture = ExtResource("3_stone")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Store/Stone"]
layout_mode = 2
text = "0"
vertical_alignment = 1

[node name="Herb" type="HBoxContainer" parent="Panel/Box/Store"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Store/Herb"]
layout_mode = 2
texture = ExtResource("4_herb")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Store/Herb"]
layout_mode = 2
text = "0"
vertical_alignment = 1

[node name="Fish" type="HBoxContainer" parent="Panel/Box/Store"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Store/Fish"]
layout_mode = 2
texture = ExtResource("8_fish")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Store/Fish"]
layout_mode = 2
text = "0"
vertical_alignment = 1

[node name="Meat" type="HBoxContainer" parent="Panel/Box/Store"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Store/Meat"]
layout_mode = 2
texture = ExtResource("12_meat")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Store/Meat"]
layout_mode = 2
text = "0"
vertical_alignment = 1

[node name="Seed" type="Label" parent="Panel/Box"]
layout_mode = 2
text = "Sin semillas"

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

En `hud.gd` los dos contadores entran en `_counts` y `_bag`. Y `deny_catch`, que
hacía destellar el contador de peces cuando no picaba nada, aprende a hacer
destellar el de lo que estuvieras buscando: un pez que se escapa y una lanza que
falla son el mismo «no» en el mismo sitio.

<!-- código: scripts/hud.gd -->
**`scripts/hud.gd`** (cambios)

```gdscript
@onready var _bag := {
	&"wood": $Panel/Box/Bag/Wood/Count,
	&"stone": $Panel/Box/Bag/Stone/Count,
	&"herb": $Panel/Box/Bag/Herb/Count,
	&"fish": $Panel/Box/Bag/Fish/Count,
	&"meat": $Panel/Box/Bag/Meat/Count,
}


@onready var _stored := {
	&"wood": $Panel/Box/Store/Wood/Count,
	&"stone": $Panel/Box/Store/Stone/Count,
	&"herb": $Panel/Box/Store/Herb/Count,
	&"fish": $Panel/Box/Store/Fish/Count,
	&"meat": $Panel/Box/Store/Meat/Count,
}


## The line came back empty, or the spear went wide. Nothing changed, so the
## flash on what you were after *is* the news.
func deny_catch(resource := &"fish") -> void:
	if _sound:
		_sound.play(&"negar")
	_flash(_bag[resource], MISS)
```
<!-- /código -->

En el inventario pasa lo mismo: un contador más en la columna de la bolsa,
`Center/Panel/Box/Columns/Bag/Counters/Meat`, con icono, número y nombre.

<!-- código: scenes/craft_menu.tscn -->
**`scenes/craft_menu.tscn`**

```ini
[gd_scene load_steps=11 format=3]

[ext_resource type="Script" path="res://scripts/craft_menu.gd" id="1_craft"]
[ext_resource type="Script" path="res://scripts/tool_row.gd" id="2_row"]
[ext_resource type="Script" path="res://scripts/energy_bar.gd" id="3_energy"]
[ext_resource type="Texture2D" path="res://assets/player_walk.png" id="4_player"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_wood.png" id="5_wood"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_stone.png" id="6_stone"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_herb.png" id="7_herb"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_fish.png" id="8_fish"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_meat.png" id="12_meat"]

[sub_resource type="AtlasTexture" id="AtlasTexture_portrait"]
atlas = ExtResource("4_player")
region = Rect2(0, 104, 54, 52)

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
text = "Inventario"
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
custom_minimum_size = Vector2(54, 52)
layout_mode = 2
texture = SubResource("AtlasTexture_portrait")
expand_mode = 1
stretch_mode = 5

[node name="Day" type="Label" parent="Center/Panel/Box/Columns/Who"]
layout_mode = 2
text = "Día 1"

[node name="Energy" type="Control" parent="Center/Panel/Box/Columns/Who"]
custom_minimum_size = Vector2(104, 30)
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

[node name="Meat" type="HBoxContainer" parent="Center/Panel/Box/Columns/Bag/Counters"]
layout_mode = 2
theme_override_constants/separation = 4

[node name="Icon" type="TextureRect" parent="Center/Panel/Box/Columns/Bag/Counters/Meat"]
layout_mode = 2
texture = ExtResource("12_meat")
stretch_mode = 3

[node name="Count" type="Label" parent="Center/Panel/Box/Columns/Bag/Counters/Meat"]
custom_minimum_size = Vector2(18, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Name" type="Label" parent="Center/Panel/Box/Columns/Bag/Counters/Meat"]
layout_mode = 2
text = "carne"
vertical_alignment = 1

[node name="ToolsHeading" type="Label" parent="Center/Panel/Box/Columns/Bag"]
layout_mode = 2
text = "Herramientas"

[node name="Tools" type="HBoxContainer" parent="Center/Panel/Box/Columns/Bag"]
layout_mode = 2
theme_override_constants/separation = 4
script = ExtResource("2_row")

[node name="Footer" type="HBoxContainer" parent="Center/Panel/Box"]
layout_mode = 2
alignment = 2

[node name="Close" type="Button" parent="Center/Panel/Box/Footer"]
theme_type_variation = &"CloseButton"
custom_minimum_size = Vector2(56, 0)
layout_mode = 2
text = "Cerrar"
```
<!-- /código -->

<!-- código: scripts/craft_menu.gd -->
**`scripts/craft_menu.gd`** (cambios)

```gdscript
@onready var _counts := {
	&"wood": $Center/Panel/Box/Columns/Bag/Counters/Wood/Count,
	&"stone": $Center/Panel/Box/Columns/Bag/Counters/Stone/Count,
	&"herb": $Center/Panel/Box/Columns/Bag/Counters/Herb/Count,
	&"fish": $Center/Panel/Box/Columns/Bag/Counters/Fish/Count,
	&"meat": $Center/Panel/Box/Columns/Bag/Counters/Meat/Count,
}
```
<!-- /código -->

`Handover` también necesita su dibujo: su tabla de iconos tiene todos los
materiales, para que nada de lo que cambie de manos se quede sin el suyo.

<!-- código: scripts/handover.gd -->
**`scripts/handover.gd`** (cambios)

```gdscript
## The materials as the HUD draws them, so a log in the air is the log in the
## corner.
const ICONS := {
	&"wood": preload("res://assets/ui/icon_wood.png"),
	&"stone": preload("res://assets/ui/icon_stone.png"),
	&"herb": preload("res://assets/ui/icon_herb.png"),
	&"fish": preload("res://assets/ui/icon_fish.png"),
	&"meat": preload("res://assets/ui/icon_meat.png"),
}
```
<!-- /código -->

Los bocadillos ya saben dibujar la lanza y la carne: `spear` y `meat` están en
`assets/ui/glyphs.png` y en `Bubble.GLYPHS` desde la lección 13. Dako dibuja la
lanza para decir qué enseña, y la carne tiene su pictograma como los demás
materiales, para cuando un bocadillo la cuente.

## Los animales

Cada animal da una cantidad de carne, que es una columna nueva de `Critter.KINDS`
(`meat`: dos un conejo, una una ardilla). Además, `Critter` contesta a dos cosas
nuevas. `running` dice si ya está huyendo o trepando, porque así es más difícil de
acertar. `hunted` es la lanza que le da, y le dice desde dónde vino. Lo que hace
es una pequeña historia en tres tiempos, porque un animal que se ladeaba donde
estaba y se desvanecía parecía un animal que había decidido tumbarse:

- **El golpe**: destella en blanco (`STRUCK`) y sale despedido `KNOCK` píxeles
  en sentido contrario a la lanza, por el aire (`TOSS` de alto), girando hasta
  quedar de lado (`_tumble`, en `TUMBLE` segundos). Gira sobre sus pies, que es
  donde está clavado el dibujo.
- **La caída**: `_thud` lo aplasta un instante contra el suelo, como al aterrizar
  de un salto, y levanta una nube de polvo que `_draw` pinta (`_dust`, `DUST`,
  `DUST_TINT`).
- **La quietud**: se queda tendido `LIE` segundos sin moverse, que es lo que dice
  que está muerto, y luego se hunde un poco mientras se desvanece (`SINK`).

Antes de todo emite `fled`, la misma señal de un animal asustado,
y así el `Streamer` deja su casilla vacía un rato (`Critter.HIDES`) y el siguiente
no está allí en cuanto vuelves la vista.

<!-- código: scripts/critter.gd -->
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
## off the ground throughout. `meat` is what one gives a hunter. One that `charges`
## does not run from you at all: it goes for you (`CHARGE`).
const KINDS := {
	RABBIT: {"name": "conejo", "zones": [World.LLANADA, World.PARAMO, World.MARISMA],
		"share": 30, "speed": 230.0, "climbs": false, "air": Vector2(0.25, 0.75),
		"lift": 9.0, "meat": 2, "sheet": preload("res://assets/critter_rabbit.png")},
	SQUIRREL: {"name": "ardilla", "zones": [World.BOSQUE],
		"share": 60, "speed": 125.0, "climbs": true, "air": Vector2(0.0, 1.0),
		"lift": 4.0, "meat": 1, "sheet": preload("res://assets/critter_squirrel.png")},
}


func _run(delta: float) -> void:
	...


## Whether it is off already, running or climbing: a harder thing to hit.
func running() -> bool:
	return _running


## Struck by a spear thrown from `from`: a flash, a toss up and over away from
## the blow, a thud onto its side in a puff of dust, a moment lying there, and it
## sinks out of sight. Its cell stays empty for as long as a frightened one's
## would (`fled`), so the next is not there the moment you look back.
##
## It used to tip over a quarter turn where it sat and fade, which read as the
## animal deciding to lie down: what says *struck* is the flash and being
## knocked off its feet, and what says *dead* is the stillness before it goes.
func hunted(from := Vector2.INF) -> void:
	set_process(false)
	_running = false
	fled.emit()
	var away := Vector2.RIGHT if from == Vector2.INF else (position - from).normalized()
	var side := 1.0 if away.x >= 0.0 else -1.0
	_sprite.frame_coords = Vector2i(0, _heading)
	_sprite.position = Vector2.ZERO
	_sprite.scale = Vector2.ONE
	var fall := create_tween()
	fall.tween_property(_sprite, "modulate", Color.WHITE, STRUCK).from(Color(4.0, 4.0, 4.0))
	fall.parallel().tween_property(self, "position", (position + away * KNOCK).round(),
		TUMBLE).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	fall.parallel().tween_method(_tumble.bind(side), 0.0, 1.0, TUMBLE)
	fall.tween_callback(_thud)
	fall.tween_interval(LIE)
	fall.tween_property(_sprite, "modulate:a", 0.0, SINK)
	fall.parallel().tween_property(_sprite, "position:y", 3.0, SINK)
	await fall.finished
	queue_free()


## How it goes down: how long the flash takes to fade, how far it is knocked and
## how high it is tossed, how long that takes, how long it lies still and how
## long it takes to sink away; and the dust it raises landing.
const STRUCK := 0.25
const KNOCK := 10.0
const TOSS := 8.0
const TUMBLE := 0.32
const LIE := 0.9
const SINK := 0.6
const DUST := 0.45
const DUST_TINT := Color(0.72, 0.62, 0.45)

## How far the dust has spread, 0 to 1, or below 0 for none.
var _dust := -1.0


## Partway through being knocked over: up and back down on an arc, turning onto
## its side round its feet, which is where the sprite is pinned.
func _tumble(part: float, side: float) -> void:
	_sprite.position.y = -roundf(sin(part * PI) * TOSS)
	_sprite.rotation = side * PI * 0.5 * part
	queue_redraw()


## On the ground: a squash and a puff of dust.
func _thud() -> void:
	_sprite.position.y = 0.0
	create_tween().tween_property(_sprite, "scale", Vector2.ONE, LAND * 2.0).from(SQUASH)
	var dust := create_tween()
	dust.tween_method(func(part: float) -> void:
		_dust = part
		queue_redraw(), 0.0, 1.0, DUST)
	dust.tween_callback(func() -> void:
		_dust = -1.0
		queue_redraw())


## Its shadow, which stays on the ground when it leaves it, and shrinks.
func _draw() -> void:
	var high: float = -_sprite.position.y / KINDS[kind]["lift"] if _sprite else 0.0
	var size := SHADOW * (1.0 - 0.3 * high)
	draw_set_transform(Vector2(0.0, -1.0), 0.0, Vector2(1.0, size.y / size.x))
	draw_circle(Vector2.ZERO, size.x, Color(SHADOW_TINT, SHADOW_TINT.a * (1.0 - 0.4 * high)))
	draw_set_transform(Vector2.ZERO)
	if _dust < 0.0:
		return
	# Six specks kicked out sideways and fading, whole pixels.
	for i in 6:
		var way := Vector2.from_angle(PI + i * PI / 5.0) * Vector2(1.0, 0.5)
		var at := (way * (4.0 + 10.0 * _dust)).round()
		draw_rect(Rect2(at, Vector2(2.0, 2.0)), Color(DUST_TINT, 1.0 - _dust))
```
<!-- /código -->

## Cazar

En `main.gd` hay tres partes. Recuerda que en los bloques de cambios cada función
que aparece se sustituye entera.

Primero, los números. La lanza llega a `THROW_REACH` píxeles, unas dos veces la
distancia a la que un animal te deja acercarte (`Critter.SCARE`), así que hay un
momento para lanzar antes de que se vaya. Lanzar cuesta `THROW_ENERGY`, y acierta
`HIT_SITTING` veces de cada cien a un animal quieto y `HIT_RUNNING` a uno que corre.

<!-- código: scripts/main.gd THROW_REACH THROW_ENERGY HIT_SITTING HIT_RUNNING -->
**`scripts/main.gd`** (cambios)

```gdscript
const REACH := 56.0

## How far a spear flies, in pixels: about twice how near an animal lets you
## come (`Critter.SCARE`), so there is a moment to throw before it goes. What a
## throw takes out of you, and how often it lands on one sitting still and on
## one already running.
const THROW_REACH := 220.0
const THROW_ENERGY := 3
const HIT_SITTING := 70
const HIT_RUNNING := 30
```
<!-- /código -->

Segundo, la tecla. Con la lanza en las manos, un animal a tiro es para lo que sirve
`gather` (E): en `_intent` va justo después de la persona que tengas delante y
antes que trabajar lo que tienes a los pies, con la palabra de la lanza,
«Cazar»:

<!-- código: scripts/main.gd _intent -->
**`scripts/main.gd`** (cambios)

```gdscript
## What the action key would do right now, and the word for it: `[verb,
## Callable]`, or empty for nothing. The one place that decides, read by the key
## (`_on_gather_requested`) and by the button that names it (`_name_action`), so
## the word on the button is never a guess at what the key will do - it is the
## same answer, asked twice. The questions are asked in the order things win:
## whoever is in front of you before anything on the ground, because you would
## not pick a pebble up while somebody is talking to you.
func _intent() -> Array:
	if _indoors:
		return _intent_indoors()
	var person := _village.ahead(false)
	if person:
		return ["Hablar con %s" % Folk.KINDS[person.who]["name"], _talk.bind(person)]
	if _bag.held == Toolkit.SPEAR and _bag.tools.get(Toolkit.SPEAR, 0) > 0:
		var prey := _prey()
		if prey:
			return [Toolkit.KINDS[Toolkit.SPEAR]["verb"], _hunt.bind(prey)]
	var cell := _player_cell()
	# A building at hand that still has something to put up: the same key that
	# works the land builds on it - handing over what it wants, or, with
	# nothing missing, putting it up.
	var site := _site_at_hand()
	if site:
		var giving := site.needs().keys().any(func(resource: StringName) -> bool:
			return _bag.stock().get(resource, 0) > 0)
		return ["Entregar" if giving else "Construir", _build.bind(site)]
	# A ripe plant: it is standing on a cell nothing else can be on, so there is
	# nothing to be ambiguous about.
	var crop: Crop = _crops.get(cell)
	if crop and crop.ripe():
		return ["Cosechar", _harvest.bind(cell, crop)]
	# A cold hearth underfoot or just ahead. Before the props, because a fire sits
	# on a cell nothing else can be on, and before the tool in your hands, because
	# lighting a new fire beside a dead one is not what anybody means.
	var cold := _cold_fire(cell)
	if cold:
		return ["Encender", _relight.bind(cold)]
	var at := _target(cell)
	var prop: Harvestable = _streamer.props.get(at)
	if prop and prop.workable():
		# A tree or a rock without the tool for it is not felled or quarried but
		# beaten at with your fists, and the key says so.
		if Harvestable.KINDS[prop.kind]["action"] == Player.SWING \
				and _bag.helping(prop.kind) == Toolkit.NONE:
			return ["Golpear", _work.bind(at)]
		return [Harvestable.KINDS[prop.kind]["verb"], _work.bind(at)]
	# Nothing to work, so where you are and what is in your hands decide what
	# the key means. One key for all of it, because what he can do is always
	# plain from where he is.
	# Beside a burning fire, you lie down to sleep.
	if _fire_near(cell):
		return ["Dormir", _sleep]
	var held := _bag.held if _bag.tools.get(_bag.held, 0) > 0 else Toolkit.NONE
	# The hoguera goes in the ground.
	if held == Toolkit.FIRE:
		return [Toolkit.KINDS[held]["verb"], _light_fire.bind(cell)]
	# The rod casts a line.
	if held == Toolkit.ROD and _water_near(cell):
		return [Toolkit.KINDS[held]["verb"], _cast.bind(cell)]
	# An open furrow takes the seed in your hands, and the hoe breaks new ground.
	if _bag.held == Bag.GRAIN and _tilled.has(cell) and not _crops.has(cell):
		return ["Sembrar", _sow.bind(cell)]
	if held == Toolkit.HOE and not _tilled.has(cell) and _sowable(cell):
		return [Toolkit.KINDS[held]["verb"], _till.bind(cell)]
	return []
```
<!-- /código -->

Tercero, la caza. `_prey` busca el animal más cercano dentro del alcance entre los
que tiene el `Streamer` en `critters`. `_hunt` comprueba antes de gastar nada que
la carne cabe en la bolsa y que tienes energía, como cualquier otra recogida; se
gira hacia el animal, hace el gesto, cobra y desgasta la lanza (falle o acierte).
La probabilidad se decide en ese momento, según si el animal corría.

En el golpe del gesto, la lanza sale volando hacia donde estaba el animal con
`Handover.throw`, el mismo arco que hace un material al entregarlo. Al caer, o le
da (suena `golpe`, `hunted` tumba al animal lejos de ti y la carne va a la bolsa
con `_on_gathered`) o no
(destella el contador de carne en frío y el animal sigue a lo suyo, así que
puedes volver a intentarlo). Entre `await` y `await` el animal puede haber desaparecido, así que se
comprueba con `is_instance_valid` antes de tocarlo.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
func _move_shoal(from: Vector2i) -> void:
	...


# --------------------------------------------------------------------------
# Hunting
# --------------------------------------------------------------------------

## The nearest animal a spear would reach, or nobody.
func _prey() -> Critter:
	var best: Critter = null
	var nearest := THROW_REACH
	for critter: Critter in _streamer.critters.values():
		var away := critter.position.distance_to(_player.position)
		if away < nearest:
			nearest = away
			best = critter
	return best


## Throws the spear at an animal: he turns to it, draws back and hurls, and the
## spear flies to where it was (`Handover`, the same arc a gift takes). It wears
## with every throw, landed or not. A hit gives its meat - asked of the bag
## before anything is spent, like every other gathering - and a miss only
## flashes the meat counter: the animal was already watching you, and runs or
## sits as it would have anyway.
func _hunt(prey: Critter) -> void:
	if _full(&"meat") or not _has_energy(THROW_ENERGY):
		return
	_player.face(prey.position - _player.position)
	if not _player.act(Toolkit.KINDS[Toolkit.SPEAR]["acts"]):
		return
	_spend(THROW_ENERGY)
	_wear(Toolkit.SPEAR)
	var chance := HIT_RUNNING if prey.running() else HIT_SITTING
	await _player.action_hit
	if not is_instance_valid(prey):
		return
	var spear := Handover.throw(_entities, Toolkit.KINDS[Toolkit.SPEAR]["icon"],
		_player.position, prey.position)
	await spear.landed
	if not is_instance_valid(prey):
		return
	if randi() % 100 < chance:
		_sound.play(&"golpe")
		var meat: int = Critter.KINDS[prey.kind]["meat"]
		prey.hunted(_player.position)
		_on_gathered(&"meat", meat)
	else:
		_hud.deny_catch(&"meat")
```
<!-- /código -->

## Dako y el ahumadero

Dako es la fila `HUNTER` de `Folk.KINDS`, número 23 (`villager_23.png`). Enseña la
lanza, viene después de Ruma (`after: FIREKEEPER`) y quiere el ahumadero en
`World.VILLAGE[&"ahumadero"]`. Su oficio no tiene nada en qué trabajar: caza en
campo abierto, así que no tiene `props`, ni nada que salte de los golpes. Tiene
`spear`, y su último golpe de cada viaje es la lanza saliendo volando
(`Villager._blow`); vuelve a casa con carne.

<!-- código: scripts/folk.gd -->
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
## There are six rows, every one of them a teacher, and that is on purpose:
## the sheets are commissioned one at a time, from PixelLab at the player's own
## 48-pixel canvas so that a grown villager stands as tall as he does, and a
## villager joins the table when the art for that villager exists. Eighteen more
## are written out below, waiting, because the one column that had to be
## *measured* is already right in them.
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
##
## `says` is what they tell you when you go up to them and press the action
## key: a row of pictograms (`Bubble.GLYPHS`) - what they are about, more or
## less - under `tells`, the same in words. `meets` is how they introduce
## themselves the first time, over the tool they have come to teach.
##
## `teaches` is the one column that makes a villager more than scenery: a tool
## from `Toolkit.KINDS` that this person knows how to make and you do not. Such a
## person is not about until they come to you (`Village.lessons`, which is
## also where you can read when), and when you talk to them they draw what the
## tool is made of. Talk to them again with that in your bag and you hand it
## over; they make the tool in front of you, and after that you know how.
##
## `comes` and `after` say when a teacher sets off to find you: `&"casa"` a
## little while after your house is finished, or `after` another teacher has
## taught you their tool, a little while after.
##
## `builds` is what they ask of you after that: help putting up a building of
## theirs, a `House` kind, on the cells centred on `site`. `home` is its
## doorstep, which is where they have been living rough all along.
##
## `works` is their trade, plied once that building is up (or, for one who
## builds nothing, once they have taught you): what their routine's `trabajar`
## goes out to do. `props` is what they work at - `Harvestable` kinds, the
## nearest few to the routine's place - or `water` for somewhere to fish, and
## neither for a hunter, who works the open ground; `chips` is what flies off
## each blow (a `Puff` row), `carries` the material they take home (hugged on
## the way, `laden_of`, and its HUD icon flying in at the door), and `rod` and
## `spear` what they are seen to work with.
## Nothing they make is yours: it is a village going about its life.
const KINDS := {
	FISHER: {"name": "Ameka", "home": World.VILLAGE[&"pesquero"] + DOORSTEP,
		"focus": &"pesca", "roam": 4, "says": [&"rod"], "teaches": Toolkit.ROD,
		"meets": "Soy Ameka. En el agua hay peces, y con una caña puedes sacarlos. Yo sé hacerlas.",
		"tells": "Los peces se mueven: si dejan de picar, prueba más allá en la orilla.",
		"thanks": "¡Gracias por tu esfuerzo! Ya tengo mi pesquero. Entra siempre que quieras: allí te hago cañas, y puedes guardar tu pescado.",
		"bench": "Aquí te hago una caña cuando la necesites. Háblame {gather} y elige qué fabricar.",
		"heap": "Y en esas rejillas puedes dejar tu pescado. Acércate con él y déjalo {gather}: lo guardado lo puedes gastar en cualquier sitio.",
		"builds": House.FISHERY, "site": World.VILLAGE[&"pesquero"], "after": MASON,
		"works": {"water": true, "chips": Puff.SPLASH, "carries": &"fish", "rod": true}},
	FARMER: {"name": "Bruk", "home": World.VILLAGE[&"granero"] + DOORSTEP,
		"focus": &"campo", "roam": 5, "says": [&"hoe", &"plot"], "teaches": Toolkit.HOE,
		"meets": "Soy Bruk. Con una azada abres surcos en la tierra y puedes sembrar.",
		"tells": "Ara {gather} con la azada, siembra {gather} y espera unos días: la cosecha te da más semillas.",
		"thanks": "¡Gracias por tu esfuerzo! Ya tengo mi granero. Entra siempre que quieras: allí te hago azadas, y puedes guardar tus semillas y tu hierba.",
		"bench": "Aquí te hago una azada cuando la necesites. Háblame {gather} y elige qué fabricar.",
		"heap": "Y en esas tinajas puedes guardar tus semillas y tu hierba. Acércate y déjalas {gather}: lo guardado lo puedes sembrar o gastar en cualquier sitio.",
		"builds": House.GRANARY, "site": World.VILLAGE[&"granero"], "after": FISHER,
		"works": {"props": [Harvestable.BUSH, Harvestable.PICKED_BUSH],
			"chips": Puff.LEAVES, "carries": &"herb"}},
	ELDER: {"name": "Urko", "home": World.VILLAGE[&"carpintería"] + DOORSTEP,
		"focus": &"herramientas", "roam": 3, "says": [&"wood", &"arrow", &"axe"],
		"meets": "Soy Urko. He visto tu casa nueva. Con un hacha talarías árboles mucho más rápido, y yo sé hacerlas.",
		"tells": "Con madera y piedra hago hachas. Si se te rompe la tuya, ven a mi carpintería.",
		"thanks": "¡Gracias por tu esfuerzo! Ya tengo mi carpintería. Entra siempre que quieras: allí te hago hachas, y puedes guardar tu madera.",
		"bench": "Aquí, en mi banco, te hago un hacha cuando la necesites. Háblame {gather} y elige qué fabricar.",
		"heap": "Y esa pila es para tu madera. Acércate con ella y déjala {gather}: la guardada la puedes gastar en cualquier sitio.",
		"teaches": Toolkit.AXE, "builds": House.WORKSHOP,
		"site": World.VILLAGE[&"carpintería"], "comes": &"casa",
		"works": {"props": [Harvestable.TREE], "chips": Puff.WOOD, "carries": &"wood"}},
	MASON: {"name": "Tarsa", "home": World.VILLAGE[&"cantería"] + DOORSTEP,
		"focus": &"piedra", "roam": 3, "says": [&"stone", &"arrow", &"pick"],
		"meets": "Soy Tarsa. Urko me ha hablado de ti. Con un pico sacarás piedra de las rocas sin dejarte las manos.",
		"tells": "Trabajo la piedra. Si necesitas otro pico, búscame en la cantería.",
		"thanks": "¡Gracias por tu esfuerzo! Ya tengo mi cantería. Entra siempre que quieras: allí te hago picos, y puedes guardar tu piedra.",
		"bench": "Aquí te hago un pico cuando lo necesites. Háblame {gather} y elige qué fabricar.",
		"heap": "Y ese montón es para tu piedra. Acércate con ella y déjala {gather}: la guardada la puedes gastar en cualquier sitio.",
		"teaches": Toolkit.PICK, "builds": House.STONEYARD,
		"site": World.VILLAGE[&"cantería"], "after": ELDER,
		"works": {"props": [Harvestable.ORE], "chips": Puff.STONE, "carries": &"stone"}},
	FIREKEEPER: {"name": "Ruma", "home": Vector2i(93, 177), "focus": &"fuego",
		"roam": 3, "says": [&"fire"], "teaches": Toolkit.FIRE, "after": FARMER,
		"meets": "Soy Ruma, guardo el fuego. Te enseño a hacer una hoguera que puedas llevar contigo.",
		"tells": "Una hoguera arde una noche. Dormir {gather} junto a ella te devuelve las fuerzas.",
		"works": {"props": [Harvestable.TREE, Harvestable.STUMP, Harvestable.WOOD],
			"chips": Puff.WOOD, "carries": &"wood"}},
	HUNTER: {"name": "Dako", "home": World.VILLAGE[&"ahumadero"] + DOORSTEP,
		"focus": &"caza", "roam": 4, "says": [&"spear"], "teaches": Toolkit.SPEAR,
		"meets": "Soy Dako, cazador. Con una lanza puedes cazar conejos y ardillas, y tener carne.",
		"tells": "Acércate despacio: un animal quieto es más fácil de cazar {gather} que uno que huye.",
		"thanks": "¡Gracias por tu esfuerzo! Ya tengo mi ahumadero. Entra siempre que quieras: allí te hago lanzas, y puedes guardar tu carne.",
		"bench": "Aquí te hago una lanza cuando la necesites. Háblame {gather} y elige qué fabricar.",
		"heap": "Y ahí cuelga la carne. Acércate con la tuya y déjala {gather}: la guardada la puedes gastar en cualquier sitio.",
		"builds": House.SMOKEHOUSE, "site": World.VILLAGE[&"ahumadero"],
		"after": FIREKEEPER,
		"works": {"chips": Puff.NONE, "carries": &"meat", "spear": true}},
}

## Where somebody who builds lives before their building is up: on the doorstep
## of its plot, three cells in front of its middle.
const DOORSTEP := Vector2i(0, 3)

## The fisherwoman, who teaches the rod once Tarsa has taught the pick and wants
## a fishing hut by the pond; the farmer, who teaches the hoe after her and
## wants a granary; and the fire-keeper, who teaches the fire you can carry and
## builds nothing - she makes it wherever you find her.
const FISHER := 0
const FARMER := 1
const FIREKEEPER := 22
## The hunter, who comes last of all and teaches the spear.
const HUNTER := 23

## The old man who lives at the edge of the clearing. Twenty, past the numbers
## kept for those waiting on their art, so his sheet (`villager_20.png`) takes
## nobody's.
const ELDER := 20
## The stonemason, who comes once Urko has taught you the axe, teaches the pick
## and wants a stoneyard: a workshop and a store for cut stone.
const MASON := 21

## How far a lesson has got, per teacher. Nothing at all is "not yet": they have
## not come. `COMING` is on the way to you, `ASKING` has told you what they want,
## `TAUGHT` is done. After it, for one who `builds`: `BUILDING` while their house
## is going up, `HOUSED` once it is. Ordered, so "has taught" is `>= TAUGHT`.
const COMING := 0
const ASKING := 1
const TAUGHT := 2
const BUILDING := 3
const HOUSED := 4


## What a teacher says when you first talk to them: who they are over the tool,
## and then what it is made of making it. The bill is the tool's own row, so
## the words, the pictures and the price cannot disagree.
static func asking(who: int) -> Array:
	var kind: int = KINDS[who]["teaches"]
	var tool: StringName = Toolkit.KINDS[kind]["sign"]
	var costs: Dictionary = Toolkit.KINDS[kind]["costs"]
	return [[KINDS[who]["meets"], tool],
		[KeyPad.keyed("Tráeme %s, dámelo {gather} y te enseño.") % Bag.listed(costs)] + Speech.signs(costs) + [&"arrow", tool]]


## What they are about, in words and pictures.
static func telling(who: int) -> Array:
	return [KeyPad.keyed(KINDS[who]["tells"])] + KINDS[who]["says"]


## The sheet a villager is drawn from. Built from the number rather than stored,
## for the same reason a crop's kind is its row in `crop.png`: a column
## holding a path that is always the number with a prefix on it is a column that
## can disagree with the number.
static func sheet_of(who: int) -> Texture2D:
	return load("res://assets/villager_%02d.png" % who)


## The same walk with what they take home from work in their arms, for the way
## back (`Villager._carry`): a PixelLab state of the same person, walked with the
## same template, in the same rows.
static func laden_of(who: int) -> Texture2D:
	return load("res://assets/villager_%02d_carry.png" % who)
```
<!-- /código -->

En `scripts/villager.gd`, `_blow` lanza la lanza en el último golpe de quien
lleva `spear`: el mismo `Handover.throw` que la tuya, el icono de la lanza
volando dos casillas en la dirección en que mira.

<!-- código: scripts/villager.gd -->
**`scripts/villager.gd`** (cambios)

```gdscript
## One blow at the work: they lean into it and something flies off it. The
## last of a hunter's is the spear going.
func _blow(last: bool) -> void:
	var at := Grid.cell_to_world(_facing_cell)
	reach_out(at)
	var chips: int = trade.get("chips", Puff.NONE)
	if chips != Puff.NONE and (last or chips != Puff.SPLASH):
		var puff := Puff.of(chips)
		puff.position = at + Vector2(0.0, Puff.BASE * 0.5 if chips == Puff.SPLASH else 0.0)
		get_parent().add_child(puff)
	if last and trade.get("spear", false):
		Handover.throw(get_parent(), Toolkit.KINDS[Toolkit.SPEAR]["icon"], position,
			position + Vector2.from_angle(_row * TAU / Player.HEADINGS) * 64.0)
```
<!-- /código -->

Caza en el cazadero, una llanada abierta al sureste: la última línea de
`data/lugares.txt`.

<!-- código: data/lugares.txt -->
**`data/lugares.txt`**

```text
# Lugares con nombre para las rutinas de los aldeanos.
#
# Una línea por lugar: un nombre sin espacios y una casilla x,y del mundo.
# Lo que va detrás de # no cuenta.
#
# Las rutinas entienden además «casa», que es la casa de cada aldeano, y una
# casilla escrita tal cual, como 96,126. Donde despiertas es 89,178, y la
# hoguera del claro está en 90,178.

hoguera      90,180     # dos pasos al sur del fuego, para no pisarlo
fuego        90,178     # el fuego mismo: para un corro a su alrededor
laguna       81,195     # la orilla este del lago del pueblo, donde se pesca

# Donde trabaja cada uno una vez tiene su casa (ver «trabajar» en
# data/rutinas/ameka.txt): un sitio con lo suyo a menos de cinco pasos.
arboleda     95,160     # árboles al norte de la carpintería, para Urko
pedregal     81,163     # rocas al norte de la cantería, para Tarsa
matorral     105,190    # matas al este del granero, para Bruk
leñera       88,194     # árboles al sur del pueblo, para la leña de Ruma
cazadero     104,198    # llanada abierta al sureste, donde caza Dako
```
<!-- /código -->

Crea `data/rutinas/dako.txt`:

<!-- código: data/rutinas/dako.txt -->
**`data/rutinas/dako.txt`**

```text
# La rutina de Dako, el cazador. Mira data/rutinas/ameka.txt para lo que
# significa cada cosa.

Amanecer:   cazadero   trabajar
Atardecer:  fuego      corro
Anochecer:  casa       dormir
```
<!-- /código -->

El ahumadero es el tercero de los almacenes de una imagen por etapa
(`smokehouse.png`): postes, armazón y techo. Como los otros dos, se hace con lo que
da la tierra (madera, piedra y, para el techo, ocho de hierba y dos de madera) y
nunca con lo que cazas o pescas: la carne es para lo que sirve, no de lo que está
hecho. Guarda carne (`stores: &"meat"`).

<!-- código: scripts/house.gd -->
**`scripts/house.gd`** (cambios)

```gdscript
## The three stores the later teachers want, a picture a stage (`blows` 1): the
## first teachers' buildings have two pictures a stage, and these three - asked
## for when every picture was ten of PixelLab's generations - have the footing,
## the frame and the finished thing. Bruk's granary on its stilts, where the
## seed is kept; Ameka's fishing hut with its drying racks; the hunter's
## smokehouse, hung with meat. All three are built of what the land gives -
## wood, stone and thatch - and never of what you hunt or catch: that is what
## they are for, not what they are made of.
const GRANARY_STAGES := [
	{"name": "Plataforma", "costs": {&"wood": 10, &"stone": 2}, "energy": 10,
		"acts": Player.SWING, "chips": Puff.WOOD},
	{"name": "Paredes", "costs": {&"wood": 6, &"herb": 6}, "energy": 10,
		"acts": Player.PLANT, "chips": Puff.LEAVES},
	{"name": "Techo", "costs": {&"herb": 10, &"wood": 2}, "energy": 10,
		"acts": Player.PICK, "chips": Puff.LEAVES},
]


const FISHERY_STAGES := [
	...
const SMOKEHOUSE_STAGES := [
	{"name": "Postes", "costs": {&"wood": 10}, "energy": 10,
		"acts": Player.SWING, "chips": Puff.WOOD},
	{"name": "Armazón", "costs": {&"wood": 8, &"stone": 2}, "energy": 10,
		"acts": Player.SWING, "chips": Puff.WOOD},
	{"name": "Techo", "costs": {&"herb": 8, &"wood": 2}, "energy": 10,
		"acts": Player.PICK, "chips": Puff.LEAVES},
]


const FISHERY := 4
const SMOKEHOUSE := 5
```

**`scripts/house.gd`** (cambios)

```gdscript
## Everything the buildings differ in. `stages` what each go costs, `sheet` the
## row of pictures (`pictures` of them, `blows` per stage, standing `base`
## pixels down the cell); `walled` the first picture he can hide behind, and
## `solid_after` the stage after which its walls stop you; `walls` those walls,
## `door` the way in (an empty rect for none) and `inside` the room;
## `chimney` where smoke comes out, or nowhere; `stores` what its room keeps
## (`Interior.ROOMS`' `store`): its materials - the carpentry every wood, the
## granary its farmer's herbs with the seed - or nothing.
##
## The sheds have no front wall, so their `door` is not a gap in one: it is
## their whole open front, under the roof, and walking in anywhere is going in.
## The stoneyard's front is stone wall on one side and block heap on the other,
## so it is walled at the corners and entered by the gap between
## (`STONEYARD_WALLS`, `STONEYARD_DOOR`); the granary, a hut on stilts with a
## real doorway, has the house's walls and door. `OUTSIDE` is where he comes out
## of every one.
const KINDS := {
	HOME: {"name": "casa", "stages": STAGES, "sheet": SHEET, "pictures": PICTURES,
		"blows": BLOWS, "base": BASE, "walled": WALLED, "solid_after": WALLS,
		"walls": WALLED_IN, "door": DOOR, "inside": INSIDE, "chimney": CHIMNEY,
		"stores": []},
	WORKSHOP: {"name": "carpintería", "stages": WORKSHOP_STAGES,
		"sheet": preload("res://assets/workshop.png"), "pictures": 7, "blows": 2,
		"base": BASE, "walled": 2, "solid_after": 0,
		"walls": SHED_WALLS,
		"door": SHED_DOOR, "inside": Rect2(), "chimney": null, "stores": [&"wood"]},
	STONEYARD: {"name": "cantería", "stages": STONEYARD_STAGES,
		"sheet": preload("res://assets/stoneyard.png"), "pictures": 7, "blows": 2,
		"base": 174.0, "walled": 2, "solid_after": 0,
		"walls": STONEYARD_WALLS,
		"door": STONEYARD_DOOR, "inside": Rect2(), "chimney": null, "stores": [&"stone"]},
	GRANARY: {"name": "granero", "stages": GRANARY_STAGES,
		"sheet": preload("res://assets/granary.png"), "pictures": 4, "blows": 1,
		"base": 176.0, "walled": 2, "solid_after": 0, "walls": WALLED_IN,
		"door": DOOR, "inside": Rect2(), "chimney": null, "stores": [Bag.SEEDS, &"herb"]},
	FISHERY: {"name": "pesquero", "stages": FISHERY_STAGES,
		"sheet": preload("res://assets/fishery.png"), "pictures": 4, "blows": 1,
		"base": 167.0, "walled": 2, "solid_after": 0, "walls": SHED_WALLS,
		"door": SHED_DOOR, "inside": Rect2(), "chimney": null, "stores": [&"fish"]},
	SMOKEHOUSE: {"name": "ahumadero", "stages": SMOKEHOUSE_STAGES,
		"sheet": preload("res://assets/smokehouse.png"), "pictures": 4, "blows": 1,
		"base": 167.0, "walled": 2, "solid_after": 0, "walls": SHED_WALLS,
		"door": SHED_DOOR, "inside": Rect2(), "chimney": null, "stores": [&"meat"]},
}
```
<!-- /código -->

Su habitación (`assets/interior/smokehouse.png`) tiene las rejillas de carne en la
pared del fondo, que son el almacén, el trípode, el fuego, las pieles, las lanzas y
los cestos.

<!-- código: scripts/interior.gd -->
**`scripts/interior.gd`** (cambios)

```gdscript
## Everything the rooms differ in, in the picture's pixels. `blocks` are the
## feet of the furniture - only their feet, so you can stand a little behind
## them; `store` the heap you put things in, or an empty rect; `master` where
## the one who works there stands (a whole cell, so they do not walk off to the
## middle of one). The doorway and where you appear are PixelLab's own (its
## door's `trigger` and `arrive`), and the same in every room.
##
## The hut: the pots, the baskets, the ring of stones and the woodpile; the
## straw bed is left out, it is for lying on. The carpentry: the workbench, the
## sawhorse, the chopping stump and the log stack, which is its store. The
## stoneyard: the stone table, the water trough, a block to sit on, a boulder
## waiting to be split, and the stacked cut blocks, its store. The granary: its
## jars and sacks of seed by the left wall (the store), baskets, a big pot and a
## quern. The fishing hut: the baskets of fish (the store), the drying racks, the
## fire pit, a pot, the nets, a stump and a bucket. The smokehouse: the racks of
## meat along the back wall (the store), the tripod, the fire ring, the hides,
## the spears and the baskets.
const ROOMS := {
	House.HOME: {"picture": preload("res://assets/interior/hut.png"),
		"blocks": [Rect2(144, 56, 40, 18), Rect2(18, 120, 22, 38),
			Rect2(98, 118, 60, 34), Rect2(212, 122, 28, 30)],
		"store": Rect2(), "master": Vector2.ZERO, "hearth": Vector2(128, 145)},
	House.WORKSHOP: {"picture": preload("res://assets/interior/carpentry.png"),
		"blocks": [Rect2(90, 64, 76, 24), Rect2(16, 96, 40, 68),
			Rect2(188, 100, 46, 26), Rect2(26, 204, 46, 22)],
		"store": Rect2(16, 88, 40, 78), "master": Vector2(128, 96), "hearth": Vector2.INF},
	House.STONEYARD: {"picture": preload("res://assets/interior/stoneyard.png"),
		"blocks": [Rect2(178, 48, 62, 80), Rect2(112, 128, 64, 25),
			Rect2(16, 98, 28, 76), Rect2(66, 124, 28, 20), Rect2(212, 190, 26, 22)],
		"store": Rect2(178, 40, 62, 88), "master": Vector2(128, 160), "hearth": Vector2.INF},
	House.GRANARY: {"picture": preload("res://assets/interior/granary.png"),
		"blocks": [Rect2(18, 62, 52, 28), Rect2(16, 132, 54, 40), Rect2(108, 60, 54, 16),
			Rect2(198, 72, 44, 26), Rect2(114, 132, 28, 18), Rect2(204, 160, 38, 74)],
		"store": Rect2(16, 40, 56, 132), "master": Vector2(160, 112), "hearth": Vector2.INF},
	House.FISHERY: {"picture": preload("res://assets/interior/fishery.png"),
		"blocks": [Rect2(16, 110, 32, 84), Rect2(102, 140, 56, 26), Rect2(20, 80, 64, 10),
			Rect2(100, 80, 70, 10), Rect2(214, 100, 26, 22), Rect2(196, 150, 44, 46),
			Rect2(44, 200, 32, 24), Rect2(78, 210, 20, 14)],
		"store": Rect2(16, 96, 34, 98), "master": Vector2(176, 112), "hearth": Vector2.INF},
	House.SMOKEHOUSE: {"picture": preload("res://assets/interior/smokehouse.png"),
		"blocks": [Rect2(22, 80, 50, 18), Rect2(156, 142, 54, 28), Rect2(200, 75, 40, 90),
			Rect2(16, 175, 30, 60), Rect2(190, 195, 50, 30)],
		"store": Rect2(64, 40, 152, 32), "master": Vector2(96, 144), "hearth": Vector2.INF},
}
```
<!-- /código -->

## Pruébalo

Pulsa **F5**. El contador de carne aparece arriba y en la fila de la bolsa. Dako
llega cuando Ruma te ha enseñado la hoguera; habla con él, tráele madera y piedra y
te hará la lanza.

Cógela (**6**) y busca un conejo en la llanada o una ardilla junto a un árbol.
Acércate sin llegar a asustarlo y pulsa **E**: se gira, lanza, y la lanza vuela en
arco hasta el animal. Si acierta, el animal destella, sale despedido hacia atrás
dando media vuelta en el aire, cae de lado en una nube de polvo, se queda quieto
un momento y se hunde en la hierba, y la carne sube; si falla, el contador de carne destella en azul. Contra uno que ya corre fallarás
más. Cuando el ahumadero esté terminado, entra con carne en la bolsa y déjala en
sus rejillas con **E**. Desde entonces Dako sale por la mañana al cazadero, lanza
y vuelve a casa con carne en los brazos.
