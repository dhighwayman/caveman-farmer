# 8. Recursos: talar, romper y recoger

Hasta ahora el campo estaba vacío y solo se podía plantar. En esta lección se
llena de cosas con las que hacer algo: **árboles** que se talan, **maderas
sueltas** que se recogen, **menas de piedra** que se rompen, **piedras sueltas**
que se cogen y **arbustos** de los que sacar hierbas.

Y arriba a la izquierda, tres contadores con lo que llevas encima.

Todo va con una tecla nueva, `E`. Al final de la lección el campo empieza salvaje
y despejarlo *es* el juego: la madera y la piedra salen de trabajarlo.

## Las cinco cosas y una sola escena

La tentación es hacer cinco escenas: `tree.tscn`, `log.tscn`, `ore.tscn`… No
merece la pena. Los cinco hacen lo mismo:

| | Golpes | Te da | Deja detrás |
| --- | --- | --- | --- |
| Árbol | 3 | — | madera suelta |
| Madera suelta | 1 | 2 de madera | nada |
| Mena | 4 | — | piedra suelta |
| Piedra suelta | 1 | 2 de piedra | nada |
| Arbusto | 1 | 1 de hierba | arbusto pelado |
| Arbusto pelado | — | — | arbusto, a los 25 s |

Leído así, no son cinco comportamientos: es **un** comportamiento con cuatro
números distintos. Una escena, un script y una tabla.

Fíjate en el diseño que sale de la tabla: un árbol no te da madera, te deja un
tronco en el suelo que **luego** recoges. Son dos acciones en vez de una, y eso
es lo que hace que talar se note.

## La escena del recurso

El arte ya lo tienes: `assets/props.png` son los seis dibujos en fila, y como
todos comparten el mismo alto de celda, el número de la variante *es* el número
del fotograma. (Si te interesa cómo se generó, está en el
[apéndice](apendice-arte.md).)

**Escena → Nueva escena** → `Node2D` → renómbralo **`Prop`** → guarda como
`scenes/prop.tscn`.

Añádele un hijo `Sprite2D` y en el *Inspector*:

| Propiedad | Valor |
| --- | --- |
| Texture | `assets/props.png` |
| Hframes | `6` |
| Offset | `(0, -42)` |

Igual que el cultivo, pero con seis fotogramas y una celda más alta, porque un
árbol mide más que un guijarro. El `offset` es media celda: `84 / 2 = 42`. Con
eso, la **base** del dibujo cae en la posición del nodo y el árbol se planta en
el suelo en vez de flotar.

No lleva colisión. Es una decisión, no un olvido: desde la lección 4 la casilla
activa es **la que pisas**, y si los árboles empujaran no podrías ponerte encima
para talarlos. A cambio, el Y Sort de la lección 4 se luce: pasa por delante y
por detrás de un árbol y mira quién tapa a quién.

## El script del recurso

Añade un script a `Prop`, guárdalo como `scripts/harvestable.gd`:

**`scripts/harvestable.gd`**

