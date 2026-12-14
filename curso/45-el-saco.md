# 45. El saco a la espalda

Hasta ahora, lo que llevas en la bolsa solo se veía en los contadores de
arriba a la izquierda. En esta lección el cavernícola **lleva un saco a la
espalda** en cuanto tiene algo dentro (madera, piedra, hierbas, pescado o
carne), y el saco desaparece cuando lo vacías.

## Un saco que es una capa

El saco no está pintado dentro de las caminatas. PixelLab tiene una
herramienta de **equipo** (`character_equipment`): le pides un objeto para una
parte del cuerpo (aquí `back`, la espalda) y lo dibuja como **una capa aparte**,
transparente, para cada dirección y cada fotograma de una animación, alineada
píxel a píxel con el personaje. Así no hay que volver a generar ninguna
caminata: el saco se pone encima, o debajo, y se quita cuando haga falta.

Solo se ha vestido la caminata con las manos vacías. Las otras seis (con cada
herramienta) dan los mismos pasos, así que la misma capa sirve para todas: el
fotograma del saco es la **columna** de la caminata en la **fila** de la
dirección a la que mira. `pixellab.py` la recorta con la caja de las caminatas
(`--layer`, ver el apéndice de arte) en `player_sack.png`: nueve columnas, ocho
filas, y el `offset` que imprime la deja justo sobre él. Seis de las ocho filas
de `player_walk.png` están dos píxeles más abajo que en la exportación de hoy,
así que `--layer` mide cuánto y baja el saco lo mismo en esas filas; si no,
el saco daría un salto cada vez que gira.

## Delante o detrás

PixelLab pinta el saco **encima** del personaje, con la correa cruzándole el
pecho, y así se queda casi siempre: de lado tapa la piel que lleva colgada a la
espalda (si fuera detrás, esa piel se vería por delante del saco, como un
agujero), y de espaldas es lo que más se ve. Pero cuando te mira de frente
(sureste, sur, suroeste, `SACK_BEHIND`) la correa le cruzaría los brazos con
los que sujeta la herramienta, y la capa se dibujó sobre los brazos vacíos. Ahí
el saco va **detrás** y solo asoma por los bordes. Un `Sprite2D` hijo se dibuja
encima de su padre, salvo que tenga `show_behind_parent`, y eso es lo único que
cambia con la dirección.

Es hijo de `Walk`, no del jugador, por dos motivos: sube y baja con la
respiración del sprite, y cuando una acción (talar, pescar...) oculta la
caminata, el saco se oculta con ella. Ninguna acción se dibujó con saco, y uno
flotando a su espalda mientras se agacha quedaría peor que ninguno.

<!-- código: scenes/player.tscn -->
**`scenes/player.tscn`**

```ini
[gd_scene load_steps=7 format=3]

[ext_resource type="Script" path="res://scripts/player.gd" id="1_player"]
[ext_resource type="Texture2D" path="res://assets/player_walk.png" id="2_player_tex"]
[ext_resource type="Texture2D" path="res://assets/player_actions.png" id="3_player_actions"]
[ext_resource type="Script" path="res://scripts/rod.gd" id="4_rod"]
[ext_resource type="Texture2D" path="res://assets/player_sack.png" id="5_sack"]

[sub_resource type="CircleShape2D" id="CircleShape2D_1"]
radius = 4.0

[node name="Player" type="CharacterBody2D"]
y_sort_enabled = true
motion_mode = 1
script = ExtResource("1_player")

[node name="Walk" type="Sprite2D" parent="."]
texture = ExtResource("2_player_tex")
hframes = 9
vframes = 56
frame = 18
offset = Vector2(0, -26)

[node name="Sack" type="Sprite2D" parent="Walk"]
visible = false
texture = ExtResource("5_sack")
hframes = 9
vframes = 8
offset = Vector2(0, -25)

[node name="Act" type="Sprite2D" parent="."]
visible = false
texture = ExtResource("3_player_actions")
hframes = 9
vframes = 96
offset = Vector2(0, -21)

[node name="Rod" type="Node2D" parent="."]
visible = false
script = ExtResource("4_rod")

[node name="CollisionShape2D" type="CollisionShape2D" parent="."]
shape = SubResource("CircleShape2D_1")

[node name="Camera2D" type="Camera2D" parent="."]
zoom = Vector2(1, 1)
position_smoothing_enabled = true
position_smoothing_speed = 8.0
```
<!-- /código -->

## El jugador se viste

`laden` dice si hay algo en la bolsa; tiene un `set` que enciende o apaga el
saco (si el nodo ya está listo; si no, lo hace `_ready`). `_wear_sack` se
conecta a `frame_changed` de la caminata: cada vez que cambia el fotograma de
`Walk` (un paso, girarse, cambiar de herramienta), el saco lo sigue.

<!-- código: scripts/player.gd -->
**`scripts/player.gd`** (cambios)

```gdscript
@onready var _rod: Rod = $Rod
## The sack on his back: PixelLab equipment, drawn for the bare-handed walk and
## worn over all seven - the stride is the same with a tool in his hands, so its
## frame is the walk's column in the heading's row. A child of the walk, so it
## goes when an action takes the walk's place: no action was drawn with it.
@onready var _sack: Sprite2D = $Walk/Sack
const SACK_BEHIND := [SOUTH_EAST, SOUTH, SOUTH_WEST]

## Whether there is anything in his bag, set from `main.gd`: the sack is the bag,
## so it is on his back only when something is in it.
var laden := false:
	set(value):
		laden = value
		if is_node_ready():
			_sack.visible = value


var _facing_left := false


func _ready() -> void:
	_walk.frame_changed.connect(_wear_sack)
	_sack.visible = laden
	_wear_sack()


func _begin(action: int) -> void:
	...


## The sack's frame for the walk's. Over him, as PixelLab drew it, except when he
## faces us: then it is behind him, because over him its strap crosses the arms
## that hold a tool, which the layer was drawn without. Sideways it has to be
## over him, or the hide on his back shows through it like a hole.
func _wear_sack() -> void:
	_sack.frame = _heading * _sack.hframes + _walk.frame % _walk.hframes
	_sack.show_behind_parent = _heading in SACK_BEHIND
```
<!-- /código -->

## Quien sabe lo que llevas

`main.gd` es el único que toca la bolsa, y cada cambio pasa por `_show_stock`
para que el HUD lo pinte. Ahí mismo le dice al jugador si va cargado.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
## The corner's two counts of a material, the bag's and the stores', from the bag.
func _show_stock(resource: StringName) -> void:
	_hud.show_amount(resource, _bag.carried[resource], Bag.CARRY,
		_bag.stored.get(resource, 0))
	_player.laden = _bag.carried.values().any(func(n: int) -> bool: return n > 0)
	# What is carried is what a mission counts.
	_hud.show_mission(_tracked_mission(_missions()))
```
<!-- /código -->

Prueba a coger un palo: el saco aparece. Gira alrededor y mira cómo pasa de
estar detrás a estar delante. Deja la madera en el almacén del taller y el
saco se va.
