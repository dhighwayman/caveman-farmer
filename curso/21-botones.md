# 21. Botones en pantalla

El juego tiene once teclas y la única forma de descubrirlas es que el cavernícola
te las cuente o que abras el menú. Esta lección pone seis botones en pantalla: las
dos cosas que haces todo el rato —**Actuar** y **Sembrar**— y las cuatro que abren
algo: **Taller**, **Mapa**, **Construir** y **Dormir**.

Es la lección más corta del curso y cabe en una idea.

## La idea: un botón pulsa la tecla

Lo primero que se le ocurre a cualquiera es que el botón llame a `main.gd`. Y
entonces aparece el problema: `E` no significa una cosa. Con las manos vacías es
talar, con la caña es lanzar el sedal, con la hoguera es dejarla en el suelo, y
sobre una planta madura es cosechar. `B` construye la casa **o** tiende un puente
según dónde estés. Todo eso son reglas que viven en `main.gd`, y un botón que
llame directamente a `_on_gather_requested` tiene que o bien repetirlas o bien
saltárselas.

Así que el botón no llama a nada. **Pulsa la tecla**:

```gdscript
func _tap(action: StringName) -> void:
	var press := InputEventAction.new()
	press.action = action
	press.pressed = true
	Input.parse_input_event(press)

	await get_tree().process_frame

	var let_go := InputEventAction.new()
	let_go.action = action
	let_go.pressed = false
	Input.parse_input_event(let_go)
```

`Input.parse_input_event` mete el evento por la tubería de entrada de Godot, la
misma por la que entra el teclado. `_unhandled_input` lo recibe igual y
`event.is_action_pressed("craft")` es cierto para los dos. **Ninguna regla del
juego se entera de que existen los botones**, y no hay un segundo camino que
mantener sincronizado con el primero.

Fíjate en que hay que **soltar** la tecla también. La pulsación es lo que oye todo
el que escucha eventos; la soltada es lo que evita que la acción se quede pulsada
para siempre, que en una dirección te llevaría andando fuera del mapa.

### La función parecida que no sirve

`Input.action_press()` está justo al lado en la documentación y **no vale**. Pone
el estado de la acción para quien lo consulte —que es lo que lee
`Input.get_axis` para andar— pero no despacha ningún evento, así que nadie que
escuche en `_unhandled_input` se entera nunca. Si la pruebas, los cuatro botones
de abrir cosas no hacen nada y no hay ningún error que lo explique.

## La trampa del foco

Esta cuesta diez minutos de no entender nada:

```gdscript
	button.focus_mode = Control.FOCUS_NONE
```

Un `Button` coge el foco del teclado al pulsarlo, y un botón con foco se traga la
tecla que representa: pulsas `E` una vez con el ratón y a partir de ahí **cada `E`
es «activar el botón que tiene el foco»** en vez de «golpear». El botón se
autoactiva en bucle y el cavernícola no vuelve a talar un árbol.

## Los seis, en una tabla

```gdscript
const PADS := {
	&"do": [
		{"label": "Actuar", "key": "E", "action": &"gather"},
		{"label": "Sembrar", "key": "Espacio", "action": &"plant"},
	],
	&"open": [
		{"label": "Taller", "key": "I", "action": &"craft"},
		{"label": "Mapa", "key": "M", "action": &"map"},
		{"label": "Construir", "key": "B", "action": &"build"},
		{"label": "Dormir", "key": "R", "action": &"rest"},
	],
}
```

Dos grupos, porque no todas las teclas son iguales: dos se pulsan todo el rato y
cuatro de vez en cuando, y esa es toda la jerarquía que hace falta — las primeras
son más grandes y van a mano derecha.

Cada botón lleva **la palabra y la tecla**: la palabra es lo que pulsas con el
ratón y la tecla es cómo aprendes a dejar de usar el ratón.

**`scripts/key_pad.gd`**

```gdscript
class_name KeyPad
extends HBoxContainer

## The on-screen buttons: the two things you do, and the screens you open.
##
## The whole of this file is one idea, and it is the reason there is no second
## copy of anything here. A button does not call `main.gd`, and it does not emit a
## signal that something has to be wired to. **It presses the key.**
##
## ```gdscript
## var press := InputEventAction.new()
## press.action = action
## press.pressed = true
## Input.parse_input_event(press)
## ```
##
## That goes through Godot's own input pipeline, so `_unhandled_input` sees it
## exactly as it sees the keyboard and `event.is_action_pressed("craft")` is true
## for both. Every rule about what a key does - that `E` means a cast with the rod
## out, that `B` on a bank lays a bridge, that the workshop closes itself because
## it is paused - keeps working without knowing that buttons exist, and there is
## no second path to keep in step with the first.
##
## `Input.action_press()` is the nearby function that does *not* work: it sets the
## action's state for polling, which is what `Input.get_axis` reads for walking,
## but dispatches no event, so nothing listening in `_unhandled_input` ever hears
## it.

