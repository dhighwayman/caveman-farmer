# 9. Pantalla de presentación y menú

El juego arranca de golpe en el campo. Vamos a darle una entrada como es debido:
unos créditos que se encadenan, y después un menú con la opción de jugar.

Serán tres escenas independientes, y el juego irá saltando de una a otra:

```
splash.tscn  →  menu.tscn  →  main.tscn
 créditos        «Jugar»       el juego
```

## Cambiar de escena

La pieza nueva es `get_tree().change_scene_to_file("res://...")`. Descarga la
escena actual entera y carga otra en su lugar. No hay que borrar nada a mano:
Godot libera lo anterior solo.

Un detalle que muerde: **no la llames desde `_ready()`**. En ese momento el árbol
todavía está montándose y Godot se queja de que no puede quitar nodos. Si la
necesitas ahí, espera un fotograma antes con `await get_tree().process_frame`.

## La pantalla de créditos

**Escena → Nueva escena** → **+ Otro nodo** → `Control`. Renómbralo **`Splash`**,
ponle **Anchors Preset → Full Rect** y guárdalo como `scenes/splash.tscn`.

Añádele tres hijos, todos con **Full Rect**:

| Nodo | Tipo | Propiedades |
| --- | --- | --- |
| `Background` | `ColorRect` | Color casi negro |
| `Credit` | `Label` | Text `Julen Santamaría presenta`, Font Size `14`, alineación horizontal y vertical `Center` |
| `Title` | `Label` | Text `Caveman Farmer`, Font Size `28`, alineación horizontal y vertical `Center` |

Los dos `Label` van uno encima del otro a propósito: ocupan la pantalla completa y
el texto va centrado, así que aparecen en el mismo sitio. Nunca se ven a la vez
porque los haremos aparecer y desaparecer por turnos.

Añade el script como `scripts/splash.gd`:

**`scripts/splash.gd`**

```gdscript
extends Control

## Opening credits: the author card, then the game title, then the menu.

const MENU := "res://scenes/menu.tscn"

## Seconds each card takes to fade in or out.
const FADE := 0.6
## Seconds each card stays fully visible.
const HOLD := 1.4

@onready var _credit: Label = $Credit
@onready var _title: Label = $Title

var _leaving := false


func _ready() -> void:
	_credit.modulate.a = 0.0
	_title.modulate.a = 0.0

	# One tween chained end to end: every step waits for the previous one.
	var tween := create_tween()
	for card in [_credit, _title]:
		tween.tween_property(card, "modulate:a", 1.0, FADE)
		tween.tween_interval(HOLD)
		tween.tween_property(card, "modulate:a", 0.0, FADE)
	tween.tween_callback(_go_to_menu)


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

**Un `Tween`** anima propiedades con el tiempo. Los pasos que le encadenas se
ejecutan **en orden, uno tras otro**, así que basta con describir la secuencia:
aparece, espera, desaparece. No hace falta llevar la cuenta del tiempo a mano.

**`"modulate:a"`** es la parte alfa de la propiedad `modulate`, es decir la
opacidad. Los dos puntos permiten animar un solo componente.

**El bucle `for card in [_credit, _title]`** encadena la misma secuencia de tres
pasos para cada cartel. Escribirlo dos veces a mano sería idéntico, pero así si
mañana añades un tercer cartel basta con meterlo en la lista.

**`tween_callback`** al final llama a una función cuando toda la cadena termina.

**`_leaving`** evita un fallo real: si pulsas una tecla justo cuando el tween
acaba, `change_scene_to_file` se llamaría dos veces. La bandera hace que la
segunda no haga nada.

**Poder saltarse la intro** no es un extra: si estás desarrollando, ver 6 segundos
de créditos en cada F5 desespera.

## El menú

**Escena → Nueva escena** → `Control` → renómbralo **`Menu`** → **Full Rect** →
guarda como `scenes/menu.tscn`.

```
Menu  (Control, Full Rect)
├── Background  (ColorRect, Full Rect)
├── Center      (CenterContainer, Full Rect)
│   └── Box       (VBoxContainer)
│       ├── Title  (Label)
│       └── Play   (Button)
└── QuitDialog  (instancia de quit_dialog.tscn)
```

| Nodo | Propiedad | Valor |
| --- | --- | --- |
| `Background` | Color | verde oscuro |
| `Title` | Text | `Caveman Farmer` |
| `Title` | Font Size | `28` |
| `Play` | Text | `Jugar` |
| `Play` | Font Size | `14` |
| `Play` | Custom Minimum Size x | `96` |
| `Box` | Separation | `24` |

Ese `QuitDialog` del final es **la misma escena de la lección anterior**, sin
tocar una línea. Instánciala aquí igual que hiciste en `main.tscn`. Esto importa
más de lo que parece: a pantalla completa, un menú sin forma de salir deja al
jugador atrapado. Y como el diálogo era una escena autocontenida, reutilizarlo es
un clic.

El script, en `scripts/menu.gd`:

**`scripts/menu.gd`**

```gdscript
extends Control

