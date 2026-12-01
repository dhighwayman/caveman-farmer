# 20. Herramientas y el primer maestro

Al terminar esta lección el juego sabe qué es una herramienta: hay cinco
(hoguera, hacha, pico, caña y azada) en una tabla, una barra rápida abajo con un
hueco para cada una en las teclas `1` a `5`, el cavernícola anda con la
herramienta en las manos, el hacha cuesta la mitad de energía al talar y se
gasta con cada golpe, y la tecla del inventario (`craft`, I) abre una pantalla
con lo que llevas.

Y hay quien te enseña a hacerla. En este juego las herramientas no se fabrican
con una receta: las enseña a hacer alguien que sabe. La primera mañana después
de dormir en tu propia casa, un viejo viene andando a buscarte: Urko. Si le
hablas, te dibuja un hacha y lo que cuesta; si se lo das, el hacha es tuya.

## La tabla de las herramientas

Crea `scripts/toolkit.gd`. Tiene la misma forma que `Harvestable.KINDS`: las
cinco herramientas sólo se diferencian en lo que cuestan, cuántos usos aguantan
y qué trabajo abaratan, así que una tabla las cubre todas. Las columnas:

- `costs`: lo que sale de la bolsa al hacerla.
- `uses`: cuántos trabajos aguanta antes de romperse.
- `helps`: qué tipo de `Harvestable` abarata. `Harvestable.GONE` (−1) es «no
  coincide con nada», y por eso la caña y la azada no necesitan ningún caso
  especial: su descuento simplemente no se aplica nunca.
- `acts`: cómo se mueve él al usarla, una acción de `Player`. El hacha no sabe
  talar; sabe que un `TREE` cuesta la mitad y que se blande *así*, y cómo se ve
  eso es cosa de `Player`.
- `icon`: su dibujo para la barra, `assets/ui/icon_*.png`, importado a 22×20,
  el tamaño exacto del hueco, para no escalar nada.
- `sign`: su pictograma, para cuando alguien la dibuje en un bocadillo.

La hoguera es la rara, y enseña hasta dónde llegan las columnas: `uses: 1`,
porque su único trabajo es que la pongas en el suelo, y `acts: Player.PLANT`,
porque dejar una hoguera es el mismo gesto que meter una semilla. Eso llega en la
lección 25.

El número de cada herramienta es también su hueco en la barra: el hacha es la 1
y va en la tecla `2`. No hay tabla de correspondencias que mantener; una sexta
herramienta sería una fila aquí y una línea más en el Input Map.

`DISCOUNT` es la mitad. La energía es la única moneda de verdad del juego:
ahorrar la mitad es razón de sobra para llevar un hacha, y deja las manos
desnudas como una forma de trabajar que sigue sirviendo.

<!-- código: scripts/toolkit.gd -->
**`scripts/toolkit.gd`**

```gdscript
class_name Toolkit
extends RefCounted

## The five things you can make, what they cost and how they are drawn.
##
## Same shape as `Harvestable.KINDS`: the tools differ only in what they take out
## of the bag, how many jobs they survive and which job they make cheaper, so one
## table covers all five and there is nothing to keep in sync. A kind's number is
## also its place in the quick bar, which is what makes `1`-`5` work without a
## lookup table of its own - a fifth tool is a row here and one more line in the
## input map, and nothing else anywhere.

## No tool: an empty pair of hands.
const NONE := -1

const FIRE := 0
const AXE := 1
const PICK := 2
const ROD := 3
const HOE := 4

## What the right tool takes off the price of a job. Half, because energy is the
## only real currency in the game: halving it is reason enough to carry an axe,
## and still leaves bare hands as a way to work.
const DISCOUNT := 0.5

## Everything the five differ in. `costs` is what making one takes out of your
## bag, `uses` how many jobs it survives before it breaks, `helps` which
## harvestable it halves the energy of — `Harvestable.GONE` for the two that help
## with no harvestable at all — and `acts` how the caveman moves while using it.
##
## The hoguera is the odd one and says something about the shape: it survives one
## "job", because its job is being put down. Carrying it and pressing the gather
## key plants it in the ground and it is gone from your hands, which is the same
## trick the rod pulled - what is in your hands decides what that key means - and
## it is why lighting a fire needed no key of its own either.
##
## `acts` is the whole reason a tool is visible at all. The axe still does not know
## how to chop: it knows that a `TREE` costs half and that it is swung *like this*,
## and `Player` owns what that looks like. `Player.NONE` is the same "matches
## nothing" value `helps` uses, for the one tool with no job of its own yet.
##
## `sign` is its pictogram (`Bubble.GLYPHS`), for when somebody draws it.
##
## Nobody knows how to make any of them to begin with. Each is learnt from a
## person: a villager with a `teaches` column in `Folk.KINDS` shows him how, and
## after that it is made at their side (`main.gd`'s `_bench`). Which tools he
## knows is read off how far those lessons have got (`Village.taught`), so it is
## not kept twice.
const KINDS := {
	FIRE: {"name": "Hoguera", "costs": {&"wood": 3, &"herb": 1},
		"uses": 1, "helps": Harvestable.GONE, "acts": Player.PLANT,
		"icon": preload("res://assets/ui/icon_fire.png"),
		"sign": &"fire"},
	AXE: {"name": "Hacha", "costs": {&"wood": 1, &"stone": 2},
		"uses": 30, "helps": Harvestable.TREE, "acts": Player.CHOP,
		"icon": preload("res://assets/ui/icon_axe.png"),
		"sign": &"axe"},
	PICK: {"name": "Pico", "costs": {&"wood": 1, &"stone": 2},
		"uses": 30, "helps": Harvestable.ORE, "acts": Player.MINE,
		"icon": preload("res://assets/ui/icon_pick.png"),
		"sign": &"pick"},
	ROD: {"name": "Caña", "costs": {&"wood": 1, &"herb": 1},
		"uses": 25, "helps": Harvestable.GONE, "acts": Player.CAST,
		"icon": preload("res://assets/ui/icon_rod.png"),
		"sign": &"rod"},
	HOE: {"name": "Azada", "costs": {&"wood": 2, &"stone": 2},
		"uses": 40, "helps": Harvestable.GONE, "acts": Player.TILL,
		"icon": preload("res://assets/ui/icon_hoe.png"),
		"sign": &"hoe"},
}

## Draws a tool inside `box`, faded by `alpha`.
##
## These four used to be drawn here out of lines and triangles, on the grounds that
## a shape built from the table cannot fall out of step with it. What changed is
## that the tools stopped being icons: the caveman now holds them, drawn, in
## his walk (`player_walk.png`), and a line-drawn axe with a blade next to a sprite swinging a
## blunt stone mallet is exactly the falling out of step that reasoning was meant
## to prevent. So the picture comes from the same generated art as the sprite, and
## the table holds it in a column like everything else.
##
## Centred rather than stretched, because the icons are imported at the size the
## slot shows them: 22x20 after padding, the same in the quick bar and in the
## workshop. `alpha` is what lets an empty slot show a ghost of the tool it is
## waiting for.
static func draw_icon(canvas: CanvasItem, kind: int, box: Rect2,
		alpha := 1.0) -> void:
	var icon: Texture2D = KINDS[kind]["icon"]
	canvas.draw_texture(icon,
		(box.position + (box.size - icon.get_size()) * 0.5).round(),
		Color(1.0, 1.0, 1.0, alpha))
```
<!-- /código -->

## Herramientas en la bolsa

`Bag` guarda qué herramientas llevas y cuántos usos le quedan a cada una
(`tools`, tipo → usos) y cuál tienes en las manos (`held`). Como el resto de los
diccionarios del juego, `tools` sólo tiene lo que existe: una herramienta rota
se **borra**, no se deja a cero, y así `has()` es la única pregunta.

- `helping` contesta «¿la herramienta que tengo en las manos sirve para este
  trabajo?», y devuelve `Toolkit.NONE` para todo lo demás (manos vacías,
  herramienta equivocada, herramienta rota), de modo que quien pregunta sólo
  tiene una cosa que comprobar.
- `make` da una herramienta nueva, o renueva la que ya tenías: dos hachas con
  desgastes distintos no es una elección que merezca la pena. Si tienes las manos
  vacías, va directa a ellas.
- `wear` gasta un uso y la tira cuando no queda nada.

<!-- código: scripts/bag.gd -->
**`scripts/bag.gd`** (cambios)

```gdscript
var carried := {&"wood": 0, &"stone": 0, &"herb": 0, &"fish": 0}
## Toolkit kind -> uses left, and which one is in your hands.
var tools := {}
var held := Toolkit.NONE


func take_out(resource: StringName, most: int) -> int:
	...


## The tool in your hands, if it is the one this job wants and has anything left
## in it. Anything else - empty hands, the wrong tool, a broken one - is
## `Toolkit.NONE`, so the caller has one thing to test.
func helping(prop_kind: int) -> int:
	if tools.get(held, 0) <= 0:
		return Toolkit.NONE
	return held if Toolkit.KINDS[held]["helps"] == prop_kind else Toolkit.NONE


## A new one, or one as good as new: making one you already carry renews it,
## because two axes of different wear in the same hands is not a choice worth
## having. Straight into empty hands.
func make(kind: int) -> void:
	tools[kind] = Toolkit.KINDS[kind]["uses"]
	if held == Toolkit.NONE:
		held = kind


## Uses a tool up by one job, and drops it when there is nothing left of it.
func wear(kind: int) -> void:
	tools[kind] -= 1
	if tools[kind] <= 0:
		tools.erase(kind)
		if held == kind:
			held = Toolkit.NONE
```
<!-- /código -->

