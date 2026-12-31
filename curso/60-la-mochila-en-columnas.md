# 60. La mochila en columnas, y el 7 para lo que llevas

La esquina de arriba era una sola fila de diez contadores. Para saber cuánta
madera te cabía todavía había que buscar los tres de madera (madera, roble y
tejo) entre los demás. Ahora cada parte de la bolsa es una columna: las maderas,
las piedras (piedra, obsidiana y resina), las hierbas (hierba y lino), y después
la comida (pescado y carne). Lo que llena una parte se lee de arriba abajo, y
debajo, tras una raya, lo lleno que va la parte: «6/10». Una línea separa cada
columna de la siguiente, los números van alineados a la derecha y los dibujos,
a la mitad de su tamaño, para que la esquina parezca una tabla y no un montón.

Y la esquina sólo enseña lo que ya has encontrado alguna vez: al empezar está
solo el saco, para que sepas dónde irá lo que recojas, y la primera madera trae
su fila. El inventario hace lo mismo. Un
contador a cero de algo que todavía no puedes tener es una cosa más que leer, y
además te destripa lo que vendrá.

Las semillas pasan a ser un recurso más, con su propia columna: un contador por
cultivo, «4/10», con el mismo límite que lo demás. Lo especial es lo que pasa
cuando están llenas. Hasta ahora, con diez semillas de trigo en la bolsa, el
trigo maduro no se dejaba cosechar. Ahora se cosecha igual: te llevas la
cosecha, y la semilla que no cabe se queda en el campo. No pasa nada, que el
campo da más.

Dos cambios más abajo. La energía sale de la barra rápida y pasa a su propio
panel, justo a su izquierda: lo que te queda de fuerzas no es una de las cosas
que llevas en las manos. Y el 7, que era la semilla, pasa a ser **lo que llevas
para gastar**: la semilla de un cultivo, un plato o una obra de Ruma, lo último
que hayas cogido del inventario.

## La esquina, en columnas

Cada material está en su fila de siempre (un icono y un número), pero las filas
van dentro de una `VBoxContainer` por parte de la bolsa: `Timber`, `Rock`,
`Greens`, `Food`, y `Grain` para las semillas, con un `VSeparator` entre cada
dos. Las tres partes compartidas acaban en un `Gap` que empuja hacia abajo (así
las tres rayas quedan a la misma altura), una raya (`Rule`) y su `Total`. Los
iconos se dibujan a la mitad, 14×12, con `expand_mode` y `stretch_mode`
manteniendo la proporción, y los números tienen un ancho mínimo y van a la
derecha. Las semillas no tienen icono importado: su `Icon` es un `Control`
vacío que el script pinta con `Crop.draw_seeds`, igual que la casilla de la
semilla, también a la mitad. La energía es ahora un `PanelContainer` propio,
`Vigor`, fuera de `Hotbar`:

<!-- código: scenes/hud.tscn -->
**`scenes/hud.tscn`**

```ini
[gd_scene load_steps=20 format=3]

[ext_resource type="Script" path="res://scripts/hud.gd" id="1_hud"]
[ext_resource type="Script" path="res://scripts/tool_row.gd" id="7_row"]
[ext_resource type="Script" path="res://scripts/key_pad.gd" id="9_pad"]
[ext_resource type="Script" path="res://scripts/minimap.gd" id="14_mini"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_fish.png" id="8_fish"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_meat.png" id="12_meat"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_oak.png" id="15_oak"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_obsidian.png" id="16_obsidian"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_resin.png" id="17_resin"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_flax.png" id="18_flax"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_yew.png" id="19_yew"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_wood.png" id="2_wood"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_stone.png" id="3_stone"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_herb.png" id="4_herb"]
[ext_resource type="Script" path="res://scripts/energy_bar.gd" id="5_energy"]
[ext_resource type="Script" path="res://scripts/clock_dial.gd" id="6_dial"]
[ext_resource type="Texture2D" path="res://assets/ui/glyphs.png" id="13_glyphs"]

[sub_resource type="AtlasTexture" id="AtlasTexture_bag"]
atlas = ExtResource("13_glyphs")
region = Rect2(532, 0, 28, 30)

[sub_resource type="StyleBoxEmpty" id="StyleBoxEmpty_do"]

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
theme_override_constants/separation = 6

[node name="Sign" type="TextureRect" parent="Panel/Box/Bag"]
custom_minimum_size = Vector2(14, 15)
layout_mode = 2
size_flags_vertical = 0
texture = SubResource("AtlasTexture_bag")
expand_mode = 1
stretch_mode = 5

[node name="Timber" type="VBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 1

[node name="Wood" type="HBoxContainer" parent="Panel/Box/Bag/Timber"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Timber/Wood"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2
texture = ExtResource("2_wood")
expand_mode = 1
stretch_mode = 5

[node name="Count" type="Label" parent="Panel/Box/Bag/Timber/Wood"]
custom_minimum_size = Vector2(30, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Oak" type="HBoxContainer" parent="Panel/Box/Bag/Timber"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Timber/Oak"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2
texture = ExtResource("15_oak")
expand_mode = 1
stretch_mode = 5

[node name="Count" type="Label" parent="Panel/Box/Bag/Timber/Oak"]
custom_minimum_size = Vector2(30, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Yew" type="HBoxContainer" parent="Panel/Box/Bag/Timber"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Timber/Yew"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2
texture = ExtResource("19_yew")
expand_mode = 1
stretch_mode = 5

[node name="Count" type="Label" parent="Panel/Box/Bag/Timber/Yew"]
custom_minimum_size = Vector2(30, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Gap" type="Control" parent="Panel/Box/Bag/Timber"]
layout_mode = 2
size_flags_vertical = 3

[node name="Rule" type="HSeparator" parent="Panel/Box/Bag/Timber"]
layout_mode = 2

[node name="Total" type="Label" parent="Panel/Box/Bag/Timber"]
layout_mode = 2
text = "0/10"
horizontal_alignment = 2

[node name="Line1" type="VSeparator" parent="Panel/Box/Bag"]
layout_mode = 2

[node name="Rock" type="VBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 1

[node name="Stone" type="HBoxContainer" parent="Panel/Box/Bag/Rock"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Rock/Stone"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2
texture = ExtResource("3_stone")
expand_mode = 1
stretch_mode = 5

[node name="Count" type="Label" parent="Panel/Box/Bag/Rock/Stone"]
custom_minimum_size = Vector2(30, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Obsidian" type="HBoxContainer" parent="Panel/Box/Bag/Rock"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Rock/Obsidian"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2
texture = ExtResource("16_obsidian")
expand_mode = 1
stretch_mode = 5

[node name="Count" type="Label" parent="Panel/Box/Bag/Rock/Obsidian"]
custom_minimum_size = Vector2(30, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Resin" type="HBoxContainer" parent="Panel/Box/Bag/Rock"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Rock/Resin"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2
texture = ExtResource("17_resin")
expand_mode = 1
stretch_mode = 5

[node name="Count" type="Label" parent="Panel/Box/Bag/Rock/Resin"]
custom_minimum_size = Vector2(30, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Gap" type="Control" parent="Panel/Box/Bag/Rock"]
layout_mode = 2
size_flags_vertical = 3

[node name="Rule" type="HSeparator" parent="Panel/Box/Bag/Rock"]
layout_mode = 2

[node name="Total" type="Label" parent="Panel/Box/Bag/Rock"]
layout_mode = 2
text = "0/10"
horizontal_alignment = 2

[node name="Line2" type="VSeparator" parent="Panel/Box/Bag"]
layout_mode = 2

[node name="Greens" type="VBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 1

[node name="Herb" type="HBoxContainer" parent="Panel/Box/Bag/Greens"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Greens/Herb"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2
texture = ExtResource("4_herb")
expand_mode = 1
stretch_mode = 5

[node name="Count" type="Label" parent="Panel/Box/Bag/Greens/Herb"]
custom_minimum_size = Vector2(30, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Flax" type="HBoxContainer" parent="Panel/Box/Bag/Greens"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Greens/Flax"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2
texture = ExtResource("18_flax")
expand_mode = 1
stretch_mode = 5

[node name="Count" type="Label" parent="Panel/Box/Bag/Greens/Flax"]
custom_minimum_size = Vector2(30, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Gap" type="Control" parent="Panel/Box/Bag/Greens"]
layout_mode = 2
size_flags_vertical = 3

[node name="Rule" type="HSeparator" parent="Panel/Box/Bag/Greens"]
layout_mode = 2

[node name="Total" type="Label" parent="Panel/Box/Bag/Greens"]
layout_mode = 2
text = "0/10"
horizontal_alignment = 2

[node name="Line3" type="VSeparator" parent="Panel/Box/Bag"]
layout_mode = 2

[node name="Food" type="VBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 1

[node name="Fish" type="HBoxContainer" parent="Panel/Box/Bag/Food"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Food/Fish"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2
texture = ExtResource("8_fish")
expand_mode = 1
stretch_mode = 5

[node name="Count" type="Label" parent="Panel/Box/Bag/Food/Fish"]
custom_minimum_size = Vector2(30, 0)
layout_mode = 2
text = "0/10"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Meat" type="HBoxContainer" parent="Panel/Box/Bag/Food"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Food/Meat"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2
texture = ExtResource("12_meat")
expand_mode = 1
stretch_mode = 5

[node name="Count" type="Label" parent="Panel/Box/Bag/Food/Meat"]
custom_minimum_size = Vector2(30, 0)
layout_mode = 2
text = "0/10"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Line4" type="VSeparator" parent="Panel/Box/Bag"]
layout_mode = 2

[node name="Grain" type="VBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 1

[node name="Trigo" type="HBoxContainer" parent="Panel/Box/Bag/Grain"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="Control" parent="Panel/Box/Bag/Grain/Trigo"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2

[node name="Count" type="Label" parent="Panel/Box/Bag/Grain/Trigo"]
custom_minimum_size = Vector2(30, 0)
layout_mode = 2
text = "0/10"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Cebada" type="HBoxContainer" parent="Panel/Box/Bag/Grain"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="Control" parent="Panel/Box/Bag/Grain/Cebada"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2

[node name="Count" type="Label" parent="Panel/Box/Bag/Grain/Cebada"]
custom_minimum_size = Vector2(30, 0)
layout_mode = 2
text = "0/10"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Lentejas" type="HBoxContainer" parent="Panel/Box/Bag/Grain"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="Control" parent="Panel/Box/Bag/Grain/Lentejas"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2

[node name="Count" type="Label" parent="Panel/Box/Bag/Grain/Lentejas"]
custom_minimum_size = Vector2(30, 0)
layout_mode = 2
text = "0/10"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Guisantes" type="HBoxContainer" parent="Panel/Box/Bag/Grain"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="Control" parent="Panel/Box/Bag/Grain/Guisantes"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2

[node name="Count" type="Label" parent="Panel/Box/Bag/Grain/Guisantes"]
custom_minimum_size = Vector2(30, 0)
layout_mode = 2
text = "0/10"
horizontal_alignment = 2
vertical_alignment = 1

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

[node name="Vigor" type="PanelContainer" parent="."]

[node name="Energy" type="Control" parent="Vigor"]
custom_minimum_size = Vector2(96, 30)
layout_mode = 2
script = ExtResource("5_energy")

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

El script busca los contadores en su nuevo sitio, y añade `_grain`, el de cada
cultivo, y `_totals`, la línea de cada parte compartida. `show_grain` escribe
«n/carry» en cada semilla y `show_part` el total de una parte; los dos hacen
brillar lo que cambió, igual que `show_amount`. `deny_bag` hace parpadear el
total cuando la parte es compartida, porque es él el que está lleno.
`show_known` enseña sólo lo descubierto: las filas, una raya y su total cuando
ya hay dos de esa parte, una columna cuando tiene algo, las líneas entre las
columnas que se ven. La esquina en sí, con su saco, está siempre.

`_beside_bar` coloca el panel de la energía con la misma altura que la barra
rápida, para que se lean como una sola línea. La barra está centrada, y la
energía la sigue en vez de empujarla, así que no puede ir dentro de su
contenedor. Se recoloca cada vez que la barra se mueve o cambia de tamaño
(`item_rect_changed`), por ejemplo al cambiar el tamaño de la ventana. Y la
última casilla de la barra avisa con su propia señal, `item_picked`, porque el
HUD no sabe qué hay dentro: eso lo decide `main.gd`.

<!-- código: scripts/hud.gd -->
**`scripts/hud.gd`**

```gdscript
extends CanvasLayer