## Title screen. One option for now.

const GAME := "res://scenes/main.tscn"

@onready var _play: Button = $Center/Box/Play


func _ready() -> void:
	_play.pressed.connect(_on_play_pressed)
	# Focus it so the keyboard works without touching the mouse first.
	_play.grab_focus()


func _on_play_pressed() -> void:
	get_tree().change_scene_to_file(GAME)
```

**`grab_focus()`** es el detalle que separa un menú que se siente bien de uno que
no: sin él tendrías que pinchar con el ratón antes de poder usar `Intro`.

## Cambiar la escena de arranque

Falta decirle al proyecto que empiece por los créditos y no por el campo.

**Proyecto → Ajustes del proyecto → Application → Run** y cambia **Main Scene** a
`res://scenes/splash.tscn`.

En `project.godot` esa línea queda así:

```
run/main_scene="res://scenes/splash.tscn"
```

## Compruébalo

Pulsa **F5**. Aparece «Julen Santamaría presenta» fundiéndose, luego el título, y
después el menú con el botón `Jugar` ya seleccionado. Pulsa `Intro` y entras al
campo.

Comprueba también:

- Pulsar cualquier tecla durante los créditos salta directo al menú.
- En el menú, `Esc` abre el diálogo de salir.
- Dentro del juego todo sigue funcionando: plantar, el río, `Esc`.

## Poner arte en estas pantallas

Ahora mismo son texto sobre un color plano. Para sustituirlo por ilustraciones:

1. Deja el PNG en `assets/ui/`.
2. En la escena, añade un `TextureRect` en lugar del `Label` o el `ColorRect`.
3. Ponle **Full Rect** y, en *Expand Mode*, `Ignore Size`; en *Stretch Mode*,
   `Keep Aspect Centered`.

Para el título conviene un PNG con fondo transparente, y para el fondo del menú
uno del tamaño del viewport o mayor.

> **Aviso importante si generas el arte con IA:** los modelos de imagen son muy
> malos escribiendo texto. Pedir un logotipo que diga «Caveman Farmer» sale
> torcido o con letras inventadas más veces de las que sale bien. Lo fiable es
> pedir **solo la ilustración, sin texto**, y poner las letras con un `Label`
> encima en Godot. Así además puedes cambiar el título sin regenerar nada.

## Ficheros al terminar

**`scenes/splash.tscn`**

```
[gd_scene load_steps=2 format=3]

[ext_resource type="Script" path="res://scripts/splash.gd" id="1_splash"]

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

[node name="Credit" type="Label" parent="."]
layout_mode = 1
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
theme_override_font_sizes/font_size = 14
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
theme_override_font_sizes/font_size = 28
text = "Caveman Farmer"
horizontal_alignment = 1
vertical_alignment = 1
```

**`scenes/menu.tscn`**

```
[gd_scene load_steps=3 format=3]

[ext_resource type="Script" path="res://scripts/menu.gd" id="1_menu"]
[ext_resource type="PackedScene" path="res://scenes/quit_dialog.tscn" id="2_quit"]

[node name="Menu" type="Control"]
layout_mode = 3
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
script = ExtResource("1_menu")

[node name="Background" type="ColorRect" parent="."]
layout_mode = 1
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
color = Color(0.15, 0.22, 0.16, 1)

[node name="Center" type="CenterContainer" parent="."]
layout_mode = 1
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2

[node name="Box" type="VBoxContainer" parent="Center"]
layout_mode = 2
theme_override_constants/separation = 24

[node name="Title" type="Label" parent="Center/Box"]
layout_mode = 2
theme_override_font_sizes/font_size = 28
text = "Caveman Farmer"
horizontal_alignment = 1

[node name="Play" type="Button" parent="Center/Box"]
custom_minimum_size = Vector2(96, 0)
layout_mode = 2
theme_override_font_sizes/font_size = 14
text = "Jugar"

[node name="QuitDialog" parent="." instance=ExtResource("2_quit")]
```

## Y ahora qué

El menú está preparado para crecer. Añadir «Continuar», «Opciones» o «Salir» es
meter más `Button` en el `VBoxContainer`: las flechas navegarán entre ellos sin
que programes nada.
