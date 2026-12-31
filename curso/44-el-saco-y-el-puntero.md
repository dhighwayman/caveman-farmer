# 44. El saco y el puntero

Dos dibujos de PixelLab que se ven todo el rato: el saco que lleva a la espalda y el puntero del ratón.

## El saco a la espalda

Hasta ahora, lo que llevas en la bolsa solo se veía en los contadores de
arriba a la izquierda. En esta lección el cavernícola **lleva un saco a la
espalda** en cuanto tiene algo dentro (madera, piedra, hierbas, pescado o
carne), y el saco desaparece cuando lo vacías. Además:

- **Se llena**: casi vacío y flojo con poca cosa, abultado desde `HALF_FROM`
  (10 piezas entre todo) y a reventar desde `FULL_FROM` (20).
- **Asoma lo que llevas**: por la boca sale lo que más llevas (troncos,
  piedras, hierbas, la cola de un pez, un muslo), y detrás lo segundo.

### Un saco que es una capa

El saco no está pintado dentro de las caminatas. PixelLab tiene una
herramienta de **equipo** (`character_equipment`): le pides un objeto para una
parte del cuerpo (aquí `back`, la espalda) y lo dibuja como **una capa aparte**,
transparente, para cada dirección y cada fotograma de una animación, alineada
píxel a píxel con el personaje. Así no hay que volver a generar ninguna
caminata: el saco se pone encima, o debajo, y se quita cuando haga falta.

Son ocho objetos: tres sacos (flojo, medio, lleno, en la ranura `back`) y
cinco cosas asomando por la boca (en `shoulders`, dibujadas con el saco medio
puesto, así que se ponen encima de él). Cada uno se vistió en la caminata con
las manos vacías; nada más. Las otras seis (con cada
herramienta) dan los mismos pasos, así que la misma capa sirve para todas: el
fotograma del saco es la **columna** de la caminata en la **fila** de la
dirección a la que mira. `pixellab.py` la recorta con la caja de las caminatas
(`--layer`, ver el apéndice de arte) en `player_sack.png`: nueve columnas y
ocho filas por objeto, un bloque tras otro, y el `offset` que imprime la deja justo sobre él. Seis de las ocho filas
de `player_walk.png` están dos píxeles más abajo que en la exportación de hoy,
así que `--layer` mide cuánto y baja el saco lo mismo en esas filas; si no,
el saco daría un salto cada vez que gira.

### Delante o detrás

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
vframes = 64
offset = Vector2(0, -27)

[node name="Poke" type="Sprite2D" parent="Walk"]
visible = false
texture = ExtResource("5_sack")
hframes = 9
vframes = 64
offset = Vector2(0, -27)

[node name="Topmost" type="Sprite2D" parent="Walk"]
visible = false
texture = ExtResource("5_sack")
hframes = 9
vframes = 64
offset = Vector2(0, -27)

[node name="Act" type="Sprite2D" parent="."]
visible = false
texture = ExtResource("3_player_actions")
hframes = 9
vframes = 120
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

### El jugador se viste

`carrying` es lo que hay en la bolsa; su `set` llama a `_pack`, que elige un
bloque para cada uno de los tres sprites (`_sacks`: el saco, lo segundo que
más llevas, lo primero) o `NONE` para ocultarlo. En el saco flojo no asoma
nada: las cosas se dibujaron sobre el saco medio y llevan un poco de él, que
el lleno tapa y el flojo no. `_wear_sack` se conecta a `frame_changed` de la
caminata: cada vez que cambia el fotograma de `Walk` (un paso, girarse,
cambiar de herramienta), los tres lo siguen.

<!-- código: scripts/player.gd -->
**`scripts/player.gd`** (cambios)

