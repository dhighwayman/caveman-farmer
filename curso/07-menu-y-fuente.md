# 7. Menú, créditos y la interfaz de píxeles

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

## La fuente de píxeles

La interfaz funciona pero desentona: la fuente que trae Godot es vectorial y
suave, así que las letras salen difuminadas mientras el resto del juego tiene el
borde duro. Y las pantallas de título son texto sobre un color plano.

Esta lección arregla las dos cosas: una **fuente de mapa de bits** generada a
medida, un `Theme` que la aplica a todo el proyecto, y arte de verdad en el menú.
## Por qué generar la fuente y no descargarla

Hay muchas fuentes de píxeles gratis, y usar una es perfectamente válido. La
generamos por tres razones: es coherente con el resto del proyecto (todo el arte
sale de un script), no arrastra licencias de terceros, y controlas cada píxel
para que encaje con tu arte.

`tools/make_font.py` la dibuja. Cada glifo es una rejilla de 5×9 escrita con `#`
y `.`, una línea por carácter:

```python
"A": "...../.###./#...#/#...#/#####/#...#/#...#/...../.....",
```

La disposición vertical es lo único que hay que entender:

```
fila 0      acento sobre mayúsculas
filas 1-6   mayúsculas, cifras y ascendentes (b, d, h, k, l)
filas 2-6   altura de x (a, c, e, o...)
filas 7-8   descendentes (g, j, p, q, y)
```

La **línea base** queda justo después de la fila 6. Eso es lo que hace que la `p`
y la `g` cuelguen y la `b` suba, sin que tengas que declarar nada: es geometría.

**Los acentos no se dibujan a mano.** Sería escribir catorce glifos más para nada:
se componen poniendo una fila de acento encima de la letra base. La `á` es la `a`
con el acento en la fila 1 (libre, porque su altura de x empieza en la 2), y la
`Á` es la `A` con el acento en la fila 0.

```
python3 tools/make_font.py
```

Produce dos ficheros en `assets/ui/`: `font.png` con todos los glifos blancos
sobre transparente, y `font.fnt` que describe dónde está cada uno.

**Blancos a propósito**: así el `Theme` puede teñirlos del color que quieras sin
regenerar nada.

## Qué es un .fnt

**BMFont** es un formato de texto plano que dice, glifo a glifo, en qué
coordenadas del PNG está y cuánto avanza el cursor después de dibujarlo. Godot lo
importa de fábrica como un `FontFile`.

Ese avance es lo que hace la fuente **proporcional**: la `i` ocupa 2 píxeles y la
`m` ocupa 6, así que el texto no queda con huecos absurdos. El script lo calcula
midiendo cada glifo, no hay que declararlo.

> **Aviso que te va a pasar:** la primera vez que Godot abra el proyecto con el
> tema puesto verás errores tipo `No loader found for resource: font.fnt`. No
> está roto: el tema se carga antes de que la fuente termine de importarse. Vuelve
> a abrir el proyecto, o usa **Proyecto → Herramientas → Reimportar** y
> desaparecen.

## El Theme

Un `Theme` es un recurso con el aspecto por defecto de los controles: fuente,
colores y `StyleBox` (los fondos y bordes).

Créalo con clic derecho en `assets/ui/` → **Nuevo recurso** → `Theme`, guárdalo
como `theme.tres`, y ábrelo en el editor de temas de abajo. Ahí puedes asignar la
fuente por defecto, el tamaño, y añadir tipos (`Button`, `Label`,
`PanelContainer`) con sus estilos.

Lo importante:

**`default_font_size = 9`**, que es el tamaño nativo de la fuente. A 9 se dibuja
píxel a píxel, sin escalar.

**Los tamaños que uses en otros sitios deben ser múltiplos de 9** — 18, 27. Con
un múltiplo entero cada píxel de la fuente se convierte en un bloque exacto y
sigue nítida. Con 14 o 20 se escala de forma fraccionaria y vuelves al problema
del que huíamos.