## Everything drawn over the world: what you have, what you carry, what you have
## left in you, where the day is, and what is in your hands.
##
## One count of each material in the corner, behind the picture of the bag
## (`Bubble.GLYPHS`' `bag`): what is on his back out of how much he can carry,
## which decides whether he can pick up one more. A column for each part of the
## bag (`Bag.SHARES`: the woods, the stones, the herbs), each material's count
## down it and, under a rule, how full the part is; then the food, then the
## grain of each crop - seed is carried like anything else, so it is counted
## like anything else. Lines between the columns, numbers flush right and the
## pictures at half their size keep it a table rather than a heap. What is
## put by in the buildings is told where it is - the heap in the room, the
## inventory - and a price is paid out of both all the same; a second row of
## numbers in the corner was one more thing to read while walking for
## something you only need to know at a bench.

## Forwarded from the quick bar, so `main.gd` hears about a slot being clicked
## without having to know the HUD's node names: a tool, or `Toolkit.NONE` for
## the hands; and the last slot, whatever `main.gd` has put in it.
signal tool_picked(kind: int)
signal item_picked

## The gap between the quick bar and the energy beside it.
const BESIDE := 10.0

## How long the screen takes to go black when you lie down, and to come back.
const BLINK := 0.45

## What a counter flashes when it goes up, and what the fish counter flashes when
## the line comes back empty. Bright for a gain, cold for a miss - the same place
## on screen answering "did that work" either way.
const GAIN := Color(2.0, 1.8, 0.6)
const MISS := Color(0.45, 0.60, 0.85)
const SHORT := Color(2.0, 0.6, 0.5)
## How long the line saying what is missing stays up, and how long it takes to go.
const SHORT_FOR := 2.6
const SHORT_FADE := 0.5

## The spotlight on a key's button, the first time it is worth knowing
## (`Thought.HINTS`' `key`): everything else goes this dark but him and what he
## is saying, the button's frame pulses `GLOW` every `PULSE` seconds, and it all
## goes the moment the key is pressed, the action button says something else, or
## after `SPOT_FOR` seconds of being ignored.
const SPOT_DARK := 0.72
const SPOT_IN := 0.35
const SPOT_FOR := 10.0
const SPOT_MARGIN := 6.0
const PULSE := 0.8
const GLOW := Color(1.00, 0.86, 0.45)
const SPOT_SHADER := """
shader_type canvas_item;
uniform vec2 size;
uniform vec4 key;
uniform vec4 speaker;
uniform vec4 place;
uniform float dark;
// How far outside a rounded rectangle a point is, in pixels.
float outside(vec2 p, vec4 box, float round) {
	vec2 half_size = box.zw * 0.5 - round;
	vec2 d = abs(p - box.xy - box.zw * 0.5) - half_size;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - round;
}
void fragment() {
	vec2 p = UV * size;
	float lit = max(1.0 - smoothstep(0.0, 6.0, outside(p, key, 4.0)),
		1.0 - smoothstep(0.0, 24.0, outside(p, speaker, 16.0)));
	lit = max(lit, 1.0 - smoothstep(0.0, 24.0, outside(p, place, 16.0)));
	COLOR = vec4(0.0, 0.0, 0.0, dark * (1.0 - lit));
}
"""

@onready var _bag := {
	&"wood": $Panel/Box/Bag/Timber/Wood/Count,
	&"oak": $Panel/Box/Bag/Timber/Oak/Count,
	&"yew": $Panel/Box/Bag/Timber/Yew/Count,
	&"stone": $Panel/Box/Bag/Rock/Stone/Count,
	&"obsidian": $Panel/Box/Bag/Rock/Obsidian/Count,
	&"resin": $Panel/Box/Bag/Rock/Resin/Count,
	&"herb": $Panel/Box/Bag/Greens/Herb/Count,
	&"flax": $Panel/Box/Bag/Greens/Flax/Count,
	&"fish": $Panel/Box/Bag/Food/Fish/Count,
	&"meat": $Panel/Box/Bag/Food/Meat/Count,
}
## A shared part of the bag (`Bag.SHARES`' part, the first material of it) ->
## the line under its column saying how full it is.
@onready var _totals := {
	&"wood": $Panel/Box/Bag/Timber/Total,
	&"stone": $Panel/Box/Bag/Rock/Total,
	&"herb": $Panel/Box/Bag/Greens/Total,
}
## Crop -> its grain's count, the same "n/carry" as a material.
@onready var _grain := {
	Crop.TRIGO: $Panel/Box/Bag/Grain/Trigo/Count,
	Crop.CEBADA: $Panel/Box/Bag/Grain/Cebada/Count,
	Crop.LENTEJA: $Panel/Box/Bag/Grain/Lentejas/Count,
	Crop.GUISANTE: $Panel/Box/Bag/Grain/Guisantes/Count,
}
@onready var _short: Label = $Panel/Box/Short
@onready var _energy: EnergyBar = $Vigor/Energy
@onready var _panel: Control = $Panel
@onready var _vigor: Control = $Vigor
@onready var _bar: Control = $Hotbar
@onready var _dial: Control = $Clock/Box/Dial
@onready var _day: Label = $Clock/Box/Text/Day
@onready var _moment: Label = $Clock/Box/Text/Moment
@onready var _hotbar: ToolRow = $Hotbar/Rows/Bar/Slots
@onready var _hands: ToolRow = $Hotbar/Rows/Bar/Hands
@onready var _seedbar: ToolRow = $Hotbar/Rows/Bar/Seeds
@onready var _fade: ColorRect = $Fade
@onready var _do: KeyPad = $Do/Keys
@onready var _minimap: Minimap = $Mini/Map

## Handed over by `main.gd` rather than looked up. The HUD is a sibling of the
## sound player, and a node that goes hunting through its parent for a cousin is
## the coupling this codebase spends its time avoiding - but every refusal in the
## game already passes through the four `deny_` functions below, so this is the
## one place the refusal noise belongs.
var _sound: Sound = null
var _short_tween: Tween
var _action := "-"
## The spotlight: the dark, the frame round the key, which key (`&""` when
## there is none) and, for the action key, which word, whose balloon it leaves
## lit, and how dark it is now.
var _spot: ColorRect
var _ring: Control
var _spot_key := &""
var _spot_word := ""
var _spot_on: Speech = null
var _spot_level := 0.0
var _spot_tween: Tween
var _spot_since := 0.0
var _spot_place := Callable()

## The spotlight has gone, however it went: for a lesson in several steps to
## take the next.
signal spot_ended

## The picture on the action button for each word the key can say
## (`main.gd`'s `_intent`): the pictograms people talk in, so the button and the
## balloons are one language and a glance says which job the key is on. A word
## missing here keeps the button's own hand.
const SIGNS := {
	"Talar": &"axe", "Picar": &"pick", "Recoger": &"bag", "Recolectar": &"herb",
	"Arrancar": &"wood", "Hablar": &"hello", "Cazar": &"spear", "Entregar": &"arrow",
	"Construir": &"house", "Cosechar": &"herb", "Encender": &"fire", "Dormir": &"sleep",
	"Pescar": &"rod", "Sembrar": &"plot", "Arar": &"hoe", "Puente": &"wood",
	"Guardar": &"store", "Golpear": &"fist", "Comer": &"energy",
}


func _ready() -> void:
	_build_spot()
	_hotbar.tool_picked.connect(tool_picked.emit)
	_hands.tool_picked.connect(tool_picked.emit)
	_seedbar.tool_picked.connect(func(_crop: int) -> void: item_picked.emit())
	# The energy is its own panel, left of the quick bar rather than in it: what
	# you have left in you is not one of the things in your hands.
	_bar.item_rect_changed.connect(_beside_bar)
	_vigor.resized.connect(_beside_bar)
	_beside_bar.call_deferred()
	# The grain's pictures are drawn, as the seed slot's are (`Crop.draw_seeds`),
	# at half the size, like every picture in the corner.
	for kind: int in _grain:
		var icon: Control = _grain[kind].get_parent().get_node(^"Icon")
		icon.draw.connect(func() -> void:
			icon.draw_set_transform(Vector2.ZERO, 0.0, Vector2(0.5, 0.5))
			Crop.draw_seeds(icon, kind, Rect2(Vector2.ZERO, icon.size * 2.0)))


## Puts the energy's panel just left of the quick bar, as tall as it, so the
## two read as one line along the bottom. The bar is centred and the energy is
## not part of it, so it follows the bar rather than pushing it off the middle.
func _beside_bar() -> void:
	var width := _vigor.get_combined_minimum_size().x
	_vigor.size = Vector2(width, _bar.size.y)
	_vigor.position = Vector2(_bar.position.x - width - BESIDE, _bar.position.y)


func use_sound(sound: Sound) -> void:
	_sound = sound


## How much of something is in the bag, as `main.gd` words it. It flashes only
## when it changed.
func show_amount(resource: StringName, bag: String) -> void:
	if _bag[resource].text != bag:
		_flash(_bag[resource], GAIN)
	_bag[resource].text = bag


## How full a shared part of the bag is (`part`, its first material), under
## its column. It flashes only when it changed.
func show_part(part: StringName, load: String) -> void:
	if _totals[part].text != load:
		_flash(_totals[part], GAIN)
	_totals[part].text = load


## Shows only what you have ever found (`Bag.known`): a material's row, a
## crop's grain, the line under a column once two of its part are there, a
## column once anything in it is and the rules between the columns that are
## up. The corner itself, the bag's sign in it, is always up: it is where what
## you pick up will go.
func show_known(known: Dictionary) -> void:
	for resource: StringName in _bag:
		_bag[resource].get_parent().visible = known.has(resource)
	for kind: int in _grain:
		_grain[kind].get_parent().visible = known.has(kind)
	for part: StringName in _totals:
		var found := ([part] + Bag.SHARES.keys().filter(func(other: StringName) -> bool:
			return Bag.SHARES[other] == part)).filter(func(other: StringName) -> bool:
				return known.has(other)).size()
		var column: Node = _totals[part].get_parent()
		for line: StringName in [&"Gap", &"Rule", &"Total"]:
			column.get_node(NodePath(line)).visible = found > 1
	var row := _panel.get_node(^"Box/Bag")
	var children := row.get_children()
	for column in children:
		if column is VBoxContainer:
			column.visible = column.get_children().any(func(child: Control) -> bool:
				return child is HBoxContainer and child.visible)
	var seen := false
	for i in children.size():
		var child: Control = children[i]
		if child is VSeparator:
			child.visible = seen and children[i + 1].visible
		elif child is VBoxContainer and child.visible:
			seen = true