```gdscript
class_name Harvestable
extends Node2D

## Anything in the field you can work on: trees and ore that take several hits,
## loose wood and stones you just pick up, and bushes you strip of herbs.
##
## The five of them behave the same way - take a hit, maybe hand something over,
## maybe turn into something else - so one script and one table covers them all.
## A kind's number is also its frame in props.png.

## Emitted when a hit hands something over.
signal gathered(resource: StringName, amount: int)
## Emitted when there is nothing left and the node is about to go away.
signal emptied

const TREE := 0
const WOOD := 1
const ORE := 2
const STONE := 3
const BUSH := 4
const PICKED_BUSH := 5

## What a kind turns into when it has nothing left to turn into.
const GONE := -1

## Everything the five differ in. `hits` is how many times you have to work it,
## `gives`/`amount` what the last hit hands over, `becomes` what it leaves
## behind, and `after` how long that takes to happen on its own.
const KINDS := {
	TREE: {"hits": 3, "gives": &"", "amount": 0, "becomes": WOOD, "after": 0.0},
	WOOD: {"hits": 1, "gives": &"wood", "amount": 2, "becomes": GONE, "after": 0.0},
	ORE: {"hits": 4, "gives": &"", "amount": 0, "becomes": STONE, "after": 0.0},
	STONE: {"hits": 1, "gives": &"stone", "amount": 2, "becomes": GONE, "after": 0.0},
	BUSH: {"hits": 1, "gives": &"herb", "amount": 1, "becomes": PICKED_BUSH, "after": 0.0},
	PICKED_BUSH: {"hits": 0, "gives": &"", "amount": 0, "becomes": BUSH, "after": 25.0},
}

## Which of the five this one is. Set it before adding the node to the tree.
@export var kind := TREE

@onready var _sprite: Sprite2D = $Sprite2D

var _hits_left := 0
var _shake: Tween


func _ready() -> void:
	_take_shape()


## Works this prop once. False if there is nothing left to do here.
func hit() -> bool:
	if _hits_left <= 0:
		return false

	_hits_left -= 1
	_nudge()
	if _hits_left > 0:
		return true

	var recipe: Dictionary = KINDS[kind]
	if recipe["amount"] > 0:
		gathered.emit(recipe["gives"], recipe["amount"])
	_become(recipe["becomes"])
	return true


func _take_shape() -> void:
	_sprite.frame = kind
	_hits_left = KINDS[kind]["hits"]


func _become(next: int) -> void:
	if next == GONE:
		emptied.emit()
		queue_free()
		return

	kind = next
	_take_shape()

	# A stripped bush is the one kind that turns back into another one on its
	# own, without anybody hitting it.
	var wait: float = KINDS[kind]["after"]
	if wait > 0.0:
		await get_tree().create_timer(wait).timeout
		_become(KINDS[kind]["becomes"])


func _nudge() -> void:
	# A shove sideways and back, so a hit that does not finish the job still
	# reads as a hit. Killing the previous one keeps fast taps from fighting
	# over the same property and leaving the sprite off-centre.
	if _shake:
		_shake.kill()
	_sprite.position.x = 0.0
	_shake = create_tween()
	_shake.tween_property(_sprite, "position:x", 2.0, 0.05)
	_shake.tween_property(_sprite, "position:x", 0.0, 0.10)
```

Es el script más largo del curso. Vamos por partes.

**`class_name Harvestable`** le da nombre global al tipo, igual que `Grid` en la
lección 2. Sin él, `main.gd` no podría escribir `Harvestable.TREE` para decir qué
variante quiere.

**La variante es el fotograma.** `TREE := 0` no es un número inventado: es la
posición del árbol en `props.png`. Por eso `_take_shape()` puede hacer
`_sprite.frame = kind` y ya está. Dos cosas que iban a ser iguales de todas
formas, y así no hay que mantener una tabla que las traduzca.

**`GONE := -1`** es el hueco de la tabla: «no se convierte en nada». Un -1 vale
porque ningún fotograma puede ser negativo.

**`@export var kind`** aparece en el *Inspector*, pero sobre todo es una variable
normal que `main.gd` puede poner **antes** de meter el nodo en el árbol. Ese
orden importa: `@onready var _sprite` no existe hasta que el nodo entra, así que
si `kind` se aplicara en el momento de asignarlo, petaría. Se aplica en `_ready`,
cuando ya hay sprite.

**`hit()` devuelve un bool** que ahora mismo nadie mira. Está porque el que llama
tiene derecho a saber si pasó algo — el día que quieras un sonido de «aquí no hay
nada» ya lo tienes.

**Las dos señales dicen cosas distintas.** `gathered` es «toma esto», y el `if
recipe["amount"] > 0` evita que un árbol, que no da nada al caer, mande una señal
vacía. `emptied` es «bórrame de tu lista», y solo la manda el que desaparece de
verdad: un arbusto pelado sigue ahí, así que no la manda.

