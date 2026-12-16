# 52. Una interfaz más callada

El HUD de la esquina enseñaba siempre los siete materiales, "0/10" incluidos,
la línea de semillas aunque no tuvieras ninguna y una barra de energía tan
ancha como todo eso. Ocupaba media pantalla para decir sobre todo ceros. En
esta lección el HUD solo cuenta **lo que llevas**, y de paso un clic para
andar deja una marca en el suelo, para saber adónde va.

## Solo lo que llevas

`main.gd` es quien pone en palabras lo que hay en la bolsa (`_show_stock`).
Ahora, de lo que no llevas, no dice nada: una cadena vacía. Y la carga de un
hueco compartido ("2 = 8/10") va detrás del último material de ese hueco que
**sí** llevas; si solo llevas uno, es simplemente "6/10".

<!-- código: scripts/main.gd _show_stock -->
**`scripts/main.gd`** (cambios)

```gdscript
## The corner's two counts of a material, the bag's and the stores', from the bag.
## Materials that share their part of the bag (`Bag.SHARES`) show each their own,
## and after the last of them, how full the part is: "6", then "2 = 8/10".
##
## Nothing is said of what he is not carrying - an empty string, and the HUD
## hides that counter - so the corner is as small as the bag is light; the part's
## load goes after the last member he does carry, alone it is just "6/10".
func _show_stock(resource: StringName) -> void:
	var sharing := _bag.sharing(resource)
	var held := sharing.filter(func(other: StringName) -> bool:
		return _bag.carried[other] > 0)
	for other: StringName in sharing:
		var bag := ""
		if _bag.carried[other] > 0:
			bag = str(_bag.carried[other])
			if other == held[-1]:
				bag = "%d/%d" % [_bag.carried[other], Bag.CARRY] if held.size() == 1 \
					else "%d = %d/%d" % [_bag.carried[other], _bag.load_of(other), Bag.CARRY]
		_hud.show_amount(other, bag, _bag.stored.get(other, 0))
	_player.carrying = _bag.carried
	# What is carried is what a mission counts.
	_hud.show_mission(_tracked_mission(_missions()))
```
<!-- /código -->

El HUD esconde el contador que no tiene nada que decir: vacío en la bolsa, o
cero en un almacén. La fila de almacenes sale solo cuando alguno tiene algo, y
la línea de semillas solo cuando hay una semilla elegida (si no, la casilla
vacía de la barra ya lo dice). Al empezar, `_ready` esconde todos: la escena
trae "0/10" de ejemplo y una partida nueva no debe enseñarlo.

<!-- código: scripts/hud.gd -->
**`scripts/hud.gd`** (cambios)

```gdscript
@onready var _stores: Control = $Panel/Box/Store
## Materials with a store built for them (`show_stores`).
var _open := {}


func _ready() -> void:
	_build_spot()
	# Empty-handed until `main.gd` says otherwise: a new game never shows the
	# scene's placeholder counts.
	for resource: StringName in _bag:
		_bag[resource].text = ""
		_bag[resource].get_parent().hide()
	_mission = VBoxContainer.new()
	_mission.add_theme_constant_override("separation", 2)
	_mission.hide()
	_box.add_child(_mission)
	_hotbar.tool_picked.connect(tool_picked.emit)
	_hands.tool_picked.connect(tool_picked.emit)
	_seedbar.tool_picked.connect(func(_crop: int) -> void: tool_picked.emit(Bag.GRAIN))


## How much of something is in the bag, as `main.gd` words it, and how much is stored.
## Each flashes only when it changed, so putting wood in the store lights both.
## A counter with nothing to say is hidden - "" in the bag, 0 in a store - so
## the corner is only as wide as what you have.
func show_amount(resource: StringName, bag: String, stored: int) -> void:
	if _bag[resource].text != bag:
		_flash(_bag[resource], GAIN)
	_bag[resource].text = bag
	_bag[resource].get_parent().visible = bag != ""
	if _stored[resource].text != str(stored):
		_flash(_stored[resource], GAIN)
	_stored[resource].text = str(stored)
	_show_kept()


## Which materials have a store built for them: only those show in the stores'
## row, the ones with something in it, and the row only once one has.
func show_stores(open: Dictionary) -> void:
	_open = open
	_show_kept()


func _show_kept() -> void:
	var any := false
	for resource: StringName in _stored:
		var shown: bool = _open.has(resource) and _stored[resource].text != "0"
		_stored[resource].get_parent().visible = shown
		any = any or shown
	_stores.visible = any


## Which seed you would sow and how much of it you have, said twice on purpose:
## the seed slot in the quick bar, lit when it is in your hands, and its name in
## the corner.
##
## Two places for one fact, which is usually the thing this codebase avoids - and
## here it is right, because they answer different questions. The slot answers
## "which key", and a crop shrunk into a 22 pixel box is a coloured heap you can
## see but cannot *name*. The line answers "which one is that".
func show_seeds(seeds: Dictionary, sowing: int, in_hand: bool) -> void:
	_seedbar.show_seed(sowing, seeds.get(sowing, 0), in_hand)
	# No seed, no line: the empty slot already says so.
	_seed.visible = sowing != Crop.NONE
	if sowing == Crop.NONE:
		_seed.text = "Sin semillas"
		return
	_seed.text = "%s %d" % [Crop.KINDS[sowing]["name"], seeds.get(sowing, 0)]
```
<!-- /código -->