**El foco y el hover tienen que verse distintos.** Este me pilló: les había puesto
el mismo estilo, y al mirar una captura no había forma de saber qué botón
activaría `Intro`, porque el ratón por encima se veía igual que el seleccionado.
La solución es que sean señales de distinta naturaleza: el hover aclara el
relleno, y el foco dibuja un **borde dorado** con `draw_center = false`, que hace
que el estilo de foco pinte solo su borde por encima del normal.

## Aplicarlo a todo el proyecto

En vez de asignar el tema escena por escena, se pone una vez:

**Proyecto → Ajustes del proyecto → GUI → Theme → Custom** →
`res://assets/ui/theme.tres`.

En `project.godot`:

```
[gui]

theme/custom="res://assets/ui/theme.tres"
```

Todos los `Control` del juego lo heredan, incluidos los del diálogo de salir. Con
eso puedes borrar los `Font Size` que pusiste a mano en las lecciones 6 y 7: ya
no hacen falta salvo cuando quieras un tamaño distinto del nativo.

## Arte en el menú

Dos comandos nuevos de `tools/import_art.py`:

```
python3 tools/import_art.py screen art_src/fondo.png    # -> assets/ui/menu_bg.png
python3 tools/import_art.py emblem art_src/emblema.png  # -> assets/ui/emblem.png
```

**`screen`** ajusta una ilustración opaca al viewport. Recorta al centro para
cuadrar la proporción en lugar de deformar la imagen.

**`emblem`** recorta el fondo y escala la figura. Aquí apareció un fallo
interesante: el recorte por inundación solo alcanza lo que está **conectado con el
exterior**, y el emblema es un anillo de piedra — el hueco del centro está
encerrado, así que se quedó blanco. Se arregla borrando además el blanco casi
puro que quede suelto. Solo el casi blanco, para no comerse la piedra gris.

En el menú, sustituye el `ColorRect` del fondo por un `TextureRect` con **Full
Rect**, *Expand Mode* `Ignore Size` y *Stretch Mode* `Keep Aspect Covered`. Y
mete el emblema y el texto dentro de un `PanelContainer`, que con el estilo del
tema da un panel oscuro translúcido: sin él, el texto claro sobre el cielo ámbar
no se lee.

## Compruébalo

Pulsa **F5**. Salen los créditos, se encadenan solos, y detrás aparece el menú;
**Jugar** entra al campo y `Esc` vuelve a preguntar si te vas.

Y todo eso con letras de píxeles nítidas sobre la ilustración, no con la fuente
suave que trae Godot. El diálogo de salir también: ya parece parte del mismo
juego.

Fíjate en el diálogo: mueve el ratón sobre `Sí` mientras el foco está en `No`.
Tienen que verse claramente distintos.

## Ficheros al terminar

**`assets/ui/theme.tres`**

```
[gd_resource type="Theme" format=3 uid="uid://cum7itvn5440b"]

[ext_resource type="FontFile" uid="uid://ct5qloo1thjp4" path="res://assets/ui/font.fnt" id="1_font"]

[sub_resource type="StyleBoxFlat" id="StyleBoxFlat_focus"]
content_margin_left = 6.0
content_margin_top = 4.0
content_margin_right = 6.0
content_margin_bottom = 4.0
draw_center = false
border_width_left = 2
border_width_top = 2
border_width_right = 2
border_width_bottom = 2
border_color = Color(1, 0.87, 0.55, 1)

[sub_resource type="StyleBoxFlat" id="StyleBoxFlat_hover"]
content_margin_left = 6.0
content_margin_top = 4.0
content_margin_right = 6.0
content_margin_bottom = 4.0
bg_color = Color(0.28, 0.23, 0.16, 1)
border_width_left = 1
border_width_top = 1
border_width_right = 1
border_width_bottom = 1
border_color = Color(0.52, 0.43, 0.31, 1)

[sub_resource type="StyleBoxFlat" id="StyleBoxFlat_button"]
content_margin_left = 6.0
content_margin_top = 4.0
content_margin_right = 6.0
content_margin_bottom = 4.0
bg_color = Color(0.18, 0.15, 0.11, 1)
border_width_left = 1
border_width_top = 1
border_width_right = 1
border_width_bottom = 1
border_color = Color(0.42, 0.35, 0.25, 1)

[sub_resource type="StyleBoxFlat" id="StyleBoxFlat_panel"]
content_margin_left = 10.0
content_margin_top = 8.0
content_margin_right = 10.0
content_margin_bottom = 8.0
bg_color = Color(0.09, 0.08, 0.06, 0.88)
border_width_left = 1
border_width_top = 1
border_width_right = 1
border_width_bottom = 1
border_color = Color(0.48, 0.4, 0.29, 1)

[resource]
default_font = ExtResource("1_font")
default_font_size = 9
Button/colors/font_color = Color(0.93, 0.89, 0.8, 1)
Button/colors/font_focus_color = Color(1, 0.96, 0.82, 1)
Button/colors/font_hover_color = Color(1, 0.96, 0.82, 1)
Button/styles/focus = SubResource("StyleBoxFlat_focus")
Button/styles/hover = SubResource("StyleBoxFlat_hover")
Button/styles/normal = SubResource("StyleBoxFlat_button")
Button/styles/pressed = SubResource("StyleBoxFlat_hover")
Label/colors/font_color = Color(0.95, 0.92, 0.84, 1)
PanelContainer/styles/panel = SubResource("StyleBoxFlat_panel")
```