**`_become` se llama a sí mismo.** Cuando el arbusto pelado nace, mira su propio
`after`, ve 25 segundos, espera y vuelve a llamarse con `BUSH`. En esa segunda
vuelta `after` es 0 y para. La recursión no es un truco: es que «convertirse en»
y «convertirse en, pero más tarde» son la misma operación.

**`await get_tree().create_timer(...)`** es la forma corta de esperar sin crear un
nodo `Timer`. La función se queda parada en esa línea y continúa después; el
resto del juego sigue corriendo.

**El zarandeo.** Un árbol de tres golpes sin respuesta visual parece roto: pulsas
y no pasa nada dos veces. `_nudge()` lo empuja dos píxeles y lo devuelve. El
`_shake.kill()` es necesario porque si machacas la tecla, dos tweens sobre la
misma propiedad se pelean y el sprite se queda torcido.

## La tecla nueva

**Proyecto → Ajustes del proyecto → Mapa de entrada**. Escribe `gather`, pulsa
**Añadir**, y asígnale `E` y `F`.

En `player.gd`, una señal más debajo de la que ya hay:

```gdscript
signal gather_requested
```

Y el `_unhandled_input` pasa a mirar las dos acciones:

```gdscript
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("plant"):
		plant_requested.emit()
	elif event.is_action_pressed("gather"):
		gather_requested.emit()
```

Mismo reparto que en la lección 4: el jugador detecta teclas y avisa, sin saber
qué hay en el campo.

## Los contadores

**Escena → Nueva escena** → `CanvasLayer` → renómbralo **`HUD`** → guarda como
`scenes/hud.tscn`.

Un `CanvasLayer` es lo mismo que usaste en el diálogo de salir: dibuja **por
encima del mundo y sin cámara**. Un contador pegado a la esquina no debe moverse
cuando andas, y esto es lo que lo consigue.

Dentro monta este árbol:

```
HUD                (CanvasLayer)
└── Panel          (PanelContainer)
    └── Box        (HBoxContainer)
        ├── Wood   (HBoxContainer)
        │   ├── Icon   (TextureRect)  assets/ui/icon_wood.png
        │   └── Count  (Label)        "0"
        ├── Stone  (HBoxContainer)   ... icon_stone.png
        └── Herb   (HBoxContainer)   ... icon_herb.png
```

En `Panel`, pon las cuatro *Offsets* a `4` con el ancla arriba a la izquierda.
Un `Control` **no puede** hacerse más pequeño que su tamaño mínimo, y el mínimo
de un `PanelContainer` es lo que ocupa su contenido: por eso con tamaño cero
acaba midiendo exactamente lo que miden los tres contadores. No hay que ajustar
nada a mano cuando cambien.

En cada `Icon`, *Stretch Mode* `Keep Centered`, para que el icono se dibuje a su
tamaño real y no estirado. En cada `Count`, *Vertical Alignment* `Center`, o el
número queda pegado arriba y el icono no.

El fondo oscuro sale gratis: el `Theme` de la lección 7 ya define el estilo de
`PanelContainer`, y sobre hierba clara el texto blanco necesita ese panel para
leerse.

**`scripts/hud.gd`**

```gdscript
extends CanvasLayer

## The three resource counters across the top of the screen.

@onready var _counts := {
	&"wood": $Panel/Box/Wood/Count,
	&"stone": $Panel/Box/Stone/Count,
	&"herb": $Panel/Box/Herb/Count,
}


func show_amount(resource: StringName, amount: int) -> void:
	var label: Label = _counts[resource]
	label.text = str(amount)
	# Flash it back down from bright: a number ticking up in a corner is easy
	# to miss while you are looking at your feet.
	var tween := create_tween()
	tween.tween_property(label, "modulate", Color.WHITE, 0.3).from(Color(2.0, 1.8, 0.6))
```