## Andar con la herramienta en las manos

`assets/player_walk.png` son seis paseos apilados: con las manos vacías y luego
con cada herramienta en el orden de `Toolkit.KINDS`. En `scripts/player.gd`,
`holding` dice qué lleva, y `_walk_row` elige el bloque: `(holding + 1)` por
ocho filas, más la dirección. Es la misma cuenta que ya hacían las acciones, y
con `Toolkit.NONE` (−1) sale el bloque cero, el de las manos vacías.

<!-- código: scripts/player.gd -->
**`scripts/player.gd`** (cambios)

```gdscript
var tired := false

## What he has in his hands as he walks: a `Toolkit` kind, or `Toolkit.NONE`.
## Set from `main.gd`, which is the one that knows. The walk sheet is six walks
## stacked - bare hands, then each tool in `Toolkit.KINDS` order - so this plus
## one is which block of eight rows he walks in, the same arithmetic the actions
## already use, and a sixth tool is eight more rows and nothing here.
var holding := -1


## Which row of the walk sheet: the block for what is in his hands, then the
## heading.
func _walk_row() -> int:
	return (holding + 1) * HEADINGS + _heading
```
<!-- /código -->

## El hueco y la fila

La barra se dibuja, no se importa, como el resto de la interfaz pequeña: un
`_draw` que recorre la tabla no puede desincronizarse de ella como lo haría un
dibujo hecho a mano.

Crea `scripts/tool_slot.gd`. Un `ToolSlot` es un hueco: arriba el número de la
tecla, en medio la caja con el dibujo y abajo una barrita de desgaste, del mismo
estilo que la de energía y por lo mismo: una barra se lee de reojo mientras
andas, un número hay que leerlo. Se vuelve roja por debajo de `WARN`, para
avisar antes de que se rompa. El hueco sabe siempre para qué es, tengas la
herramienta o no, y si no la tienes dibuja un fantasma (`GHOST`): la barra te
dice qué irá en el `3` antes de que tengas un pico que poner ahí. Con `in_bar`
a falso es sólo el dibujo, sin tecla ni barrita.

<!-- código: scripts/tool_slot.gd -->
**`scripts/tool_slot.gd`**

```gdscript
class_name ToolSlot
extends Control

## One thing you can reach for, drawn: the key that reaches for it, its picture,
## and a strip underneath saying how much of it you have.
##
## The slot always knows what it is for, whether or not you own any, and draws a
## ghost of it when you do not — so the quick bar tells you what `3` will hold
## before you have a pick to put there.

## Emitted when the slot is clicked with something in it.
signal picked(kind: int)

const FRAME := Color(0.42, 0.35, 0.25)
const FRAME_HELD := Color(1.00, 0.87, 0.55)
const BACK := Color(0.09, 0.08, 0.06, 0.88)
const BACK_HELD := Color(0.24, 0.20, 0.14, 0.92)
const KEY := Color(0.95, 0.92, 0.84, 0.45)
const WEAR_BACK := Color(0.16, 0.13, 0.10)
const WEAR_FULL := Color(0.44, 0.76, 0.36)
const WEAR_LOW := Color(0.82, 0.28, 0.24)

## How faint the picture of a tool you have not made yet is.
const GHOST := 0.22

## Below this fraction of its life a tool's bar turns red, so it warns you before
## it breaks rather than after.
const WARN := 0.35

## The slot read from the top down: the key number, the box the thing sits in, and
## the band underneath that says how much of it you have.
const WIDTH := 28.0
const KEY_HEIGHT := 10.0
const BOX_HEIGHT := 26.0
const FOOT_HEIGHT := 10.0
const BAR_HEIGHT := 3.0
const PADDING := 3.0

## What this slot is for. Set it before adding the node to the tree.
var kind := Toolkit.NONE

## Whether this is a place in the quick bar — which is what puts a key number
## over it and a wear bar under it — or just the picture beside a recipe.
var in_bar := true

## How many jobs the tool has left.
var _uses := 0
var _held := false


func _ready() -> void:
	var height := BOX_HEIGHT
	if in_bar:
		height += KEY_HEIGHT + FOOT_HEIGHT + 1.0
	custom_minimum_size = Vector2(WIDTH, height)


## `uses` is how many jobs the tool has left, zero for one you have not made.
func show_tool(uses: int, held: bool) -> void:
	_uses = uses
	_held = held
	queue_redraw()


## The key this slot answers to: its number in the table, counted from one.
func key() -> int:
	return kind + 1


func _gui_input(event: InputEvent) -> void:
	if _uses > 0 and event is InputEventMouseButton \
			and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		picked.emit(kind)
		accept_event()


func _draw() -> void:
	var top := 0.0
	if in_bar:
		top = KEY_HEIGHT
		var font := get_theme_default_font()
		var font_size := get_theme_default_font_size()
		draw_string(font, Vector2(0.0, font.get_ascent(font_size)),
			str(key()), HORIZONTAL_ALIGNMENT_CENTER, WIDTH, font_size,
			FRAME_HELD if _held else KEY)

	var box := Rect2(0.0, top, WIDTH, BOX_HEIGHT)
	draw_rect(box, BACK_HELD if _held else BACK)
	draw_rect(box, FRAME_HELD if _held else FRAME, false, 1.0)
	var faint := 1.0 if _uses > 0 or not in_bar else GHOST
	Toolkit.draw_icon(self, kind, box.grow(-PADDING), faint)

	if not in_bar or _uses <= 0:
		return

	# The wear bar, the same shape as the energy bar and for the same reason:
	# a number would make you read, where a bar you take in while walking.
	var most: int = Toolkit.KINDS[kind]["uses"]
	var left := float(_uses) / most
	var bar := Rect2(1.0, box.end.y + 1.0, WIDTH - 2.0, BAR_HEIGHT)
	draw_rect(bar, WEAR_BACK)
	draw_rect(Rect2(bar.position, Vector2(floorf(bar.size.x * left), bar.size.y)),
		WEAR_LOW if left <= WARN else WEAR_FULL)
```
<!-- /código -->

Crea `scripts/tool_row.gd`. Una `ToolRow` es una fila de huecos construida en el
orden de la tabla, así que la posición de cada hueco **es** su tecla. Se usa en
dos sitios sin cambiar una línea: la barra rápida y el inventario. Son dos
colocaciones de la misma fila, y por eso lo que coges mientras trabajas y lo que
miras en el inventario no pueden enseñar cosas distintas.

<!-- código: scripts/tool_row.gd -->
**`scripts/tool_row.gd`**

```gdscript
class_name ToolRow
extends HBoxContainer

## A row of slots, built in table order so a slot's position *is* its key.
##
## Used twice without a line changed: the five tools of the quick bar, and the
## tool half of the workshop's bag. Two placements of one row rather than two
## widgets, so what you reach for while working and what you look at while
## crafting can never show different things.

signal tool_picked(kind: int)

var _slots := {}  # kind -> ToolSlot


func _ready() -> void:
	for kind in Toolkit.KINDS:
		var slot := ToolSlot.new()
		slot.kind = kind
		slot.picked.connect(tool_picked.emit)
		add_child(slot)
		_slots[kind] = slot


## `tools` is kind -> uses left, holding only what you actually have; `held` is
## the one in your hands.
func show_tools(tools: Dictionary, held: int) -> void:
	for kind in _slots:
		_slots[kind].show_tool(tools.get(kind, 0), kind == held)
```
<!-- /código -->

## La barra rápida en el HUD

Abre `scenes/hud.tscn`. Dentro de `Hotbar/Rows`, debajo de la fila de la bolsa
(`Bag`), añade un `HBoxContainer` llamado **`Bar`** con separación `10`, y
dentro otro `HBoxContainer` llamado **`Slots`** con separación `4` y el script
`scripts/tool_row.gd`. Está dentro de otra caja porque en la lección 24 la
misma barra tendrá al lado las semillas.

<!-- código: scenes/hud.tscn -->
**`scenes/hud.tscn`**