## The bag is full of this: its count flashes, the same refusal noise as every
## other, because the bag is what was wrong.
func deny_bag(resource: StringName) -> void:
	if _sound:
		_sound.play(&"negar")
	var part: StringName = Bag.SHARES.get(resource, resource)
	_flash(_totals[part] if _totals.has(part) else _bag[resource], SHORT)


func show_energy(amount: int, most: int) -> void:
	_energy.show_level(amount, most)


func deny_energy() -> void:
	if _sound:
		_sound.play(&"negar")
	_energy.deny()


## Flashes what a building stage wanted and did not get. The counters rather than
## the energy bar, because those are the numbers that were short - a refusal that
## points at the wrong thing is worse than a silent one.
##
## `missing` is `Bag.shortfall`: only those counters flash, and a line under
## them says how many more of each, because "not enough" sends you off to fetch
## you do not know how much. Empty is a refusal that was not about the bag at all
## (the wrong place for a fire, say), and then every counter flashes as before.
func deny_materials(missing := {}) -> void:
	if _sound:
		_sound.play(&"negar")
	for resource in _bag:
		if missing.is_empty() or missing.has(resource):
			_flash(_bag[resource], SHORT)
	if missing.is_empty():
		return
	_short.text = Bag.lacking(missing)
	_short.visible = true
	# The line is in the corner, which is not up before anything is found.
	_panel.visible = true
	if _short_tween:
		_short_tween.kill()
	_short_tween = create_tween()
	_short_tween.tween_property(_short, "modulate:a", 1.0, 0.1).from(1.0)
	_short_tween.tween_interval(SHORT_FOR)
	_short_tween.tween_property(_short, "modulate:a", 0.0, SHORT_FADE)
	_short_tween.tween_callback(_short.hide)


## The line came back empty, or the spear went wide. Nothing changed, so the
## flash on what you were after *is* the news.
func deny_catch(resource := &"fish") -> void:
	if _sound:
		_sound.play(&"negar")
	_flash(_bag[resource], MISS)


## What the quick bar's last slot holds (`Bag.item`) and how many of it: the
## seed of `crop`, or a dish's or a work's `picture`; lit when it is in your
## hands. Its name is the inventory's to say, where it is chosen; a line in the
## corner saying it again was one more thing to read while walking.
func show_item(crop: int, picture: Texture2D, count: int, in_hand: bool) -> void:
	_seedbar.show_seed(crop, count, in_hand, picture)


## How much grain of each crop is in the bag, out of how much fits. What does
## not fit is left in the field, so a count stuck at the top is the whole story.
func show_grain(seeds: Dictionary, carry: int) -> void:
	for kind: int in _grain:
		var count := "%d/%d" % [seeds.get(kind, 0), carry]
		if _grain[kind].text != count:
			_flash(_grain[kind], GAIN)
		_grain[kind].text = count


## Nothing in the bag to put in the furrow: the slot flashes, because the slot
## is where you would go to fix it.
func deny_seed() -> void:
	if _sound:
		_sound.play(&"negar")
	var tween := create_tween()
	tween.tween_property(_seedbar, "modulate", Color.WHITE, 0.35) \
		.from(Color(2.0, 0.6, 0.5))


func show_phase(phase: int) -> void:
	_moment.text = Clock.PHASES[phase]["name"]
	_dial.show_phase(phase, Clock.PHASES[phase]["night"])


func show_day(day: int) -> void:
	_day.text = "Día %d" % day


## What the action key would do now, on its button, or nothing: the word and
## its picture.
func show_action(word: String) -> void:
	if _spot_key == &"gather" and _spot_word != "" and word != _spot_word:
		_unspot()
	if word == _action:
		return
	_action = word
	var sign: Texture2D = null
	if SIGNS.has(word):
		var glyph := AtlasTexture.new()
		glyph.atlas = Bubble.SIGNS
		glyph.region = Rect2(Vector2(Bubble.GLYPHS.find(SIGNS[word]) * Bubble.GLYPH.x, 0.0),
			Bubble.GLYPH)
		sign = glyph
	_do.say(&"gather", word, sign)


func show_tools(tools: Dictionary, held: int, masters := {}) -> void:
	_hotbar.show_tools(tools, held, masters)
	_hands.show_tools({Toolkit.NONE: 1}, held)


## Lights up `key`'s button - the action key's only while it says `word` - and
## `voice`'s balloon with whoever is under it, and darkens the rest; see
## `SPOT_DARK`.
##
## `word` empty is the action key whatever it says, for a lesson about what to
## walk up to; `place`, if given, answers a rect on screen to light as well -
## something in the world being pointed out, not the one talking about it.
func spotlight(key: StringName, word: String, voice: Speech, place := Callable()) -> void:
	if key == &"gather" and word != "" and _action != word:
		return
	_spot_key = key
	_spot_word = word
	_spot_on = voice
	_spot_place = place
	_spot_since = 0.0
	_spot.show()
	_ring.show()
	_fade_spot(1.0)


## Ends the spotlight from outside: whatever it lit has gone, or Esc put it
## away. Whether there was one to end.
func unspot() -> bool:
	if _spot_key == &"":
		return false
	_unspot()
	return true


func _unspot() -> void:
	_spot_key = &""
	# Deferred: whoever is waiting may light the next thing at once, and the
	# fade out started below must not swallow it.
	spot_ended.emit.call_deferred()
	_fade_spot(0.0).tween_callback(func() -> void:
		if _spot_key == &"":
			_spot.hide()
			_ring.hide())


## Where the lit key's button is.
func _key_rect() -> Rect2:
	return _do.rect_of(_spot_key)


func _fade_spot(level: float) -> Tween:
	if _spot_tween:
		_spot_tween.kill()
	_spot_tween = create_tween()
	_spot_tween.tween_property(self, "_spot_level", level, SPOT_IN)
	return _spot_tween


## The dark and the frame, made here rather than in the scene because they are
## one shader and one `_draw` that nothing else touches. Over everything but
## the blink, which has to cover them too.
func _build_spot() -> void:
	_spot = ColorRect.new()
	_spot.set_anchors_preset(Control.PRESET_FULL_RECT)
	_spot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = SPOT_SHADER
	_spot.material = ShaderMaterial.new()
	_spot.material.shader = shader
	_spot.hide()
	add_child(_spot)
	_ring = Control.new()
	_ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.draw.connect(_draw_ring)
	_ring.hide()
	add_child(_ring)
	move_child(_fade, -1)


func _process(delta: float) -> void:
	if not _spot.visible:
		return
	if _spot_key != &"":
		_spot_since += delta
		if _spot_since > SPOT_FOR:
			_unspot()
	var key := _key_rect().grow(SPOT_MARGIN)
	var speaker := Rect2()
	if is_instance_valid(_spot_on):
		speaker = _spot_on.on_screen().grow(SPOT_MARGIN)
	var size := _spot.get_rect().size
	_spot.material.set_shader_parameter("size", size)
	_spot.material.set_shader_parameter("key",
		Vector4(key.position.x, key.position.y, key.size.x, key.size.y))
	_spot.material.set_shader_parameter("speaker",
		Vector4(speaker.position.x, speaker.position.y, speaker.size.x, speaker.size.y))
	var place := Rect2()
	if _spot_place.is_valid():
		place = (_spot_place.call() as Rect2).grow(SPOT_MARGIN)
	_spot.material.set_shader_parameter("place",
		Vector4(place.position.x, place.position.y, place.size.x, place.size.y))
	_spot.material.set_shader_parameter("dark", SPOT_DARK * _spot_level)
	_ring.queue_redraw()


## A frame round the action button, breathing, on top of the dark.
func _draw_ring() -> void:
	var box := _key_rect().grow(3.0)
	var breath := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * TAU / PULSE)
	var colour := GLOW
	colour.a = _spot_level * (0.45 + 0.55 * breath)
	_ring.draw_rect(box, colour, false, 2.0)
	_ring.draw_rect(box.grow(2.0 + roundf(breath * 2.0)),
		Color(GLOW, colour.a * 0.4), false, 1.0)


## Pressing the key ends it, at once, whatever the key was going to do: what it
## was about has been understood, and a key that opens a screen over this one
## pauses the fade. Not handled, so the key still does it.
func _input(event: InputEvent) -> void:
	if _spot_key != &"" and event.is_action_pressed(_spot_key):
		_unspot()
		_spot_tween.kill()
		_spot_level = 0.0
		_spot.hide()
		_ring.hide()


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


## What the corner map shows, asked for as it draws: see `Minimap`.
func watch_map(you: Callable, buildings: Callable, fires: Callable,
		mission: Callable) -> void:
	_minimap.you = you
	_minimap.buildings = buildings
	_minimap.fires = fires
	_minimap.mission = mission


## The blocks of the world seen so far, for the corner map's fog.
func map_seen(blocks: PackedByteArray) -> void:
	_minimap.seen(blocks)


## Off indoors, where there is no world round him to show.
func show_minimap(on: bool) -> void:
	$Mini.visible = on
```
<!-- /código -->

## El 7: semilla, plato u obra

La bolsa apunta lo que has tenido alguna vez en `known`, con `discover`, que
mira la bolsa y los almacenes; se guarda con la partida. Y apunta qué hay en la
última casilla con `item`: `GRAIN`, `DISH` (que es
nuevo, igual que `eating`, el plato que es) o `WORK`. `items()` dice cuántos
quedan de eso, sea lo que sea. Comer un plato pasa la mano al siguiente plato
que tengas, o la deja vacía si era el último, igual que sembrar la última
semilla de un cultivo. Y `give_seed` ya rechazaba en silencio lo que no cabía:
sólo cambia su comentario, porque ahora nadie pregunta antes si cabe:

<!-- código: scripts/bag.gd -->
**`scripts/bag.gd`**

```gdscript
class_name Bag
extends RefCounted

## What you have: what is on your back, what is in the stores, the tools you have
## made, the seeds you carry, what you harvested and what you have to eat.
##
## Only the arithmetic. `main.gd` owns one and is the only thing that calls it -
## it is still the one place that spends materials, it just does the sums here -
## and it says on screen what changed, because the HUD is its to talk to. Every
## dictionary holds only what exists: an exhausted entry is erased, so `has()` is
## the question.

## The most of any one material he can carry. Past it, reaching for more is a
## man bent double wiping his brow (`Player.STRAIN`). The stores are where the
## rest goes: what is in them counts as yours wherever you are (`stock`), so a
## full bag is a walk to the carpentry, not a ceiling. It is the bag he starts
## with: Bruk sews bigger ones (`SACKS`), and `carry` is what the one on his
## back holds.
const CARRY := 10

## The sacks Bruk sews (`Folk.KINDS`' `sacks`), one after the other: how much
## of each thing the new one holds, and its price in flax and herbs - his own
## field's, and each a full part of the bag before it (flax shares the herb's),
## so buying one is a bag of his stuff swapped for a bigger bag. A row on his
## bench past everything else (`SACK_ROW` + its number).
const SACKS := [
	{"name": "Saco de lino", "carry": 15, "costs": {&"flax": 5, &"herb": 5},
		"does": "Caben quince de cada cosa en vez de diez.",
		"icon": preload("res://assets/ui/icon_sack_15.png")},
	{"name": "Saco grande", "carry": 20, "costs": {&"flax": 8, &"herb": 7},
		"does": "Caben veinte de cada cosa.",
		"icon": preload("res://assets/ui/icon_sack_20.png")},
]
const SACK_ROW := 300

## What to call each resource when a recipe is read out.
const NAMES := {&"wood": "madera", &"stone": "piedra", &"herb": "hierba",
	&"fish": "pescado", &"meat": "carne", &"oak": "roble", &"obsidian": "obsidiana",
	&"resin": "resina", &"flax": "lino", &"yew": "tejo"}