**`scenes/menu.tscn`**

```
[gd_scene load_steps=5 format=3]

[ext_resource type="Script" path="res://scripts/menu.gd" id="1_menu"]
[ext_resource type="PackedScene" path="res://scenes/quit_dialog.tscn" id="2_quit"]
[ext_resource type="Texture2D" path="res://assets/ui/menu_bg.png" id="3_bg"]
[ext_resource type="Texture2D" path="res://assets/ui/emblem.png" id="4_emblem"]

[node name="Menu" type="Control"]
layout_mode = 3
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
script = ExtResource("1_menu")

[node name="Background" type="TextureRect" parent="."]
layout_mode = 1
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
texture = ExtResource("3_bg")
expand_mode = 1
stretch_mode = 6

[node name="Center" type="CenterContainer" parent="."]
layout_mode = 1
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2

[node name="Box" type="VBoxContainer" parent="Center"]
layout_mode = 2
theme_override_constants/separation = 6

[node name="Emblem" type="TextureRect" parent="Center/Box"]
layout_mode = 2
texture = ExtResource("4_emblem")
stretch_mode = 3

[node name="Card" type="PanelContainer" parent="Center/Box"]
layout_mode = 2

[node name="Inner" type="VBoxContainer" parent="Center/Box/Card"]
layout_mode = 2
theme_override_constants/separation = 8

[node name="Title" type="Label" parent="Center/Box/Card/Inner"]
layout_mode = 2
theme_override_font_sizes/font_size = 18
text = "Caveman Farmer"
horizontal_alignment = 1

[node name="Play" type="Button" parent="Center/Box/Card/Inner"]
custom_minimum_size = Vector2(96, 0)
layout_mode = 2
text = "Jugar"

[node name="QuitDialog" parent="." instance=ExtResource("2_quit")]
```

**`scripts/menu.gd`**

```gdscript
extends Control

## Title screen. One option for now.

const GAME := "res://scenes/main.tscn"

@onready var _play: Button = $Center/Box/Card/Inner/Play


func _ready() -> void:
	_play.pressed.connect(_on_play_pressed)
	# Focus it so the keyboard works without touching the mouse first.
	_play.grab_focus()


func _on_play_pressed() -> void:
	get_tree().change_scene_to_file(GAME)
```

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

**`scenes/quit_dialog.tscn`**

```
[gd_scene load_steps=2 format=3]

[ext_resource type="Script" path="res://scripts/quit_dialog.gd" id="1_quit"]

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
custom_minimum_size = Vector2(56, 0)
layout_mode = 2
text = "Sí"

[node name="No" type="Button" parent="Center/Panel/Box/Buttons"]
custom_minimum_size = Vector2(56, 0)
layout_mode = 2
text = "No"
```


## Y ahora qué

La fuente cubre 103 glifos: latín completo, cifras, puntuación y los acentos del
castellano. Si te falta alguno, añade su patrón al diccionario de
`tools/make_font.py` y vuelve a ejecutarlo.

Si algún glifo no te gusta, edítalo ahí mismo: son siete caracteres por fila.