```ini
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

[node name="Energy" type="Control" parent="Panel/Box"]
custom_minimum_size = Vector2(0, 30)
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

[node name="Bag" type="HBoxContainer" parent="Hotbar/Rows"]
layout_mode = 2
theme_override_constants/separation = 12
alignment = 1

[node name="Wood" type="HBoxContainer" parent="Hotbar/Rows/Bag"]
layout_mode = 2
theme_override_constants/separation = 2

[node name="Icon" type="TextureRect" parent="Hotbar/Rows/Bag/Wood"]
layout_mode = 2
texture = ExtResource("2_wood")
stretch_mode = 3

[node name="Count" type="Label" parent="Hotbar/Rows/Bag/Wood"]
layout_mode = 2
text = "0/10"
vertical_alignment = 1

[node name="Stone" type="HBoxContainer" parent="Hotbar/Rows/Bag"]
layout_mode = 2
theme_override_constants/separation = 2

[node name="Icon" type="TextureRect" parent="Hotbar/Rows/Bag/Stone"]
layout_mode = 2
texture = ExtResource("3_stone")
stretch_mode = 3

[node name="Count" type="Label" parent="Hotbar/Rows/Bag/Stone"]
layout_mode = 2
text = "0/10"
vertical_alignment = 1

[node name="Herb" type="HBoxContainer" parent="Hotbar/Rows/Bag"]
layout_mode = 2
theme_override_constants/separation = 2

[node name="Icon" type="TextureRect" parent="Hotbar/Rows/Bag/Herb"]
layout_mode = 2
texture = ExtResource("4_herb")
stretch_mode = 3

[node name="Count" type="Label" parent="Hotbar/Rows/Bag/Herb"]
layout_mode = 2
text = "0/10"
vertical_alignment = 1

[node name="Fish" type="HBoxContainer" parent="Hotbar/Rows/Bag"]
layout_mode = 2
theme_override_constants/separation = 2

[node name="Icon" type="TextureRect" parent="Hotbar/Rows/Bag/Fish"]
layout_mode = 2
texture = ExtResource("8_fish")
stretch_mode = 3

[node name="Count" type="Label" parent="Hotbar/Rows/Bag/Fish"]
layout_mode = 2
text = "0/10"
vertical_alignment = 1

[node name="Bar" type="HBoxContainer" parent="Hotbar/Rows"]
layout_mode = 2
theme_override_constants/separation = 10

[node name="Slots" type="HBoxContainer" parent="Hotbar/Rows/Bar"]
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
<!-- /código -->

En `scripts/hud.gd`, el HUD reenvía la señal de la fila (`tool_picked`) para que
`main.gd` se entere de un clic en un hueco sin saber los nombres de los nodos
del HUD, y `show_tools` le pasa a la fila lo que hay.

<!-- código: scripts/hud.gd -->
**`scripts/hud.gd`** (cambios)

```gdscript
extends CanvasLayer

## Everything drawn over the world: what you have, what you carry, what you have
## left in you, where the day is, and what is in your hands.
##
## Two counts of each material, because there are two answers now. The counters
## in the corner are everything you have - the bag and the stores together, which
## is what a price is paid out of - and the bag in the quick bar is what is on his
## back, out of how much he can carry, which is what decides whether he can pick
## up one more.

## Forwarded from the quick bar, so `main.gd` hears about a slot being clicked
## without having to know the HUD's node names.
signal tool_picked(kind: int)

const BLINK := 0.45


@onready var _moment: Label = $Clock/Box/Text/Moment
@onready var _hotbar: ToolRow = $Hotbar/Rows/Bar/Slots


var _short_tween: Tween


func _ready() -> void:
	_hotbar.tool_picked.connect(tool_picked.emit)


func show_day(day: int) -> void:
	...


func show_tools(tools: Dictionary, held: int) -> void:
	_hotbar.show_tools(tools, held)
```
<!-- /código -->

## El inventario

Una pantalla para quién eres, qué llevas y cuánto te costará lo siguiente de la
casa. Es una sola, y no una hoja de personaje y otra de inventario, porque las
dos contestan a lo mismo: qué tengo. Fabricar no está aquí: las herramientas las
hace quien sabe hacerlas.

Como el diálogo de salir, es una `CanvasLayer` autónoma con `open()` y
`close()` que **pausa el árbol** mientras está abierta (leer una lista no es
algo para hacer mientras pasa el día), y por eso tiene que cerrarse ella misma:
un nodo en pausa no recibe teclas, así que `main.gd` puede abrirla pero no
oiría la tecla que la cierra. Por eso su `process_mode` es *Always*. Al cerrar
devuelve el foco a quien lo tenía, y consume la tecla `Esc` para que no siga
hasta el diálogo de salir.

Crea `scripts/craft_menu.gd`. `show_state` lo rellena todo de una vez, porque
todo sale del mismo sitio y no tiene sentido dejar que las mitades se separen.
`_shelter_text` dice cuánto cuesta la siguiente fase de la casa y cuánto te
falta: una casa cuyo precio hay que adivinar es una casa que nadie construye.

<!-- código: scripts/craft_menu.gd -->
**`scripts/craft_menu.gd`**

```gdscript
extends CanvasLayer

## The inventory: who you are, what you carry, and what the house will cost you
## next.
##
## One screen rather than two, because a character sheet and an inventory answer
## the same question — what have I got. Making things is not here: tools are made
## by the people who know how, on their own bench (`Bench`). It stops the world
## while it is open, like the quit dialog, and for the same reason: reading a
## list is not something to do while the day turns.

signal tool_picked(kind: int)

const COST_TONE := Color(1.0, 1.0, 1.0, 0.65)

@onready var _counts := {
	&"wood": $Center/Panel/Box/Columns/Bag/Counters/Wood/Count,
	&"stone": $Center/Panel/Box/Columns/Bag/Counters/Stone/Count,
	&"herb": $Center/Panel/Box/Columns/Bag/Counters/Herb/Count,
	&"fish": $Center/Panel/Box/Columns/Bag/Counters/Fish/Count,
}
@onready var _shelter: Label = $Center/Panel/Box/Columns/Bench/Shelter
@onready var _tools: ToolRow = $Center/Panel/Box/Columns/Bag/Tools
@onready var _bag: VBoxContainer = $Center/Panel/Box/Columns/Bag
@onready var _day: Label = $Center/Panel/Box/Columns/Who/Day
@onready var _energy: Control = $Center/Panel/Box/Columns/Who/Energy
@onready var _close: Button = $Center/Panel/Box/Footer/Close

var _was_focused: Control = null


func _ready() -> void:
	visible = false
	_close.pressed.connect(close)
	_tools.tool_picked.connect(tool_picked.emit)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if not (event.is_action_pressed("craft") or event.is_action_pressed("ui_cancel")):
		return
	close()
	# Consumed, or the same Escape would go on to open the quit dialog.
	get_viewport().set_input_as_handled()


func open() -> void:
	_was_focused = get_viewport().gui_get_focus_owner()
	visible = true
	get_tree().paused = true
	_close.grab_focus()


func close() -> void:
	visible = false
	get_tree().paused = false
	if _was_focused:
		_was_focused.grab_focus()


## Everything on the screen at once, because everything on it comes from the same
## place and there is no point letting the halves drift apart.
func show_state(carried: Dictionary, tools: Dictionary, held: int,
		energy: int, most: int, day: int, house: House) -> void:
	for resource in _counts:
		_counts[resource].text = str(carried[resource])
	_tools.show_tools(tools, held)
	_day.text = "Día %d" % day
	_energy.show_level(energy, most)
	_shelter.text = _shelter_text(house, carried)


## What building the shelter would cost you next. The workshop is where you come
## to ask what you can afford, and a house you have to guess the price of is a
## house nobody builds.
static func _shelter_text(house: House, carried: Dictionary) -> String:
	var stage := House.FLOOR if not house else house.next_stage()
	if stage == House.DONE:
		return "Terminado. Duerme dentro."
	return "%s: %s" % [House.STAGES[stage]["name"],
		_price(House.STAGES[stage]["costs"], carried)]


## A price, and what of it you are short: "1 madera + 2 piedra (falta 1
## piedra)". The greyed button says no; this says how far off you are.
static func _price(costs: Dictionary, carried: Dictionary) -> String:
	var missing := Bag.missing(carried, costs)
	if missing.is_empty():
		return Bag.bill(costs)
	return "%s (%s)" % [Bag.bill(costs), Bag.lacking(missing).to_lower()]
```
<!-- /código -->

Ahora la escena, `scenes/craft_menu.tscn`. Es larga pero sencilla; puedes
crearla a mano o pegar el bloque:

- Raíz `CanvasLayer` **`CraftMenu`**, con **Layer** `9`, **Process → Mode**
  `Always` y el script.
- `Dim`: un `ColorRect` a pantalla completa, negro al 60%.
- `Center` (`CenterContainer` a pantalla completa) → `Panel`
  (`PanelContainer`) → `Box` (`VBoxContainer`, separación 8) con:
  - `Title`, una `Label` «Inventario».
  - `Columns`, un `HBoxContainer` con tres columnas (`VBoxContainer`):
    - `Who`: «Cavernícola», un retrato (`TextureRect` con un `AtlasTexture` de
      `player_walk.png`, región `0, 96, 46, 48`: el primer fotograma mirando al
      sur), el día y una barra de energía (un `Control` con
      `scripts/energy_bar.gd`, mínimo 104×30).
    - `Bag`: «Mochila», `Counters` con una fila por material (icono, `Count`,
      nombre), «Herramientas» y `Tools`, un `HBoxContainer` con
      `scripts/tool_row.gd`.
    - `Bench`: «Refugio» y `Shelter`, la `Label` con el precio.
  - `Footer`: una pista de las teclas y el botón `Close`, «Cerrar».

<!-- código: scenes/craft_menu.tscn -->
**`scenes/craft_menu.tscn`**

```ini
[gd_scene load_steps=10 format=3]