## Materials that go in the same part of the bag as another, and share its
## `carry`: oak and yew with the wood, obsidian and resin with the stone, flax
## with the herb. Ten logs is an armful whatever tree they came off, and the bag
## is not a set of ten pockets.
const SHARES := {&"oak": &"wood", &"yew": &"wood", &"obsidian": &"stone", &"resin": &"stone",
	&"flax": &"herb"}

## Everything you have ever had some of, for good: a material, or a crop's grain
## (by its number). What you have never found is not shown, in the corner or the
## inventory - a counter at nought for something you cannot have yet is one
## more thing to read and a spoiler besides.
var known := {}

## What a building's store keeps when it keeps seed rather than a material
## (`House.KINDS`' `stores`): every crop's grain at once, in `seed_store`.
const SEEDS := &"seeds"
## And when it keeps what the field gives besides its seed - the cantina's pots:
## every crop at once, in `harvest_store`.
const HARVEST := &"harvest"

## Material -> how many on your back. Always all of them, even at nought,
## because the HUD shows all of them.
var carried := {&"wood": 0, &"oak": 0, &"yew": 0, &"stone": 0, &"obsidian": 0,
	&"resin": 0, &"herb": 0, &"flax": 0, &"fish": 0, &"meat": 0}
## Material -> how many put away in a store: the carpentry's log stack, the
## stoneyard's blocks, the fish on the racks and the meat in the smokehouse.
var stored := {}
## Toolkit kind -> uses left, and what is in your hands: a tool, nothing
## (`Toolkit.NONE`, `0` in the quick bar), or a handful of grain (`GRAIN`).
var tools := {}
var held := Toolkit.NONE
## Seed in the hand, of whichever crop `sowing` says: the one thing held that is
## not a tool. Below `Toolkit.NONE` so it can never be a tool's number.
const GRAIN := -2
## Crop kind -> grains of it in the bag, at most `carry` of each like a
## material, and which crop the hoe is set to put in the ground. The grain *is*
## the seed: sowing spends one and harvesting hands several back. What does not
## fit goes in the granary's jars, `seed_store`, which sowing takes from too.
var seeds := {}
var seed_store := {}
var sowing := Crop.NONE
## Crop kind -> how much of it harvested, the crop itself rather than its seed:
## what the cook makes dishes of. At most `carry` of each in the bag, like seed;
## the rest goes in the cantina's pots, `harvest_store`, which cooking takes from too.
var harvest := {}
var harvest_store := {}
## Dish kind -> how many cooked and not yet eaten.
var dishes := {}
## Errand kind -> how many found and carried, and how many handed over: what the
## villagers keep of what you brought them, for what they will make of it.
var finds := {}
var finds_given := {}
## Work kind -> how many made and not yet set down (`Work.KINDS`), and which one
## is in your hands when `held` is `WORK`.
var works := {}
var placing := Work.FENCE
## A work in your hands, to set down: below `GRAIN`, so never a tool's number.
const WORK := -3
## A dish in your hands, to eat: `eating` says which.
const DISH := -4
var eating := -1
## What the quick bar's last slot (`ToolSlot.SEED_KEY`) puts in your hands:
## `GRAIN`, `DISH` or `WORK`, whichever the inventory last gave you. One slot
## for everything you carry to use up, as one is for the seed of every crop.
var item := GRAIN
## Tool kind -> true for the masters' tools you have (`Toolkit.MASTERS`): the
## same slot as the plain one, and it never wears out.
var masters := {}
## How many of Bruk's `SACKS` you have bought, and so how much of each thing
## fits on your back: every limit of the bag asks this, never `CARRY`.
var sacks := 0
var carry: int:
	get:
		return CARRY if sacks == 0 else SACKS[sacks - 1]["carry"]


## Notes as known whatever you now have any of, in the bag or the stores.
func discover() -> void:
	for resource: StringName in carried:
		if carried[resource] + stored.get(resource, 0) > 0:
			known[resource] = true
	for kind: int in Crop.KINDS:
		if seeds_of(kind) > 0:
			known[kind] = true


## Everything you have of each material, the bag and the stores together: what
## every price is checked against and paid out of.
func stock() -> Dictionary:
	var out := {}
	for resource: StringName in carried:
		out[resource] = carried[resource] + stored.get(resource, 0)
	return out


func can_pay(costs: Dictionary) -> bool:
	return enough(stock(), costs)


func shortfall(costs: Dictionary) -> Dictionary:
	return missing(stock(), costs)


## Pays out of the bag first and the stores after: what is on your back is what
## you would hand over, and the store makes up the rest. Check `can_pay` first.
func take(costs: Dictionary) -> void:
	for resource: StringName in costs:
		var from_bag := mini(costs[resource], carried[resource])
		carried[resource] -= from_bag
		var rest: int = costs[resource] - from_bag
		if rest > 0:
			stored[resource] -= rest
			if stored[resource] <= 0:
				stored.erase(resource)


## Whether there is no room on your back for any more of this. Nothing (`&""`)
## always fits.
func full(resource: StringName) -> bool:
	return resource != &"" and room(resource) <= 0


## How many more of a material fit on your back: `carry` less everything
## carried that shares its part of the bag (`SHARES`).
func room(resource: StringName) -> int:
	return carry - load_of(resource)


## How much is carried in the part of the bag a material goes in: it and every
## material that shares it.
func load_of(resource: StringName) -> int:
	var total := 0
	for other: StringName in sharing(resource):
		total += carried[other]
	return total


## Every material in the same part of the bag as this one, itself included, in
## `carried`'s order: the HUD says the part's load after the last of them.
func sharing(resource: StringName) -> Array[StringName]:
	var part: StringName = SHARES.get(resource, resource)
	var out: Array[StringName] = []
	for other: StringName in carried:
		if SHARES.get(other, other) == part:
			out.append(other)
	return out


## Into the bag, as much as fits: what does not is left where it fell.
func add(resource: StringName, amount: int) -> void:
	carried[resource] += clampi(amount, 0, room(resource))


## Takes up to `most` of a material, out of the bag first and then the store,
## and says how many came. What a building is handed: the store is yours
## wherever you are (`stock`), so a log stack in the carpentry builds the house
## as well as anything on your back does.
func take_out(resource: StringName, most: int) -> int:
	var from_bag := mini(most, carried[resource])
	carried[resource] -= from_bag
	var from_store := mini(most - from_bag, stored.get(resource, 0))
	if from_store > 0:
		stored[resource] -= from_store
		if stored[resource] <= 0:
			stored.erase(resource)
	return from_bag + from_store


## Whether there is anything in the bag a store of `keeps` would take.
func has_for(keeps: StringName) -> bool:
	if keeps == SEEDS:
		return not seeds.is_empty()
	if keeps == HARVEST:
		return not harvest.is_empty()
	return carried.get(keeps, 0) > 0


## How much a store of `keeps` holds: a material's heap, or every grain or
## crop put away, all kinds together.
func kept(keeps: StringName) -> int:
	if keeps == SEEDS:
		return seed_store.values().reduce(func(sum: int, n: int) -> int: return sum + n, 0)
	if keeps == HARVEST:
		return harvest_store.values().reduce(func(sum: int, n: int) -> int: return sum + n, 0)
	return stored.get(keeps, 0)


## Empties what the bag holds of `keeps` into its store - a material, or every
## grain for the granary - and says how much went.
func put_away(keeps: StringName) -> int:
	if keeps == SEEDS:
		var grains := 0
		for kind: int in seeds:
			seed_store[kind] = seed_store.get(kind, 0) + seeds[kind]
			grains += seeds[kind]
		seeds.clear()
		return grains
	if keeps == HARVEST:
		var gathered := 0
		for kind: int in harvest:
			harvest_store[kind] = harvest_store.get(kind, 0) + harvest[kind]
			gathered += harvest[kind]
		harvest.clear()
		return gathered
	var amount: int = carried[keeps]
	carried[keeps] = 0
	if amount > 0:
		stored[keeps] = stored.get(keeps, 0) + amount
	return amount


## The tool in your hands, if it is the one this job wants and has anything left
## in it. Anything else - empty hands, the wrong tool, a broken one - is
## `Toolkit.NONE`, so the caller has one thing to test.
func helping(prop_kind: int) -> int:
	if tools.get(held, 0) <= 0:
		return Toolkit.NONE
	# A yew is felled like any tree and obsidian broken like any rock: the
	# row's `like` is what the tool knows it as.
	var like: int = Harvestable.KINDS.get(prop_kind, {}).get("like", prop_kind)
	return held if Toolkit.KINDS[held]["helps"] == like else Toolkit.NONE


## Every find there is to pay with: what the villagers kept of your errands
## and what you carry.
func all_finds() -> Dictionary:
	var out := finds_given.duplicate()
	for find: int in finds:
		out[find] = out.get(find, 0) + finds[find]
	return out


## Puts finds in the bag, as many as fit (`carry` of each, like materials), and
## says how many went in.
func give_find(find: int, amount: int) -> int:
	var room := mini(amount, carry - finds.get(find, 0))
	if room > 0:
		finds[find] = finds.get(find, 0) + room
	return maxi(room, 0)


## A new one, or one as good as new: making one you already carry renews it,
## because two axes of different wear in the same hands is not a choice worth
## having. Straight into empty hands.
func make(kind: int) -> void:
	tools[kind] = Toolkit.KINDS[kind]["uses"]
	if held == Toolkit.NONE:
		held = kind


## A master's tool, paid for: it takes the plain one's slot for good, and its
## finds are what the villagers kept of your errands, used up, and then what
## you carry of them.
func make_master(kind: int) -> void:
	var finds_cost: Dictionary = Toolkit.MASTERS[kind]["finds"]
	for find: int in finds_cost:
		var owed: int = finds_cost[find]
		for pile: Dictionary in [finds_given, finds]:
			var spent := mini(owed, pile.get(find, 0))
			owed -= spent
			pile[find] = pile.get(find, 0) - spent
			if pile[find] <= 0:
				pile.erase(find)
	masters[kind] = true
	make(kind)


## Uses a tool up by one job, and drops it when there is nothing left of it.
## A master's never wears.
func wear(kind: int) -> void:
	if masters.has(kind):
		return
	tools[kind] -= 1
	if tools[kind] <= 0:
		tools.erase(kind)
		if held == kind:
			held = Toolkit.NONE


## Every grain you have of a crop, in the bag and the granary together: what
## sowing can spend.
func seeds_of(kind: int) -> int:
	return seeds.get(kind, 0) + seed_store.get(kind, 0)


## Crop -> every grain of it you have, only the crops you have any of.
func all_seeds() -> Dictionary:
	var out := {}
	for kind in Crop.KINDS:
		if seeds_of(kind) > 0:
			out[kind] = seeds_of(kind)
	return out


## Takes one grain, out of the bag first and the granary after, and forgets the
## crop entirely when that was the last one.
func take_seed(kind: int) -> void:
	var from := seeds if seeds.has(kind) else seed_store
	from[kind] -= 1
	if from[kind] <= 0:
		from.erase(kind)
	if seeds_of(kind) <= 0:
		sowing = first_seed()
	# The last grain of everything sown: the hand is empty.
	if sowing == Crop.NONE and held == GRAIN:
		held = Toolkit.NONE


## Into the bag, as much as fits; the rest is lost, and nothing is refused for
## it - a bush or a harvest is worth having for its herbs or its crop anyway.
## The first seed you ever see is the one the hoe is set to, so that finding
## one and sowing it is two actions rather than three.
func give_seed(kind: int, amount: int) -> void:
	var room: int = carry - seeds.get(kind, 0)
	if room > 0:
		seeds[kind] = seeds.get(kind, 0) + mini(amount, room)
	if sowing == Crop.NONE:
		sowing = kind


