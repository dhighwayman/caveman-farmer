# 84. La productora

Antes de la tarjeta del autor, el juego enseña ahora el logo de su
productora, como al principio de una película: **Six-Seven Productions**. El
emblema es un cavernícola en un medallón de piedra con colmillos. Sube una
palma y baja la otra, una y otra vez, como si sopesara algo en cada mano.

## El emblema

Es un objeto de PixelLab de 96 píxeles con una animación v3 de 8 fotogramas
(9 con el de reposo). Se importa como los demás objetos, en una sola fila:

```bash
python3 tools/pixellab.py objects art_src/pixellab/objects ui/sixseven.png "sixseven_emblem@alternately"
```

`assets/ui/sixseven.png` queda con 9 celdas de 90x80.

## La tarjeta

En `splash.tscn`, antes de `Credit`, añade un `VBoxContainer` **`Studio`**
centrado (preset *Center*) con dos hijos:

- un `TextureRect` **`Emblem`**, de 270x240 (el triple del dibujo, para que
  cada píxel sea un cuadrado de 3x3) y *Stretch Mode* en *Keep Aspect
  Centered*. Su textura es un `AtlasTexture` sobre `sixseven.png`, con la
  región del primer fotograma.
- un `Label` **`Name`** que dice "Six-Seven Productions".

<!-- código: scenes/splash.tscn -->
**`scenes/splash.tscn`**

```ini
[gd_scene load_steps=4 format=3]

[ext_resource type="Script" path="res://scripts/splash.gd" id="1_splash"]
[ext_resource type="Texture2D" path="res://assets/ui/sixseven.png" id="2_emblem"]

[sub_resource type="AtlasTexture" id="AtlasTexture_emblem"]
atlas = ExtResource("2_emblem")
region = Rect2(0, 0, 90, 80)

[node name="Splash" type="Control"]
layout_mode = 3
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
script = ExtResource("1_splash")

[node name="Background" type="ColorRect" parent="."]
layout_mode = 1
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
color = Color(0.05, 0.05, 0.07, 1)

[node name="Studio" type="VBoxContainer" parent="."]
layout_mode = 1
anchors_preset = 8
anchor_left = 0.5
anchor_top = 0.5
anchor_right = 0.5
anchor_bottom = 0.5
offset_left = -150.0
offset_top = -140.0
offset_right = 150.0
offset_bottom = 140.0
grow_horizontal = 2
grow_vertical = 2
theme_override_constants/separation = 10

[node name="Emblem" type="TextureRect" parent="Studio"]
custom_minimum_size = Vector2(270, 240)
layout_mode = 2
texture = SubResource("AtlasTexture_emblem")
stretch_mode = 5

[node name="Name" type="Label" parent="Studio"]
layout_mode = 2
theme_override_font_sizes/font_size = 18
text = "Six-Seven Productions"
horizontal_alignment = 1

[node name="Credit" type="Label" parent="."]
layout_mode = 1
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
theme_override_font_sizes/font_size = 9
text = "Julen Santamaría presenta"
horizontal_alignment = 1
vertical_alignment = 1

[node name="Title" type="Label" parent="."]
layout_mode = 1
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
theme_override_font_sizes/font_size = 27
text = "Caveman Farmer"
horizontal_alignment = 1
vertical_alignment = 1
```
<!-- /código -->

El guion anima el emblema moviendo la región del atlas un fotograma cada
décima de segundo. La tarjeta del estudio entra en la misma cadena de fundidos
que las otras dos, pero se queda un poco más (`STUDIO_HOLD`), para que el gesto
se vea al menos un par de veces. Cualquier tecla sigue saltándose todo.

<!-- código: scripts/splash.gd -->
**`scripts/splash.gd`**

```gdscript
extends Control

## Opening credits: the studio's card, the author card, then the game title,
## then the menu. The studio's emblem (PixelLab, `ui/sixseven.png`) weighs one
## open palm against the other, a row of frames played round and round.

const MENU := "res://scenes/menu.tscn"

## Seconds each card takes to fade in or out.
const FADE := 0.6
## Seconds each card stays fully visible.
const HOLD := 1.4
## The emblem's frames, and how many of them a second.
const EMBLEM_FRAMES := 9
const EMBLEM_FPS := 10.0
## The studio's card stays longer, for the gesture to be seen twice or so.
const STUDIO_HOLD := 2.2

@onready var _credit: Label = $Credit
@onready var _title: Label = $Title
@onready var _studio: Control = $Studio
@onready var _emblem: AtlasTexture = $Studio/Emblem.texture

var _leaving := false
var _time := 0.0


func _ready() -> void:
	Cursor.wear(get_tree())
	_credit.modulate.a = 0.0
	_title.modulate.a = 0.0
	_studio.modulate.a = 0.0

	# One tween chained end to end: every step waits for the previous one.
	var tween := create_tween()
	tween.tween_property(_studio, "modulate:a", 1.0, FADE)
	tween.tween_interval(STUDIO_HOLD)
	tween.tween_property(_studio, "modulate:a", 0.0, FADE)
	for card in [_credit, _title]:
		tween.tween_property(card, "modulate:a", 1.0, FADE)
		tween.tween_interval(HOLD)
		tween.tween_property(card, "modulate:a", 0.0, FADE)
	tween.tween_callback(_go_to_menu)


func _process(delta: float) -> void:
	_time += delta
	var frame := int(_time * EMBLEM_FPS) % EMBLEM_FRAMES
	_emblem.region.position.x = frame * _emblem.region.size.x


func _unhandled_input(event: InputEvent) -> void:
	# Any key or click skips the credits.
	if (event is InputEventKey or event is InputEventMouseButton) and event.is_pressed():
		_go_to_menu()


func _go_to_menu() -> void:
	# Guarded because the tween and a keypress can both ask to leave.
	if _leaving:
		return
	_leaving = true
	get_tree().change_scene_to_file(MENU)
```
<!-- /código -->