**El diccionario de etiquetas** convierte el problema en una búsqueda. El HUD no
tiene un `if resource == "wood"`: le das el nombre del recurso y saca su `Label`.
Añadir un cuarto recurso mañana es una línea aquí y otra en la escena.

**`&"wood"`** es un `StringName`, no un `String`. El `&` le dice a Godot que lo
guarde una sola vez y compare por identidad en vez de letra a letra. Para
etiquetas que se usan como clave, es lo suyo — es lo mismo que hace Godot por
dentro con los nombres de nodo.

**El destello** parte de un color más brillante que el blanco y baja a blanco en
0,3 s. Sin él, el número cambia en una esquina mientras tú miras al centro de la
pantalla y no te enteras.

## Sembrar el campo

Ahora `main.gd`. Arriba, la escena nueva y dos constantes:

```gdscript
const PropScene := preload("res://scenes/prop.tscn")

## Roughly what fraction of the field each prop covers, as a percentage. They
## come out of one number rather than a roll each, so these add up: about a
## seventh of the field starts with something standing on it, which leaves
## enough clear grass between them to actually farm.
const SCATTER := {
	Harvestable.TREE: 4,
	Harvestable.ORE: 3,
	Harvestable.BUSH: 4,
	Harvestable.WOOD: 2,
	Harvestable.STONE: 2,
}

## Cells around the player's starting spot left clear, so the game does not
## begin with a tree drawn on top of you.
const CLEARING := 3
```

El HUD, el diccionario de recursos y la cuenta de lo que llevas:

```gdscript
@onready var _hud: CanvasLayer = $HUD

var _props := {}  # Vector2i -> Harvestable
var _carried := {&"wood": 0, &"stone": 0, &"herb": 0}
```

En `_ready`, la señal nueva y la siembra:

```gdscript
	_player.gather_requested.connect(_on_gather_requested)
	_build_props()
```

`_build_props()` va **después** de colocar al jugador, porque necesita saber
dónde está para dejarle sitio.

Y las funciones:

```gdscript
func _build_props() -> void:
	var start := _player_cell()
	for y in GRID_SIZE.y:
		for x in GRID_SIZE.x:
			var cell := Vector2i(x, y)
			if Vector2(cell - start).length() <= CLEARING:
				continue
			var kind := _prop_kind(cell)
			if kind != Harvestable.GONE:
				_add_prop(cell, kind)


## Which prop belongs on a cell, or GONE for bare grass.
func _prop_kind(cell: Vector2i) -> int:
	# Same trick as the flowers, with different multipliers so the props do not
	# land on exactly the cells that already grew a flower.
	var noise := absi((cell.x * 15485863) ^ (cell.y * 32452843)) % 100
	var edge := 0
	for kind in SCATTER:
		edge += SCATTER[kind]
		if noise < edge:
			return kind
	return Harvestable.GONE


func _add_prop(cell: Vector2i, kind: int) -> void:
	var prop := PropScene.instantiate()
	prop.kind = kind
	prop.position = Grid.cell_to_world(cell)
	prop.gathered.connect(_on_gathered)
	# Free the cell up again, so you can plant where the tree used to be.
	prop.emptied.connect(func() -> void: _props.erase(cell))
	_entities.add_child(prop)
	_props[cell] = prop
```

**El mismo hash que las flores**, con otros multiplicadores. Si usaras los
mismos, cada árbol caería exactamente encima de una flor. Y como es un hash y no
un `randi()`, el campo sale **igual cada partida**: eso es deliberado, así lo que
ves tú y lo que ves aquí coinciden.

**Un solo número para cinco cosas.** `noise` va de 0 a 99 y el bucle avanza un
borde acumulado: 0-3 árbol, 4-6 mena, 7-10 arbusto, y así. Por eso los
porcentajes de `SCATTER` **se suman** en vez de ser tiradas independientes, y por
eso una casilla nunca puede tener dos cosas. Lo que sobra del 100 es hierba.