## Whichever crop you still have grain of, in table order, or `Crop.NONE`.
func first_seed() -> int:
	for kind in Crop.KINDS:
		if seeds_of(kind) > 0:
			return kind
	return Crop.NONE


## Into the bag, as much of a harvest as fits.
func give_harvest(kind: int, amount: int) -> void:
	var room: int = carry - harvest.get(kind, 0)
	if room > 0:
		harvest[kind] = harvest.get(kind, 0) + mini(amount, room)


## Every crop you have, the bag and the cantina's pots together: what the cook
## checks a dish against.
func all_harvest() -> Dictionary:
	var out := {}
	for kind in Crop.KINDS:
		var have: int = harvest.get(kind, 0) + harvest_store.get(kind, 0)
		if have > 0:
			out[kind] = have
	return out


## Pays a dish's price in crops, out of the bag first and the pots after.
## Check `enough(all_harvest(), costs)` first.
func take_harvest(costs: Dictionary) -> void:
	for kind: int in costs:
		var rest: int = costs[kind]
		for from: Dictionary in [harvest, harvest_store]:
			var taken := mini(rest, from.get(kind, 0))
			rest -= taken
			if taken > 0:
				from[kind] -= taken
				if from[kind] <= 0:
					from.erase(kind)


## One more of a dish, cooked; the first is the one the last slot holds.
func cook(kind: int) -> void:
	dishes[kind] = dishes.get(kind, 0) + 1
	if eating < 0:
		eating = kind


## One fewer, eaten; the hand moves on to another dish, or is empty when
## that was the last of any.
func eat(kind: int) -> void:
	dishes[kind] -= 1
	if dishes[kind] <= 0:
		dishes.erase(kind)
	if dishes.has(eating):
		return
	eating = dishes.keys().min() if not dishes.is_empty() else -1
	if eating < 0 and held == DISH:
		held = Toolkit.NONE


## How many of what the last slot holds you have, and whether it is any:
## grain of the crop sown, the dish, the work.
func items() -> int:
	match item:
		DISH:
			return dishes.get(eating, 0)
		WORK:
			return works.get(placing, 0)
	return seeds_of(sowing) if sowing != Crop.NONE else 0


## One more work made, into the bag.
func make_work(kind: int) -> void:
	works[kind] = works.get(kind, 0) + 1


## One work set down out of the bag; out of your hands too when it was the last.
func set_down(kind: int) -> void:
	works[kind] -= 1
	if works[kind] <= 0:
		works.erase(kind)
		if held == WORK and placing == kind:
			held = Toolkit.NONE


## The bag for a saved game, under the keys saves have always used.
func save() -> Dictionary:
	return {"carried": carried, "stored": stored, "tools": tools, "held": held,
		"seeds": seeds, "seed_store": seed_store, "sowing": sowing,
		"harvest": harvest, "harvest_store": harvest_store, "dishes": dishes,
		"finds": finds, "finds_given": finds_given, "works": works, "placing": placing,
		"masters": masters, "sacks": sacks, "eating": eating, "item": item,
		"known": known}


## And back.
func restore(data: Dictionary) -> void:
	# Games saved before oak and obsidian were materials have none of them: the
	# saved bag goes over the noughts, not in place of them.
	for resource: StringName in data["carried"]:
		carried[resource] = data["carried"][resource]
	stored = data["stored"]
	tools = data["tools"]
	held = data["held"]
	seeds = data["seeds"]
	seed_store = data["seed_store"]
	sowing = data["sowing"]
	# Games saved before the cantina have no harvest in them: nothing yet.
	harvest = data.get("harvest", {})
	harvest_store = data.get("harvest_store", {})
	dishes = data.get("dishes", {})
	finds = data.get("finds", {})
	finds_given = data.get("finds_given", {})
	# Games saved before Ruma's workshop have made nothing of his.
	works = data.get("works", {})
	placing = data.get("placing", Work.FENCE)
	# Games saved before the masters' tools have none of them.
	masters = data.get("masters", {})
	# And before Bruk's sacks, with the bag they started with.
	sacks = data.get("sacks", 0)
	# And before the last slot held more than seed.
	eating = data.get("eating", -1)
	item = data.get("item", GRAIN)
	# Games saved before then know what they have, at least.
	known = data.get("known", {})
	discover()
	# And obsidian, resin, flax and yew carried as finds are materials now, as
	# much as fits.
	for find: int in [Errand.OBSIDIAN, Errand.RESIN, Errand.FLAX, Errand.YEW]:
		if finds.has(find):
			add(Errand.KINDS[find]["material"], finds[find])
			finds.erase(find)


# --------------------------------------------------------------------------
# Prices, for anything that has one
# --------------------------------------------------------------------------

## A bill of materials as one line of text: "1 madera + 2 piedra". Takes the costs
## rather than a kind, because the house's building stages are priced in the same
## materials and there is no reason for them to be read out differently.
static func bill(costs: Dictionary) -> String:
	var parts := PackedStringArray()
	for resource in costs:
		parts.append("%d %s" % [costs[resource], NAMES[resource]])
	return " + ".join(parts)


## Whether some amounts are enough for a bill. Lives here rather than in each of
## the places that ask, so a greyed-out button and the refusal behind it can
## never disagree.
static func enough(carried: Dictionary, costs: Dictionary) -> bool:
	for resource in costs:
		if carried.get(resource, 0) < costs[resource]:
			return false
	return true


## What some amounts are short of a bill: resource -> how many more, only the
## ones that are short. Empty is "you can pay", which is `enough` said the other
## way round, and the two are written next to each other so they cannot come
## apart.
static func missing(carried: Dictionary, costs: Dictionary) -> Dictionary:
	var missing := {}
	for resource in costs:
		var short: int = costs[resource] - carried.get(resource, 0)
		if short > 0:
			missing[resource] = short
	return missing


## A shortfall as one line of Spanish: "Falta 1 madera", "Faltan 2 madera y 1
## piedra". Plural on the verb when more than one thing is missing in all, which
## is how anybody would say it.
static func lacking(missing: Dictionary) -> String:
	var total := 0
	for resource in missing:
		total += missing[resource]
	return ("Faltan " if total > 1 else "Falta ") + listed(missing)


## Amounts as they would be said: "1 madera", "1 madera y 2 piedra", "2 madera,
## 1 piedra y 1 hierba".
static func listed(amounts: Dictionary) -> String:
	var parts := PackedStringArray()
	for resource in amounts:
		parts.append("%d %s" % [amounts[resource], NAMES[resource]])
	if parts.size() == 1:
		return parts[0]
	return ", ".join(parts.slice(0, parts.size() - 1)) + " y " + parts[-1]
```
<!-- /código -->

La casilla dibuja un plato o una obra con su dibujo (`picture`) y la semilla
con sus granos, como siempre. El dibujo se comparte con las casillas de
`PICTURE` en `_draw_picture`:

<!-- código: scripts/tool_slot.gd -->
**`scripts/tool_slot.gd`** (cambios)

```gdscript
## The seed's, after the tools: six tools take `1` to `6`, so it is `7`. It is
## the key of whatever you carry to use up (`Bag.item`): seed, a dish, a work.
const SEED_KEY := 7


func _draw() -> void:
	var top := 0.0
	if in_bar and keyed:
		top = KEY_HEIGHT
		var font := get_theme_default_font()
		var font_size := get_theme_default_font_size()
		draw_string(font, Vector2(0.0, font.get_ascent(font_size)),
			str(key() % 10), HORIZONTAL_ALIGNMENT_CENTER, WIDTH, font_size,
			FRAME_HELD if _held else KEY)

	var box := Rect2(0.0, top, WIDTH, BOX_HEIGHT)
	draw_rect(box, BACK_HELD if _held else BACK)
	draw_rect(box, FRAME_HELD if _held else FRAME, false, 1.0)
	var faint := 1.0 if _uses > 0 or not in_bar else GHOST
	match holds:
		HANDS:
			Bubble.draw_glyph(self, &"fist", box)
		PICTURE:
			_draw_picture(box, faint)
		SEED:
			# The quick bar's last slot holds a dish or a work as a picture.
			if picture:
				_draw_picture(box, faint)
			# No seed yet: an empty box, the key still over it.
			elif kind != Crop.NONE:
				Crop.draw_seeds(self, kind, box.grow(-PADDING), faint)
		_:
			Toolkit.draw_icon(self, kind, box.grow(-PADDING), faint, _master)

	if not in_bar or _uses <= 0 or holds == HANDS:
		return

	# What is left, under the box. A tool gets a bar and a seed gets a number, and
	# the difference is not a style choice: a tool's life is a fraction of a known
	# whole, which a bar says at a glance, and a handful of grain has no maximum to
	# be a fraction of - a bar would need one invented.
	if holds == SEED or holds == PICTURE:
		var font := get_theme_default_font()
		var font_size := get_theme_default_font_size()
		draw_string(font, Vector2(0.0, box.end.y + font.get_ascent(font_size) - 1.0),
			str(_uses), HORIZONTAL_ALIGNMENT_CENTER, WIDTH, font_size,
			FRAME_HELD if _held else KEY)
		return

	# The wear bar, the same shape as the energy bar and for the same reason:
	# a number would make you read, where a bar you take in while walking.
	var most: int = Toolkit.KINDS[kind]["uses"]
	var left := float(_uses) / most
	var bar := Rect2(1.0, box.end.y + 1.0, WIDTH - 2.0, BAR_HEIGHT)
	draw_rect(bar, WEAR_BACK)
	draw_rect(Rect2(bar.position, Vector2(floorf(bar.size.x * left), bar.size.y)),
		WEAR_LOW if left <= WARN else WEAR_FULL)


func _draw_picture(box: Rect2, faint: float) -> void:
	var inner := box.grow(-1.0)
	draw_texture(picture, (inner.position + (inner.size - picture.get_size()) * 0.5).round(),
		Color(1.0, 1.0, 1.0, faint))
```
<!-- /código -->

<!-- código: scripts/tool_row.gd -->
**`scripts/tool_row.gd`** (cambios)

```gdscript
## The seed row's one slot: which crop, how many grains of it, and whether it is
## in your hands - or, with a `picture`, a dish or a work and how many.
func show_seed(kind: int, grains: int, held: bool, picture: Texture2D = null) -> void:
	var slot: ToolSlot = _slots.values()[0]
	slot.kind = kind
	slot.picture = picture
	slot.show_tool(grains, held)
```
<!-- /código -->

En el inventario, pinchar un plato ya no te lo come: te lo pone en las manos y
cierra el inventario, como las obras. Su señal pasa a llamarse `dish_picked`, y
el plato en la mano se enmarca en dorado. Y las filas de materiales y las
cajas de semillas que no has descubierto se ocultan (`known`):

<!-- código: scripts/craft_menu.gd -->
**`scripts/craft_menu.gd`**

```gdscript
extends CanvasLayer

## The inventory: who you are, what you carry, and what you are in the middle
## of - two tabs, `Mochila` and `Misiones`, switched with the mouse or `Tab`.
## What a building still wants it says itself, in a balloon over it, but only
## while you are near it; the missions tab is the list you take with you, and
## the one you follow (`mission_tracked`) is marked on the maps.
##
## One screen rather than two, because a character sheet and an inventory answer
## the same question — what have I got. Making things is not here: tools are made
## by the people who know how, on their own bench (`Bench`). It stops the world
## while it is open, like the quit dialog, and for the same reason: reading a
## list is not something to do while the day turns.

