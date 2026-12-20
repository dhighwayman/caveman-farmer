# 48. Una interfaz de madera, y más callada

Paneles y botones de madera de PixelLab, y un HUD que solo cuenta lo que llevas.

## Marcos de madera

Hasta ahora los paneles y los botones eran rectángulos lisos: un fondo oscuro
con un borde de un píxel. Funcionaban, pero no parecían de este mundo. En esta
lección los cambiamos por **marcos de madera vieja atados con cuerda**,
dibujados por PixelLab, y no hay que tocar ni una línea de código: todo pasa
por el tema. De paso, el inventario deja de salirse de la pantalla.

### Por qué basta con el tema

En la lección 0 pusimos `res://assets/ui/theme.tres` como tema de todo el
proyecto. Cada `PanelContainer` (el reloj, el HUD, la barra rápida, los botones
de la derecha, el diálogo de salir, el inventario) pide su estilo `panel` al
tema, y cada `Button` pide `normal`, `hover`, `pressed`... Si el tema cambia,
cambian todos a la vez, y ningún script se entera.

### Los dibujos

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

### Un StyleBoxTexture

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

### La mochila, a dos columnas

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

## Una interfaz más callada

El HUD de la esquina enseñaba siempre los siete materiales, "0/10" incluidos,
la línea de semillas aunque no tuvieras ninguna y una barra de energía tan
ancha como todo eso. Ocupaba media pantalla para decir sobre todo ceros. En
esta lección el HUD solo cuenta **lo que llevas**, y de paso un clic para
andar deja una marca en el suelo, para saber adónde va.

### Solo lo que llevas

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

Pero esconder tiene una trampa: un fallo (la lanza que no acierta, una obra sin
piedra suficiente) hace parpadear el contador de lo que faltaba, y si no llevas
nada de eso, ese contador está escondido y el aviso no señala nada.
`_flash_bag` lo saca un momento como "0", lo hace parpadear y, pasado
`BARE_FOR`, lo vuelve a esconder si sigue vacío. Cada vez que lo saca apunta
un número, y solo el último puede esconderlo, para que un segundo fallo seguido
no se lo lleve antes de tiempo.

<!-- código: scripts/hud.gd -->
**`scripts/hud.gd`** (cambios)

```gdscript
const SHORT_FADE := 0.5
## How long a counter hidden for being empty stays up when a refusal is about
## it: long enough to read "0" once the flash has gone.
const BARE_FOR := 1.5


@onready var _stores: Control = $Panel/Box/Store
## Materials with a store built for them (`show_stores`).
var _open := {}
## Material -> how many times its empty counter was put up for a refusal
## (`_flash_bag`): only the latest may take it down again.
var _bared := {}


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


## The bag is full of this: its count flashes, the same refusal noise as every
## other, because the bag is what was wrong.
func deny_bag(resource: StringName) -> void:
	if _sound:
		_sound.play(&"negar")
	_flash_bag(resource, SHORT)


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
		if missing.has(resource):
			_flash_bag(resource, SHORT)
			_flash(_stored[resource], SHORT)
		elif missing.is_empty():
			_flash(_bag[resource], SHORT)
			_flash(_stored[resource], SHORT)
	if missing.is_empty():
		return
	_short.text = Bag.lacking(missing)
	_short.visible = true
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
	_flash_bag(resource, MISS)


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


func blink() -> void:
	...


## A refusal about a material: its bag counter flashes, and if it is hidden for
## being empty it comes up as "0" for `BARE_FOR` first - a refusal about
## something you have none of still has to point at something. "0" is never
## what `show_amount` says (empty is ""), so it marks the counter as up for this.
func _flash_bag(resource: StringName, tone: Color) -> void:
	var count: Label = _bag[resource]
	if count.text == "" or count.text == "0":
		count.text = "0"
		count.get_parent().show()
		_bared[resource] = _bared.get(resource, 0) + 1
		var mine: int = _bared[resource]
		get_tree().create_timer(BARE_FOR).timeout.connect(func() -> void:
			if count.text == "0" and _bared[resource] == mine:
				count.text = ""
				count.get_parent().hide())
	_flash(count, tone)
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

### Dónde pinchaste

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
## A click. The left button only ever walks him there. The right one is the
## action key: on something beside him the key would act on, under the pointer,
## it acts on that, him turned to it first; anywhere else it does what the key
## would. Two buttons, because one that sometimes walked and sometimes swung
## had you chopping a tree you only meant to walk past.
func _click(point: Vector2, acts: bool) -> void:
	if not _free():
		return
	if acts:
		var intent := _intent_at(point)
		if intent.is_empty():
			_on_gather_requested()
			return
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
			&"bag", Bag.CARRY, resource]])
	# The count that says the part is full: the last of those sharing it that
	# he carries, the one showing the part's load - not one at nought, which
	# the HUD does not show.
	var held := _bag.sharing(resource).filter(func(other: StringName) -> bool:
		return _bag.carried[other] > 0)
	_hud.deny_bag(held[-1] if not held.is_empty() else resource)
	return true
```
<!-- /código -->
