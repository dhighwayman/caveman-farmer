# 8. Salir del juego

Ahora mismo la única forma de cerrar el juego es `Cmd+Q`, y a pantalla completa
eso es incómodo. Vamos a que `Esc` pregunte **«¿Quieres salir?»** con dos
opciones.

Parece un detalle menor y toca tres cosas interesantes: dibujar interfaz sobre el
juego, **pausar** el mundo, y consumir un evento de entrada para que no lo
reciba nadie más.

## Por qué no un ConfirmationDialog

Godot trae `ConfirmationDialog`, que hace justo esto en una línea. No lo usamos
por dos razones: sus botones dicen «OK» y «Cancel» y cambiarlos es engorroso, y
al ser un `Window` se comporta distinto a nuestro pixel art escalado. Montarlo
con nodos `Control` es una veintena de líneas y controlas todo.

## La escena del diálogo

**Escena → Nueva escena** → **+ Otro nodo** → `CanvasLayer`. Renómbralo
**`QuitDialog`** y guárdalo como `scenes/quit_dialog.tscn`.

Un `CanvasLayer` es una capa de dibujo aparte que **no se ve afectada por la
cámara**. Justo lo que necesita una interfaz: aunque el jugador camine, el
diálogo se queda quieto en el centro de la pantalla.

Con `QuitDialog` seleccionado, en el *Inspector*:

| Propiedad | Valor |
| --- | --- |
| Layer | `10` |
| Process Mode | `Always` |

**`Layer = 10`** lo pone por encima de todo lo demás (el mundo está en la capa 0).

**`Process Mode = Always`** es la clave y es fácil equivocarse aquí. Vamos a
pausar el juego, y un nodo pausado deja de recibir entrada. Si dejaras el modo por
defecto, `Esc` abriría el diálogo, el juego se pausaría, y ya no podrías cerrarlo
porque el diálogo tampoco recibiría el segundo `Esc`. Con `Always` sigue
funcionando pausado o no.

> Cuidado con la opción de al lado: `When Paused` significa «solo cuando está
> pausado», así que con esa el diálogo no se abriría nunca.

Añade este árbol de hijos:

```
QuitDialog  (CanvasLayer)
├── Dim      (ColorRect)
└── Center   (CenterContainer)
    └── Panel   (PanelContainer)
        └── Box    (VBoxContainer)
            ├── Question  (Label)
            └── Buttons   (HBoxContainer)
                ├── Yes   (Button)
                └── No    (Button)
```

Para `Dim` y `Center`, en la barra de *Layout* de arriba elige
**Anchors Preset → Full Rect**: así ocupan toda la pantalla.

Propiedades:

| Nodo | Propiedad | Valor |
| --- | --- | --- |
| `Dim` | Color | negro con alfa `0.55` |
| `Question` | Text | `¿Quieres salir?` |
| `Question` | Horizontal Alignment | `Center` |
| `Question` | Font Size | `12` |
| `Yes` | Text | `Sí` |
| `No` | Text | `No` |
| `Yes` y `No` | Custom Minimum Size x | `56` |
| `Yes` y `No` | Font Size | `12` |
| `Box` y `Buttons` | Separation | `10` |
| `Buttons` | Alignment | `Center` |

`CenterContainer` centra a su hijo sin que tengas que calcular coordenadas, y
`PanelContainer` se ajusta solo al tamaño de lo que lleva dentro. Los
contenedores hacen la cuenta por ti; si algún día cambias el texto, el panel se
reajusta.

El tamaño de fuente `12` es sobre un viewport de 960×540, así que en pantalla se
verá 2 veces mayor. (En la lección 10 este tamaño desaparece: lo pone el tema.)

## El script

Añade un script a `QuitDialog`, guárdalo como `scripts/quit_dialog.gd`:

**`scripts/quit_dialog.gd`**

```gdscript
extends CanvasLayer

## Asks for confirmation before quitting, and pauses the game while it is open.

@onready var _yes: Button = $Center/Panel/Box/Buttons/Yes
@onready var _no: Button = $Center/Panel/Box/Buttons/No


func _ready() -> void:
	visible = false
	_yes.pressed.connect(_on_yes_pressed)
	_no.pressed.connect(close)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if visible:
		close()
	else:
		open()
	# Consume the event so nothing else reacts to the same Escape.
	get_viewport().set_input_as_handled()


func open() -> void:
	visible = true
	get_tree().paused = true
	# Focus "No" so a reflexive Enter cannot quit the game by accident.
	_no.grab_focus()


func close() -> void:
	visible = false
	get_tree().paused = false


func _on_yes_pressed() -> void:
	get_tree().quit()
```