**El claro inicial.** `Vector2(cell - start).length()` es la distancia real en
casillas, así que `CLEARING` recorta un círculo, no un cuadrado. Sin él la
partida puede empezar contigo dentro de un árbol.

**`prop.kind = kind` antes de `add_child`.** Es el orden del que hablábamos: se
prepara el nodo y luego entra en el árbol, que es cuando corre su `_ready`.

**La función anónima** de `emptied` captura `cell` en el momento de crearse, así
que cada recurso borra *su* casilla. Es la mitad importante del asunto: sin ese
`erase`, la casilla de un árbol talado se quedaría marcada como ocupada para
siempre y no podrías plantar ahí.

## Trabajar el campo

Dos funciones más:

```gdscript
func _on_gather_requested() -> void:
	var prop: Harvestable = _props.get(_player_cell())
	if prop:
		prop.hit()


func _on_gathered(resource: StringName, amount: int) -> void:
	_carried[resource] += amount
	_hud.show_amount(resource, _carried[resource])
```

**`_props.get(...)`** devuelve `null` si esa casilla no tiene nada, y `if prop`
lo trata como falso. Comparado con `if _props.has(cell): _props[cell].hit()`, es
una búsqueda en vez de dos.

**`main.gd` no sabe qué es un árbol.** Pide un golpe y espera. Los tres golpes,
el tronco que queda, el arbusto que rebrota — todo eso vive en el recurso. Lo
único que hace `main` es apuntar los números y avisar al HUD.

Y una comprobación más al plantar, para no sembrar dentro de un árbol:

```gdscript
	if not Grid.in_bounds(cell, GRID_SIZE) or _crops.has(cell) or _props.has(cell):
		return
```

## Compruébalo

Pulsa **F5**. El campo ya no es una alfombra verde: hay árboles, matas de
piedra, arbustos con bayas y leños tirados, y tú empiezas en un claro.

Ponte encima de un leño y pulsa `E`: desaparece y el contador de madera sube a 2
con un destello.

Ponte debajo de un árbol y pulsa `E` tres veces. Las dos primeras el árbol se
sacude; a la tercera se cae y **deja un leño en su sitio**. Pulsa una cuarta vez
y recoges el leño.

Una mena aguanta cuatro golpes y deja piedras. Un arbusto da una hierba al primer
golpe y se queda pelado — **espera 25 segundos sin moverte de ahí** y vuelve a
tener bayas. Es la única fuente de hierbas que hay, y por eso es la única que se
regenera.

Por último, tala un árbol, recoge el leño y pulsa `Espacio` en esa casilla:
ahora sí se puede plantar. Prueba a pulsar `Espacio` bajo un árbol *sin* talarlo
— no debe pasar nada.

## Ficheros al terminar

**`scenes/prop.tscn`**

```
[gd_scene load_steps=3 format=3]

[ext_resource type="Script" path="res://scripts/harvestable.gd" id="1_prop"]
[ext_resource type="Texture2D" path="res://assets/props.png" id="2_prop_tex"]

[node name="Prop" type="Node2D"]
script = ExtResource("1_prop")

[node name="Sprite2D" type="Sprite2D" parent="."]
texture = ExtResource("2_prop_tex")
hframes = 6
offset = Vector2(0, -42)
```

**`scenes/hud.tscn`**

```
[gd_scene load_steps=5 format=3]

[ext_resource type="Script" path="res://scripts/hud.gd" id="1_hud"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_wood.png" id="2_wood"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_stone.png" id="3_stone"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_herb.png" id="4_herb"]

[node name="HUD" type="CanvasLayer"]
script = ExtResource("1_hud")

[node name="Panel" type="PanelContainer" parent="."]
offset_left = 4.0
offset_top = 4.0
offset_right = 4.0
offset_bottom = 4.0

[node name="Box" type="HBoxContainer" parent="Panel"]
layout_mode = 2
theme_override_constants/separation = 10

[node name="Wood" type="HBoxContainer" parent="Panel/Box"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Wood"]
layout_mode = 2
texture = ExtResource("2_wood")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Wood"]
layout_mode = 2
text = "0"
vertical_alignment = 1

[node name="Stone" type="HBoxContainer" parent="Panel/Box"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Stone"]
layout_mode = 2
texture = ExtResource("3_stone")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Stone"]
layout_mode = 2
text = "0"
vertical_alignment = 1

[node name="Herb" type="HBoxContainer" parent="Panel/Box"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Herb"]
layout_mode = 2
texture = ExtResource("4_herb")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Herb"]
layout_mode = 2
text = "0"
vertical_alignment = 1
```