La barra de energía se estiraba hasta el ancho del panel, que lo marcaba la
fila de materiales. Ahora esa fila puede ser casi nada, así que la barra pide
un ancho propio, 120 píxeles:

<!-- código: scenes/hud.tscn -->
**`scenes/hud.tscn`**

```ini
[gd_scene load_steps=17 format=3]

[ext_resource type="Script" path="res://scripts/hud.gd" id="1_hud"]
[ext_resource type="Script" path="res://scripts/tool_row.gd" id="7_row"]
[ext_resource type="Script" path="res://scripts/key_pad.gd" id="9_pad"]
[ext_resource type="Script" path="res://scripts/minimap.gd" id="14_mini"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_fish.png" id="8_fish"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_meat.png" id="12_meat"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_oak.png" id="15_oak"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_obsidian.png" id="16_obsidian"]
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

[node name="Oak" type="HBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Oak"]
layout_mode = 2
texture = ExtResource("15_oak")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Bag/Oak"]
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

[node name="Obsidian" type="HBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Obsidian"]
layout_mode = 2
texture = ExtResource("16_obsidian")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Bag/Obsidian"]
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

[node name="Oak" type="HBoxContainer" parent="Panel/Box/Store"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Store/Oak"]
layout_mode = 2
texture = ExtResource("15_oak")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Store/Oak"]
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

[node name="Obsidian" type="HBoxContainer" parent="Panel/Box/Store"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Store/Obsidian"]
layout_mode = 2
texture = ExtResource("16_obsidian")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Store/Obsidian"]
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
custom_minimum_size = Vector2(120, 30)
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

## Dónde pinchaste

`ClickMark` es un anillo tumbado en el suelo que se cierra sobre el punto y se
apaga, en poco más de medio segundo, y se borra solo. Está dibujado en código,
como las demás cosas pequeñas que contestan al jugador. Va aplastado a la
mitad, porque está en el suelo y la cámara lo ve desde arriba y delante; los
puntos se calculan uno a uno y se redondean, porque una línea de un píxel
escalada se emborrona entre dos.

<!-- código: scripts/click_mark.gd -->
**`scripts/click_mark.gd`**

```gdscript
class_name ClickMark
extends Node2D

## Where a click sent him: a ring lying on the ground that closes in on the
## point and goes out. Drawn, not imported - like the other small things that
## answer the player - and gone by itself, so `main.gd` only makes it.
##
## Flattened to `FLAT` because it lies on the ground the camera sees from above
## and in front, as the fires' pools of light do; worked out point by point and
## rounded, since a scaled line of one pixel smears across two.

const FROM := 10.0
const TO := 3.0
const FLAT := 0.5
const CLOSES := 0.3
const LASTS := 0.55
const LIGHT := Color(0.92, 0.88, 0.76)
const DARK := Color(0.16, 0.13, 0.11, 0.8)

var _time := 0.0


func _process(delta: float) -> void:
	_time += delta
	if _time >= LASTS:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var closed := minf(_time / CLOSES, 1.0)
	var radius := lerpf(FROM, TO, ease(closed, 0.4))
	var fade := 1.0 - maxf(_time - CLOSES, 0.0) / (LASTS - CLOSES)
	var ring := PackedVector2Array()
	for step in 17:
		var angle := TAU * step / 16.0
		ring.append(Vector2(cos(angle) * radius, sin(angle) * radius * FLAT).round())
	draw_polyline(ring, Color(DARK, DARK.a * fade), 3.0)
	draw_polyline(ring, Color(LIGHT, fade), 1.0)
```
<!-- /código -->

`_click` lo pone cuando el clic es para andar (no cuando es para hacer algo, que
ya se ve). Va justo antes de `Entities`: debajo de todo el mundo, pero después
de las habitaciones, para que se vea también dentro de casa.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
## A click: beside him on something the key would act on, it is acted on, him
## turned to it first; anywhere else, he walks there.
func _click(point: Vector2) -> void:
	if not _free():
		return
	var intent := _intent_at(point)
	if not intent.is_empty():
		_player.halt()
		_player.face(point - _player.position)
		intent[1].call()
		return
	_player.follow(_way_to(point))
	# Where it sent him, on the floor under everyone (just before `Entities`,
	# after the rooms, so it shows indoors too).
	var mark := ClickMark.new()
	mark.position = point
	add_child(mark)
	move_child(mark, _entities.get_index())
```
<!-- /código -->