**`ui_cancel`** ya existe: es una de las acciones que Godot trae de fábrica, y ya
está asignada a `Esc`. No hace falta añadir nada al Input Map.

**`get_tree().paused = true`** pausa el árbol entero. El `_physics_process` del
jugador deja de ejecutarse, así que no se mueve ni planta mientras decides. Lo
único que sigue vivo es lo que tenga `Process Mode = Always`, es decir el
diálogo.

**`set_input_as_handled()`** marca el evento como consumido para que no siga
propagándose. Sin él, ese mismo `Esc` podría acabar en otro nodo.

**`_no.grab_focus()`** decide qué botón está seleccionado al abrir. Ponerlo en
`No` es deliberado: si alguien pulsa `Esc` y luego `Intro` por reflejo, no pierde
la partida. La opción segura es la que está bajo el dedo.

**`visible` en vez de `hide()`.** `CanvasLayer` tiene la propiedad `visible`, y
usarla directamente evita depender de métodos que en `CanvasLayer` no existen.

Con el foco puesto, las flechas cambian de botón e `Intro` acciona el
seleccionado. Eso lo da Godot solo, no hay que programarlo.

## Meterlo en el juego

Abre `main.tscn`, selecciona `Main`, y **clic derecho → Instanciar escena
hija → `quit_dialog.tscn`**.

Al ser un `CanvasLayer` con `layer = 10`, da igual en qué posición del árbol
quede: siempre se dibuja encima.

## Compruébalo

Pulsa **F5** y luego `Esc`. La pantalla se oscurece y aparece el diálogo con «No»
seleccionado.

Comprueba las cuatro cosas:

- Con el diálogo abierto, pulsa `WASD`: **el cavernícola no se mueve.** Eso es la
  pausa funcionando.
- `Esc` otra vez cierra y puedes seguir jugando.
- Las flechas cambian entre `Sí` y `No`, e `Intro` acciona el seleccionado.
- `Sí` cierra el juego.

## Un aviso sobre la tipografía

La fuente que ves es la que Godot trae por defecto, que es vectorial y suave. En
medio de un juego de pixel art canta: las letras salen difuminadas mientras todo
lo demás tiene el borde duro.

Se arregla con una **fuente de mapa de bits**, que son píxeles como el resto del
arte. Hay muchas gratis (busca «pixel font» en [itch.io](https://itch.io) o
dafont); se importan como recurso y se asignan en el `Theme`. No lo hacemos aquí
para no alargar, pero es el primer sitio donde mirar si quieres que la interfaz
acompañe.

## Ficheros al terminar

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
theme_override_font_sizes/font_size = 12
text = "¿Quieres salir?"
horizontal_alignment = 1

[node name="Buttons" type="HBoxContainer" parent="Center/Panel/Box"]
layout_mode = 2
theme_override_constants/separation = 10
alignment = 1

[node name="Yes" type="Button" parent="Center/Panel/Box/Buttons"]
custom_minimum_size = Vector2(56, 0)
layout_mode = 2
theme_override_font_sizes/font_size = 12
text = "Sí"

[node name="No" type="Button" parent="Center/Panel/Box/Buttons"]
custom_minimum_size = Vector2(56, 0)
layout_mode = 2
theme_override_font_sizes/font_size = 12
text = "No"
```

> `process_mode = 3` es `Always`. Los valores son `0` heredar, `1` pausable,
> `2` solo en pausa, `3` siempre, `4` desactivado.

**`scenes/main.tscn`**

```
[gd_scene load_steps=5 format=3]

[ext_resource type="Script" path="res://scripts/main.gd" id="1_main"]
[ext_resource type="Script" path="res://scripts/highlight.gd" id="2_highlight"]
[ext_resource type="PackedScene" path="res://scenes/player.tscn" id="3_player"]
[ext_resource type="PackedScene" path="res://scenes/quit_dialog.tscn" id="4_quit"]

[node name="Main" type="Node2D"]
script = ExtResource("1_main")

[node name="Ground" type="Node2D" parent="."]

[node name="Highlight" type="Node2D" parent="."]
script = ExtResource("2_highlight")

[node name="Entities" type="Node2D" parent="."]
y_sort_enabled = true

[node name="Player" parent="Entities" instance=ExtResource("3_player")]

[node name="QuitDialog" parent="." instance=ExtResource("4_quit")]
```