```gdscript
@onready var _rod: Rod = $Rod
## The sack on his back, and what pokes out of its mouth: PixelLab equipment,
## drawn for the bare-handed walk and worn over all seven - the stride is the
## same with a tool in his hands, so a layer's frame is the walk's column in the
## heading's row of its block. Children of the walk, so they go when an action
## takes the walk's place: no action was drawn with them. The sack, then the
## second most carried material, then the most carried, each over the last.
@onready var _sacks: Array[Sprite2D] = [$Walk/Sack, $Walk/Poke, $Walk/Topmost]
const SACK_BEHIND := [SOUTH_EAST, SOUTH, SOUTH_WEST]
## The blocks of `player_sack.png`, eight headings each: the sack nearly empty,
## half full and full, then each material sticking out of its mouth. Those were
## drawn on the half-full sack and carry a little of it, so they go on it and
## the full one, which covers that, and not on the flat one - nothing pokes out
## of a nearly empty sack anyway.
const FLAT := 0
const HALF := 1
const FULL := 2
const POKES := {&"wood": 3, &"stone": 4, &"herb": 5, &"fish": 6, &"meat": 7}
## How much in the bag, all materials together, makes the sack half full, and
## full: a fifth and two fifths of all five bags' worth.
const HALF_FROM := 10
const FULL_FROM := 20

## What is in his bag, material -> how many, set from `main.gd`: the sack is the
## bag, so it is on his back only when something is in it, as full as it is,
## with the two things he has most of sticking out.
var carrying := {}:
	set(value):
		carrying = value
		if is_node_ready():
			_pack()
## Which block each of `_sacks` shows, or `NONE`.
var _blocks := [NONE, NONE, NONE]


var _facing_left := false


func _ready() -> void:
	_walk.frame_changed.connect(_wear_sack)
	_pack()


func _begin(action: int) -> void:
	...


## The sack's frame for the walk's. Over him, as PixelLab drew it, except when he
## faces us: then it is behind him, because over him its strap crosses the arms
## that hold a tool, which the layer was drawn without. Sideways it has to be
## over him, or the hide on his back shows through it like a hole.
func _wear_sack() -> void:
	for i in _sacks.size():
		var sack := _sacks[i]
		sack.visible = _blocks[i] != NONE
		if sack.visible:
			sack.frame = (_blocks[i] * HEADINGS + _heading) * sack.hframes \
				+ _walk.frame % _walk.hframes
			sack.show_behind_parent = _heading in SACK_BEHIND


## Which sack, and what in it shows, for what he is carrying.
func _pack() -> void:
	var total := 0
	var kinds: Array = []
	for material: StringName in carrying:
		if carrying[material] > 0:
			total += carrying[material]
			kinds.append(material)
	kinds.sort_custom(func(a: StringName, b: StringName) -> bool:
		return carrying[a] > carrying[b])
	_blocks = [NONE, NONE, NONE]
	if total > 0:
		_blocks[0] = FULL if total >= FULL_FROM else HALF if total >= HALF_FROM else FLAT
	if _blocks[0] != FLAT and total > 0:
		# The most carried last, so it is the one on top.
		_blocks[2] = POKES.get(kinds[0], NONE)
		if kinds.size() > 1:
			_blocks[1] = POKES.get(kinds[1], NONE)
	_wear_sack()
```
<!-- /código -->

### Quien sabe lo que llevas

`main.gd` es el único que toca la bolsa, y cada cambio pasa por `_show_stock`
para que el HUD lo pinte. Ahí mismo le pasa al jugador lo que lleva.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
## The corner's two counts of a material, the bag's and the stores', from the bag.
func _show_stock(resource: StringName) -> void:
	_hud.show_amount(resource, _bag.carried[resource], Bag.CARRY,
		_bag.stored.get(resource, 0))
	_player.carrying = _bag.carried
	# What is carried is what a mission counts.
	_hud.show_mission(_tracked_mission(_missions()))