signal tool_picked(kind: int)
## Which crop to sow next: the seed slot of the quick bar holds it from then on.
signal seed_picked(kind: int)
## Which mission to follow on the maps: its `id`.
signal mission_tracked(id: int)
## A dish clicked on its shelf: taken in hand, to eat with the action key.
signal dish_picked(kind: int)
## A work clicked on its shelf: taken in hand, to set down.
signal work_picked(kind: int)

@onready var _counts := {
	&"wood": $Center/Panel/Box/Columns/Bag/Counters/Wood/Count,
	&"oak": $Center/Panel/Box/Columns/Bag/Counters/Oak/Count,
	&"yew": $Center/Panel/Box/Columns/Bag/Counters/Yew/Count,
	&"stone": $Center/Panel/Box/Columns/Bag/Counters/Stone/Count,
	&"obsidian": $Center/Panel/Box/Columns/Bag/Counters/Obsidian/Count,
	&"resin": $Center/Panel/Box/Columns/Bag/Counters/Resin/Count,
	&"herb": $Center/Panel/Box/Columns/Bag/Counters/Herb/Count,
	&"flax": $Center/Panel/Box/Columns/Bag/Counters/Flax/Count,
	&"fish": $Center/Panel/Box/Columns/Bag/Counters/Fish/Count,
	&"meat": $Center/Panel/Box/Columns/Bag/Counters/Meat/Count,
}
@onready var _tools: ToolRow = $Center/Panel/Box/Columns/Bag/Tools
@onready var _bag: VBoxContainer = $Center/Panel/Box/Columns/Bag
@onready var _day: Label = $Center/Panel/Box/Columns/Who/Day
@onready var _energy: Control = $Center/Panel/Box/Columns/Who/Energy
@onready var _close: Button = $Center/Panel/Box/Footer/Close
@onready var _columns: Control = $Center/Panel/Box/Columns
@onready var _who: VBoxContainer = $Center/Panel/Box/Columns/Who

## A mission: a title, the step it is on, and a line per thing it still wants - its icon, how many of it you have and how many it wants, green
## once you have enough. A mission is `main.gd`'s to work out (`_missions`);
## this only lays it out, so a mission wanting something other than materials
## is a line with a different icon and nothing new here.
const DONE := Color(0.62, 0.86, 0.45)
const STEP := Color(0.72, 0.66, 0.55)
const TITLE := Color(1.00, 0.86, 0.55)
var _missions: VBoxContainer
## The two pages and their tabs.
var _pages: Array[Control] = []
var _tabs: Array[Button] = []
var _page := 0

var _seed_slots := {}  # Crop kind -> ToolSlot
var _seed_title: Label
var _harvest_slots := {}  # Crop kind -> ToolSlot
## Over the crops: "Cosecha", and what is in the cantina's pots after it, the
## way a material has its store after its count.
var _harvest_title: Label
var _dish_slots := {}  # Dish kind -> ToolSlot
var _work_slots := {}  # Work kind -> ToolSlot
var _find_slots := {}  # Errand kind -> ToolSlot
## Material -> a label after its count: how much of it is kept in a store.
## The bag column is what is on your back; what you have put away is yours too
## and every price can take it, but it is not in the bag, so it is said apart,
## dimmer, and only when there is some.
var _kept := {}
const KEPT := Color(0.72, 0.66, 0.55)
var _was_focused: Control = null


func _ready() -> void:
	visible = false
	_close.pressed.connect(close)
	_tools.tool_picked.connect(tool_picked.emit)
	for resource: StringName in _counts:
		var kept := Label.new()
		kept.add_theme_color_override("font_color", KEPT)
		kept.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_counts[resource].get_parent().add_child(kept)
		_kept[resource] = kept
	_build_seeds()
	_build_harvest()
	_build_works()
	_build_finds()
	_build_missions()
	_build_tabs()


## `Tab` turns the page. In `_input`, before the GUI, because `Tab` is also
## what moves keyboard focus, and here it should not.
func _input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and not event.echo \
			and event.keycode == KEY_TAB:
		_turn_to((_page + 1) % _pages.size())
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if not (event.is_action_pressed("craft") or event.is_action_pressed("ui_cancel")):
		return
	close()
	# Consumed, or the same Escape would go on to open the quit dialog.
	get_viewport().set_input_as_handled()


func open() -> void:
	# Always on the bag, whichever page it was closed on: the inventory is
	# opened to look at what you have.
	_turn_to(0)
	_was_focused = get_viewport().gui_get_focus_owner()
	visible = true
	get_tree().paused = true
	Cursor.point(&"")  # the arrowhead: whatever the pointer showed is under this now
	_close.grab_focus()


func close() -> void:
	visible = false
	get_tree().paused = false
	if _was_focused:
		_was_focused.grab_focus()


## Everything on the screen at once, because everything on it comes from the same
## place and there is no point letting the halves drift apart.
func show_state(carried: Dictionary, tools: Dictionary, held: int,
		energy: int, most: int, day: int, seeds := {}, sowing := Crop.NONE,
		missions := [], harvest := {}, dishes := {}, works := {}, placing := -1,
		finds := {}, stored := {}, potted := {}, granary := {}, eating := -1,
		known := {}) -> void:
	_show_missions(missions)
	for resource in _counts:
		# Nothing you have never found: its row, and its seed's box.
		_counts[resource].get_parent().visible = known.has(resource)
		_counts[resource].text = str(carried[resource])
		var kept: int = stored.get(resource, 0)
		_kept[resource].text = "+%d en almacén" % kept if kept > 0 else ""
	_tools.show_tools(tools, held)
	_day.text = "Día %d" % day
	_energy.show_level(energy, most)
	# Ghosted with none of it, framed in gold when it is the one you sow: the
	# shelf says both what you can choose and what you chose, and its title says
	# the name the pictures do not.
	for kind in _seed_slots:
		_seed_slots[kind].visible = known.has(kind)
		_seed_slots[kind].show_tool(seeds.get(kind, 0), kind == sowing)
	_seed_title.text = "Semillas" if sowing == Crop.NONE \
		else "Semillas - %s" % Crop.KINDS[sowing]["name"]
	# The boxes count the granary's grain too, because sowing takes it; so what
	# was put away there is said after the title, or putting it away would
	# change nothing on this screen.
	var sacks: int = granary.values().reduce(func(sum: int, n: int) -> int: return sum + n, 0)
	if sacks > 0:
		_seed_title.text += " +%d en el granero" % sacks
	for kind in _harvest_slots:
		_harvest_slots[kind].show_tool(harvest.get(kind, 0), false)
	var pots: int = potted.values().reduce(func(sum: int, n: int) -> int: return sum + n, 0)
	_harvest_title.text = "Cosecha +%d en la cantina" % pots if pots > 0 else "Cosecha"
	for kind in _dish_slots:
		_dish_slots[kind].show_tool(dishes.get(kind, 0), kind == eating)
	for kind in _work_slots:
		_work_slots[kind].show_tool(works.get(kind, 0), kind == placing)
	for kind in _find_slots:
		_find_slots[kind].show_tool(finds.get(kind, 0), false)


func _build_missions() -> void:
	_missions = VBoxContainer.new()
	_missions.add_theme_constant_override("separation", 4)
	_missions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# The scroll clips at its edge, and a button flush against it loses the
	# right side of its frame.
	var inset := MarginContainer.new()
	inset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inset.add_theme_constant_override("margin_right", 6)
	inset.add_child(_missions)
	scroll.add_child(inset)
	scroll.visible = false
	_columns.get_parent().add_child(scroll)
	_columns.get_parent().move_child(scroll, _columns.get_index() + 1)
	_pages = [_columns, scroll]


## The tabs, under the title: one button a page, one of them pressed. They
## never take the keyboard, so `Cerrar` keeps it.
func _build_tabs() -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 4)
	var group := ButtonGroup.new()
	for name in ["Mochila", "Misiones"]:
		var tab := Button.new()
		tab.text = name
		tab.toggle_mode = true
		tab.button_group = group
		tab.focus_mode = Control.FOCUS_NONE
		tab.custom_minimum_size.x = 90.0
		tab.pressed.connect(_turn_to.bind(_tabs.size()))
		row.add_child(tab)
		_tabs.append(tab)
	_columns.get_parent().add_child(row)
	_columns.get_parent().move_child(row, _columns.get_index())
	_turn_to(0)


## Shows a page. The missions page takes the bag page's size, measured while
## it was up, so the window does not jump from one to the other.
func _turn_to(page: int) -> void:
	if _pages[0].visible and _columns.size != Vector2.ZERO:
		_pages[1].custom_minimum_size = _columns.size
	_page = page
	for i in _pages.size():
		_pages[i].visible = i == page
		# The theme draws a pressed button barely apart from the others, so the
		# open tab says so in the titles' gold.
		if i == page:
			_tabs[i].add_theme_color_override("font_color", TITLE)
			_tabs[i].add_theme_color_override("font_pressed_color", TITLE)
		else:
			_tabs[i].remove_theme_color_override("font_color")
			_tabs[i].remove_theme_color_override("font_pressed_color")
	_tabs[page].button_pressed = true


## Lays the missions out again from scratch: there are a handful, and they
## change a stage at a time.
func _show_missions(missions: Array) -> void:
	for child in _missions.get_children():
		child.queue_free()
	if missions.is_empty():
		_missions.add_child(_label("Nada pendiente.", STEP))
	for mission: Dictionary in missions:
		if mission != missions[0]:
			var gap := Control.new()
			gap.custom_minimum_size.y = 6.0
			_missions.add_child(gap)
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 8)
		var title := _label(mission["title"], TITLE)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(title)
		if mission["tracked"]:
			head.add_child(_label("En el HUD", DONE))
		else:
			var follow := Button.new()
			follow.text = "Seguir"
			follow.pressed.connect(mission_tracked.emit.bind(mission["id"]))
			head.add_child(follow)
		_missions.add_child(head)
		_missions.add_child(_label(mission["step"], STEP))
		for need: Dictionary in mission["needs"]:
			var line := HBoxContainer.new()
			line.add_theme_constant_override("separation", 4)
			var icon := TextureRect.new()
			icon.texture = need["icon"]
			icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
			line.add_child(icon)
			var enough: bool = need["have"] >= need["want"]
			var count := _label("%d/%d %s" % [mini(need["have"], need["want"]), need["want"],
				need["name"]], DONE if enough else Color.WHITE)
			count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			line.add_child(count)
			_missions.add_child(line)