## The two groups, and what is in them. Rows rather than two hand-laid-out rows of
## buttons, so adding a key to the game is a line here and a line in the input map.
##
## `label` is the word and `key` is what is written on the keyboard - both, because
## the word is what you press with a mouse and the key is how you learn to stop.
const PADS := {
	&"do": [
		{"label": "Actuar", "key": "E", "action": &"gather"},
		{"label": "Sembrar", "key": "Espacio", "action": &"plant"},
	],
	&"open": [
		{"label": "Taller", "key": "I", "action": &"craft"},
		{"label": "Mapa", "key": "M", "action": &"map"},
		{"label": "Construir", "key": "B", "action": &"build"},
		{"label": "Dormir", "key": "R", "action": &"rest"},
	],
}

## How wide the two kinds of button are. The two you press all day are bigger than
## the four you press now and then, which is the only hierarchy this needs.
const WIDE := {&"do": 74.0, &"open": 62.0}
const TALL := {&"do": 30.0, &"open": 20.0}

## Which group this row holds. Set it in the scene.
@export var pad := &"do"


func _ready() -> void:
	add_theme_constant_override("separation", 4)
	for key in PADS[pad]:
		add_child(_build(key))


func _build(key: Dictionary) -> Button:
	var button := Button.new()
	button.text = "%s  %s" % [key["label"], key["key"]]
	button.custom_minimum_size = Vector2(WIDE[pad], TALL[pad])
	# Never takes the keyboard. A button with focus would swallow the very key it
	# stands for: press `E` once with the mouse and every `E` after that would be
	# "activate the focused button" instead of "swing".
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(_tap.bind(key["action"]))
	return button


## Presses a key, and lets go of it on the next frame.
##
## Both halves are needed. The press is what everything listening in
## `_unhandled_input` reacts to; the release is what stops the action reading as
## held down for ever, which would leave `Input.is_action_pressed` true and, for a
## direction, walk you off the map.
func _tap(action: StringName) -> void:
	var press := InputEventAction.new()
	press.action = action
	press.pressed = true
	Input.parse_input_event(press)

	await get_tree().process_frame

	var let_go := InputEventAction.new()
	let_go.action = action
	let_go.pressed = false
	Input.parse_input_event(let_go)
```

## En el editor

En `scenes/hud.tscn`, dos `PanelContainer` anclados a las esquinas de abajo, cada
uno con un `HBoxContainer` dentro que lleva el script:

| Nodo | Anclaje | `pad` |
| --- | --- | --- |
| `Do/Keys` | Abajo a la derecha | `do` |
| `Open/Keys` | Abajo a la izquierda | `open` |

En medio queda la barra rápida, que ya estaba centrada abajo. Las tres cosas caben
sin tocarse en 960 de ancho.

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

[node name="Seed" type="Label" parent="Panel/Box"]
layout_mode = 2
text = "Sin semillas"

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

## Compruébalo

Pulsa F5.

1. Abajo a la izquierda, cuatro botones; abajo a la derecha, dos.
2. Pulsa **Mapa** con el ratón: se abre el mapa. Ciérralo con `Esc`.
3. Pulsa **Actuar** encima de un árbol: da el golpe. Con la caña en la orilla, el
   mismo botón lanza el sedal. Esa es toda la gracia: el botón no sabe nada de eso.
4. Pulsa **Actuar** con el ratón y después pulsa `E` en el teclado. Tiene que
   volver a golpear. Si en vez de eso no pasa nada, te has dejado el
   `focus_mode`.
5. Pulsa **Dormir** lejos del fuego: la barra de energía parpadea y el cavernícola
   se queja, exactamente igual que con `R`.

## Ficheros al terminar

**`scripts/key_pad.gd`**

```gdscript
class_name KeyPad
extends HBoxContainer