```
<!-- /código -->

Prueba a coger un palo: el saco aparece, flojo. Coge diez y asoman los troncos;
coge piedras y verás que asoman detrás. Gira alrededor y mira cómo pasa de
estar detrás a estar delante. Deja la madera en el almacén del taller y el
saco se va.

## El puntero

El juego se maneja con el teclado, pero el ratón sigue ahí: en el menú, en las
partidas guardadas, en el inventario. Y su flecha es lo único de la pantalla
que no es del juego. En esta lección el puntero pasa a ser **una punta de
flecha de pedernal** con su atadura y un trozo de astil, dibujada por PixelLab
apuntando arriba a la izquierda, como cualquier puntero (`assets/ui/cursor.png`,
ver el apéndice de arte).

### Un puntero que se escala

`Input.set_custom_mouse_cursor` pone una imagen como puntero. Pero el puntero se
dibuja en píxeles de la **pantalla**, no del juego: el juego se pinta a 960x540
y se amplía a la ventana, y el puntero no. Así que `Cursor` lo amplía él mismo,
por un factor entero (para que los píxeles sigan siendo cuadrados), y otra vez
cada vez que la ventana cambia de tamaño (`size_changed` de la raíz).

Usa la mitad del factor del juego: a escala completa la punta mediría una
veinteava parte de la pantalla, mucho más que cualquier puntero.

El punto que hace clic es la punta: el primer píxel opaco empezando por la
esquina de arriba a la izquierda (`_tip`).

<!-- código: scripts/cursor.gd -->
**`scripts/cursor.gd`**

```gdscript
class_name Cursor
extends RefCounted

## The mouse pointer: a knapped flint arrowhead on a stub of shaft, pointing up
## and to the left like any pointer, its tip the hot spot. PixelLab's art
## rather than the system's arrow, which is the one thing on screen that would
## otherwise not belong to the game.
##
## A custom cursor is drawn in the screen's pixels, not the game's: the viewport
## is scaled up to the window but the cursor is not. So it is blown up here by
## half the same factor, and again whenever the window changes size. Half,
## because at the game's own scale it would be a twentieth of the screen high,
## far bigger than any pointer; a whole factor still, so its pixels stay square.

const PICTURE := "res://assets/ui/cursor.png"
## The window height the game is drawn for, as in project.godot.
const HEIGHT := 540.0
## The most a cursor image may measure, Godot's limit.
const LARGEST := 256


## Puts it on, for good: a cursor outlives the scene that set it.
static func wear(tree: SceneTree) -> void:
	_fit()
	if not tree.root.size_changed.is_connected(_fit):
		tree.root.size_changed.connect(_fit)


static func _fit() -> void:
	var head: Image = (load(PICTURE) as Texture2D).get_image()
	head = head.get_region(head.get_used_rect())
	var scale := maxi(1, floori(DisplayServer.window_get_size().y / HEIGHT / 2.0))
	scale = mini(scale, LARGEST / maxi(head.get_width(), head.get_height()))
	var tip := _tip(head) * scale
	head.resize(head.get_width() * scale, head.get_height() * scale,
		Image.INTERPOLATE_NEAREST)
	Input.set_custom_mouse_cursor(ImageTexture.create_from_image(head),
		Input.CURSOR_ARROW, tip)


## The opaque pixel nearest the top-left corner: where the flint ends.
static func _tip(picture: Image) -> Vector2i:
	for reach in picture.get_width() + picture.get_height():
		for x in reach + 1:
			var y := reach - x
			if x < picture.get_width() and y < picture.get_height() \
					and picture.get_pixel(x, y).a > 0.5:
				return Vector2i(x, y)
	return Vector2i.ZERO
```
<!-- /código -->

### Ponérselo una vez

Un puntero no es de una escena: sigue puesto aunque se cambie de escena. Así
que basta con ponerlo al arrancar, en la pantalla de créditos, que es la
primera.

<!-- código: scripts/splash.gd -->
**`scripts/splash.gd`** (cambios)

```gdscript
func _ready() -> void:
	Cursor.wear(get_tree())
	_credit.modulate.a = 0.0
	_title.modulate.a = 0.0

	# One tween chained end to end: every step waits for the previous one.
	var tween := create_tween()
	for card in [_credit, _title]:
		tween.tween_property(card, "modulate:a", 1.0, FADE)
		tween.tween_interval(HOLD)
		tween.tween_property(card, "modulate:a", 0.0, FADE)
	tween.tween_callback(_go_to_menu)
```
<!-- /código -->

Arranca el juego y mueve el ratón por el menú.
