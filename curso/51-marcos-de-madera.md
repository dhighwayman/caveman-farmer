# 51. Marcos de madera

Hasta ahora los paneles y los botones eran rectángulos lisos: un fondo oscuro
con un borde de un píxel. Funcionaban, pero no parecían de este mundo. En esta
lección los cambiamos por **marcos de madera vieja atados con cuerda**,
dibujados por PixelLab, y no hay que tocar ni una línea de código: todo pasa
por el tema. De paso, el inventario deja de salirse de la pantalla.

## Por qué basta con el tema

En la lección 1 pusimos `res://assets/ui/theme.tres` como tema de todo el
proyecto. Cada `PanelContainer` (el reloj, el HUD, la barra rápida, los botones
de la derecha, el diálogo de salir, el inventario) pide su estilo `panel` al
tema, y cada `Button` pide `normal`, `hover`, `pressed`... Si el tema cambia,
cambian todos a la vez, y ningún script se entera.

## Los dibujos

PixelLab tiene una herramienta para interfaz (`create_ui_asset`): se le pide una
hoja con unas piezas y las dibuja juntas, con la misma paleta. Dos hojas: los
paneles, de madera gris y gastada con las esquinas atadas con cuerda, y los
botones, una tabla lisa sin cuerdas. Se pidieron **sobrios**: pardos y grises
apagados, sin ribetes de color. Un primer intento, con piedra y una línea
naranja por dentro, gritaba más que el juego; y con cuerdas también en los
botones, tres botones seguidos eran un montón de aspas. El único color está en
**las cuerdas**: al recortar, `--rope` tiñe de ocre los píxeles de cuerda (los
claros y cálidos, que la madera gris nunca es) a su propia luz, así que la
cuerda conserva su trenzado y la madera sigue gris. Una tercera hoja da el botón
de **cerrar**: la misma tabla con una vuelta de cuerda en cada punta, para que
"Cerrar" y "Volver" no se confundan con los botones que hacen algo (ver el
apéndice de arte):

```
python3 tools/pixellab.py crop art_src/pixellab/ui/sober_frames.png ui/frame_panel.png 7,10,117,76 --rope 190,120,58
python3 tools/pixellab.py crop art_src/pixellab/ui/sober_buttons.png ui/frame_button.png 10,10,111,23
python3 tools/pixellab.py crop art_src/pixellab/ui/close_buttons.png ui/frame_close.png 10,9,112,25 --rope 190,120,58
```

## Un StyleBoxTexture

Abre `assets/ui/theme.tres` en el inspector. Donde había un **StyleBoxFlat**
para `PanelContainer/panel`, pon un **StyleBoxTexture** nuevo:

- **Texture**: `res://assets/ui/frame_panel.png`.
- **Texture Margin** 18 a los lados y 16 arriba y abajo: lo que mide el marco
  con sus esquinas. Esas franjas no se estiran nunca; solo el centro y los
  lados crecen con el panel. Por eso un dibujo de 117x76 vale para el reloj y
  para el inventario. (Con dos píxeles menos, los nudos de madera de las
  esquinas caían dentro del centro y se repetían por todo el panel como motas.)
- **Expand Margin** 6 a los lados y 4 arriba y abajo: las aspas de cuerda
  sobresalen de la madera, y así se dibujan **fuera** de la caja del panel en
  vez de empujar su contenido hacia dentro.
- **Axis Stretch** horizontal y vertical en **Tile Fit**: los lados y el centro
  se repiten en vez de estirarse, así que la madera no se emborrona ni los
  píxeles se vuelven rectángulos.
- **Content Margin** 14 a los lados y 13 arriba y abajo: el hueco entre el
  marco y lo que hay dentro.