**`scenes/main.tscn`**

```
[gd_scene load_steps=6 format=3]

[ext_resource type="Script" path="res://scripts/main.gd" id="1_main"]
[ext_resource type="Script" path="res://scripts/highlight.gd" id="2_highlight"]
[ext_resource type="PackedScene" path="res://scenes/player.tscn" id="3_player"]
[ext_resource type="PackedScene" path="res://scenes/quit_dialog.tscn" id="4_quit"]
[ext_resource type="PackedScene" path="res://scenes/hud.tscn" id="5_hud"]

[node name="Main" type="Node2D"]
script = ExtResource("1_main")

[node name="Ground" type="Node2D" parent="."]

[node name="Highlight" type="Node2D" parent="."]
script = ExtResource("2_highlight")

[node name="Entities" type="Node2D" parent="."]
y_sort_enabled = true

[node name="Player" parent="Entities" instance=ExtResource("3_player")]

[node name="HUD" parent="." instance=ExtResource("5_hud")]

[node name="QuitDialog" parent="." instance=ExtResource("4_quit")]
```

**`scripts/player.gd`**

```gdscript
extends CharacterBody2D

signal plant_requested
signal gather_requested

## Pixels per second.
@export var speed := 120.0
## Walk cycle frames per second.
@export var walk_fps := 12.0

## Which row of the walk sheet each way of facing is drawn on. Three rows and four
## directions, because sideways is drawn once and mirrored — and only sideways: the
## front and back rows are not symmetrical, and flipping the hide slung over one
## shoulder would swap it every other step.
const SIDE := 0
const FRONT := 1
const BACK := 2

@onready var _sprite: Sprite2D = $Sprite2D

var _walk_time := 0.0
## Which walk row is showing.
var _row := FRONT


func _physics_process(delta: float) -> void:
	var input := Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down")
	).normalized()

	velocity = input * speed
	move_and_slide()

	# Sideways wins a diagonal. It has to win something, and sideways is the one
	# of the three that is mirrored rather than drawn.
	if not is_zero_approx(input.x):
		_row = SIDE
		_sprite.flip_h = input.x < 0.0
	elif not is_zero_approx(input.y):
		_row = FRONT if input.y > 0.0 else BACK
		_sprite.flip_h = false

	if input == Vector2.ZERO:
		_walk_time = 0.0
		_sprite.frame = _row * _sprite.hframes
	else:
		_walk_time += delta * walk_fps
		_sprite.frame = _row * _sprite.hframes + int(_walk_time) % _sprite.hframes


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("plant"):
		plant_requested.emit()
	elif event.is_action_pressed("gather"):
		gather_requested.emit()
```

**`scripts/main.gd`**