## The on-screen buttons: the two things you do, and the screens you open.
##
## The whole of this file is one idea, and it is the reason there is no second
## copy of anything here. A button does not call `main.gd`, and it does not emit a
## signal that something has to be wired to. **It presses the key.**
##
## ```gdscript
## var press := InputEventAction.new()
## press.action = action
## press.pressed = true
## Input.parse_input_event(press)
## ```
##
## That goes through Godot's own input pipeline, so `_unhandled_input` sees it
## exactly as it sees the keyboard and `event.is_action_pressed("craft")` is true
## for both. Every rule about what a key does - that `E` means a cast with the rod
## out, that `B` on a bank lays a bridge, that the workshop closes itself because
## it is paused - keeps working without knowing that buttons exist, and there is
## no second path to keep in step with the first.
##
## `Input.action_press()` is the nearby function that does *not* work: it sets the
## action's state for polling, which is what `Input.get_axis` reads for walking,
## but dispatches no event, so nothing listening in `_unhandled_input` ever hears
## it.

## The two groups, and what is in them. Rows rather than two hand-laid-out rows of
## buttons, so adding a key to the game is a line here and a line in the input map.
##
## `label` is the word and `key` is what is written on the keyboard - both, because
## the word is what you press with a mouse and the key is how you learn to stop.
const PADS := {
	&"do": [
		{"label": "Actuar", "key": "E", "action": &"gather"},
		{"label": "Sembrar", "key": "Espacio", "action": &"plant"},
	],
	&"open": [
		{"label": "Taller", "key": "I", "action": &"craft"},
		{"label": "Mapa", "key": "M", "action": &"map"},
		{"label": "Construir", "key": "B", "action": &"build"},
		{"label": "Dormir", "key": "R", "action": &"rest"},
	],
}

## How wide the two kinds of button are. The two you press all day are bigger than
## the four you press now and then, which is the only hierarchy this needs.
const WIDE := {&"do": 74.0, &"open": 62.0}
const TALL := {&"do": 30.0, &"open": 20.0}

## Which group this row holds. Set it in the scene.
@export var pad := &"do"


func _ready() -> void:
	add_theme_constant_override("separation", 4)
	for key in PADS[pad]:
		add_child(_build(key))


func _build(key: Dictionary) -> Button:
	var button := Button.new()
	button.text = "%s  %s" % [key["label"], key["key"]]
	button.custom_minimum_size = Vector2(WIDE[pad], TALL[pad])
	# Never takes the keyboard. A button with focus would swallow the very key it
	# stands for: press `E` once with the mouse and every `E` after that would be
	# "activate the focused button" instead of "swing".
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(_tap.bind(key["action"]))
	return button


## Presses a key, and lets go of it on the next frame.
##
## Both halves are needed. The press is what everything listening in
## `_unhandled_input` reacts to; the release is what stops the action reading as
## held down for ever, which would leave `Input.is_action_pressed` true and, for a
## direction, walk you off the map.
func _tap(action: StringName) -> void:
	var press := InputEventAction.new()
	press.action = action
	press.pressed = true
	Input.parse_input_event(press)

	await get_tree().process_frame

	var let_go := InputEventAction.new()
	let_go.action = action
	let_go.pressed = false
	Input.parse_input_event(let_go)
```

**`scenes/hud.tscn`**

```
[gd_scene load_steps=9 format=3]

[ext_resource type="Script" path="res://scripts/hud.gd" id="1_hud"]
[ext_resource type="Script" path="res://scripts/tool_row.gd" id="7_row"]
[ext_resource type="Script" path="res://scripts/key_pad.gd" id="9_pad"]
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

[node name="Seed" type="Label" parent="Panel/Box"]
layout_mode = 2
text = "Sin semillas"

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

[node name="Keys" type="HBoxContainer" parent="Do"]
layout_mode = 2
script = ExtResource("9_pad")
pad = &"do"

[node name="Open" type="PanelContainer" parent="."]
anchors_preset = 2
anchor_top = 1.0
anchor_bottom = 1.0
offset_left = 4.0
offset_top = -4.0
offset_right = 4.0
offset_bottom = -4.0
grow_vertical = 0

[node name="Keys" type="HBoxContainer" parent="Open"]
layout_mode = 2
script = ExtResource("9_pad")
pad = &"open"

[node name="Fade" type="ColorRect" parent="."]
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
mouse_filter = 2
color = Color(0, 0, 0, 0)
```

## Y ahora qué

Con los botones, lo único que queda sin tocar del arranque es el mapa, que enseña
el mundo tal cual sale de muestrear `World.zone_at`: honesto y bastante feo.