func _label(text: String, colour: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", colour)
	return label


## The seed shelf: a box per crop, the grain drawn in it and how much you have
## under it, the same slot the quick bar's seed is. Clicking one is choosing it:
## it goes into the bar's seed slot and into your hands, with no button to say
## so, because picking the grain up is what saying so would mean.
##
## Built here rather than laid out in the scene - `Crop.KINDS` decides how many
## boxes there are, so a fifth crop is a row in a table and nothing else. And it
## lives in the bag column rather than on the bench because a seed is something
## you carry, not something you make.
func _build_seeds() -> void:
	_seed_title = Label.new()
	_bag.add_child(_seed_title)
	var shelf := HBoxContainer.new()
	shelf.add_theme_constant_override("separation", 4)
	for kind in Crop.KINDS:
		var slot := ToolSlot.new()
		slot.holds = ToolSlot.SEED
		slot.kind = kind
		slot.keyed = false
		slot.tooltip_text = Crop.KINDS[kind]["name"]
		slot.picked.connect(seed_picked.emit)
		shelf.add_child(slot)
		_seed_slots[kind] = slot
	_bag.add_child(shelf)


## What the field gave besides its seed, and what the cook made of it: two more
## shelves of the same boxes, a picture each and how many under it. Clicking a
## dish puts it in your hands and in the quick bar's last slot, to eat - the
## one way to get your strength back without a night's sleep - and clicking a
## crop does nothing, because a crop is for the cook.
func _build_harvest() -> void:
	_harvest_slots = _shelf("Cosecha", Crop.KINDS, Dish.CROP_ICONS,
		func(kind: int) -> String: return Crop.KINDS[kind]["name"])
	# The title `_shelf` has just put in, before the shelf.
	_harvest_title = _bag.get_child(_bag.get_child_count() - 2)
	_dish_slots = _shelf("Platos (clic para llevar)", Dish.KINDS, Dish.ICONS,
		func(kind: int) -> String:
			return "%s: +%d energía" % [Dish.KINDS[kind]["name"], Dish.KINDS[kind]["energy"]])
	for kind: int in _dish_slots:
		_dish_slots[kind].picked.connect(func(picked: int) -> void:
			dish_picked.emit(picked)
			close())


## What Ruma taught you to make: a box each, framed in gold when it is the one
## in your hands. Clicking one takes it in hand and shuts the inventory, so the
## next thing you see is where it would go.
func _build_works() -> void:
	_work_slots = _shelf("Obras (clic para llevar)", Work.KINDS, Work.icons(),
		func(kind: int) -> String: return Work.KINDS[kind]["name"])
	for kind: int in _work_slots:
		_work_slots[kind].picked.connect(func(picked: int) -> void:
			work_picked.emit(picked)
			close())


## What you carry of the errands' finds - a shell or antlers on your way to
## whoever asked. Not yew, obsidian, resin or flax, which are materials and
## counted with them. Under him, three to a row: the bag's column is already
## the height of the screen.
func _build_finds() -> void:
	var finds := {}
	for kind: int in Errand.KINDS:
		if not Errand.KINDS[kind].has("material"):
			finds[kind] = Errand.KINDS[kind]
	_find_slots = _shelf("Hallazgos", finds, Errand.icons(),
		func(kind: int) -> String: return Errand.KINDS[kind]["name"], _who, FIND_ROW)


## How many finds to a row under the portrait.
const FIND_ROW := 3


func _shelf(title: String, table: Dictionary, pictures: Array, tip: Callable,
		into: Container = null, across := 0) -> Dictionary:
	if into == null:
		into = _bag
	var label := Label.new()
	label.text = title
	into.add_child(label)
	var shelf: Container
	if across > 0:
		var grid := GridContainer.new()
		grid.columns = across
		grid.add_theme_constant_override("v_separation", 4)
		grid.add_theme_constant_override("h_separation", 4)
		shelf = grid
	else:
		shelf = HBoxContainer.new()
		shelf.add_theme_constant_override("separation", 4)
	var slots := {}
	for kind: int in table:
		var slot := ToolSlot.new()
		slot.holds = ToolSlot.PICTURE
		slot.picture = pictures[kind]
		slot.kind = kind
		slot.keyed = false
		slot.tooltip_text = tip.call(kind)
		shelf.add_child(slot)
		slots[kind] = slot
	into.add_child(shelf)
	return slots
```
<!-- /código -->

En `main.gd`, el 7 (y pinchar en su casilla) pone en las manos lo que diga
`_bag.item`. `_take_dish` es el `_take_up` de los platos. Con un plato en la
mano, el botón de acción dice «Comer», salvo con las fuerzas llenas, que sería
tirarlo. `_show_seeds` pinta la última casilla según lo que tenga, y la columna
de semillas de la esquina. `_refresh_craft`, que ya se llama después de cocinar,
de fabricar o de desmontar, la repinta también, y con ella lo descubierto.
`_show_stock` cuenta como compartida sólo la parte que ya has encontrado: con
madera sola, la madera dice «3/10» como si fuera sola. Y `_harvest` pierde su
rechazo:

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
func _ready() -> void:
	# A faint light of his own, for the night: see `NightLight`.
	_player.add_child(NightLight.aura())
	# The corner map asks for what it shows as it draws, like the villagers'
	# `can_stand`: where he is, the buildings, and the mission being followed.
	_hud.watch_map(func() -> Vector2: return _player.position, _snapshots,
		func() -> Array: return _fires.keys(),
		func() -> Dictionary: return _tracked_mission(_missions()))
	_player.position = Grid.cell_to_world(World.START)
	_player.gather_requested.connect(_on_gather_requested)
	# He knows when a foot lands; this knows what it lands on.
	_player.stepped.connect(_on_stepped)
	_hud.use_sound(_sound)
	_thought.use_sound(_sound)
	_limit_camera()
	# Footprints go on the ground, over the grass and under whatever stands on it.
	_tracks = Tracks.new()
	_ground.add_child(_tracks)
	_says = Speech.new()
	_says.hushed_by_escape = false
	_player.add_child(_says)
	# What he says out loud the first time, and the key it is about lit up.
	_thought.use_voice(_says, func(key: StringName, word: String) -> void:
		_hud.spotlight(key, word, _says), _hud.unspot)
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
	# Told what it may not work out for itself, and kept as a child so it goes
	# with the scene.
	_village.entities = _entities
	_village.player = _player
	_village.clock = _clock
	_village.tracks = _tracks
	_village.room_for = _room_for_folk
	_village.open = func(cell: Vector2i) -> bool: return _walkable(cell) and not _blocked(cell)
	_village.footprint = _footprint
	_village.kind_at = _prop_kind
	_village.door = Grid.world_to_cell(_house.position + House.OUTSIDE)
	add_child(_village)
	_streamer.entities = _entities
	_streamer.player = _player
	_streamer.clock = _clock
	_streamer.walls = _walls
	_streamer.shoals = _shoals
	_streamer.kind_at = _prop_kind
	_streamer.taken = func(cell: Vector2i) -> bool:
		return _crops.has(cell) or _fires.has(cell) or _placed.has(cell) or _covered(cell)
	_streamer.untouched = func(cell: Vector2i) -> bool:
		return not (_worked.has(cell) or _tilled.has(cell) or _crops.has(cell)
			or _fires.has(cell) or _placed.has(cell) or _covered(cell))
	_streamer.decked = func(cell: Vector2i) -> bool: return _decks.has(cell)
	_streamer.fires = func() -> Array: return _fires.values()
	_streamer.moved = func() -> Dictionary: return _fished
	_streamer.wire = _wire_prop
	_streamer.oaks = func() -> bool:
		return _village.state(Folk.ELDER) >= Folk.HOUSED
	add_child(_streamer)
	# Under the entities, so he is drawn over the floor.
	_rooms = Interior.build_all()
	for kind: int in _rooms:
		add_child(_rooms[kind])
		move_child(_rooms[kind], _entities.get_index())
	# The cook keeps his fire in: it is what he cooks on.
	_rooms[House.CANTINA].lit = true
	_clock.phase_changed.connect(_hud.show_phase)
	# Every two minutes, and at dawn after a night slept through, which is often
	# enough for something that takes a day.
	_clock.phase_changed.connect(func(_phase: int) -> void: _regrow())
	_clock.phase_changed.connect(func(_phase: int) -> void: _spring_trap())
	_clock.phase_changed.connect(_village.send)
	# Bees are out in the day only. Theirs is a flag rather than a question,
	# because there are as many of them as there are flowers with bees in view.
	_clock.phase_changed.connect(func(phase: int) -> void:
		Bees.out = not Clock.PHASES[phase]["night"])
	_clock.day_changed.connect(_on_day_changed)
	_clock.announce()
	_hud.tool_picked.connect(_hold)
	_hud.item_picked.connect(func() -> void: _hold(_bag.item))
	_craft.tool_picked.connect(_hold)
	_bench.craft_requested.connect(_on_craft_requested)
	_craft.seed_picked.connect(_sow_with)
	_craft.dish_picked.connect(_take_dish)
	_craft.work_picked.connect(_take_up)
	_craft.mission_tracked.connect(func(id: int) -> void:
		_tracking = id
		_refresh_craft())
	_show_tools()
	_show_seeds()
	_refresh_craft()
	_quit.save_requested.connect(func() -> void: _slots.open_to_save(_title, _slot))
	_quit.help_requested.connect(_help.open)
	_slots.chosen.connect(_save)
	_slots.retitled.connect(func(slot: int, title: String) -> void:
		if slot == _slot:
			_title = title)
	for resource in _bag.carried:
		_show_stock(resource)
	if SaveGame.resume != SaveGame.NEW:
		_slot = SaveGame.resume
		SaveGame.resume = SaveGame.NEW
		_load(SaveGame.read(_slot))
	else:
		_wake()


## Opening the workshop and reaching for a tool live here rather than in the
## player, because what you own is here. Note that closing the workshop does
## *not*: it pauses the tree, and a paused node gets no input, so the screen has
## to let itself out.
func _unhandled_input(event: InputEvent) -> void:
	# Building is a walk the game takes for you, and nothing starts until it is
	# over - not even the workshop, which would pause him halfway round.
	if _building or _handing or _player.listening:
		return
	if event is InputEventMouseMotion:
		_aim_mouse = true
	elif event is InputEventKey and event.pressed and not event.is_action("rotate"):
		_aim_mouse = false
	# A fence in your hands turns, with its key or the wheel.
	var wheel: bool = event is InputEventMouseButton and event.pressed \
		and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]
	if (event.is_action_pressed("rotate") or wheel) and _bag.held == Bag.WORK \
			and _bag.placing == Work.FENCE:
		var back: bool = event is InputEventMouseButton \
			and event.button_index == MOUSE_BUTTON_WHEEL_UP
		_fence_side = posmod(_fence_side + (-1 if back else 1), 4)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed \
			and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		_click((make_input_local(event) as InputEventMouseButton).position,
			event.button_index == MOUSE_BUTTON_RIGHT)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("craft"):
		_refresh_craft()
		_craft.open()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("map") and not _indoors:
		# Everything the map shows belongs to this file, so it is handed over
		# rather than looked up: the screen keeps nothing between openings.
		_map.open(_player_cell(), _snapshots(), _fires.keys(), _decks.keys(),
			_village.whereabouts(), _seen_map, _tracked_mission(_missions()), _beckoning())
		get_viewport().set_input_as_handled()
		return
	# A key for each thing the hands can hold: `0` for nothing, a tool's number
	# plus one for the tool, and `SEED_KEY` for whatever the inventory last gave
	# you (`Bag.item`) - a crop's seed, a dish, a work - so one key however many
	# things there are.
	var keys := {"slot_%d" % ToolSlot.HANDS_KEY: Toolkit.NONE,
		"slot_%d" % ToolSlot.SEED_KEY: _bag.item}
	for kind in Toolkit.KINDS:
		keys["slot_%d" % (kind + 1)] = kind
	for key: String in keys:
		if event.is_action_pressed(key):
			_hold(keys[key])
			get_viewport().set_input_as_handled()
			return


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
	var errand := _find_at_hand()
	if errand >= 0:
		return [Errand.KINDS[_errands[errand]["find"]]["verb"], _pick_find.bind(errand)]
	var bone := _bone_at_hand()
	if bone != Errand.NOWHERE:
		return ["Recoger hueso", _pick_bone.bind(bone)]
	if _plinth and _statue["carried"] > 0 \
			and _plinth.position.distance_to(_player.position) < Statue.REACH:
		return ["Poner huesos", _give_bones]
	var body := _carcass_at_hand()
	if body:
		return ["Recoger carne", _pick_meat.bind(body)]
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
	# Something you set down, just ahead: the axe takes it down again, and
	# otherwise it does what it is for - a sign is read, a bench sat on.
	var ahead := cell + _player.facing_step()
	var work: Work = _placed.get(ahead)
	if work:
		if _bag.held == Toolkit.AXE and _bag.tools.get(Toolkit.AXE, 0) > 0 \
				and work.kind != Work.TRAP:
			return ["Desmontar", _take_down.bind(ahead)]
		if Work.KINDS[work.kind]["verb"] != "":
			return [Work.KINDS[work.kind]["verb"], _use_work.bind(work)]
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
	# A dish in your hands is eaten, wherever you are - but not when full, which
	# would be throwing it away.
	if _bag.held == Bag.DISH and _bag.dishes.has(_bag.eating) and _energy < MAX_ENERGY:
		return ["Comer", _eat.bind(_bag.eating)]
	# Beside a burning fire, you lie down to sleep.
	if _fire_near(cell):
		return ["Dormir", _sleep]
	# A work in your hands goes down on the cell you face.
	if _can_set(ahead):
		return ["Poner %s" % Work.KINDS[_bag.placing]["name"].to_lower(), _set_down.bind(ahead)]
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
	# ...and smooths over a furrow with nothing in it.
	if held == Toolkit.HOE and _tilled.has(cell) and not _crops.has(cell):
		return ["Allanar", _untill.bind(cell)]
	# On a bank, it lays a bridge.
	if not _bridge_from(cell).is_empty():
		return ["Puente", _lay_bridge.bind(cell)]
	return []


## Pulls a ripe plant up. It hands back several grains of itself, which is where
## every seed after the first comes from, and it leaves the cell in `_tilled` -
## a field you broke once stays broken, so the next seed goes straight in.
func _harvest(cell: Vector2i, crop: Crop) -> void:
	# No refusal for a bag full of its grain: what does not fit is left in the
	# field (`Bag.give_seed`), and the crop is worth picking all the same.
	if not _has_energy(HARVEST_ENERGY) or not _player.act(Player.PICK):
		return
	_spend(HARVEST_ENERGY)

	await _player.action_hit

	# Looked up again rather than trusted, like the props: an await is long enough
	# for the world to have moved on.
	var still: Crop = _crops.get(cell)
	if not still:
		return
	_crops.erase(cell)
	_sound.play(&"recoger")
	# The crop itself and its seed, as much of each: the seed to sow again, the
	# crop for the cook - who sets off to find you after the first one.
	_give_seed(still.kind, still.harvest())
	_bag.give_harvest(still.kind, still.harvest())
	_send_for_neighbours(&"cosecha")
	_refresh_craft()
	still.queue_free()


## Chooses, in the inventory, which crop the next seed comes from, and puts a
## handful of it in your hands: choosing what to sow is about to sow it.
##
## Refuses out loud rather than silently, because a button that does nothing is
## indistinguishable from one that is broken: picking barley with none in the
## bag has to say *no barley*.
func _sow_with(kind: int) -> void:
	if _bag.seeds_of(kind) <= 0:
		_hud.deny_seed()
		return
	_bag.sowing = kind
	_bag.item = Bag.GRAIN
	_bag.held = Bag.GRAIN
	_show_tools()
	_refresh_craft()


## The last slot of the quick bar, whatever it holds, and the corner's grain.
func _show_seeds() -> void:
	var picture: Texture2D = null
	if _bag.item == Bag.DISH and _bag.eating >= 0:
		picture = Dish.ICONS[_bag.eating]
	elif _bag.item == Bag.WORK:
		picture = Work.icon(_bag.placing)
	_hud.show_item(_bag.sowing if _bag.item == Bag.GRAIN else Crop.NONE, picture,
		_bag.items(), _bag.held == _bag.item)
	_hud.show_grain(_bag.seeds, _bag.carry)


## The corner's count of a material in the bag.
## Materials that share their part of the bag (`Bag.SHARES`) show each their own,
## and under their column how full the part is: "6", "2", then "8/10".
## Alone it is just "6/10". Every counter is always up, nought included, so
## the corner never changes size under you.
func _show_stock(resource: StringName) -> void:
	_bag.discover()
	_hud.show_known(_bag.known)
	# Only what you have found shares the part on screen: one found alone is
	# counted as if it were alone.
	var sharing := _bag.sharing(resource).filter(func(other: StringName) -> bool:
		return _bag.known.has(other))
	for other: StringName in sharing:
		_hud.show_amount(other, str(_bag.carried[other]) if sharing.size() > 1
			else "%d/%d" % [_bag.carried[other], _bag.carry])
	if sharing.size() > 1:
		_hud.show_part(sharing[0], "%d/%d" % [_bag.load_of(resource), _bag.carry])
	_player.carrying = _bag.carried


## Whether the bag has no room for any more of this, and if so, says so: he
## strains under it, sweat flies, the bag's count flashes, and he says which -
## the bag, ten of it - over his head, because the strain only says that
## something is too much, and a full bag of logs is no reason not to pick up a
## stone.
func _full(resource: StringName) -> bool:
	if not _bag.full(resource):
		return false
	if _player.act(Player.STRAIN):
		_sweat()
	if not _says.busy():
		_says.say([["No me cabe más %s en la bolsa." % Bag.NAMES[resource],
			&"bag", _bag.carry, resource]])
	# The HUD flashes the part's line when it is shared, the count when not.
	_hud.deny_bag(resource)
	return true


## Puts something in your hands: a tool, what the last slot holds (seed, a
## dish, a work: `Bag.item`), or nothing (`Toolkit.NONE`, the `0` key) - which
## is what bare-handed work is done with, so it is a choice of its own rather
## than pressing a tool's key again to put it down. Reaching for a tool you have
## not made does nothing at all; for a last slot with none left, it says so,
## the slot flashing.
func _hold(kind: int) -> void:
	if kind < Toolkit.NONE and _bag.items() <= 0:
		_hud.deny_seed()
		return
	if kind >= 0 and not _bag.tools.has(kind):
		return
	_bag.held = kind
	_show_tools()
	_refresh_craft()


## Buys Bruk's next sack (`Bag.SACKS`): only the next one, only from him, and
## only if you can pay. Every count of the bag says the new size at once.
func _make_sack(sack: int) -> void:
	if _maker < 0 or not Folk.KINDS[_maker].get("sacks", false) or sack != _bag.sacks \
			or sack >= Bag.SACKS.size() or not _bag.can_pay(Bag.SACKS[sack]["costs"]):
		return
	var row: Dictionary = Bag.SACKS[sack]
	_pay(row["costs"])
	_bag.sacks += 1
	for resource: StringName in _bag.carried:
		_show_stock(resource)
	_show_seeds()
	_refresh_craft()
	var maker: Villager = _village.host if _indoors else _village.folk.get(_maker)
	_bench.close()
	if maker:
		await _exchange(maker, row["costs"], row["icon"])
	_says.say([[row["does"], row["icon"]]])


## A work picked off the inventory's shelf: in your hands, to set down, and in
## the last slot of the quick bar to take up again.
func _take_up(kind: int) -> void:
	_bag.item = Bag.WORK
	_bag.held = Bag.WORK
	_bag.placing = kind
	_show_tools()
	_refresh_craft()


## A dish picked off the inventory's shelf: in your hands, to eat with the
## action key, and in the last slot like a work.
func _take_dish(kind: int) -> void:
	if not _bag.dishes.has(kind):
		return
	_bag.item = Bag.DISH
	_bag.held = Bag.DISH
	_bag.eating = kind
	_show_tools()
	_refresh_craft()


## Eats the dish in your hands: its energy back at once, as far as full.
## Not when he is full already - that would be throwing it away.
func _eat(kind: int) -> void:
	if not _bag.dishes.has(kind) or _energy >= MAX_ENERGY:
		return
	_bag.eat(kind)
	_energy = mini(_energy + Dish.KINDS[kind]["energy"], MAX_ENERGY)
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	_sound.play(&"recoger")
	_show_tools()
	_refresh_craft()


func _refresh_craft() -> void:
	var missions := _missions()
	_craft.show_state(_bag.carried, _bag.tools, _bag.held, _energy, MAX_ENERGY, _day,
		_bag.all_seeds(), _bag.sowing, missions, _bag.harvest, _bag.dishes,
		_bag.works, _bag.placing if _bag.held == Bag.WORK else -1, _bag.finds,
		_bag.stored, _bag.harvest_store, _bag.seed_store,
		_bag.eating if _bag.held == Bag.DISH else -1, _bag.known)
	# What was cooked, made or taken down may be what the last slot shows.
	_show_seeds()
	_bag.discover()
	_hud.show_known(_bag.known)
```
<!-- /código -->

El pensamiento de después del primer plato dice ahora cómo se come:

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
}
```
<!-- /código -->

## Iconos en el menú de Esc

El menú de inicio tiene un dibujo en cada botón, y el de Esc no tenía
ninguno. Ahora usa los mismos: la cueva tapada para «Sí» (salir), los
pedernales para «No» (seguir jugando), la tablilla para «Instrucciones», y uno
nuevo para «Guardar partida»: una vasija de barro sellada con una piel, porque
guardar es meter algo donde no se estropee. Es otro `create_image_pixen` de
24×24, como los del menú (ver el apéndice de arte). Los botones de «Sí» y «No»
crecen un poco para que quepa el dibujo:

<!-- código: scenes/quit_dialog.tscn -->
**`scenes/quit_dialog.tscn`**

```ini
[gd_scene load_steps=6 format=3]