Para `Button` lo mismo con `frame_button.png`: márgenes de textura 6, **Tile
Fit** solo en horizontal y contenido a 10 y 5. Los tres estados del botón usan
**la misma textura** con otro **Modulate**: `hover` un poco más claro
(`1.25, 1.22, 1.18`), `pressed` más oscuro (`0.8, 0.78, 0.76`) y con el
contenido un píxel más abajo, para que parezca hundido. El estilo `focus` sigue
siendo un StyleBoxFlat, un recuadro claro de color hueso: tiene que verse bien
encima de cualquier marco.

El botón de cerrar es una **variación de tipo** del tema: `CloseButton`, con
**Base Type** `Button` y sus tres estilos sobre `frame_close.png` (márgenes de
textura 14 y 13 a los lados, para que las cuerdas no se estiren nunca, y 12
arriba y abajo). Un botón la usa poniendo `CloseButton` en su **Theme Type
Variation**; los de cerrar del inventario y el banco, y los de volver de las
instrucciones y las partidas, la llevan desde su escena.

## La mochila, a dos columnas

Con el roble y la obsidiana la mochila del inventario tiene siete filas, y con
todos los estantes llenos el botón **Cerrar** se salía por abajo. En
`craft_menu.tscn`, cambia el tipo de `Counters` (clic derecho, **Cambiar
tipo**) de VBoxContainer a **GridContainer** con **Columns** 2: las filas se
reparten de dos en dos, y la madera queda junto al roble y la piedra junto a la
obsidiana, que son justo las que comparten hueco en la bolsa. El código no se
entera: busca cada contador por su ruta, y la ruta no cambia.

<!-- código: scenes/craft_menu.tscn -->
**`scenes/craft_menu.tscn`**

```ini
[gd_scene load_steps=13 format=3]

[ext_resource type="Script" path="res://scripts/craft_menu.gd" id="1_craft"]
[ext_resource type="Script" path="res://scripts/tool_row.gd" id="2_row"]
[ext_resource type="Script" path="res://scripts/energy_bar.gd" id="3_energy"]
[ext_resource type="Texture2D" path="res://assets/player_walk.png" id="4_player"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_wood.png" id="5_wood"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_stone.png" id="6_stone"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_herb.png" id="7_herb"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_fish.png" id="8_fish"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_meat.png" id="12_meat"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_oak.png" id="13_oak"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_obsidian.png" id="14_obsidian"]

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

[node name="Counters" type="GridContainer" parent="Center/Panel/Box/Columns/Bag"]
layout_mode = 2
theme_override_constants/h_separation = 12
theme_override_constants/v_separation = 3
columns = 2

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

[node name="Oak" type="HBoxContainer" parent="Center/Panel/Box/Columns/Bag/Counters"]
layout_mode = 2
theme_override_constants/separation = 4

[node name="Icon" type="TextureRect" parent="Center/Panel/Box/Columns/Bag/Counters/Oak"]
layout_mode = 2
texture = ExtResource("13_oak")
stretch_mode = 3

[node name="Count" type="Label" parent="Center/Panel/Box/Columns/Bag/Counters/Oak"]
custom_minimum_size = Vector2(18, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Name" type="Label" parent="Center/Panel/Box/Columns/Bag/Counters/Oak"]
layout_mode = 2
text = "roble"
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

[node name="Obsidian" type="HBoxContainer" parent="Center/Panel/Box/Columns/Bag/Counters"]
layout_mode = 2
theme_override_constants/separation = 4

[node name="Icon" type="TextureRect" parent="Center/Panel/Box/Columns/Bag/Counters/Obsidian"]
layout_mode = 2
texture = ExtResource("14_obsidian")
stretch_mode = 3

[node name="Count" type="Label" parent="Center/Panel/Box/Columns/Bag/Counters/Obsidian"]
custom_minimum_size = Vector2(18, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Name" type="Label" parent="Center/Panel/Box/Columns/Bag/Counters/Obsidian"]
layout_mode = 2
text = "obsidiana"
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

Arranca el juego: el reloj, el HUD, la barra rápida, los botones de la derecha,
el mapa de la esquina, el inventario y el diálogo de salir llevan todos el
marco nuevo.