```gdscript
extends Node2D

## Builds the single stage and handles planting and gathering.

const CropScene := preload("res://scenes/crop.tscn")
const PropScene := preload("res://scenes/prop.tscn")
const GRASS := preload("res://assets/tile_grass.png")
const GRASS_FLOWERS := preload("res://assets/tile_grass_flowers.png")
const TILLED := preload("res://assets/tile_tilled.png")
const WATER := preload("res://assets/tile_water.png")
const FOREST := preload("res://assets/tile_forest.png")

## Roughly what fraction of the field grows flowers, as a percentage.
const FLOWER_CHANCE := 12

## Roughly what fraction of the field each prop covers, as a percentage. They
## come out of one number rather than a roll each, so these add up: about a
## seventh of the field starts with something standing on it, which leaves
## enough clear grass between them to actually farm.
const SCATTER := {
	Harvestable.TREE: 4,
	Harvestable.ORE: 3,
	Harvestable.BUSH: 4,
	Harvestable.WOOD: 2,
	Harvestable.STONE: 2,
}

## Cells around the player's starting spot left clear, so the game does not
## begin with a tree drawn on top of you.
const CLEARING := 3

## The farmable field.
const GRID_SIZE := Vector2i(40, 40)

## Rings of impassable ground drawn around the field. The world has no backdrop
## behind it, so the border is what the player sees past the edge - it only has
## to be wide enough to fill the view once the camera stops at its limits.
const BORDER := 8

## How much of that border is river before the forest closes in behind it.
const RIVER_WIDTH := 4

@onready var _ground: Node2D = $Ground
@onready var _entities: Node2D = $Entities
@onready var _player: CharacterBody2D = $Entities/Player
@onready var _highlight: Node2D = $Highlight
@onready var _hud: CanvasLayer = $HUD

var _tiles := {}  # Vector2i -> Sprite2D
var _crops := {}  # Vector2i -> Node2D
var _props := {}  # Vector2i -> Harvestable
var _carried := {&"wood": 0, &"stone": 0, &"herb": 0}


func _ready() -> void:
	_build_ground()
	_build_banks()
	_player.position = Grid.cell_to_world(GRID_SIZE / 2)
	_player.plant_requested.connect(_on_plant_requested)
	_player.gather_requested.connect(_on_gather_requested)
	_build_props()
	_limit_camera()


func _process(_delta: float) -> void:
	var cell := _player_cell()
	_highlight.visible = Grid.in_bounds(cell, GRID_SIZE)
	_highlight.position = Grid.cell_to_world(cell)


func _build_ground() -> void:
	for y in range(-BORDER, GRID_SIZE.y + BORDER):
		for x in range(-BORDER, GRID_SIZE.x + BORDER):
			var cell := Vector2i(x, y)
			var tile := Sprite2D.new()
			tile.texture = _ground_texture(cell)
			tile.position = Grid.cell_to_world(cell)
			_ground.add_child(tile)
			_tiles[cell] = tile


func _ground_texture(cell: Vector2i) -> Texture2D:
	var outside := _depth_outside_field(cell)
	if outside > 0:
		return WATER if outside <= RIVER_WIDTH else FOREST
	# Scatter flowers with a hash rather than a pattern, so they land
	# irregularly instead of in visible diagonal stripes.
	var noise := absi((cell.x * 73856093) ^ (cell.y * 19349663)) % 100
	return GRASS_FLOWERS if noise < FLOWER_CHANCE else GRASS


## How many rings beyond the field's edge a cell sits. Zero or less means
## inside, and how far inside, which is why callers test for `<= 0` rather
## than `== 0`.
func _depth_outside_field(cell: Vector2i) -> int:
	return maxi(
		maxi(-cell.x, cell.x - (GRID_SIZE.x - 1)),
		maxi(-cell.y, cell.y - (GRID_SIZE.y - 1)))


## Rect2 covering the walkable field, in world coordinates.
func _field_rect() -> Rect2:
	var half := Grid.TILE_SIZE * 0.5
	return Rect2(Grid.cell_to_world(Vector2i.ZERO) - half, Vector2(GRID_SIZE) * Grid.TILE_SIZE)


func _build_banks() -> void:
	# Four static walls around the field, rather than a body per border tile.
	var field := _field_rect()
	var thickness := BORDER * Grid.TILE_SIZE.x
	var banks := StaticBody2D.new()
	add_child(banks)
	for rect in [
		Rect2(field.position.x - thickness, field.position.y, thickness, field.size.y),
		Rect2(field.end.x, field.position.y, thickness, field.size.y),
		Rect2(field.position.x - thickness, field.position.y - thickness,
			field.size.x + thickness * 2.0, thickness),
		Rect2(field.position.x - thickness, field.end.y,
			field.size.x + thickness * 2.0, thickness),
	]:
		var shape := RectangleShape2D.new()
		shape.size = rect.size
		var collider := CollisionShape2D.new()
		collider.shape = shape
		collider.position = rect.get_center()
		banks.add_child(collider)


func _build_props() -> void:
	var start := _player_cell()
	for y in GRID_SIZE.y:
		for x in GRID_SIZE.x:
			var cell := Vector2i(x, y)
			if Vector2(cell - start).length() <= CLEARING:
				continue
			var kind := _prop_kind(cell)
			if kind != Harvestable.GONE:
				_add_prop(cell, kind)


## Which prop belongs on a cell, or GONE for bare grass.
func _prop_kind(cell: Vector2i) -> int:
	# Same trick as the flowers, with different multipliers so the props do not
	# land on exactly the cells that already grew a flower.
	var noise := absi((cell.x * 15485863) ^ (cell.y * 32452843)) % 100
	var edge := 0
	for kind in SCATTER:
		edge += SCATTER[kind]
		if noise < edge:
			return kind
	return Harvestable.GONE


func _add_prop(cell: Vector2i, kind: int) -> void:
	var prop := PropScene.instantiate()
	prop.kind = kind
	prop.position = Grid.cell_to_world(cell)
	prop.gathered.connect(_on_gathered)
	# Free the cell up again, so you can plant where the tree used to be.
	prop.emptied.connect(func() -> void: _props.erase(cell))
	_entities.add_child(prop)
	_props[cell] = prop


func _limit_camera() -> void:
	# Stop the camera at the border's outer edge so the void beyond is never
	# visible, which is what lets the border stay narrow.
	var camera: Camera2D = _player.get_node("Camera2D")
	var margin := BORDER * Grid.TILE_SIZE
	var field := _field_rect()
	camera.limit_left = int(field.position.x - margin.x)
	camera.limit_top = int(field.position.y - margin.y)
	camera.limit_right = int(field.end.x + margin.x)
	camera.limit_bottom = int(field.end.y + margin.y)


func _player_cell() -> Vector2i:
	return Grid.world_to_cell(_player.position)


func _on_plant_requested() -> void:
	var cell := _player_cell()
	if not Grid.in_bounds(cell, GRID_SIZE) or _crops.has(cell) or _props.has(cell):
		return

	_tiles[cell].texture = TILLED

	var crop := CropScene.instantiate()
	crop.position = Grid.cell_to_world(cell)
	_entities.add_child(crop)
	_crops[cell] = crop


func _on_gather_requested() -> void:
	var prop: Harvestable = _props.get(_player_cell())
	if prop:
		prop.hit()


func _on_gathered(resource: StringName, amount: int) -> void:
	_carried[resource] += amount
	_hud.show_amount(resource, _carried[resource])
```

## Y ahora qué

Ya tienes las dos mitades de un juego de recolección: un mundo que se agota y una
cuenta de lo que llevas. Lo que falta es la tercera, **gastarlo**. Con el
`Harvestable` y el HUD montados, cualquiera de estas es un rato de tarde:

- **Un coste al plantar.** Una hierba por semilla, y `_on_plant_requested`
  comprueba `_carried[&"herb"] > 0` antes de sembrar. De golpe los arbustos
  importan.
- **Construir.** Una valla que cuesta 5 de madera, puesta en la casilla que
  pisas. Es el camino inverso del de esta lección: en vez de quitar un nodo de
  `_props` y sumar al contador, restas del contador y añades el nodo.
- **Que el árbol deje tocón.** Un séptimo fotograma, `TREE` pasa a `becomes`
  tocón, y el tocón a `WOOD` en dos golpes más.
- **Guardar la partida.** `_carried` es un diccionario de números y `_props` un
  diccionario de casilla a variante. Los dos caben en un `ConfigFile` de veinte
  líneas.