[ext_resource type="Script" path="res://scripts/quit_dialog.gd" id="1_quit"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_menu_quit.png" id="2_quit"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_menu_play.png" id="3_play"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_menu_save.png" id="4_save"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_menu_help.png" id="5_help"]

[node name="QuitDialog" type="CanvasLayer"]
layer = 10
process_mode = 3
script = ExtResource("1_quit")

[node name="Dim" type="ColorRect" parent="."]
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
color = Color(0, 0, 0, 0.55)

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
theme_override_constants/separation = 10

[node name="Question" type="Label" parent="Center/Panel/Box"]
layout_mode = 2
text = "¿Quieres salir?"
horizontal_alignment = 1

[node name="Buttons" type="HBoxContainer" parent="Center/Panel/Box"]
layout_mode = 2
theme_override_constants/separation = 10
alignment = 1

[node name="Yes" type="Button" parent="Center/Panel/Box/Buttons"]
custom_minimum_size = Vector2(72, 0)
layout_mode = 2
text = "Sí"
icon = ExtResource("2_quit")

[node name="No" type="Button" parent="Center/Panel/Box/Buttons"]
custom_minimum_size = Vector2(72, 0)
layout_mode = 2
text = "No"
icon = ExtResource("3_play")

[node name="Save" type="Button" parent="Center/Panel/Box"]
layout_mode = 2
text = "Guardar partida"
icon = ExtResource("4_save")

[node name="Help" type="Button" parent="Center/Panel/Box"]
layout_mode = 2
text = "Instrucciones"
icon = ExtResource("5_help")

[node name="Said" type="Label" parent="Center/Panel/Box"]
layout_mode = 2
horizontal_alignment = 1
```
<!-- /código -->

## Pruébalo

Recoge hierba hasta que caiga alguna semilla: la columna de la derecha cuenta.
Llena una semilla hasta 10/10 y cosecha ese cultivo: se cosecha, y el contador
se queda en 10/10. Cocina un plato con Brak, ábrelo en el inventario: el 7 lo
enseña, y la acción dice «Comer». Coge una valla del inventario y el 7 pasa a
ser la valla. Pulsa Esc: cada botón lleva su dibujo.