[ext_resource type="Script" path="res://scripts/craft_menu.gd" id="1_craft"]
[ext_resource type="Script" path="res://scripts/tool_row.gd" id="2_row"]
[ext_resource type="Script" path="res://scripts/energy_bar.gd" id="3_energy"]
[ext_resource type="Texture2D" path="res://assets/player_walk.png" id="4_player"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_wood.png" id="5_wood"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_stone.png" id="6_stone"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_herb.png" id="7_herb"]
[ext_resource type="Texture2D" path="res://assets/ui/icon_fish.png" id="8_fish"]

[sub_resource type="AtlasTexture" id="AtlasTexture_portrait"]
atlas = ExtResource("4_player")
region = Rect2(0, 96, 46, 48)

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
custom_minimum_size = Vector2(46, 48)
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

[node name="Counters" type="VBoxContainer" parent="Center/Panel/Box/Columns/Bag"]
layout_mode = 2
theme_override_constants/separation = 3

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

[node name="ToolsHeading" type="Label" parent="Center/Panel/Box/Columns/Bag"]
layout_mode = 2
text = "Herramientas"

[node name="Tools" type="HBoxContainer" parent="Center/Panel/Box/Columns/Bag"]
layout_mode = 2
theme_override_constants/separation = 4
script = ExtResource("2_row")

[node name="Bench" type="VBoxContainer" parent="Center/Panel/Box/Columns"]
layout_mode = 2
theme_override_constants/separation = 4

[node name="ShelterHeading" type="Label" parent="Center/Panel/Box/Columns/Bench"]
layout_mode = 2
text = "Refugio"

[node name="Shelter" type="Label" parent="Center/Panel/Box/Columns/Bench"]
layout_mode = 2
text = "Sin empezar"

[node name="Footer" type="HBoxContainer" parent="Center/Panel/Box"]
layout_mode = 2
theme_override_constants/separation = 10

[node name="Hint" type="Label" parent="Center/Panel/Box/Footer"]
layout_mode = 2
size_flags_horizontal = 3
text = "1-5 coge una herramienta, 6-9 una semilla. Para sembrar hace falta la azada."
vertical_alignment = 1

[node name="Close" type="Button" parent="Center/Panel/Box/Footer"]
custom_minimum_size = Vector2(56, 0)
layout_mode = 2
text = "Cerrar"
```
<!-- /código -->

En `scenes/main.tscn`, instancia `craft_menu.tscn` como hijo de `Main`, después
del `HUD`.

<!-- código: scenes/main.tscn -->
**`scenes/main.tscn`**

```ini
[gd_scene format=3 uid="uid://cunr3b5g8jare"]

[ext_resource type="Script" uid="uid://hexjxobnbboy" path="res://scripts/main.gd" id="1_main"]
[ext_resource type="PackedScene" path="res://scenes/player.tscn" id="3_player"]
[ext_resource type="PackedScene" path="res://scenes/hud.tscn" id="5_hud"]
[ext_resource type="Script" uid="uid://bg6t0pes637td" path="res://scripts/clock.gd" id="6_clock"]
[ext_resource type="PackedScene" path="res://scenes/craft_menu.tscn" id="7_craft"]
[ext_resource type="Script" path="res://scripts/ground.gd" id="9_ground"]
[ext_resource type="PackedScene" path="res://scenes/thought.tscn" id="10_thought"]
[ext_resource type="Script" path="res://scripts/sound.gd" id="13_sound"]

[node name="Main" type="Node2D" unique_id=2028791780]
script = ExtResource("1_main")

[node name="Sound" type="Node" parent="."]
script = ExtResource("13_sound")

[node name="Clock" type="CanvasModulate" parent="." unique_id=1399128379]
script = ExtResource("6_clock")

[node name="Ground" type="Node2D" parent="." unique_id=530614623]
script = ExtResource("9_ground")

[node name="Walls" type="StaticBody2D" parent="."]

[node name="Entities" type="Node2D" parent="." unique_id=1318997843]
y_sort_enabled = true

[node name="Player" parent="Entities" unique_id=1660768600 instance=ExtResource("3_player")]

[node name="HUD" parent="." unique_id=918535596 instance=ExtResource("5_hud")]

[node name="CraftMenu" parent="." unique_id=2044189491 instance=ExtResource("7_craft")]

[node name="Thought" parent="." instance=ExtResource("10_thought")]
```
<!-- /código -->

## El primer maestro, en la tabla

`scripts/folk.gd` gana a Urko (`ELDER`, número 20, para no quitarle el dibujo
`villager_20.png` a nadie de los que esperan) y dos columnas nuevas que sólo
tienen los maestros:

- `teaches`: la herramienta que sabe hacer y tú no. Es la columna que convierte
  a un aldeano en algo más que paisaje.
- `comes`: cuándo sale a buscarte. `&"cama"` es la mañana siguiente a tu
  primera noche en tu cama.

Su `home` es la puerta del solar de la carpintería en la aldea
(`World.VILLAGE[&"carpintería"]` más `DOORSTEP`). De momento ahí no hay nada:
vive a la intemperie, y su carpintería llega en la lección siguiente.

Y las fases de una lección, en orden, para que «ya me ha enseñado» sea
`>= TAUGHT`: `COMING` (viene hacia ti), `ASKING` (te ha dicho lo que quiere) y
`TAUGHT`. Que no haya fase es «todavía no»: no ha venido.

`asking` es lo que dibuja la primera vez que le hablas: la herramienta, y luego
los materiales, una flecha y la herramienta. La cuenta sale de la fila de la
herramienta en `Toolkit.KINDS`, así que los dibujos y el precio no pueden
discrepar.

El fichero cambia lo bastante para ir entero; sustitúyelo.

<!-- código: scripts/folk.gd -->
**`scripts/folk.gd`**

```gdscript
class_name Folk
extends RefCounted

## The people who live here, one row each.
##
## The tenth table, and it follows the same rule as the other nine: a person is
## a row, not a branch. A villager's *number* is also its sheet - villager 7 is
## `assets/villager_07.png` - which is the same correspondence a tool's number
## has with its place in the quick bar, so there is nothing to keep in sync
## between this table and a directory listing.
##
## There are six rows, every one of them a teacher, and that is on purpose:
## the sheets are commissioned one at a time, from PixelLab at the player's own
## 48-pixel canvas so that a grown villager stands as tall as he does, and a
## villager joins the table when the art for that villager exists. Eighteen more
## are written out below, waiting, because the one column that had to be
## *measured* is already right in them.
##
## `home` is that column. A cell picked off the map by eye is a cell that turns
## out to be in the river, or inside a tree, or on top of a neighbour: each of
## the cells below was searched outwards from where the person was wanted until
## `World` agreed it was somewhere a person can stand, nothing is growing on it,
## and no one else is already there. They are written down rather than searched
## for at load because the answer cannot change while the world's numbers do not
## - which is the same bargain `World.FORDS` makes.
##
## `roam` is how far from home they will wander, and it is a column because it
## is genuinely different per person rather than a constant somebody would have
## to remember to special-case: a child does not leave the village, a hunter
## covers ground.
##
## `focus` is what they are for, and it is the one column nothing reads yet
## beyond the colour of the band they wear. The roles come later; this is where
## they will hang, and it is already what decided who lives where.
##
## Waiting on their art, with the cells already measured. Ten of them live
## within half a minute's walk of where you wake up and ten are out where their
## trade is - the quarry, the deep forest, the marsh - which is the split to
## keep as they come back: a village you can see all of at once is a village
## with nothing behind it.
##
##	2: {"name": "Cira", "home": Vector2i(199, 139), "focus": &"hierbas", "roam": 6},
##	3: {"name": "Dorn", "home": Vector2i(72, 84), "focus": &"madera", "roam": 4},
##	4: {"name": "Enna", "home": Vector2i(104, 164), "focus": &"campo", "roam": 5},
##	5: {"name": "Fesk", "home": Vector2i(98, 170), "focus": &"", "roam": 3},
##	6: {"name": "Gala", "home": Vector2i(101, 167), "focus": &"fuego", "roam": 2},
##	7: {"name": "Hurn", "home": Vector2i(112, 132), "focus": &"caza", "roam": 8},
##	8: {"name": "Ika", "home": Vector2i(96, 166), "focus": &"cuero", "roam": 4},
##	9: {"name": "Juno", "home": Vector2i(60, 72), "focus": &"madera", "roam": 5},
##	10: {"name": "Kesh", "home": Vector2i(103, 172), "focus": &"", "roam": 3},
##	11: {"name": "Lira", "home": Vector2i(175, 75), "focus": &"piedra", "roam": 5},
##	12: {"name": "Mok", "home": Vector2i(94, 170), "focus": &"cuero", "roam": 2},
##	13: {"name": "Nara", "home": Vector2i(106, 169), "focus": &"campo", "roam": 5},
##	14: {"name": "Odro", "home": Vector2i(99, 163), "focus": &"fuego", "roam": 3},
##	15: {"name": "Pila", "home": Vector2i(212, 159), "focus": &"hierbas", "roam": 6},
##	16: {"name": "Quel", "home": Vector2i(120, 150), "focus": &"caza", "roam": 8},
##	17: {"name": "Rhea", "home": Vector2i(93, 165), "focus": &"hierbas", "roam": 3},
##	18: {"name": "Suna", "home": Vector2i(100, 174), "focus": &"", "roam": 3},
##	19: {"name": "Turok", "home": Vector2i(207, 149), "focus": &"pesca", "roam": 4},
##
## `says` is what they tell you when you go up to them and press the action
## key: a row of pictograms (`Bubble.GLYPHS`), because nobody has words yet -
## what they are about, more or less.
##
## `teaches` is the one column that makes a villager more than scenery: a tool
## from `Toolkit.KINDS` that this person knows how to make and you do not. Such a
## person is not about until they come to you (`Village.lessons`, which is
## also where you can read when), and when you talk to them they draw what the
## tool is made of. Talk to them again with that in your bag and you hand it
## over; they make the tool in front of you, and after that you know how.
##
## `comes` says when a teacher sets off to find you: `&"cama"`, the morning
## after your first night in your own bed.
const KINDS := {
	FISHER: {"name": "Ameka", "home": World.VILLAGE[&"pesquero"] + DOORSTEP,
		"focus": &"pesca", "roam": 4, "says": [&"rod"]},
	ELDER: {"name": "Urko", "home": World.VILLAGE[&"carpintería"] + DOORSTEP,
		"focus": &"herramientas", "roam": 3, "says": [&"wood", &"arrow", &"axe"],
		"teaches": Toolkit.AXE, "comes": &"cama"},
}

## Where somebody who builds lives before their building is up: on the doorstep
## of its plot, three cells in front of its middle.
const DOORSTEP := Vector2i(0, 3)

## The fisherwoman, who lives by the pond.
const FISHER := 0

## The old man who lives at the edge of the clearing. Twenty, past the numbers
## kept for those waiting on their art, so his sheet (`villager_20.png`) takes
## nobody's.
const ELDER := 20

## How far a lesson has got, per teacher. Nothing at all is "not yet": they have
## not come. `COMING` is on the way to you, `ASKING` has told you what they want,
## `TAUGHT` is done. Ordered, so "has taught" is `>= TAUGHT`.
const COMING := 0
const ASKING := 1
const TAUGHT := 2


## What a teacher draws when you first talk to them: the tool, and then what it
## is made of making it. The bill is the tool's own row, so the pictures and the
## price cannot disagree.
static func asking(kind: int) -> Array:
	var tool: StringName = Toolkit.KINDS[kind]["sign"]
	return [[tool], Speech.signs(Toolkit.KINDS[kind]["costs"]) + [&"arrow", tool]]


## The sheet a villager is drawn from. Built from the number rather than stored,
## for the same reason a crop's kind is its row in `crop.png`: a column
## holding a path that is always the number with a prefix on it is a column that
## can disagree with the number.
static func sheet_of(who: int) -> Texture2D:
	return load("res://assets/villager_%02d.png" % who)
```
<!-- /código -->

Su rutina, `data/rutinas/urko.txt`. No se usa hasta que ha venido a verte:

<!-- código: data/rutinas/urko.txt -->
**`data/rutinas/urko.txt`**

```text
# La rutina de Urko, el viejo que vive al borde del claro y enseña a hacer
# hachas. No aparece hasta que ha venido a verte (ver scripts/folk.gd).
#
#     Momento:   lugar   qué-hace
#
# Mira data/rutinas/ameka.txt para lo que significa cada cosa.

Amanecer:   casa       pasear
Mediodía:   hoguera    pasear
Atardecer:  hoguera    quieto
Noche:      casa       quieto
```
<!-- /código -->

## La aldea, con maestros

`scripts/village.gd` también va entero; sustitúyelo. Lo nuevo:

- `lessons` es lo lejos que ha llegado cada maestro (de `COMING` en adelante), y
  `state` lo lee, con −1 para quien no ha empezado. Qué herramientas sabe hacer
  él se calcula de ahí (`taught`), así que no se guarda dos veces.
- `stream` no trae a un maestro que todavía no ha venido a verte, y `send` no
  manda a su rutina a uno que está viniendo.
- `_spot_of`: un maestro que espera a que le hables (`ASKING`) espera junto a tu
  puerta (`door` más `BESIDE_DOOR`), sea la hora que sea. Los demás, donde diga
  su rutina.
- `send_for` empieza la lección: se pone en camino. `due` dice cuándo puede
  aparecer, para que los maestros no lleguen pisándose los talones.
- `tend` se llama en cada fotograma fuera de casa. A un maestro que viene y no
  está cargado lo trae (`_fetch`): aparece justo fuera de la pantalla
  (`COME_FROM`), por el lado de su casa, y anda deprisa (`HURRY_PACE`) hacia tu
  puerta, para que lo veas llegar en vez de aparecer. Si ya está, y te has ido
  lejos, te sigue hasta quedarse a tu lado (`COME_CLOSE`). Entonces espera a que
  le hables: ha venido a decirte algo, y te lo dice cuando preguntas. Nunca
  mientras estás construyendo.
- `send_home` lo manda de vuelta a su rutina cuando ha terminado contigo.
- `_free_near` busca la casilla libre más cercana en anillos crecientes, con
  `open`, que le da `main.gd`: cualquiera puede estar ocupando el sitio que
  pensabas darle.

<!-- código: scripts/village.gd -->
**`scripts/village.gd`**

```gdscript
class_name Village
extends Node

## Where everybody is: the villagers streamed in round you, the teachers on
## their way to you, and whoever is at home in the room you are in.
##
## `main.gd` owns it and is the only one that calls it, and it never spends or
## builds anything: what a person *does* to the game - taking your materials,
## founding a building - is still decided there, in `_talk`. This keeps the
## other half, which is people being somewhere. It used to be three hundred
## lines of `main.gd`, every one of them about where to put a `Villager`.
##
## It knows nothing about the world it does not ask for: whether a person may
## stand somewhere (`room_for`, which leaves out his cell), whether a cell is
## open at all (`open`), where his door is (`door`) and where a foot landing
## leaves a print (`footprint`) are all handed in.

const VillagerScene := preload("res://scenes/villager.tscn")

## How close you have to be to somebody to talk to them with the action key, in
## pixels from feet to feet: arm's reach and a bit, a little more than a prop's,
## because a person is not something you stand on.
const TALK := 64.0
## How close somebody coming to see you gets before they stop and wait for you
## to speak, in pixels.
const COME_CLOSE := 72.0
## How far from you a teacher first appears on the way to you, in cells: just
## past the edge of the screen, so you see them walk in rather than appear.
const COME_FROM := 16
## How briskly they come. Faster than anybody's stroll, because they are coming
## to see you and you are standing there waiting.
const HURRY_PACE := 36.0
const HURRY_FPS := 11.0
## How far a visitor waits to the side of your door, in cells.
const BESIDE_DOOR := Vector2i(3, 0)

## Teacher (`Folk` number) -> how far their lesson has got (`Folk.COMING` to
## `HOUSED`). Only those whose lesson has begun; saved. Which tools he knows from
## people is read off this (`taught`), so it is not kept twice.
var lessons := {}
## When a teacher who is on their way may turn up, in real milliseconds: not on
## the heels of the one before. Not saved: a loaded game sends for them at once.
var due := {}
## Folk number -> Villager, only the ones near you now.
##
## Keyed on the person and not on the cell, unlike everything else streamed,
## because a villager is the one thing in the live square that moves.
var folk := {}

var entities: Node2D
var player: Player
var clock: Clock
var tracks: Tracks
var room_for: Callable
var open: Callable
var footprint: Callable
## The cell in front of his own door.
var door := Vector2i.ZERO


## How far somebody's lesson has got, or -1 if it has not begun.
func state(who: int) -> int:
	return lessons.get(who, -1)


## The people whose homes are in the live square, and nobody else.
##
## The one streamer that does not sweep the square looking for what belongs in
## it: the table says where every person in the world lives, so "who is near?"
## is one comparison per person rather than two and a half thousand cell
## lookups. They are let go the way the props are, and they come back where
## their routine has them rather than where they had wandered to - a pop nobody
## sees, because the live square reaches well past the edge of the screen.
func stream(live: Rect2i) -> void:
	for who: int in folk.keys():
		if not live.has_point(Grid.world_to_cell(folk[who].position)):
			tracks.forget(folk[who])
			folk[who].queue_free()
			folk.erase(who)
	# Where they are is where their routine has them for this part of the day,
	# not where they live: somebody who spends the afternoon at the hearth is
	# met at the hearth, already there, however long ago the afternoon began.
	var phase: int = clock.moment()[1]
	for who: int in Folk.KINDS:
		# A teacher is nowhere until they have come to you.
		if Folk.KINDS[who].has("teaches") and state(who) < Folk.ASKING:
			continue
		var spot: Array = _spot_of(who, phase)
		if folk.has(who) or not live.has_point(spot[0]):
			continue
		var person := _spawn(who, Grid.cell_to_world(spot[0]), room_for)
		person.anchor = spot[0]
		person.reach = spot[1]
		folk[who] = person


## A new part of the day: everybody in sight sets off for where their routine
## says they spend it. The ones out of sight are not moved at all - they are
## simply met at the new place when they next come into view.
func send(phase: int) -> void:
	for who: int in folk:
		if state(who) == Folk.COMING:
			continue
		var spot: Array = _spot_of(who, phase)
		folk[who].go(spot[0], spot[1])


## Sends somebody home to their routine, wherever they are.
func send_home(who: int) -> void:
	var person: Villager = folk.get(who)
	if person:
		var spot: Array = Routine.at(who, clock.moment()[1])
		person.go(spot[0], spot[1])


## Where somebody is for a part of the day: their routine's place, except for a
## teacher waiting on you, who waits by your door whatever the time.
func _spot_of(who: int, phase: int) -> Array:
	if state(who) == Folk.ASKING:
		return [_free_near(door + BESIDE_DOOR), 0]
	return Routine.at(who, phase)


## Every frame you are outdoors: whoever is coming to see you keeps coming,
## wherever you have got to, until they are beside you. Then they wait for you to
## speak to them: they came to say something, and they say it when you ask. A
## teacher sent for is fetched once their time is due, and never while you are
## busy building.
func tend(busy: bool) -> void:
	var here := Grid.world_to_cell(player.position)
	for who: int in lessons:
		if lessons[who] != Folk.COMING:
			continue
		if not folk.has(who):
			if not busy and Time.get_ticks_msec() >= due.get(who, 0):
				_fetch(who, here)
			continue
		var person: Villager = folk[who]
		if person.settled() and person.position.distance_to(player.position) > COME_CLOSE:
			var side := 1 if person.position.x >= player.position.x else -1
			person.go(_free_near(here + Vector2i(side, 0)), 0)


## A teacher walks in from just off the screen, from the side their home is on,
## to wait beside your door.
func _fetch(who: int, here: Vector2i) -> void:
	var wait := _free_near(door + BESIDE_DOOR)
	var home: Vector2i = Folk.KINDS[who]["home"]
	var side := 1 if home.x >= wait.x else -1
	var from := _free_near(here + Vector2i(side * COME_FROM, 0))
	var person := _spawn(who, Grid.cell_to_world(from), room_for)
	person.pace = HURRY_PACE
	person.walk_fps = HURRY_FPS
	folk[who] = person
	person.go(wait, 0)


## Starts somebody's lesson: they are on their way. `after` is how long they
## take to set off, in real milliseconds.
func send_for(who: int, after := 0) -> void:
	lessons[who] = Folk.COMING
	due[who] = Time.get_ticks_msec() + after


## The tools somebody has shown him how to make, as a set.
func taught() -> Dictionary:
	var out := {}
	for who: int in lessons:
		if lessons[who] >= Folk.TAUGHT:
			out[Folk.KINDS[who]["teaches"]] = true
	return out


## Whoever is within talking distance and more or less in front of him, nearest
## first, or nobody. Indoors that is nobody yet: nobody lives in his hut but him.
func ahead(indoors: bool) -> Villager:
	var facing := player.facing()
	var best: Villager = null
	var nearest := INF
	var people: Array = [] if indoors else folk.values()
	for person: Villager in people:
		var off := person.position - player.position
		if off.length() > TALK:
			continue
		if off.length() > Grid.TILE_SIZE.x and off.normalized().dot(facing) < Player.AHEAD:
			continue
		if off.length() < nearest:
			nearest = off.length()
			best = person
	return best


## A person, standing at `at` among the entities, in front of whom he still is.
## `can_stand` is handed in rather than answered by them: whether a cell can be
## stood in depends on the planks you laid and the trees you felled.
func _spawn(who: int, at: Vector2, can_stand: Callable, walks := true) -> Villager:
	var person: Villager = VillagerScene.instantiate()
	person.who = who
	person.home = Folk.KINDS[who]["home"]
	person.position = at
	person.can_stand = can_stand
	if walks:
		person.stepped.connect(footprint.bind(person))
	entities.add_child(person)
	entities.move_child(player, -1)
	return person


## The nearest cell to `cell` a person could stand in, looking outwards.
func _free_near(cell: Vector2i) -> Vector2i:
	for ring in 6:
		for dy in range(-ring, ring + 1):
			for dx in range(-ring, ring + 1):
				var at := cell + Vector2i(dx, dy)
				if maxi(absi(dx), absi(dy)) == ring and open.call(at):
					return at
	return cell
```
<!-- /código -->

## main.gd: coger y soltar

Ahora `main.gd`, por partes. Recuerda que en un bloque de cambios lo que ya
existe se sustituye entero y lo nuevo va junto a lo que tiene encima.

`_craft` es el inventario. En `_ready` la aldea recibe `open` (una casilla
donde se puede estar y que no tapa ningún edificio) y `door` (la casilla delante
de tu puerta), se conectan las dos señales `tool_picked` (la de la barra y la del
inventario) a `_hold`, y se enseña la barra. En `_unhandled_input`, `craft` abre
el inventario y las teclas `slot_1` a `slot_5` cogen la herramienta de su
número: `"slot_%d" % (kind + 1)`, sin tabla.

<!-- código: scripts/main.gd _craft _ready _unhandled_input -->
**`scripts/main.gd`** (cambios)

```gdscript
@onready var _clock: Clock = $Clock
@onready var _craft: CanvasLayer = $CraftMenu


func _ready() -> void:
	_player.position = Grid.cell_to_world(World.START)
	_player.gather_requested.connect(_on_gather_requested)
	# He knows when a foot lands; this knows what it lands on.
	_player.stepped.connect(_on_stepped)
	_hud.use_sound(_sound)
	_thought.use_sound(_sound)
	_limit_camera()
	# Footprints go on the ground, over the grass and under whatever stands on it.
	_tracks = Tracks.new()
	_ground.add_child(_tracks)
	# The flowers stand among everything else, sorted by their base; the ground
	# decides which there are, and puts them here.
	var flowers := Node2D.new()
	flowers.name = "Flowers"
	flowers.y_sort_enabled = true
	_entities.add_child(flowers)
	_ground.flowers = flowers
	_stand_in_front()
	# The hearth is there before anything else, saved game or not: it is part of
	# the place, not something you made. So is the plot the house goes on, staked
	# out and waiting: a house with nothing built is that.
	_place_fire(World.HEARTH)
	_found_house(World.PLOT)
	# Told what it may not work out for itself, and kept as a child so it goes
	# with the scene.
	_village.entities = _entities
	_village.player = _player
	_village.clock = _clock
	_village.tracks = _tracks
	_village.room_for = _room_for_folk
	_village.open = func(cell: Vector2i) -> bool: return _walkable(cell) and not _blocked(cell)
	_village.footprint = _footprint
	_village.door = Grid.world_to_cell(_house.position + House.OUTSIDE)
	add_child(_village)
	_streamer.entities = _entities
	_streamer.player = _player
	_streamer.clock = _clock
	_streamer.walls = _walls
	_streamer.kind_at = _prop_kind
	_streamer.taken = func(cell: Vector2i) -> bool:
		return _fires.has(cell) or _covered(cell)
	_streamer.untouched = func(cell: Vector2i) -> bool:
		return not (_worked.has(cell) or _fires.has(cell) or _covered(cell))
	_streamer.fires = func() -> Array: return _fires.values()
	_streamer.wire = _wire_prop
	add_child(_streamer)
	# Under the entities, so he is drawn over the floor.
	_rooms = Interior.build_all()
	for kind: int in _rooms:
		add_child(_rooms[kind])
		move_child(_rooms[kind], _entities.get_index())
	_clock.phase_changed.connect(_hud.show_phase)
	# Every two minutes, and at dawn after a night slept through, which is often
	# enough for something that takes a day.
	_clock.phase_changed.connect(func(_phase: int) -> void: _regrow())
	_clock.phase_changed.connect(_village.send)
	# Bees are out in the day only. Theirs is a flag rather than a question,
	# because there are as many of them as there are flowers with bees in view.
	_clock.phase_changed.connect(func(phase: int) -> void:
		Bees.out = not Clock.PHASES[phase]["night"])
	_clock.day_changed.connect(_on_day_changed)
	_clock.announce()
	_hud.tool_picked.connect(_hold)
	_craft.tool_picked.connect(_hold)
	_show_tools()
	_wake()


## Opening the workshop and reaching for a tool live here rather than in the
## player, because what you own is here. Note that closing the workshop does
## *not*: it pauses the tree, and a paused node gets no input, so the screen has
## to let itself out.
func _unhandled_input(event: InputEvent) -> void:
	# Building is a walk the game takes for you, and nothing starts until it is
	# over - not even the workshop, which would pause him halfway round.
	if _building:
		return
	if event.is_action_pressed("craft"):
		_refresh_craft()
		_craft.open()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("build"):
		if not _indoors:
			_on_build_requested()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("rest"):
		if not _indoors or _room.kind == House.HOME:
			_on_rest_requested()
		get_viewport().set_input_as_handled()
		return
	# A slot and a key per tool: a kind's number is its key.
	for kind in Toolkit.KINDS:
		if event.is_action_pressed("slot_%d" % (kind + 1)):
			_hold(kind)
			get_viewport().set_input_as_handled()
			return
```
<!-- /código -->

`_hold` pone la herramienta en las manos, o la suelta si ya estaba; un hueco sin
herramienta no hace nada. `_wear` gasta un uso. Las dos pasan por
`_show_tools`, que es por donde pasa **todo** cambio de lo que llevas en las
manos (coger, soltar, gastar, y más adelante cargar partida), y por eso es el
único sitio que le dice al jugador con qué andar. `_refresh_craft` rellena el
inventario.

<!-- código: scripts/main.gd _hold _wear _show_tools _refresh_craft -->
**`scripts/main.gd`** (cambios)

```gdscript
## Puts a tool in your hands, or back down if it was already there. Reaching for
## a slot you have made nothing for does nothing at all.
func _hold(kind: int) -> void:
	if not _bag.tools.has(kind):
		return
	_bag.held = Toolkit.NONE if _bag.held == kind else kind
	_show_tools()
	_refresh_craft()


## Uses a tool up by one job, and drops it out of the bag when there is nothing
## left of it.
func _wear(kind: int) -> void:
	_bag.wear(kind)
	_show_tools()


func _show_tools() -> void:
	_hud.show_tools(_bag.tools, _bag.held)
	# Every change of what is in your hands comes through here - picking a tool
	# up, putting it down, wearing it out, loading a game - so this is the one
	# place he needs telling what to walk with.
	_player.holding = _bag.held


func _refresh_craft() -> void:
	_craft.show_state(_bag.stock(), _bag.tools, _bag.held, _energy, MAX_ENERGY, _day,
		_house)


func _on_day_changed(day: int) -> void:
	...
```
<!-- /código -->

## El descuento y el desgaste

En `_on_gather_requested`, el precio sale de lo que tienes en las manos.
`helping` dice si la herramienta sirve para esto; si sirve, la energía se
reduce a la mitad (nunca por debajo de 1) y la acción pasa a ser la de la
herramienta, de modo que con el hacha en la mano se le ve talar con el hacha.
Descuento y animación se eligen en el mismo `if` porque contestan a la misma
pregunta.

La herramienta se gasta en el momento de pagar el golpe y no cuando llega: es el
mismo instante en que se gasta la energía, y así una sola negativa cubre las dos
cosas.

`_target` cambia por una razón más sutil. Con la azada, la hoguera o la caña en
las manos, la tecla habla del suelo que pisas (labrar, plantar la hoguera,
lanzar), así que sólo se busca alrededor lo que no podrías pisar
(`Harvestable.reachable`): un arbusto a tu lado no debe ganarle al surco que
querías cavar.

<!-- código: scripts/main.gd _target _on_gather_requested -->
**`scripts/main.gd`** (cambios)

```gdscript
## The cell the action key acts on.
##
## Underfoot first: you are standing on it, so there is nothing to be ambiguous
## about. Failing that, the nearest workable prop round you that you are more or
## less facing - not only the one square ahead. It used to be exactly that
## square, which meant standing *on* a pebble to pick it up and squarely in front
## of a tree to fell it, and a step that left you half a cell off was a key that
## did nothing. Now it is within `REACH` pixels of your feet and not behind you
## (`Player.AHEAD`), nearest first, with what is in front of you counting as nearer.
##
## One thing is kept from the old rule. With a hoe, a fire or a rod in your hands,
## the key means something about the ground you are on, so only what you could
## not stand in (`Harvestable.reachable`) is reached for from beside it: a bush at
## your elbow must not win over the furrow you meant to dig.
func _target(cell: Vector2i) -> Vector2i:
	var here: Harvestable = _streamer.props.get(cell)
	if here and here.workable():
		return cell
	var facing := _player.facing()
	var loose := _bag.held not in [Toolkit.HOE, Toolkit.FIRE, Toolkit.ROD]
	var best := cell
	var nearest := INF
	for step: Vector2i in World.RING:
		var prop: Harvestable = _streamer.props.get(cell + step)
		if not prop or not prop.workable():
			continue
		if not loose and not Harvestable.reachable(prop.kind):
			continue
		var off := Grid.cell_to_world(cell + step) - _player.position
		var ahead := off.normalized().dot(facing)
		if off.length() > REACH or ahead < Player.AHEAD:
			continue
		var score := off.length() * (1.5 - ahead * 0.5)
		if score < nearest:
			nearest = score
			best = cell + step
	return best


func _on_gather_requested() -> void:
	if _indoors:
		_act_indoors()
		return
	# Somebody in front of you: the key is for them. Before anything on the
	# ground, because you would not pick a pebble up while somebody is talking
	# to you.
	var person := _village.ahead(false)
	if person:
		_talk(person)
		return
	var cell := _player_cell()
	var at := _target(cell)
	var prop: Harvestable = _streamer.props.get(at)
	# Asked before paying: a stripped bush must not cost anything to poke at.
	if not prop or not prop.workable():
		return

	# Something beside you rather than under you: turn to it, so the blow lands
	# where he is looking.
	if at != cell:
		_player.face(Grid.cell_to_world(at) - _player.position)
	var recipe: Dictionary = Harvestable.KINDS[prop.kind]
	# A bag full of what this gives: he reaches for it and cannot. Before the
	# energy, which a refusal must not cost.
	if _full(recipe["gives"]):
		return
	# Too worn out to swing at anything. Picking things up, planting and fishing
	# still work, which is what stops being tired from being a dead end.
	if recipe["action"] == Player.SWING and _tired():
		_hud.deny_energy()
		return
	# Priced with whatever is in your hands, and the tool wears the moment the
	# swing is paid for rather than when it lands - the same instant the energy
	# goes, so one refusal covers both. The right tool also changes how he goes
	# about it, so what you are holding is finally something you can see rather
	# than a number you have to remember.
	var helping := _bag.helping(prop.kind)
	var cost: int = recipe["energy"]
	var action: int = recipe["action"]
	if helping != Toolkit.NONE:
		cost = maxi(1, roundi(cost * Toolkit.DISCOUNT))
		action = Toolkit.KINDS[helping]["acts"]
	if not _has_energy(cost) or not _player.act(action):
		return
	_spend(cost)
	if helping != Toolkit.NONE:
		_wear(helping)

	# Wait for the hands to actually arrive. `act` refused a second action, so
	# exactly one `action_hit` is coming and this cannot be left waiting.
	await _player.action_hit

	# Look the prop up again rather than trusting the one from before the wait:
	# a tree that ran out of hits freed itself while the arms were in the air.
	var still: Harvestable = _streamer.props.get(at)
	if still:
		still.hit()
	# Whatever the swing was, the noise it makes is the gesture's rather than the
	# tool's - the axe and the bare fists both hit a tree, and they hit it
	# differently.
	_sound.play(ACTION_SOUNDS.get(action, &"golpe"))
```
<!-- /código -->

## Urko se pone en camino

Lo que lo hace salir es dormir bajo techo por primera vez. En
`_on_rest_requested`, si la noche es bajo techo, cualquier maestro cuya columna
`comes` sea `cama` y que todavía no haya empezado se manda a buscar
(`send_for`). Ha visto levantarse la casa, y viene por la mañana, cuando sales.

Y para que ande, `_process` llama a `tend` en cada fotograma fuera de casa,
pasándole `_building`: mientras levantas una fase, nadie viene a interrumpirte.

<!-- código: scripts/main.gd _on_rest_requested _process -->
**`scripts/main.gd`** (cambios)

```gdscript
func _process(_delta: float) -> void:
	if _crossing:
		return
	if _indoors:
		if _room.leaving(_player.position):
			_go_out()
			return
		_room.ask(_room.near_hearth(_player.position), RELIGHT)
		return
	if not _building:
		for building: House in _all:
			if building.at_door(_player.position):
				_go_in(building)
				return
	_village.tend(_building)
	var cell := _player_cell()
	_aim(cell)
	_see_through(cell)
	# A burning fire, the first time you come back to one, is where a night's
	# sleep gives you your strength back.
	var by_fire := false
	for fire: Campfire in _fires.values():
		by_fire = by_fire or fire.position.distance_to(_player.position) < FIRE_ASKS
	if not by_fire:
		_left_fire = true
	elif _left_fire:
		_thought.think(&"junto_al_fuego")
	for building: House in _all:
		# Not while building it: walking round it is walking behind it, and the
		# roof fading in and out on the way round is not something to watch.
		building.show_inside(building.covers(cell) and not _building)
		var wanted := building.needs()
		building.ask(not _building and building.near(_player.position))
		# The plot nobody has started on pulses while you carry something for it.
		building.beckon(building.next_stage() == 0 and building.given.is_empty()
			and not _building and _carries_any(wanted))

	# Turning on the spot changes what the key would act on, so it counts as
	# arriving somewhere new - and it has to, because a solid tree is a tree you
	# can only ever face. Pressed up against one, your cell never changes again.
	var look := _player.facing_step()
	if cell == _cell and look == _look:
		return
	_cell = cell
	_look = look
	var chunk := _chunk_of(cell)
	if chunk != _chunk:
		_chunk = chunk
		_stream()
	_notice(cell)


## Sleeps until dawn, beside a fire, because there is nowhere else to sleep.
##
## This is the one rule the night got: time no longer hands your energy back and
## neither does lying down on bare ground. A fire has to be burning next to you,
## it burns one of its nights for the trouble, and a roof over the two of you is
## what makes the difference between waking up whole and waking up most of the
## way there.
func _on_rest_requested() -> void:
	# The animation and the blink are both awaited, so guard against lying down
	# twice while they play.
	if _resting:
		return
	# Indoors needs no fire: it is the room with the roof over it, and the
	# whole of a night's sleep.
	var fire: Campfire = null if _indoors else _fire_near(_player_cell())
	if not fire and not _indoors:
		_hud.deny_energy()
		return
	if not _player.act(Player.REST):
		return
	_resting = true

	var indoors := _indoors or (_house.finished() and _house.inside(_player.position))

	# He sits down, settles, and falls asleep. Only then does the screen go: the
	# old cut came a third of a second after the key, which read as a teleport.
	await _player.action_hit
	await _hud.blink()

	_clock.skip_to_dawn()
	# The hearth burns through the night and is ash by morning.
	_rooms[House.HOME].lit = false
	# Never less than you lay down with. A rough night tops you up to what bare
	# ground allows; it does not take away what an early night had left you.
	_energy = maxi(_energy, MAX_ENERGY if indoors else int(MAX_ENERGY * ROUGH_SLEEP))
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	_resting = false
	if indoors:
		# The first night under his own roof. The old man has seen the house go
		# up, and comes round in the morning, when he steps out.
		for who: int in Folk.KINDS:
			if Folk.KINDS[who].get("comes", &"") == &"cama" \
					and not _village.lessons.has(who):
				_village.send_for(who)
```
<!-- /código -->

## Hablar con un maestro

`_talk` deja de ser una línea. Según la fase de la lección:

1. Si no es maestro, o ya te enseñó: dice su `says`, como hasta ahora.
2. Si viene (`COMING`): pasa a `ASKING`, se queda donde está y dibuja lo que
   quiere (`Folk.asking`).
3. Si no llevas lo que pide: te dibuja lo que te falta (`Speech.signs` de
   `shortfall`), y el HUD lo marca.
4. Si lo llevas: `_learn`.

<!-- código: scripts/main.gd _talk -->
**`scripts/main.gd`** (cambios)

```gdscript
## The action key on a person: they turn to you and say their piece, in
## pictures. A teacher says theirs: what they want, the first time; after that,
## either what you are still short of or - with it in your bag - nothing, because
## you hand it over and they get on with it.
func _talk(person: Villager) -> void:
	_player.face(person.position - _player.position)
	person.look_at_cell(_player_cell())
	var who := person.who
	var row: Dictionary = Folk.KINDS[who]
	var state := _village.state(who)
	if not row.has("teaches") or state >= Folk.TAUGHT:
		person.say([row["says"]])
		return
	var kind: int = row["teaches"]
	var costs: Dictionary = Toolkit.KINDS[kind]["costs"]
	if state == Folk.COMING:
		_village.lessons[who] = Folk.ASKING
		person.go(Grid.world_to_cell(person.position), 1)
		person.say(Folk.asking(kind))
		return
	if not _bag.can_pay(costs):
		var missing := _bag.shortfall(costs)
		_hud.deny_materials(missing)
		person.say([Speech.signs(missing)])
		return
	_learn(who, person, kind, costs)
```
<!-- /código -->

`_learn` es la lección, y **todo lo que importa pasa a la vez y al principio**:
pagas (`_pay`), tienes el hacha (`Bag.make`, directa a las
manos si están vacías) y la lección queda en `TAUGHT`. Sólo lo que se cuenta
espera: suena el golpe de hacerla, Urko dibuja el hacha y, cuando termina de
hablar, vuelve a su rutina (`send_home`). Así no hay un momento a medias: cuando
el juego sepa guardar partida (lección 30), una guardada mientras habla ya estará
enseñada.

Entre el `await` y `send_home` se comprueba `is_instance_valid(person)`: si te
alejas mientras habla, la aldea puede haberlo soltado.

<!-- código: scripts/main.gd _learn -->
**`scripts/main.gd`** (cambios)

```gdscript
func _talk(person: Villager) -> void:
	...


## The lesson itself: the materials change hands, he makes the tool in front of
## you, and it is yours - and so is knowing how. All of it at once, before a word
## is said, so a game saved while they talk is already taught.
func _learn(who: int, person: Villager, kind: int, costs: Dictionary) -> void:
	_pay(costs)
	_bag.make(kind)
	_village.lessons[who] = Folk.TAUGHT
	_refresh_craft()
	_sound.play(&"craftear")
	_show_tools()
	person.say([[Toolkit.KINDS[kind]["sign"]]])
	await person.finished_speaking
	if is_instance_valid(person):
		_village.send_home(who)
```
<!-- /código -->

Por último, construir gasta materiales, y el inventario enseña cuánto te queda:
`_on_build_requested` y `_raise` lo refrescan.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
## Puts up the next stage of whichever building you are at.
func _on_build_requested() -> void:
	# Whichever building you are at that still has something to put up: yours,
	# or Urko's once he has shown you where. Wherever its balloon is up.
	var site: House = null
	for building: House in _all:
		if not building.finished() and building.near(_player.position):
			site = building
			break

	# You have to be at it, close enough for it to be asking. A house you can
	# finish from across the field is a menu entry, not a place.
	if not site:
		_hud.deny_materials()
		return
	# Whatever it still wants that you have goes onto it first - the bag, then
	# the stores - so a stage can want more than a bag holds, and a full store
	# is a stage built in one go.
	var handed := false
	var wanted := site.needs()
	for resource: StringName in wanted:
		var amount := _bag.take_out(resource, wanted[resource])
		if amount > 0:
			site.give(resource, amount)
			_show_stock(resource)
			handed = true
	var missing := site.needs()
	if not missing.is_empty():
		if handed:
			_player.act(Player.PLANT)
			_sound.play(&"recoger")
			site.ask(true)
		else:
			_hud.deny_materials(missing)
		return
	# Everything is there: the work itself, if there is the strength for it.
	var stage: Dictionary = site.stages()[site.next_stage()]
	if not _has_energy(stage["energy"]):
		return
	_spend(stage["energy"])
	_sound.play(&"construir")
	site.ask(false)
	_refresh_craft()
	_raise(site)


## Builds the stage that has just been given everything it wanted, by walking round the house and
## working at each side of it: the stage rises a quarter at a time, with every
## blow, and goes up for good when he is back at the door. At the door and not
## where he started, because where he started may be where a wall now stands.
##
## Paid first and built after, like every other job here, so a stage can never
## be half-paid; saving in the middle of it saves it as built (`_save`), because
## the price is already out of your bag.
func _raise(site: House) -> void:
	_building = true
	_site = site
	var stage: Dictionary = site.stages()[site.next_stage()]
	var middle := site.position + House.PLAN.get_center()
	var works := House.ROUND.filter(func(spot: Array) -> bool: return spot[1]).size()
	var done := 0
	site.hold_open(true)
	for spot: Array in House.ROUND:
		var at: Vector2 = site.position + spot[0]
		_player.walk_to(at, BUILD_HURRY)
		await _player.arrived
		if not spot[1]:
			continue
		_player.face(middle - at)
		_player.act(stage["acts"])
		await _player.action_hit
		_sound.play(ACTION_SOUNDS.get(stage["acts"], &"golpe"))
		var chips := Puff.of(stage["chips"])
		chips.position = at.lerp(middle, 0.35)
		_entities.add_child(chips)
		done += 1
		site.rise(float(done) / works)
	site.hold_open(false)
	site.advance()
	_building = false
	_site = null
	_refresh_craft()
```
<!-- /código -->

## Pruébalo

Pulsa **F5**. Abajo, bajo la fila de la bolsa, hay cinco huecos numerados del 1
al 5, con el dibujo de cada herramienta en fantasma. Pulsa **I**: se abre el
inventario con el día, la energía, lo que llevas, los cinco huecos y el precio de
la siguiente fase de la casa; el mundo se para. **Esc** lo cierra sin abrir el
diálogo de salir.

Termina tu casa, entra y duerme (**R**). Al salir por la mañana, Urko aparece por
un lado de la pantalla y viene andando deprisa hasta tu puerta; si te alejas, te
sigue. Háblale (**E**): dibuja un hacha, y luego un tronco, dos piedras, una
flecha y el hacha. Sin eso en la bolsa, te dibuja lo que te falta y el HUD lo
marca. Recoge un tronco y dos piedras y háblale otra vez: los materiales bajan,
suena el golpe, el hueco `2` se ilumina con su barrita verde, él anda con el
hacha en las manos y Urko dibuja el hacha y se va.

Golpea un árbol: lo tala con el hacha, la energía baja la mitad que con los
puños, y la barrita se acorta con cada golpe. Pulsa **2** para soltarla y vuelve
a andar con las manos vacías. Si la gastas entera, desaparece: de momento no hay
dónde hacer otra. Eso es lo que trae la lección siguiente.
