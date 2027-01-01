# 89. El mercado

Lejos del pueblo, en la costa del sureste y al final del camino del sur, hay
otro poblado: un mercado. Son tres puestos alrededor de un fuego que nunca se
apaga, con un mercader en cada uno. Aquí no se paga con madera ni con piedra.
La moneda son **fósiles**: conchas de piedra que te dan de vez en cuando por
un encargo, por el oso o por el mamut, y que a veces salen de las rocas de las
cuevas.

Lo que venden son cosas raras de lejos. Cada una se compra una sola vez, vale
para siempre y cambia algo de ti:

| Cosa | Fósiles | Qué hace |
| --- | --- | --- |
| Odre de piel | 4 | Recuperas el aliento mucho antes |
| Amuleto de colmillo | 6 | El oso y el homoterio te ven desde la mitad de lejos |
| Piedra de fuego | 5 | Enciendes las hogueras apagadas sin gastar madera |
| Sandalias de piel | 5 | Andas y corres algo más deprisa |

## El sitio

El mercado es un punto del mundo, `World.MARKET`, con su propia plaza,
`MARKET_CLEAR` casillas a cada lado. `in_clearing` también la cuenta, así que
en ella no crece nada. Como pasa con la aldea, se queda llana (`tier_at`) y
cubierta de hierba (`_bareness`). Un camino nuevo de `ROADS` sale del camino
del sur y llega hasta ella.

<!-- código: scripts/world.gd -->
**`scripts/world.gd`** (cambios)

```gdscript
const KEPT := 8.0

## The market (`Market`): a fire in a clearing of its own by the south-east
## shore, at the end of the south path, a long walk from the village. Nothing
## grows within `MARKET_CLEAR` cells of it, the way nothing grows on a plot.
const MARKET := Vector2i(224, 230)
const MARKET_CLEAR := 8


## The paths: trodden earth from the village out to everywhere worth going, so
## the world has a way through it and a reason to go one way rather than another.
## Each is a line of cells, and a cell is on a path if it is within `ROAD_HALF` of
## one, the line itself pushed sideways by value noise along it (`ROAD_WANDER`,
## over `ROAD_BEND` cells), so a path bends round nothing in particular the way a
## path does, and keeps its width while it does (`_near_road`). Where they meet
## the river they meet it at a ford.
##
## A path is not a zone. It is drawn over whatever zone it crosses and asks
## nothing of it: walking along one does not change the music, the woods are
## still the woods. What it does change is what grows on it
## - nothing, no tree, no flower, no crop - and what the ground looks like:
## `ROAD`, trodden earth of its own, with its edges reaching ragged into the grass
## the way every frontier does (`ROADED`).
const ROADS := [
	# North, out of the east end of the square, over the western ford and into
	# the wood.
	[Vector2i(102, 178), Vector2i(104, 168), Vector2i(95, 155), Vector2i(91, 140),
		Vector2i(89, 128), Vector2i(89, 108), Vector2i(86, 98), Vector2i(78, 90),
		Vector2i(70, 82), Vector2i(60, 72)],
	# East, along the plain, over the eastern ford and up to the quarry.
	[Vector2i(104, 168), Vector2i(110, 160), Vector2i(122, 151), Vector2i(150, 146),
		Vector2i(178, 139), Vector2i(190, 130), Vector2i(191, 108), Vector2i(182, 97),
		Vector2i(168, 91), Vector2i(172, 80), Vector2i(175, 75)],
	# South, across the moor to the beach.
	[Vector2i(102, 178), Vector2i(103, 194), Vector2i(115, 212), Vector2i(145, 227),
		Vector2i(180, 236), Vector2i(215, 239), Vector2i(238, 237)],
	# Up from it to the market.
	[Vector2i(215, 239), Vector2i(220, 236), Vector2i(224, 233)],
	# A branch off the east road into the marsh.
	[Vector2i(178, 139), Vector2i(196, 141), Vector2i(206, 149), Vector2i(212, 158)],
	# The main street: from where the paths leave, west along the square between
	# the hearth and the south row, and down to the pond.
	[Vector2i(102, 178), Vector2i(99, 181), Vector2i(76, 181), Vector2i(74, 190)],
]


## Whether a cell is in the clearing round `START`.
static func in_clearing(cell: Vector2i) -> bool:
	if Vector2(cell - START).length() <= CLEARING - roll(cell, 92821) % 3:
		return true
	# And round every plot of the village, wherever the circle ends: the
	# cantina's is past it, and a tree has no business in a building's eaves.
	for plot: Vector2i in VILLAGE.values():
		var off := (cell - plot).abs()
		if maxi(off.x, off.y) <= PLOT_CLEAR + 1:
			return true
	var off := (cell - MARKET).abs()
	return maxi(off.x, off.y) <= MARKET_CLEAR


## How many steps up the land stands, from 0 (the clearing's level) to
## `TIERS`: value noise every `HILLS` cells cut into steps `STEP` apart from
## `STEP_FROM`, held down near the village (`LOWLAND` cells past the clearing)
## and the market (past `MARKET_CLEAR`), so the hills start out in the country
## and the squares are flat. Only drawn:
## a step is a cliff's face (`ground.gd`'s `_cliffs`), and every land cell is
## exactly as walkable as before, since every path, errand and villager's walk
## was laid out over this map. Where a brook steps down it falls (`falls_at`),
## and that water is a wall. Two steps, broad hills: three on a 13-cell noise
## put a cliff across every other walk.
const TIERS := 2


## The step the land is on at any point, in cells (a cell's centre is the cell
## itself): what draws a step as a line that curves across cells instead of
## round them, since a cell's height alone made every slope a staircase.
static func tier_at(at: Vector2) -> int:
	var rise := _smooth_at(at / HILLS, 40127) \
		+ (_smooth_at(at / CRUMPLE, 52361) - 0.5) * CRUMPLE_BY
	var away := minf((at - Vector2(START)).length() - CLEARING,
		(at - Vector2(MARKET)).length() - MARKET_CLEAR)
	rise -= (1.0 - clampf(away / LOWLAND, 0.0, 1.0)) * 0.5
	return clampi(floori((rise - STEP_FROM) / STEP) + 1, 0, TIERS)


## How bare a patch's ground is, from 0 to 1: the three lumps added up. A patch
## wears the rich face when this is under the zone's `lush`.
static func _bareness(patch: Vector2i) -> float:
	if _bare.has(patch):
		return _bare[patch]
	var sum := 0.0
	for lump: Vector3 in LUMPS:
		sum += _smooth(patch, lump.x, int(lump.z)) * lump.y
	# The village and the market are all grass: a square people live round is
	# kept, not worn through to earth. Eased in over `KEPT` cells past the clearing rather than
	# cut at it, so the bare ground outside thins away instead of stopping in a
	# straight line.
	var middle := patch * 2 + Vector2i.ONE
	var away := minf(Vector2(middle - START).length() - CLEARING,
		Vector2(middle - MARKET).length() - MARKET_CLEAR)
	sum *= clampf(away / KEPT, 0.0, 1.0)
	_bare[patch] = sum
	return sum
```
<!-- /código -->

El camino cambia el mapa, así que hay que volver a dibujarlo:

```bash
godot --headless --script res://tools/draw_map.gd
```

## Los dibujos

Los tres puestos son objetos de PixelLab (`stall_shells`, `stall_amber` y
`stall_hides`), uno por fila de `market.png`. El fósil y las cuatro cosas van
en una sola fila de `ui/market_goods.png`. Se generan sobre el mismo lienzo
(`&`) para que cada una sea una columna:

```bash
python3 tools/pixellab.py objects art_src/pixellab/objects market.png stall_shells stall_amber stall_hides
python3 tools/pixellab.py objects art_src/pixellab/objects ui/market_goods.png \
    "fossil&good_waterskin&good_fang&good_firestone&good_sandals"
```

Los mercaderes son personajes v3 de PixelLab hechos en el lienzo de 48, como
todos los demás. Como nunca andan, basta con que estén de pie (`rotations`),
con una fila por cada uno de los ocho rumbos:

```bash
for p in "shells48 0" "amber48 1" "hills48 2"; do set -- ${=p}
  python3 tools/pixellab.py art_src/pixellab/trader_$1 rotations trader_$2.png \
      east south-east south south-west west north-west north north-east
done
```

El fósil también es un pictograma: la columna 34 de `glyphs.png`, añadida al
final de la orden larga de `CLAUDE.md` (`...&paws&fossil`).

## Los mercaderes

Un `Trader` no es un `Villager`, porque no tiene rutina ni encargos. Es un
sprite de ocho rumbos, un cuerpo y un bocadillo. Cuando te acercas se gira
hacia ti y, la primera vez, te saluda.

<!-- código: scripts/trader.gd -->
**`scripts/trader.gd`**

```gdscript
class_name Trader
extends Node2D

## One of the market's traders (`Market.TRADERS`): standing at their stall,
## turning to watch you when you come near (`SEES`), saying hello the first
## time, and a balloon for what they say. They never walk anywhere - the stall
## is the whole of their day - so they are not a `Villager`, which is all
## routine and errands: a sheet of eight headings standing, a body, a balloon.

const SEES := 150.0

var number := 0
var _sprite: Sprite2D
var _speech: Speech
var _greeted := false
## Whoever they look at: set by the market's owner, read, never touched.
var watch: Node2D


func _ready() -> void:
	var sheet: Texture2D = Market.TRADERS[number]["sheet"]
	_sprite = Sprite2D.new()
	_sprite.texture = sheet
	_sprite.vframes = Player.HEADINGS
	_sprite.frame = Player.SOUTH
	_sprite.offset.y = -sheet.get_height() / float(Player.HEADINGS) / 2.0
	add_child(_sprite)
	var body := StaticBody2D.new()
	body.add_child(Grid.disc(Vector2.ZERO, 7.0))
	add_child(body)
	_speech = Speech.new()
	add_child(_speech)


func _process(_delta: float) -> void:
	if not watch:
		return
	var off := watch.global_position - global_position
	if off.length() > SEES:
		return
	_sprite.frame = Player.heading_of(off)
	if not _greeted:
		_greeted = true
		say([[Market.TRADERS[number]["hello"]]])


func say(lines: Array) -> void:
	_speech.say(lines)


func name_of() -> String:
	return Market.TRADERS[number]["name"]
```
<!-- /código -->

`Market` es un nodo como `Statue`. Tiene la tabla de lo que se vende
(`GOODS`), la de quién vende qué (`TRADERS`) y lo que pagan las cosas en
fósiles. Pone los puestos, cada uno con la caja de su mesa, y a su mercader
delante.

<!-- código: scripts/market.gd -->
**`scripts/market.gd`**

```gdscript
class_name Market
extends Node2D

## The market by the south-east shore: three stalls round a fire that never
## goes out, a trader at each, a long walk down the south path from the village.
##
## What they want is fossils (`Bag.fossils`), the one thing that is money: the
## stone shells you are paid with now and then for an errand, for the bear and
## the mammoth, and that turn up in the rock of the caves. What they sell is
## strange things from far off, a row each in `GOODS`, bought once and kept
## for good (`main.gd`'s `_bought`), each changing one thing about you.
##
## It is a node like `Statue`: the stalls (`market.png`, a PixelLab object each,
## stacked in rows) with their tables' feet blocking the way, and the traders
## (`Trader`), made here and never streamed, since it is only ever the one
## place. `main.gd` asks it who is near (`trader_near`) and opens their stall
## (`Stall`).

const WATERSKIN := 0
const FANG := 1
const FIRESTONE := 2
const SANDALS := 3

## The strange things: `price` in fossils, what it `does` (said at the stall),
## and its picture, the column after the fossil's in `ICONS`.
const GOODS := {
	WATERSKIN: {"name": "Odre de piel", "price": 4,
		"does": "Al dejar de correr recuperas el aliento mucho antes."},
	FANG: {"name": "Amuleto de colmillo", "price": 6,
		"does": "Las fieras te ven desde la mitad de lejos."},
	FIRESTONE: {"name": "Piedra de fuego", "price": 5,
		"does": "Enciendes las hogueras apagadas sin gastar madera."},
	SANDALS: {"name": "Sandalias de piel", "price": 5,
		"does": "Andas y corres algo más deprisa."},
}
## What each bought thing changes, read where the change is made: how much
## faster breath comes back, how far a beast sees you, how much faster you go.
const WATERSKIN_BREATH := 1.7
const FANG_SIGHT := 0.5
const SANDALS_PACE := 1.12

## The fossil and the goods, a column each (`pixellab.py objects`).
const ICONS := preload("res://assets/ui/market_goods.png")
const ICON := Vector2(32.0, 30.0)

## The traders: who they are (a PixelLab character at 48, standing only, eight
## headings in rows), which stall is theirs - a row of `market.png` - where it
## stands from the fire, in cells, and what they sell; and what they say when
## you first walk up.
const TRADERS := [
	{"name": "Olo", "sheet": preload("res://assets/trader_0.png"), "stall": Vector2i(-5, -3),
		"sells": [WATERSKIN], "hello": "Vengo de la costa, de donde el mar escupe fósiles. ¿Traes alguno?"},
	{"name": "Ixa", "sheet": preload("res://assets/trader_1.png"), "stall": Vector2i(0, -5),
		"sells": [FANG], "hello": "Ámbar, pieles, colmillos. Todo se paga en fósiles, nada en madera."},
	{"name": "Grun", "sheet": preload("res://assets/trader_2.png"), "stall": Vector2i(5, -3),
		"sells": [FIRESTONE, SANDALS], "hello": "Bajo de las colinas lejanas con cosas que aquí nadie sabe hacer."},
]
const STALLS := preload("res://assets/market.png")
const STALL_ROWS := 3
## Where a stall's picture stands on its cell, and the table's feet that
## block the way, from the cell's middle, in pixels; where its trader stands,
## from the stall, in pixels: at its front corner, facing out.
const STALL_BASE := 45.0
const TABLE := Rect2(-34.0, -26.0, 68.0, 26.0)
const MINDS := Vector2(30.0, 16.0)
## How close you go to talk to a trader.
const TALK := 44.0

## How many fossils things pay, and how often.
## An errand pays `ERRAND_PAYS` now and then (`ERRAND_CHANCE` percent), the bear
## and the mammoth `HUNT_PAYS` each; one rock in `ROCK_ODDS` in a cave has one.
const ERRAND_CHANCE := 50
const ERRAND_PAYS := Vector2i(1, 2)
const HUNT_PAYS := 4
const ROCK_ODDS := 6

var traders: Array[Trader] = []
## Who the traders turn to look at.
var watch: Node2D


## A good's picture, or the fossil's with -1.
static func icon(good: int) -> AtlasTexture:
	var picture := AtlasTexture.new()
	picture.atlas = ICONS
	picture.region = Rect2(Vector2((good + 1) * ICON.x, 0.0), ICON)
	return picture


func _ready() -> void:
	position = Grid.cell_to_world(World.MARKET)
	# In `Entities` and sorted with it: the stalls and the traders stand in
	# front of him or behind as he walks round them.
	y_sort_enabled = true
	var body := StaticBody2D.new()
	add_child(body)
	for number in TRADERS.size():
		var row: Dictionary = TRADERS[number]
		var at := Vector2(row["stall"]) * Grid.TILE_SIZE.x
		var stall := Sprite2D.new()
		stall.texture = STALLS
		stall.vframes = STALL_ROWS
		stall.frame = number
		stall.offset.y = -STALL_BASE
		stall.position = at
		add_child(stall)
		body.add_child(Grid.box(Rect2(at + TABLE.position, TABLE.size)))
		var trader := Trader.new()
		trader.number = number
		trader.position = at + MINDS
		trader.watch = watch
		add_child(trader)
		traders.append(trader)


## The trader within talking distance, roughly in front of you, or null.
func trader_near(at: Vector2) -> Trader:
	for trader in traders:
		if trader.global_position.distance_to(at) < TALK:
			return trader
	return null


## Whether a point is in the market: where its first thought comes.
static func within(cell: Vector2i) -> bool:
	var off := (cell - World.MARKET).abs()
	return maxi(off.x, off.y) <= World.MARKET_CLEAR
```
<!-- /código -->

## El puesto

`Stall` es la pantalla del puesto, hecha como el banco de trabajo. Muestra el
retrato y el nombre del mercader, una fila por cada cosa que vende (dibujo,
nombre, precio, qué hace y el botón "Comprar") y abajo los fósiles que
llevas. Lo que ya compraste o no puedes pagar sale en gris.

<!-- código: scenes/stall.tscn -->
**`scenes/stall.tscn`**

```ini
[gd_scene load_steps=2 format=3]

[ext_resource type="Script" path="res://scripts/stall.gd" id="1_stall"]

[node name="Stall" type="CanvasLayer"]
layer = 9
process_mode = 3
script = ExtResource("1_stall")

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
custom_minimum_size = Vector2(260, 0)
layout_mode = 2

[node name="Box" type="VBoxContainer" parent="Center/Panel"]
layout_mode = 2
theme_override_constants/separation = 8

[node name="Head" type="HBoxContainer" parent="Center/Panel/Box"]
layout_mode = 2
theme_override_constants/separation = 8

[node name="Portrait" type="TextureRect" parent="Center/Panel/Box/Head"]
layout_mode = 2
stretch_mode = 3

[node name="Name" type="Label" parent="Center/Panel/Box/Head"]
layout_mode = 2
size_flags_vertical = 4

[node name="Rows" type="VBoxContainer" parent="Center/Panel/Box"]
layout_mode = 2
theme_override_constants/separation = 6

[node name="Footer" type="HBoxContainer" parent="Center/Panel/Box"]
layout_mode = 2
theme_override_constants/separation = 6

[node name="Fossil" type="TextureRect" parent="Center/Panel/Box/Footer"]
layout_mode = 2
stretch_mode = 3

[node name="Purse" type="Label" parent="Center/Panel/Box/Footer"]
layout_mode = 2
size_flags_horizontal = 3

[node name="Close" type="Button" parent="Center/Panel/Box/Footer"]
theme_type_variation = &"CloseButton"
custom_minimum_size = Vector2(56, 0)
layout_mode = 2
text = "Cerrar"
```
<!-- /código -->

<!-- código: scripts/stall.gd -->
**`scripts/stall.gd`**

```gdscript
class_name Stall
extends CanvasLayer

## A trader's stall at the market: their face and name, a row for each strange
## thing they sell (`Market.GOODS`) with its price in fossils and what it does,
## and, at the foot, how many fossils you have. The `Bench` for people who
## sell rather than make, and as small: it stops the world while it is open
## and closes itself, for the same reason the bench does - a paused node hears
## nothing, so `main.gd` can open it but not close it.

signal buy_requested(good: int)

const COST_TONE := Color(1.0, 1.0, 1.0, 0.65)

@onready var _portrait: TextureRect = $Center/Panel/Box/Head/Portrait
@onready var _name: Label = $Center/Panel/Box/Head/Name
@onready var _rows_box: VBoxContainer = $Center/Panel/Box/Rows
@onready var _fossil: TextureRect = $Center/Panel/Box/Footer/Fossil
@onready var _purse: Label = $Center/Panel/Box/Footer/Purse
@onready var _close: Button = $Center/Panel/Box/Footer/Close

## Good -> [price label, button], for the trader at the stall now.
var _rows := {}
var _was_focused: Control = null


func _ready() -> void:
	visible = false
	_close.pressed.connect(close)
	_fossil.texture = Market.icon(-1)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if not (event.is_action_pressed("gather") or event.is_action_pressed("ui_cancel")
			or event.is_action_pressed("craft")):
		return
	close()
	# Consumed, or the same Escape would go on to open the quit dialog.
	get_viewport().set_input_as_handled()


## Opens on trader `number`'s stall, with the fossils you have and what you
## have bought already (good -> true).
func open(number: int, fossils: int, bought: Dictionary) -> void:
	var row: Dictionary = Market.TRADERS[number]
	_name.text = row["name"]
	var sheet: Texture2D = row["sheet"]
	var face := AtlasTexture.new()
	face.atlas = sheet
	face.region = Rect2(Vector2(0.0, Player.SOUTH * sheet.get_height() / float(Player.HEADINGS)),
		Vector2(sheet.get_width(), sheet.get_height() / float(Player.HEADINGS)))
	_portrait.texture = face
	for child in _rows_box.get_children():
		child.queue_free()
	_rows.clear()
	for good: int in row["sells"]:
		_rows[good] = _build_row(good)
	show_state(fossils, bought)
	_was_focused = get_viewport().gui_get_focus_owner()
	visible = true
	get_tree().paused = true
	Cursor.point(&"")
	for good: int in _rows:
		if not _rows[good][1].disabled:
			_rows[good][1].grab_focus()
			return
	_close.grab_focus()


func close() -> void:
	visible = false
	get_tree().paused = false
	if _was_focused:
		_was_focused.grab_focus()


## Each row's price against your fossils: greyed short, or once it is yours.
func show_state(fossils: int, bought: Dictionary) -> void:
	_purse.text = "%d fósiles" % fossils if fossils != 1 else "1 fósil"
	for good: int in _rows:
		var price: int = Market.GOODS[good]["price"]
		if bought.has(good):
			_rows[good][0].text = "Ya lo tienes"
			_rows[good][1].disabled = true
			continue
		_rows[good][0].text = "%d fósiles" % price if fossils >= price \
			else "%d fósiles (faltan %d)" % [price, price - fossils]
		_rows[good][1].disabled = fossils < price


func _build_row(good: int) -> Array:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var icon := TextureRect.new()
	icon.texture = Market.icon(good)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 0)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title := Label.new()
	title.text = Market.GOODS[good]["name"]
	var price := Label.new()
	price.modulate = COST_TONE
	var does := Label.new()
	does.text = Market.GOODS[good]["does"]
	does.modulate = COST_TONE
	text.add_child(title)
	text.add_child(price)
	text.add_child(does)
	row.add_child(text)
	var button := Button.new()
	button.text = "Comprar"
	button.custom_minimum_size.x = 60.0
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(buy_requested.emit.bind(good))
	row.add_child(button)
	_rows_box.add_child(row)
	return [price, button]
```
<!-- /código -->

<!-- código: scenes/main.tscn -->
**`scenes/main.tscn`**

```ini
[gd_scene format=3 uid="uid://cunr3b5g8jare"]

[ext_resource type="Script" uid="uid://hexjxobnbboy" path="res://scripts/main.gd" id="1_main"]
[ext_resource type="PackedScene" path="res://scenes/player.tscn" id="3_player"]
[ext_resource type="PackedScene" path="res://scenes/quit_dialog.tscn" id="4_quit"]
[ext_resource type="PackedScene" path="res://scenes/hud.tscn" id="5_hud"]
[ext_resource type="Script" uid="uid://bg6t0pes637td" path="res://scripts/clock.gd" id="6_clock"]
[ext_resource type="PackedScene" path="res://scenes/craft_menu.tscn" id="7_craft"]
[ext_resource type="Script" uid="uid://ccjeygbke682l" path="res://scripts/shoals.gd" id="8_shoals"]
[ext_resource type="Script" path="res://scripts/ground.gd" id="9_ground"]
[ext_resource type="PackedScene" path="res://scenes/thought.tscn" id="10_thought"]
[ext_resource type="PackedScene" path="res://scenes/map_screen.tscn" id="11_map"]
[ext_resource type="Script" path="res://scripts/jukebox.gd" id="12_jukebox"]
[ext_resource type="Script" path="res://scripts/sound.gd" id="13_sound"]
[ext_resource type="Script" path="res://scripts/plot.gd" id="14_plot"]
[ext_resource type="PackedScene" path="res://scenes/bench.tscn" id="15_bench"]
[ext_resource type="PackedScene" path="res://scenes/slots.tscn" id="16_slots"]
[ext_resource type="Script" path="res://scripts/dialogue.gd" id="17_dialogue"]
[ext_resource type="PackedScene" path="res://scenes/instructions.tscn" id="18_help"]
[ext_resource type="PackedScene" path="res://scenes/stall.tscn" id="19_stall"]

[node name="Main" type="Node2D" unique_id=2028791780]
script = ExtResource("1_main")

[node name="Jukebox" type="Node" parent="."]
script = ExtResource("12_jukebox")

[node name="Sound" type="Node" parent="."]
script = ExtResource("13_sound")

[node name="Dialogue" type="Node" parent="."]
script = ExtResource("17_dialogue")

[node name="Clock" type="CanvasModulate" parent="." unique_id=1399128379]
script = ExtResource("6_clock")

[node name="Ground" type="Node2D" parent="." unique_id=530614623]
script = ExtResource("9_ground")

[node name="Shoals" type="Node2D" parent="." unique_id=1485892007]
script = ExtResource("8_shoals")

[node name="Plot" type="Node2D" parent="."]
script = ExtResource("14_plot")

[node name="Walls" type="StaticBody2D" parent="."]

[node name="Entities" type="Node2D" parent="." unique_id=1318997843]
y_sort_enabled = true

[node name="Player" parent="Entities" unique_id=1660768600 instance=ExtResource("3_player")]

[node name="HUD" parent="." unique_id=918535596 instance=ExtResource("5_hud")]

[node name="QuitDialog" parent="." unique_id=250188503 instance=ExtResource("4_quit")]
leaves_to = "res://scenes/menu.tscn"

[node name="Slots" parent="." instance=ExtResource("16_slots")]

[node name="Instructions" parent="." instance=ExtResource("18_help")]
process_mode = 3

[node name="CraftMenu" parent="." unique_id=2044189491 instance=ExtResource("7_craft")]

[node name="Bench" parent="." instance=ExtResource("15_bench")]

[node name="Stall" parent="." instance=ExtResource("19_stall")]

[node name="MapScreen" parent="." instance=ExtResource("11_map")]

[node name="Thought" parent="." instance=ExtResource("10_thought")]
```
<!-- /código -->

## Los fósiles

Se guardan en la bolsa, pero no ocupan sitio en la mochila: son pocos y
pesan poco. El inventario dice cuántos llevas, junto al título de la mochila.

<!-- código: scripts/bag.gd -->
**`scripts/bag.gd`** (cambios)

```gdscript
var raw := &"fish"
## Fossils: the market's money (`Market`). In a pouch of their own, not in the
## bag's places - they are what you pay with, not what you carry home.
var fossils := 0


## The bag for a saved game, under the keys saves have always used.
func save() -> Dictionary:
	return {"carried": carried, "stored": stored, "tools": tools, "held": held,
		"seeds": seeds, "seed_store": seed_store, "sowing": sowing,
		"harvest": harvest, "harvest_store": harvest_store, "dishes": dishes,
		"finds": finds, "finds_given": finds_given, "works": works, "placing": placing,
		"masters": masters, "sacks": sacks, "eating": eating, "item": item,
		"raw": raw, "fossils": fossils}


## And back.
func restore(data: Dictionary) -> void:
	# Games saved before oak and obsidian were materials have none of them: the
	# saved bag goes over the noughts, not in place of them.
	for resource: StringName in data["carried"]:
		carried[resource] = data["carried"][resource]
	stored = data["stored"]
	tools = data["tools"]
	held = data["held"]
	seeds = data["seeds"]
	seed_store = data["seed_store"]
	sowing = data["sowing"]
	# Games saved before the cantina have no harvest in them: nothing yet.
	harvest = data.get("harvest", {})
	harvest_store = data.get("harvest_store", {})
	dishes = data.get("dishes", {})
	finds = data.get("finds", {})
	finds_given = data.get("finds_given", {})
	# Games saved before Ruma's workshop have made nothing of his.
	works = data.get("works", {})
	placing = data.get("placing", Work.FENCE)
	# Games saved before the masters' tools have none of them.
	masters = data.get("masters", {})
	# And before Bruk's sacks, with the bag they started with.
	sacks = data.get("sacks", 0)
	# And before the last slot held more than seed.
	eating = data.get("eating", -1)
	item = data.get("item", GRAIN)
	raw = data.get("raw", &"fish")
	fossils = data.get("fossils", 0)
	# And obsidian, resin, flax and yew carried as finds are materials now, as
	# much as fits.
	for find: int in [Errand.OBSIDIAN, Errand.RESIN, Errand.FLAX, Errand.YEW]:
		if finds.has(find):
			add(Errand.KINDS[find]["material"], finds[find])
			finds.erase(find)
```
<!-- /código -->

<!-- código: scripts/craft_menu.gd -->
**`scripts/craft_menu.gd`** (cambios)

```gdscript
var _row_title: Label
## How many fossils you have (`Bag.fossils`), set before `show_state`: said
## after the bag's title, since they take none of its places.
var fossils := 0


## Everything on the screen at once, because everything on it comes from the same
## place and there is no point letting the halves drift apart. `row` is the
## bag (`Bag.row`) and `places` how many it has; `sowing`, `placing` and
## `eating` what is in your hands, or none; `stores` what the stores hold
## (`main.gd`'s `_in_stores`); `homes` whether "Guardar todo" would put anything
## away from where you stand.
func show_state(tools: Dictionary, held: int, energy: int, most: int, day: int,
		sowing: int, missions: Array, row: Array, places: int, placing: int,
		eating: int, stores: Dictionary, homes: bool) -> void:
	_show_missions(missions)
	_tools.show_tools(tools, held)
	_day.text = "Día %d" % day
	_energy.show_level(energy, most)
	# Each place its stack, framed in gold when it is the seed, the dish or the
	# work in your hands; the empty places empty, and the ones a bigger sack
	# would add not there at all.
	_row = row
	for i in _row_slots.size():
		var slot := _row_slots[i]
		slot.visible = i < places
		if i >= row.size():
			slot.picture = null
			slot.kind = Crop.NONE
			slot.tooltip_text = ""
			slot.show_tool(0, false)
			continue
		var what: int = row[i][0]
		var kind: Variant = row[i][1]
		slot.picture = null if what == Bag.ROW_SEED else _row_picture(what, kind)
		slot.kind = kind if what == Bag.ROW_SEED else Crop.NONE
		slot.tooltip_text = _row_name(what, kind)
		slot.show_tool(row[i][2], what == Bag.ROW_SEED and kind == sowing
			or what == Bag.ROW_DISH and kind == eating
			or what == Bag.ROW_WORK and kind == placing)
	_row_title.text = "Mochila (%d de %d)" % [row.size(), places]
	if fossils > 0:
		_row_title.text += "   %d %s" % [fossils, "fósil" if fossils == 1 else "fósiles"]
	_store_button.disabled = not homes
	_show_stores(stores)
```
<!-- /código -->

## Lo que cambian

Cada cosa actúa donde se hace lo que cambia:

- El odre multiplica `CATCH_BREATH` en `_breathe`.
- La piedra de fuego deja a cero `_relight_cost`.
- El amuleto y las sandalias van en un número que otro script lee:
  `Critter.charm` acorta la vista de las fieras en `_sees` y `Player.shod`
  acelera el paso.

`_wear_goods` pone los dos al empezar y al cargar una partida. `charm` es
estático, así que, si no lo hiciera, una partida nueva heredaría el amuleto
de la anterior.

<!-- código: scripts/critter.gd -->
**`scripts/critter.gd`** (cambios)

```gdscript
var _pad := 0.0
## How far the beasts that go for you see you, times their own reach: set by
## `main.gd` when you wear the fang (`Market.FANG`).
static var charm := 1.0


## How far it sees you from: `reach`, or much less while you creep.
func _sees(reach: float) -> float:
	var fierce: bool = KINDS[kind].get("charges", false) or KINDS[kind].get("stalks", false)
	return reach * (SNEAK_SIGHT if watch is Player and watch.sneaking() else 1.0) \
		* (charm if fierce else 1.0)
```
<!-- /código -->

<!-- código: scripts/player.gd -->
**`scripts/player.gd`** (cambios)

```gdscript
var winded := false
## Times every pace, set from `main.gd`: more than one in the market's sandals.
var shod := 1.0


func _physics_process(delta: float) -> void:
	if _action != NONE:
		# Feet planted while working. An action you can stroll out of halfway
		# through does not read as effort.
		velocity = Vector2.ZERO
		move_and_slide()
		_animate_action(delta)
		return

	var input := Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down")
	).normalized()
	if still or listening:
		input = Vector2.ZERO
		_route.clear()
	if input != Vector2.ZERO:
		_route.clear()

	_go_as(_gait_for(input))
	var pace: float = speed * GAITS[gait]["pace"] * shod
	if gait == WALKING:
		pace *= (tired_pace if tired else 1.0) * (winded_pace if winded else 1.0)
	var got_there := false
	var routed := _goal == NOWHERE and _steer(pace * delta)
	if routed:
		input = (_route[0] - position).normalized()
	# Only on his own feet: a walk the game takes for him goes round a house.
	var lift := 0.0
	if _goal == NOWHERE and input != Vector2.ZERO:
		var climbing := climb.step(position, input, delta)
		pace *= climbing.x
		lift = climbing.y
	if _goal != NOWHERE:
		pace *= _hurry
		# Straight there, through whatever is in the way: the way round a house
		# is clear by the time there is a house, and a walk the game takes for
		# you must not be able to get stuck on a tree.
		var way := _goal - position
		if way.length() <= pace * delta:
			position = _goal
			_goal = NOWHERE
			input = Vector2.ZERO
			got_there = true
		else:
			input = way.normalized()
			position += input * pace * delta
	else:
		var was := position
		velocity = input * pace
		move_and_slide()
		if routed:
			_stuck = _stuck + delta if position.distance_to(was) < pace * delta * 0.25 else 0.0
			if _stuck > STUCK:
				_route.clear()

	if input != Vector2.ZERO:
		_want = heading_of(input)
	_turn(delta)

	if input == Vector2.ZERO:
		_walk_time = 0.0
		_last_step = -1
		_walk.frame = _walk_row() * _walk.hframes + STANDING
		_breath_time += delta
		# A whole pixel or none. At this scale half a pixel is not a smaller
		# movement, it is a blurred sprite, and the screen is scaled by any
		# fraction, so nothing downstream would round it back.
		_walk.position.y = roundf((sin(_breath_time * breath) - 1.0) * 0.5)
	else:
		_breath_time = 0.0
		_walk.position.y = -lift
		# Wind the cycle down with the pace, or a tired caveman would trudge
		# along scrubbing his legs at full speed.
		# In the air the legs hold their stride.
		if not climb.airborne():
			_walk_time += delta * walk_fps * (pace / speed) * GAITS[gait]["cycle"]
		var step := STANDING + 1 + int(_walk_time) % (WALK_FRAMES - 1)
		if climb.landed:
			stepped.emit()
		_walk.frame = _walk_row() * _walk.hframes + step
		# Only on the frame it *changes* to a footfall, or a slow tired walk would
		# fire the same step several frames running.
		if step != _last_step and step in FOOTFALLS:
			stepped.emit()
		_last_step = step
	# Last, so that whoever was waiting can start an action straight away without
	# this frame's walking drawing over it.
	if got_there:
		arrived.emit()
```
<!-- /código -->

## main.gd

`main.gd` pone el fuego del mercado (`everlasting`, como el del pueblo) y el
mercado en `_ready`. Junto a un mercader, la tecla de acción dice "Hablar con
Olo" y abre su puesto (`_trade`); al comprar se llama a `_buy`. Los fósiles
entran por `_pay_fossils`, que los hace subir desde donde salen:

- en `_deliver`, la mitad de las veces;
- en `_bear_home` y al poner el último hueso del mamut;
- en una de cada `ROCK_ODDS` rocas picadas en una cueva.

Lo comprado se guarda con la partida, en `bought`.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
@onready var _bench: Bench = $Bench
@onready var _stall: Stall = $Stall


var _starving := 0.0
## The market by the shore (`Market`), and what you have bought there, good ->
## true; saved. Fossils, what it is paid in, are in the bag (`Bag.fossils`).
var _market: Market
var _bought := {}


func _ready() -> void:
	# A faint light of his own, for the night: see `NightLight`.
	_player.add_child(NightLight.aura())
	# The corner map asks for what it shows as it draws, like the villagers'
	# `can_stand`: where he is, the buildings, and the mission being followed.
	_hud.watch_map(func() -> Vector2: return _player.position, _snapshots,
		func() -> Array: return _fires.keys(),
		func() -> Dictionary: return _tracked_mission(_missions()))
	_hud.watch_people(_village.about_now, _beckoning)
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
	_says = Speech.new()
	_says.hushed_by_escape = false
	_player.add_child(_says)
	# What he says out loud the first time, and the key it is about lit up.
	_thought.use_voice(_says, func(key: StringName, word: String) -> void:
		_hud.spotlight(key, word, _says), _hud.unspot)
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
	# The market's fire, and its stalls and traders: a place, like the hearth.
	_place_fire(World.MARKET)
	_market = Market.new()
	_market.watch = _player
	_entities.add_child(_market)
	# A static, so a game started after another must not keep its amulet.
	_wear_goods()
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
	_village.kind_at = _prop_kind
	_village.ground = _step_at
	_player.climb.ground = _step_at
	_village.door = Grid.world_to_cell(_house.position + House.OUTSIDE)
	_village.dialogue = _dialogue
	_village.raining = func() -> bool: return _weather.kind == Weather.RAIN
	add_child(_village)
	_player.get_node("Camera2D").add_child(_weather)
	_streamer.entities = _entities
	_streamer.player = _player
	_streamer.clock = _clock
	_streamer.walls = _walls
	_streamer.shoals = _shoals
	_streamer.kind_at = _prop_kind
	_streamer.taken = func(cell: Vector2i) -> bool:
		return _crops.has(cell) or _fires.has(cell) or _placed.has(cell) or _covered(cell)
	_streamer.untouched = func(cell: Vector2i) -> bool:
		return not (_worked.has(cell) or _tilled.has(cell) or _crops.has(cell)
			or _fires.has(cell) or _placed.has(cell) or _covered(cell))
	_streamer.decked = func(cell: Vector2i) -> bool: return _decks.has(cell)
	_streamer.fires = func() -> Array: return _fires.values()
	_streamer.moved = func() -> Dictionary: return _fished
	_streamer.wire = _wire_prop
	_streamer.oaks = func() -> bool:
		return _village.state(Folk.ELDER) >= Folk.HOUSED
	add_child(_streamer)
	# Under the entities, so he is drawn over the floor.
	_rooms = Interior.build_all()
	for kind: int in _rooms:
		add_child(_rooms[kind])
		move_child(_rooms[kind], _entities.get_index())
	# The caves too, and their mouths in the crags.
	for number in Cave.MOUTHS.size():
		_caves[number] = Cave.dig(number)
		add_child(_caves[number])
		move_child(_caves[number], _entities.get_index())
		_entities.add_child(Cave.mouth(number))
	# The cook keeps his fire in: it is what he cooks on.
	_rooms[House.CANTINA].lit = true
	_clock.phase_changed.connect(_hud.show_phase)
	# Every two minutes, and at dawn after a night slept through, which is often
	# enough for something that takes a day.
	_clock.phase_changed.connect(func(_phase: int) -> void: _regrow())
	_clock.phase_changed.connect(func(_phase: int) -> void: _spring_trap())
	# Deferred, so that at dawn the day turns over first (`_on_day_changed`:
	# the village eaten, nothing brought home yet) and they set off knowing it.
	_clock.phase_changed.connect(_village.send, CONNECT_DEFERRED)
	_village.brought.connect(_on_brought)
	_village.led.connect(_on_led)
	_clock.phase_changed.connect(_warn_short)
	# Bees are out in the day only. Theirs is a flag rather than a question,
	# because there are as many of them as there are flowers with bees in view.
	_clock.phase_changed.connect(func(phase: int) -> void:
		Bees.out = not Clock.PHASES[phase]["night"])
	# The fire in a villager's room burns while they are in for the night.
	_clock.phase_changed.connect(func(phase: int) -> void:
		for room: Interior in _rooms.values():
			if room.burns_at_night():
				room.lit = Clock.PHASES[phase]["night"])
	_clock.day_changed.connect(_on_day_changed)
	_clock.announce()
	_hud.tool_picked.connect(_hold)
	_hud.item_picked.connect(func() -> void: _hold(_bag.item))
	_craft.tool_picked.connect(_hold)
	_bench.craft_requested.connect(_on_craft_requested)
	_craft.seed_picked.connect(_sow_with)
	_craft.dish_picked.connect(_take_dish)
	_craft.work_picked.connect(_take_up)
	_craft.food_picked.connect(_take_raw)
	_stall.buy_requested.connect(_buy)
	_craft.store_all.connect(_store_all)
	_craft.mission_tracked.connect(func(id: int) -> void:
		_tracking = id
		_refresh_craft())
	_show_tools()
	_show_seeds()
	_refresh_craft()
	_quit.save_requested.connect(func() -> void: _slots.open_to_save(_title, _slot))
	_quit.help_requested.connect(_help.open)
	_slots.chosen.connect(_save)
	_slots.retitled.connect(func(slot: int, title: String) -> void:
		if slot == _slot:
			_title = title)
	for resource in _bag.carried:
		_show_stock(resource)
	if SaveGame.resume != SaveGame.NEW:
		_slot = SaveGame.resume
		SaveGame.resume = SaveGame.NEW
		_load(SaveGame.read(_slot))
	else:
		_wake()


func _process(_delta: float) -> void:
	# Spoken to, he listens: no walking and no keys until they are done.
	_player.listening = _village.speaking()
	_breathe()
	# The village's panel says what the stores hold now, whatever emptied or
	# filled them - a heap, a price, a building - not what they held at dawn.
	# It rebuilds only when something changed.
	_hud.show_village(_upkeep(), _in_stores(), _upset, _tomorrow())
	if _crossing:
		return
	Cursor.point(_pointer())
	_show_ghost()
	# A work clicked down out of reach: set down once he is beside it, or
	# forgotten if he went elsewhere.
	if _set_at != NOWHERE and not _player.following() and _free():
		var at := _set_at
		_set_at = NOWHERE
		if _beside(at) and _can_set(at):
			_set_down(at)
	if _cave:
		if _cave.leaving(_player.position):
			_leave_cave()
			return
		_aim(_player_cell())
		_name_action()
		return
	if _indoors:
		if _room.leaving(_player.position):
			_go_out()
			return
		var host := _village.host
		# The heap lights up when the key would put what you carry on it, the way
		# a tree lights up when it would fell it: otherwise a store is a corner of
		# a picture you would have to be told about. And it wins over the one
		# who works here, whose bench is never far from it.
		_room.store_lit = not _storable().is_empty()
		# And it is as full as it is: spending what is in it, anywhere, empties it.
		_room.fill(_heap_of(_inside_of))
		if host:
			host.highlight(not (_room.store_lit or host.sleeping) and _village.ahead(true) == host)
		# Quiet while he is talking: the two balloons hang in the same place.
		_room.ask(_room.near_hearth(_player.position) and not _says.busy(), _relight_cost())
		_name_action()
		# At his own hearth for the first time: what lighting it is for, and,
		# once it burns, what it lets him do.
		if _room.kind == House.HOME and _room.at_hearth(_player.position):
			_thought.think(&"dormir_casa" if _room.lit else &"hogar")
		return
	if not _building:
		for building: House in _all:
			if building.at_door(_player.position):
				_go_in(building)
				return
		for number in Cave.MOUTHS.size():
			if _player.position.distance_to(Cave.mouth_spot(number)) < Cave.ENTER:
				_enter_cave(number)
				return
	_village.tend(_building)
	_watch_offer()
	_tend_bear()
	_tend_prowler()
	var beckoning := _beckoning()
	for who: int in _village.folk:
		_village.folk[who].beckons = who in beckoning
	if _hearth_due and not (_building or _handing or _resting or _player.walking_to()):
		_hearth_due = false
		if _thought.think(&"cansado"):
			_show_hearth()
	var cell := _player_cell()
	_aim(cell)
	_name_action()
	_see_through(cell)
	_mark_plot(cell)
	_mark_reach(cell)
	# A cold fire near you asks for its wood; a burning one, the first time you
	# come back to one, says over itself what a night beside it is worth - the
	# fire's to explain, not his to think.
	var beside: Campfire = null
	for fire: Campfire in _fires.values():
		var near := fire.position.distance_to(_player.position) < FIRE_ASKS
		fire.ask(not _building and near, _relight_cost())
		if near and fire.lit():
			beside = fire
	if _plinth:
		_plinth.ask(not _building
			and _plinth.position.distance_to(_player.position) < Statue.ASKS)
	if not beside:
		_left_fire = true
	elif _left_fire:
		var line: Array = _thought.learn(&"junto_al_fuego")
		if not line.is_empty():
			beside.say(line)
	for building: House in _all:
		# Not while building it: walking round it is walking behind it, and the
		# roof fading in and out on the way round is not something to watch.
		building.show_inside(building.covers(cell) and not _building)
		var wanted := building.needs()
		var shown := building == _showing
		# What a building still wants is always up over it, from wherever it can
		# be seen: a list you had to walk back to read was a list you forgot.
		# Only the one going up says nothing, because it has everything.
		building.ask(shown or not (_building and building == _site))
		# The plot nobody has started on pulses while you carry something for it,
		# and while the camera has gone over to show it to you.
		building.beckon(shown or building.next_stage() == 0 and building.given.is_empty()
			and not _building and _carries_any(wanted))

	# Turning on the spot changes what the key would act on, so it counts as
	# arriving somewhere new - and it has to, because a solid tree is a tree you
	# can only ever face. Pressed up against one, your cell never changes again.
	var look := _player.facing_step()
	if cell == _cell and look == _look:
		return
	if cell != _cell:
		_look_around(cell)
	_cell = cell
	_look = look
	var zone := World.zone_at(cell)
	# Somewhere too small to be a place - a brook - is the place either side.
	if World.ZONES[zone].get("quiet", false) and _zone >= 0:
		zone = _zone
	if zone != _zone:
		_zone = zone
		# Asked rather than remembered, because the jukebox already ignores
		# being asked for what it is playing.
		_jukebox.play(World.ZONES[zone]["music"])
	var chunk := _chunk_of(cell)
	if chunk != _chunk:
		_chunk = chunk
		_stream()
	_notice(cell)


## Hands the find over: it flies to them, and they say what it is good for.
## The bag is settled before anything is seen, as in `_exchange`.
func _deliver(who: int, person: Villager) -> void:
	var kind: int = _errands[who]["find"]
	var many: int = _errands[who].get("wants", 1)
	var material: StringName = Errand.KINDS[kind].get("material", &"")
	if material != &"":
		_pay({material: many})
	else:
		_bag.finds[kind] -= many
		if _bag.finds[kind] <= 0:
			_bag.finds.erase(kind)
	_bag.finds_given[kind] = _bag.finds_given.get(kind, 0) + many
	_errands.erase(who)
	_errand_done[who] = _clock.now()
	_refresh_craft()
	if _village.escort == who:
		# Back to their day; the thanks first, which they stand still for.
		_village.release()
	_handing = true
	_player.still = true
	_player.face(person.position - _player.position)
	_player.act(Player.GIVE)
	var thrown := Handover.throw(_entities, Errand.icon(kind), _player.position,
		person.position, Handover.REACH)
	await thrown.landed
	_player.still = false
	_handing = false
	if not is_instance_valid(person):
		return
	var lines := [[Errand.KINDS[kind]["thanks"], Errand.icon(kind)]]
	# Now and then they pay, in the one thing the market takes.
	if _rng.randi() % 100 < Market.ERRAND_CHANCE:
		var fossils := _rng.randi_range(Market.ERRAND_PAYS.x, Market.ERRAND_PAYS.y)
		_pay_fossils(fossils, person.position)
		lines.append(["Y toma: lo que me encontré por ahí. Dicen que en el mercado de la costa lo aceptan.",
			fossils, Market.icon(-1)])
	person.say(lines)


## Listens to a prop the streamer has brought in.
func _wire_prop(prop: Harvestable, cell: Vector2i) -> void:
	prop.gathered.connect(_on_gathered.bind(Grid.cell_to_world(cell)))
	prop.found.connect(_on_found.bind(prop))
	# Both of these write down what the world can no longer tell you: what this
	# cell has turned into, and that it is empty now.
	prop.became.connect(func(next: int) -> void:
		# What it was, read before it is overwritten: by the time `became` arrives
		# the prop has already changed, so asking the prop would compare the new
		# kind with itself and the walls would never come down.
		var was := _prop_kind(cell)
		_worked[cell] = next
		var wait: float = Harvestable.KINDS[next]["after"]
		if wait > 0.0:
			_regrows[cell] = _clock.now() + wait
		# A tree that has just become a log is a wall that has to come down. The
		# walls are otherwise only rebuilt when you cross a chunk, which would
		# leave you shoving at the ghost of something you had already felled.
		if Harvestable.blocks(was) != Harvestable.blocks(next):
			_streamer.retrunk(cell))
	prop.emptied.connect(func() -> void:
		_worked[cell] = Harvestable.GONE
		# A cave's rock is there again in a few days: it is rock all the way.
		if Cave.holding(cell) >= 0:
			_regrows[cell] = _clock.now() + Cave.REGROWS
			# Now and then the rock had a stone shell in it.
			if _rng.randi() % Market.ROCK_ODDS == 0:
				_pay_fossils(1, Grid.cell_to_world(cell))
		_streamer.forget(cell))


## Points out whatever is worth pointing out about where you have just walked.
##
## Called once per cell you step into, and in order of importance: `think`
## returns whether the thought was news, so the first thing he has not worked out
## yet is the only thing he says. Everything he could notice is something this
## file already knew - which is why the thoughts need no state of their own.
func _notice(cell: Vector2i) -> void:
	# The first tree and the first rock he could beat at with his fists: he says
	# what is in them, and the key that does it lights up.
	var prop: Harvestable = _streamer.props.get(_target(cell))
	if prop and prop.workable() and Harvestable.KINDS[prop.kind]["action"] == Player.SWING \
			and _bag.helping(prop.kind) == Toolkit.NONE:
		if _thought.think(StringName("golpear_%s" % Harvestable.KINDS[prop.kind]["gives"])):
			return
	# The first time he is at the plot with something it wants.
	if _site_at_hand() == _house and _house.given.is_empty() and _carries_any(_house.needs()):
		if _thought.think(&"empezar"):
			return
	# The first time he is a long way from home, the map.
	if Vector2(cell - World.START).length() > FAR and _thought.think(&"mapa"):
		return
	if Market.within(cell) and _thought.think(&"mercado"):
		return
	# A floor's worth in the bag is the moment to say where it goes. The plot
	# pulses as well (`_process`), so the picture has somewhere to point.
	if _house.next_stage() == House.FLOOR and _house.given.is_empty() \
			and Bag.enough(_bag.carried, _house.needs()):
		_thought.think(&"cimientos")


## What the action key would do right now, and the word for it: `[verb,
## Callable]`, or empty for nothing. The one place that decides, read by the key
## (`_on_gather_requested`) and by the button that names it (`_name_action`), so
## the word on the button is never a guess at what the key will do - it is the
## same answer, asked twice. The questions are asked in the order things win:
## whoever is in front of you before anything on the ground, because you would
## not pick a pebble up while somebody is talking to you.
func _intent() -> Array:
	if _cave:
		return _intent_in_cave()
	if _indoors:
		return _intent_indoors()
	# Offered to take you on their errand: the key is yes.
	if _offered >= 0 and _village.folk.has(_offered) \
			and _village.folk[_offered].position.distance_to(_player.position) <= Village.FORGET:
		return ["Ir con %s" % Folk.KINDS[_offered]["name"], _accept_errand.bind(_offered)]
	var person := _village.ahead(false)
	if person:
		return ["Hablar con %s" % Folk.KINDS[person.who]["name"], _talk.bind(person)]
	var trader := _market.trader_near(_player.position)
	if trader:
		return ["Hablar con %s" % trader.name_of(), _trade.bind(trader)]
	var errand := _find_at_hand()
	if errand >= 0:
		return [Errand.KINDS[_errands[errand]["find"]]["verb"], _pick_find.bind(errand)]
	var bone := _bone_at_hand()
	if bone != Errand.NOWHERE:
		return ["Recoger hueso", _pick_bone.bind(bone)]
	if _plinth and _statue["carried"] > 0 \
			and _plinth.position.distance_to(_player.position) < Statue.REACH:
		return ["Poner huesos", _give_bones]
	var body := _carcass_at_hand()
	if body:
		return ["Recoger carne", _pick_meat.bind(body)]
	if _bag.held == Toolkit.SPEAR and _bag.tools.get(Toolkit.SPEAR, 0) > 0:
		var prey := _prey()
		if prey:
			return [Toolkit.KINDS[Toolkit.SPEAR]["verb"], _hunt.bind(prey)]
	var cell := _player_cell()
	# A building at hand that still has something to put up: the same key that
	# works the land builds on it - handing over what it wants, or, with
	# nothing missing, putting it up.
	var site := _site_at_hand()
	if site:
		var giving := site.needs().keys().any(func(resource: StringName) -> bool:
			return _bag.stock().get(resource, 0) > 0)
		return ["Entregar" if giving else "Construir", _build.bind(site)]
	# A ripe plant: it is standing on a cell nothing else can be on, so there is
	# nothing to be ambiguous about.
	var crop: Crop = _crops.get(cell)
	if crop and crop.ripe():
		return ["Cosechar", _harvest.bind(cell, crop)]
	# A cold hearth underfoot or just ahead. Before the props, because a fire sits
	# on a cell nothing else can be on, and before the tool in your hands, because
	# lighting a new fire beside a dead one is not what anybody means.
	var cold := _cold_fire(cell)
	if cold:
		return ["Encender", _relight.bind(cold)]
	# Something you set down, just ahead: the axe takes it down again, and
	# otherwise it does what it is for - a sign is read, a bench sat on.
	var ahead := cell + _player.facing_step()
	var work: Work = _placed.get(ahead)
	if work:
		if _bag.held == Toolkit.AXE and _bag.tools.get(Toolkit.AXE, 0) > 0 \
				and work.kind != Work.TRAP:
			return ["Desmontar", _take_down.bind(ahead)]
		if Work.KINDS[work.kind]["verb"] != "":
			return [Work.KINDS[work.kind]["verb"], _use_work.bind(work)]
	var at := _target(cell)
	var prop: Harvestable = _streamer.props.get(at)
	if prop and prop.workable():
		# A tree or a rock without the tool for it is not felled or quarried but
		# beaten at with your fists, and the key says so.
		if Harvestable.KINDS[prop.kind]["action"] == Player.SWING \
				and _bag.helping(prop.kind) == Toolkit.NONE:
			return ["Golpear", _work.bind(at)]
		return [Harvestable.KINDS[prop.kind]["verb"], _work.bind(at)]
	# Nothing to work, so where you are and what is in your hands decide what
	# the key means. One key for all of it, because what he can do is always
	# plain from where he is.
	# A dish in your hands is eaten, wherever you are - but not when full, which
	# would be throwing it away.
	if _bag.held == Bag.DISH and _bag.dishes.has(_bag.eating) and _peckish():
		return ["Comer", _eat.bind(_bag.eating)]
	# Fish or meat in your hands: roasted at a burning fire, else eaten raw.
	if _raw_in_hand():
		if _fire_near(cell):
			return ["Asar", _roast]
		if _peckish():
			return ["Comer crudo", _eat_raw]
	# Beside a burning fire, you lie down to sleep.
	if _fire_near(cell):
		return ["Dormir", _sleep]
	# A work in your hands goes down on the cell you face.
	if _can_set(ahead):
		return ["Poner %s" % Work.KINDS[_bag.placing]["name"].to_lower(), _set_down.bind(ahead)]
	var held := _bag.held if _bag.tools.get(_bag.held, 0) > 0 else Toolkit.NONE
	# The hoguera goes in the ground.
	if held == Toolkit.FIRE:
		return [Toolkit.KINDS[held]["verb"], _light_fire.bind(cell)]
	# The rod casts a line.
	if held == Toolkit.ROD and _water_near(cell):
		return [Toolkit.KINDS[held]["verb"], _cast.bind(cell)]
	# An open furrow takes the seed in your hands, and the hoe breaks new ground.
	if _bag.held == Bag.GRAIN and _tilled.has(cell) and not _crops.has(cell):
		return ["Sembrar", _sow.bind(cell)]
	if held == Toolkit.HOE and not _tilled.has(cell) and _sowable(cell):
		return [Toolkit.KINDS[held]["verb"], _till.bind(cell)]
	# ...and smooths over a furrow with nothing in it.
	if held == Toolkit.HOE and _tilled.has(cell) and not _crops.has(cell):
		return ["Allanar", _untill.bind(cell)]
	# On a bank, it lays a bridge.
	if not _bridge_from(cell).is_empty():
		return ["Puente", _lay_bridge.bind(cell)]
	return []


## Breath: spent running, back by itself a moment after he stops, and what it
## lets him do next - run or not, walk at his pace or drag.
func _breathe() -> void:
	var delta := get_process_delta_time()
	if _player.running():
		_stamina = maxf(_stamina - RUN_DRAIN * delta, 0.0)
		_breather = BREATHER
		_run_spent += delta
		if _run_spent >= RUN_COST:
			_run_spent -= RUN_COST
			_spend(mini(1, _energy))
		if _stamina <= 0.0:
			_blown = true
			_thought.think(&"sin_aliento")
	else:
		_breather -= delta
		if _breather <= 0.0:
			_stamina = minf(_stamina + CATCH_BREATH * delta
				* (Market.WATERSKIN_BREATH if _bought.has(Market.WATERSKIN) else 1.0), STAMINA)
	if _blown and _stamina >= STAMINA * BLOWN_UNTIL:
		_blown = false
	_player.may_run = not _blown and not _tired() and _stamina > 0.0
	_player.winded = _stamina < STAMINA * WINDED_BELOW
	_hud.show_stamina(_stamina / STAMINA)
	_hunger_and_sleep(delta)


## A fire on the ground at a cell, burning. Shared by lighting one and by loading
## a game that had one.
func _place_fire(cell: Vector2i) -> Campfire:
	var fire := Campfire.new()
	fire.cell = cell
	fire.position = Grid.cell_to_world(cell)
	fire.everlasting = cell == World.HEARTH or cell == World.MARKET
	_entities.add_child(fire)
	_stand_in_front()
	_fires[cell] = fire
	_ground.cover([cell])
	# Its stones block the way from now, not from the next time the square is
	# streamed. Before the first stream there are no walls to add it to.
	if _chunk != NOWHERE:
		_streamer.add_fire_wall(fire)
	return fire


## Lights a cold hearth again. Checked in full, then the crouch, then the charge,
## so a refused crouch - something already playing - costs nothing.
func _relight(fire: Campfire) -> void:
	if not _bag.can_pay(_relight_cost()):
		_hud.deny_materials(_bag.shortfall(_relight_cost()))
		return
	if not _has_energy(FIRE_ENERGY) or not _player.act(Player.PLANT):
		return
	_pay(_relight_cost())
	_spend(FIRE_ENERGY)

	await _player.action_hit

	_sound.play(&"hoguera")
	fire.relight()


## Lights the fire in the middle of the hut: the wood a cold hearth takes
## (`RELIGHT`), a crouch, and it burns until morning.
func _light_hearth() -> void:
	if not _bag.can_pay(_relight_cost()):
		_hud.deny_materials(_bag.shortfall(_relight_cost()))
		return
	if not _has_energy(FIRE_ENERGY) or not _player.act(Player.PLANT):
		return
	_pay(_relight_cost())
	_spend(FIRE_ENERGY)
	await _player.action_hit
	_sound.play(&"hoguera")
	_room.lit = true


func _eat(kind: int) -> void:
	...


## What lighting a cold fire costs: the wood, unless you have the stone that
## strikes the spark (`Market.FIRESTONE`).
func _relight_cost() -> Dictionary:
	return {} if _bought.has(Market.FIRESTONE) else RELIGHT


## Fossils into the pouch, rising where they came from.
func _pay_fossils(count: int, at: Vector2) -> void:
	_bag.fossils += count
	Gain.pop(_entities, at, count, Market.icon(-1))
	_thought.think(&"fosil")
	_refresh_craft()


## A trader's stall, opened on the action key.
func _trade(trader: Trader) -> void:
	_player.face(trader.global_position - _player.position)
	_stall.open(trader.number, _bag.fossils, _bought)


## Bought at a stall: the fossils go, the thing is yours for good, and it
## changes what it changes from now on (`_wear_goods`).
func _buy(good: int) -> void:
	var price: int = Market.GOODS[good]["price"]
	if _bought.has(good) or _bag.fossils < price:
		return
	_bag.fossils -= price
	_bought[good] = true
	_wear_goods()
	_sound.play(&"recoger")
	_stall.show_state(_bag.fossils, _bought)
	_refresh_craft()


## What the market's goods change that is not asked for where it happens:
## how far beasts see you, and how fast you go.
func _wear_goods() -> void:
	Critter.charm = Market.FANG_SIGHT if _bought.has(Market.FANG) else 1.0
	_player.shod = Market.SANDALS_PACE if _bought.has(Market.SANDALS) else 1.0


func _refresh_craft() -> void:
	var missions := _missions()
	_craft.fossils = _bag.fossils
	_craft.show_state(_bag.tools, _bag.held, _energy, MAX_ENERGY, _day,
		_bag.sowing if _bag.held == Bag.GRAIN else Crop.NONE, missions, _bag.row(),
		_bag.places, _bag.placing if _bag.held == Bag.WORK else -1,
		_bag.eating if _bag.held == Bag.DISH else -1, _in_stores(), not _homes().is_empty())
	# What was cooked, made or taken down may be what the last slot shows.
	_show_seeds()


## Dako hears the bear is caught: the meat goes into your bag, as much as fits,
## and the rest onto his smokehouse's racks; the trap and the prints are gone.
func _bear_home(person: Villager) -> void:
	_bear["stage"] = Bear.DONE
	var trap: Work = _placed.get(_bear["den"])
	if trap:
		_placed.erase(_bear["den"])
		trap.queue_free()
	_show_bear()
	var room := _bag.room(&"meat")
	_bag.add(&"meat", Bear.MEAT)
	if Bear.MEAT > room:
		_bag.stored[&"meat"] = _bag.stored.get(&"meat", 0) + Bear.MEAT - room
	_show_stock(&"meat")
	_refresh_craft()
	Handover.throw(_entities, Handover.ICONS[&"meat"], person.position, _player.position)
	_pay_fossils(Market.HUNT_PAYS, person.position)
	person.say([["¡Lo tenemos! Después de tantos inviernos... Ya nadie tendrá que huir de este claro."],
		["Toma tu parte de la carne: lo que no te quepa está en mi ahumadero.", Bear.MEAT, &"meat"],
		["Y estos fósiles, que guardaba para quien lo cazara.", Market.HUNT_PAYS, Market.icon(-1)]])


## Puts every bone carried on the plinth: they fly to it, and it is drawn with
## them in place. The last one finishes the mammoth.
func _give_bones() -> void:
	var count: int = _statue["carried"]
	_statue["carried"] = 0
	_statue["given"] += count
	_player.face(_plinth.position - _player.position)
	_player.act(Player.GIVE)
	var last: Handover = null
	for i in count:
		last = Handover.throw(_entities, Statue.ICON, _player.position,
			_plinth.position + Vector2(0.0, -40.0), Handover.REACH + i * Handover.STAGGER)
	await last.landed
	if not _plinth:
		return
	_plinth.given = _statue["given"]
	var dust := Puff.of(Puff.STONE)
	dust.position = _plinth.position
	_entities.add_child(dust)
	_sound.play(&"recoger")
	_refresh_craft()
	if _plinth.finished():
		_pay_fossils(Market.HUNT_PAYS, _plinth.position)
		_plinth.say([["¡El mamut, entero otra vez! El clan vuelve a tener su orgullo.", Statue.ICON],
			["Entre sus huesos había fósiles: son tuyos.", Market.HUNT_PAYS, Market.icon(-1)]])
	else:
		_plinth.say([[Statue.BONES - _statue["given"], Statue.ICON]])


## Writes the game into the slot picked, under the name given, and says
## whether it took.
##
## Everything here is something this script already owns, which is the whole
## reason saving is short: what you carry and have made, what you did to the map
## (`_worked`, the furrows, what is growing back), what you built, where you are,
## and what time it is. What is *not* here is everything the world can answer
## again - the trees nobody felled, the river, the villagers at home - because
## asking again gives the same answer.
func _save(slot: int, title: String) -> void:
	var crops := {}
	for cell: Vector2i in _crops:
		var crop: Crop = _crops[cell]
		crops[cell] = [crop.kind] + crop.growth()
	var fires := {}
	for cell: Vector2i in _fires:
		fires[cell] = _fires[cell].nights()
	var bridges := []
	for bridge in _bridges:
		bridges.append([bridge.cells, bridge.step])
	var data := _bag.save()
	data.merge({
		# Indoors is not a place in the world, so a game saved there is saved at
		# the door.
		"at": _outside() if _indoors else _player.position,
		"heading": _player.heading(),
		"energy": _energy,
		"fed": _fed,
		"bought": _bought,
		"rested": _rested,
		"worked": _worked, "regrows": _regrows, "tilled": _tilled.keys(),
		"crops": crops, "fires": fires, "bridges": bridges,
		"house": _saved_building(_house),
		"sites": _saved_sites(),
		"clock": _clock.moment(), "said": _thought.said(),
		"lessons": _village.lessons, "seen_map": _seen_map,
		"hearth": _rooms[House.HOME].lit,
		"errands": _errands, "errand_done": _errand_done, "turned_down": _turned_down,
		"bear": _bear,
		"statue": _statue,
		"fed_day": _fed_day, "upset": _upset, "short_of": _short_of,
		"gathered": _village.gathered,
		"heard": _village.heard, "told_on": _told_on,
		"weather": _weather.kind,
		"placed": _placed.keys().reduce(func(out: Dictionary, cell: Vector2i) -> Dictionary:
			out[cell] = [_placed[cell].kind, _placed[cell].across, _placed[cell].flip]
			return out, {}),
	})
	if not SaveGame.write(slot, data, title):
		_quit.say("No se ha podido guardar.")
		return
	_slot = slot
	_title = title
	_quit.say("Guardada en el hueco %d." % (slot + 1))


## Puts a saved game back. Called from `_ready`, before the first frame, so the
## first stream already builds the world you left rather than a fresh one that
## then has to be corrected.
func _load(data: Dictionary) -> void:
	if data.is_empty():
		return
	_title = data["title"]
	_player.position = data["at"]
	_player.face(Vector2.from_angle(data["heading"] * TAU / Player.HEADINGS))
	_energy = data["energy"]
	# Games saved before hunger and sleep start fed and rested.
	_fed = data.get("fed", FED)
	_rested = data.get("rested", RESTED)
	_bought = data.get("bought", {})
	_wear_goods()
	# Before the clock, which announces the day: a game saved before the
	# upkeep has paid every dawn so far.
	_fed_day = data.get("fed_day", data["clock"][0])
	_upset = int(data.get("upset", Village.CONTENT))
	_short_of = data.get("short_of", {})
	_village.upset = _upset
	_village.gathered = data.get("gathered", {})
	_village.heard = data.get("heard", {})
	_told_on = data.get("told_on", {})
	_weather.restore(data.get("weather", Weather.CLEAR))
	_worked = data["worked"]
	_regrows = data["regrows"]
	# The clock before the crops, because a crop's age is the clock's time since
	# it was sown.
	var moment: Array = data["clock"]
	_clock.resume(moment[0], moment[1], moment[2])
	for cell: Vector2i in data["tilled"]:
		_tilled[cell] = true
		_ground.till(cell)
	for cell: Vector2i in data["crops"]:
		var saved: Array = data["crops"][cell]
		_place_crop(cell, saved[0], saved[1])
	for cell: Vector2i in data["fires"]:
		var fire: Campfire = _fires[cell] if _fires.has(cell) else _place_fire(cell)
		fire.resume(data["fires"][cell])
	for laid: Array in data["bridges"]:
		_place_bridge(laid[0], laid[1])
	# Games saved before Ruma's workshop have nothing of his set down.
	var placed: Dictionary = data.get("placed", {})
	# A work is `[kind, across, flip]`; games saved before fences were turned by
	# hand kept only the kind, and before they had four sides, not the flip.
	for cell: Vector2i in placed:
		var work: Variant = placed[cell]
		if work is Array:
			_place_work(work[0], cell, work[1], work.size() > 2 and work[2])
		else:
			_place_work(work, cell)
	# Games saved before Dako's bear have never heard of it.
	_bear = data.get("bear", {})
	_show_bear()
	_statue = data.get("statue", {})
	_show_statue()
	_restore_building(_house, data["house"])
	_thought.remember(data["said"])
	_village.lessons = data["lessons"]
	# A game saved with the house up from before the old man came for the house
	# rather than the first night in it.
	if _house.finished():
		_send_for_neighbours()
	var sites: Dictionary = data["sites"]
	for who: int in sites:
		_sites[who] = _found(Folk.KINDS[who]["builds"], sites[who][0])
		_restore_building(_sites[who], sites[who].slice(1))
	_seen_map = data["seen_map"]
	_hud.map_seen(_seen_map)
	_rooms[House.HOME].lit = data["hearth"]
	_bag.restore(data)
	# Games saved before the errands have none.
	_errands = data.get("errands", {})
	_errand_done = data.get("errand_done", {})
	_turned_down = data.get("turned_down", {})
	for who: int in _errands:
		if not _errands[who]["found"] and not _errands[who].has("wants"):
			_place_find(who)

	for resource in _bag.carried:
		_show_stock(resource)
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	_stand_in_front()
	_show_tools()
	_show_seeds()
	_refresh_craft()
```
<!-- /código -->

## Pensamientos y preguntas

Hay dos pensamientos nuevos con el fósil: `fosil`, el primero que te dan, que
te habla del mercado, y `mercado`, al llegar a él. También hay dos preguntas
más en la pestaña de preguntas.

<!-- código: scripts/bubble.gd -->
**`scripts/bubble.gd`** (cambios)

```gdscript
const GLYPHS := [&"house", &"wood", &"stone", &"herb", &"plot", &"arrow", &"plus",
	&"axe", &"pick", &"hoe", &"rod", &"fire", &"sleep", &"energy", &"full", &"tired",
	&"spear", &"meat", &"hello", &"bag", &"store", &"fist", &"oak", &"obsidian", &"flax", &"resin",
	&"yew", &"stamina", &"hunger", &"roast_meat", &"roast_fish", &"drowsy", &"paws", &"fossil"]
```
<!-- /código -->

<!-- código: scripts/thought.gd -->
**`scripts/thought.gd`** (cambios)

```gdscript
## Every thought the game has, in roughly the order you meet them.
##
## Each is thought in pictures, `draws` - `Bubble.GLYPHS`, left to right - and
## its `text` is only what they mean, for whoever reads this table: he has no
## words to think them in.
const HINTS := {
	&"mala_noche": {"says": "Vaya noche he pasado... Tres días huyendo de la crecida que se llevó mi campamento, y otra noche al raso. Dormiría mejor en una casa.",
		"draws": [&"tired", &"arrow", &"house"]},
	&"fuego": {"says": "Este fuego arde y no hay nadie a su lado. Alguien lo aviva cada noche... pero ¿quién?",
		"draws": [&"fire"]},
	&"casa": {"says": "Agua cerca, leña de sobra y un fuego que no se apaga. Creo que este es un buen lugar para asentarme y construir mi casa.",
		"draws": [&"plot", &"arrow", &"house"]},
	&"golpear_wood": {"says": "Si lo golpeo fuerte {gather}, seguro que me da madera.",
		"draws": [&"fist", &"arrow", &"wood"], "key": &"gather", "word": "Golpear"},
	&"golpear_stone": {"says": "Si la golpeo fuerte {gather}, seguro que me da piedra.",
		"draws": [&"fist", &"arrow", &"stone"], "key": &"gather", "word": "Golpear"},
	&"empezar": {"says": "Con estos materiales puedo empezar a construir {gather}.",
		"draws": [&"bag", &"arrow", &"plot"], "key": &"gather", "word": "Entregar"},
	&"mapa": {"says": "Me estoy alejando mucho. Miraré el mapa {map} para no perderme.",
		"draws": [preload("res://assets/ui/icon_map.png")], "key": &"map"},
	&"hambre": {"says": "Tengo hambre. Pescado o carne, mejor asados en un fuego {gather}, o un plato del cocinero.",
		"draws": [&"hunger", &"arrow", &"roast_fish", &"plus", &"roast_meat"]},
	&"crudo": {"says": "Crudo llena poco. Asado junto a un fuego llenaría mucho más.",
		"draws": [&"meat", &"arrow", &"fire", &"arrow", &"roast_meat"]},
	&"sueno": {"says": "Se me cierran los ojos. O duermo junto a un fuego {gather}, o caeré rendido donde esté.",
		"draws": [&"drowsy", &"arrow", &"fire", &"plus", &"sleep"]},
	&"fosil": {"says": "Una concha de piedra. Dicen que en el mercado de la costa, al final del camino del sur, las cambian por cosas raras.",
		"draws": [&"fossil", &"arrow", &"bag"]},
	&"mercado": {"says": "El mercado. Aquí no quieren madera ni piedra: solo fósiles {gather}.",
		"draws": [&"hello", &"plus", &"fossil"]},
	&"homoterio": {"says": "¡Un homoterio! Corre {run}, que a la carrera no me alcanza; agachado {sneak} no me ve hasta tenerme encima.",
		"draws": [&"paws", &"arrow", &"stamina"]},
	&"sin_aliento": {"says": "Sin aliento. Andando lo recupero; hasta entonces, nada de correr.",
		"draws": [&"stamina", &"arrow", &"tired"]},
	&"cueva": {"says": "Qué oscuro. Aquí dentro la roca esconde obsidiana y piedra para picar {gather}.",
		"draws": [&"pick", &"arrow", &"obsidian", &"plus", &"stone"]},
	&"cimientos": {"says": "Ya tengo para el suelo. Lo llevo al sitio marcado y lo entrego {gather}.",
		"draws": [&"stone", &"plus", &"wood", &"arrow", &"plot"]},
	&"cansado": {"says": "Estoy agotado. Tengo que dormir {gather} junto a una hoguera: la del pueblo siempre arde.",
		"draws": [&"tired", &"arrow", &"fire", &"plus", &"sleep"]},
	&"junto_al_fuego": {"draws": [&"fire", &"plus", &"sleep", &"arrow", &"full"],
		"text": "Durmiendo junto al fuego las recupero todas."},
	&"casa_hecha": {"says": "Esto ya sí que es una casa. Ahora podré descansar dentro.",
		"draws": [&"house"]},
	&"dentro": {"says": "Aquí dentro estoy a cubierto. Si enciendo el hogar {gather}, podré descansar.",
		"draws": [&"fire", &"plus", &"house", &"arrow", &"sleep"]},
	&"hogar": {"says": "Con un poco de madera enciendo el fuego {gather}.",
		"draws": [&"wood", &"arrow", &"fire"], "key": &"gather", "word": "Encender"},
	&"dormir_casa": {"says": "Durmiendo {gather} junto al fuego, bajo mi techo, recupero todas las fuerzas.",
		"draws": [&"house", &"plus", &"sleep", &"arrow", &"full"], "key": &"gather",
		"word": "Dormir"},
	&"comer": {"says": "Cuando me falten fuerzas, lo cojo del inventario {craft} y me lo como {gather}.",
		"draws": [preload("res://assets/ui/icon_dish_3.png"), &"arrow", &"energy"],
		"key": &"craft"},
	&"obras": {"says": "Lo que me hace Ruma lo llevo en el inventario {craft}: lo cojo y lo pongo {gather} donde quiera. Con el hacha lo desmonto.",
		"draws": [&"bag", &"arrow", &"plot"],
		"key": &"craft"},
	&"valla": {"says": "La valla la giro con {rotate} o con la rueda del ratón, y la pongo {gather} donde la veo.",
		"draws": [&"wood", &"arrow", &"plot"], "key": &"gather", "word": "Poner valla"},
}
```
<!-- /código -->

<!-- código: scripts/instructions.gd -->
**`scripts/instructions.gd`**

```gdscript
extends CanvasLayer

## The keys, from the menu, and the questions somebody stuck asks (`FAQ`). A table rather than a paragraph, and the table is
## data, so adding a key is a line here and nothing else.
##
## It is no longer where you learn them, though - that is `thought.gd`, which
## tells you about a key at the moment it would be useful. This is the reference
## you come back to. `E` is one line: what it does depends on where you are and
## what you hold, and the action button always says it, so listing every case
## here was a second copy of that button that could only fall out of step.

## Every key and what it does, in the order you meet them.
const KEYS := [
	["WASD / flechas", "Andar por el mundo"],
	["Mayús", "Correr, mientras la tengas pulsada (gasta aguante)"],
	["C", "Agacharse y andar a hurtadillas, o volver a andar"],
	["Clic izquierdo", "Ir hasta allí"],
	["Clic derecho", "Actuar, como la E, sobre lo que tengas al lado"],
	["E", "Actuar: lo que diga el botón de acción, abajo a la derecha"],
	["0 - 7", "Coger de la barra: manos vacías, una herramienta o el grano"],
	["M", "Mirar el mapa del mundo y dónde estás"],
	["I", "Abrir el inventario: personaje, mochila y semillas"],
	["R / rueda", "Girar la valla que llevas en las manos"],
	["Esc", "Volver al menú, o cerrar lo que esté abierto"],
]

## What the game does not say on its own, or says once and you missed: a
## question and its answer, a row each, under the second tab. It is the one
## place that explains how a thing works rather than which key does it, so it
## is written for somebody stuck, in the order they are likely to get stuck.
const FAQ := [
	["¿Cómo giro una valla?",
		"Coge la valla del inventario (I) para llevarla en las manos. Con la R o la rueda del ratón da la vuelta a los cuatro lados de la casilla; la sombra verde dice dónde irá, y la pones con la E o con el clic derecho. Con el hacha la vuelves a recoger."],
	["¿Cómo llegan los demás personajes?",
		"Urko llega cuando terminas tu casa. Cada vez que alguien te enseña su herramienta, al rato viene el siguiente: Tarsa, Ameka, Bruk, Ruma y Dako. Brak, el cocinero, llega después de tu primera cosecha. Siempre vienen a tu puerta: si no aparecen, vuelve a casa."],
	["¿Qué quiere decir la admiración sobre alguien?",
		"Que tiene algo para ti: un oficio que enseñarte, un encargo o una tarea. La admiración también sale en el mapa y en el minimapa."],
	["¿Cómo hago un encargo?",
		"Cuando un vecino tiene un encargo, te pide algo nuevo para su oficio, como tejo, obsidiana o lino, y te ofrece llevarte. Pulsa la E (Ir con...) y te acompaña hasta allí en ese momento; si te quedas atrás, te espera. Allí te espera también mientras lo coges, y se lo das sin volver al pueblo. Si te vas sin aceptar, te lo vuelve a pedir al día siguiente. Los encargos no salen en el mapa: el camino te lo enseña él."],
	["¿Para qué hablo con los vecinos?",
		"Para conocerlos. Cada día que hablas con alguien que ya vive en el pueblo te cuenta un poco más de su historia, y tú le contestas; cuando no le queda nada que contar, te dice lo que le pasa por la cabeza, según el tiempo o la hora. Al pasar a su lado te saludan, de uno en uno, cuando acaban su trabajo charlan entre ellos, y al atardecer, junto a la hoguera, cuentan historias si te sientas cerca."],
	["¿Cómo aprendo a hacer herramientas?",
		"Habla con quien la enseña: te dice qué materiales necesita. Vuelve con ellos y dáselos con la E. Después te pedirá ayuda con su casa, y en su banco te hará las herramientas que sabe."],
	["¿Cómo levanto un edificio?",
		"Acércate a su solar: el tablón dice lo que falta. Con la E le das lo que lleves (también lo que tengas en los almacenes) y, cuando no falte nada, otra E lo levanta."],
	["¿Cómo come el pueblo?",
		"Cada vecino con casa gasta algo de los almacenes, nunca de tu mochila: madera y piedra por cada casa en pie; pescado, carne y algo del campo por cada vecino. Se cobra al amanecer. El marcador junto al reloj dice lo que se come al día y, entre paréntesis, lo que hay guardado; haz clic en él para ver todos los almacenes. Si mañana va a faltar algo, el marcador lo pone en rojo con un aviso, y al atardecer te lo digo."],
	["¿Qué traen los vecinos al pueblo?",
		"Cada uno trae cinco cargas al día de lo suyo (menos, y más despacio, si el pueblo pasa hambre): Urko y Ruma madera, Tarsa piedra, Ameka pescado, Bruk hierba y Dako carne. Cada carga sale en el marcador del pueblo con un +1. Después pasean, van al estanque o charlan."],
	["¿Por qué hay una nube sobre los vecinos?",
		"El pueblo está enfadado: dos amaneceres seguidos faltó algo en los almacenes. El primero sólo se queda descontento y trabaja más despacio; enfadado trabaja aún menos, no da encargos ni te ayuda a construir. Llena lo que falta: el primer amanecer en que coman todo, se les pasa."],
	["¿Cómo guardo cosas en un almacén?",
		"Entra en el edificio terminado y pulsa la E junto al montón cuando se ilumine. Lo guardado se gasta igual que lo de la mochila, en cualquier sitio."],
	["¿Por qué no me cabe más en la mochila?",
		"La mochila tiene 8 huecos, y en cada uno cabe una pila de hasta 20 de una sola cosa: material, semilla, cosecha, plato, obra o hallazgo. En el pueblo, el botón Guardar todo del inventario lleva cada cosa a su almacén; lo guardado se gasta igual que lo de la mochila. Bruk te cose sacos con más: 16 y luego 24."],
	["Me he quedado sin fuerzas.",
		"Duerme con la E junto a una hoguera encendida (la del pueblo nunca se apaga) o en tu casa con el hogar encendido. Comer un plato de Brak o sentarte en un banco también te devuelve fuerzas."],
	["¿Cómo siembro?",
		"Con la azada ara una casilla de la llanura o de la marisma. Coge el grano (el 7, o desde el inventario) y pulsa la E sobre el surco. Los cultivos crecen con los días, también mientras duermes."],
	["¿Cómo cruzo el río?",
		"Por los vados, donde el agua cubre poco, o tendiendo un puente con la E desde la orilla: cada casilla cuesta madera."],
	["¿Dónde está cada vecino?",
		"En el minimapa son puntos ocres, y en el mapa (M) se ven enteros. De noche duermen en casa."],
	["¿Cómo corro y para qué sirve ir agachado?",
		"Con Mayús pulsada corres casi el doble de rápido, pero gastas aguante (la barra azul del pie) y algo de energía. Se recupera solo poco después de parar; si la vacías, no puedes correr hasta que vuelva un poco, y andas más despacio. Cansado no se puede correr. Con la C te agachas y andas despacio: los animales, el oso y el homoterio no te ven hasta tenerte muy cerca."],
	["¿Qué son las barras de abajo?",
		"Cuatro: la energía (el rayo), el aguante para correr (el pie), el hambre (el cuenco) y el sueño (la luna). Se ponen rojas cuando queda poco."],
	["¿Cómo como?",
		"El hambre baja sola con el tiempo, y más durante la noche. Coge un pescado o un trozo de carne del inventario: junto a un fuego encendido la E lo asa, y lejos de un fuego te lo comes crudo, que llena poco. Lo asado y los platos del cocinero se comen con la E y llenan mucho más, y además dan energía. Con el hambre a cero, pierdes energía poco a poco."],
	["¿Y si no duermo?",
		"El sueño también baja solo. Dormir junto a un fuego lo llena del todo, y descansar en un banco un poco. Si llega a cero, te quedas dormido donde estés y despiertas al día siguiente con poca energía, porque en el suelo y sin fuego no se descansa."],
	["¿Qué es el homoterio?",
		"Un gran felino de colmillos de sable que cada día ronda un sitio distinto, lejos del pueblo. No se puede cazar: si te ve, te persigue, más rápido de lo que andas pero más despacio de lo que corres. Corre o pásale agachado. Si te alcanza, el zarpazo cuesta energía."],
	["¿Hay cuevas?",
		"Tres, al pie de los riscos grandes: entras andando por la boca. Dentro está oscuro y los pasillos son un laberinto; en los fondos sin salida hay rocas y obsidiana que picar (mejor con el pico). Lo que picas vuelve a estar a los tres días. Para salir, vuelve al pasillo por el que entraste, donde entra la luz del día."],
	["¿Llueve?",
		"Cada día hay una posibilidad entre diez de que llueva, hasta el amanecer siguiente. El reloj lo dice. Por ahora la lluvia no cambia nada más."],
	["¿Para qué sirven los fósiles?",
		"Son la moneda del mercado. Te los dan a veces al terminar un encargo, al cazar el oso, al acabar el mamut, y aparecen de vez en cuando en las rocas de las cuevas. Cuántos llevas lo dice el inventario (I), junto a la mochila."],
	["¿Dónde está el mercado y qué venden?",
		"En la costa del sureste, al final del camino del sur: tres puestos alrededor de un fuego que nunca se apaga. Habla con un mercader con la E. Venden cosas raras que se compran una vez y valen para siempre: un odre (recuperas antes el aliento), un amuleto de colmillo (las fieras te ven desde menos lejos), una piedra de fuego (enciendes hogueras sin madera) y unas sandalias (andas y corres más deprisa)."],
]

const KEY_TONE := Color(1.00, 0.87, 0.55)
## How wide an answer is wrapped, and how tall the list of questions may grow
## before it scrolls.
const FAQ_WIDTH := 520.0
const FAQ_TALL := 330.0
## The tabs' pictures, PixelLab's like the menu's: a handprint on a stone for
## the keys, a question mark cut in one for the questions.
const TAB_ICONS := [preload("res://assets/ui/icon_menu_keys.png"),
	preload("res://assets/ui/icon_menu_faq.png")]

@onready var _table: GridContainer = $Center/Panel/Box/Table
@onready var _back: Button = $Center/Panel/Box/Back

var _was_focused: Control = null
## The two tabs, the keys and the questions, and the list under the second.
var _tabs: HBoxContainer
var _faq: ScrollContainer


func _ready() -> void:
	visible = false
	_back.pressed.connect(close)
	for row in KEYS:
		var key := Label.new()
		key.text = row[0]
		key.modulate = KEY_TONE
		_table.add_child(key)
		var what := Label.new()
		what.text = row[1]
		_table.add_child(what)
	_build_faq()
	_show(false)


## The tabs over the table and the questions under it, built here rather than
## in the scene: they are a list of rows like the keys.
func _build_faq() -> void:
	var box := _table.get_parent()
	_tabs = HBoxContainer.new()
	_tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	_tabs.add_theme_constant_override("separation", 8)
	for tab: Array in [["Teclas", false], ["Preguntas", true]]:
		var button := Button.new()
		button.text = tab[0]
		button.icon = TAB_ICONS[int(tab[1])]
		button.toggle_mode = true
		button.pressed.connect(_show.bind(tab[1]))
		_tabs.add_child(button)
	box.add_child(_tabs)
	box.move_child(_tabs, _table.get_index())
	_faq = ScrollContainer.new()
	_faq.custom_minimum_size = Vector2(FAQ_WIDTH + 16.0, FAQ_TALL)
	_faq.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 3)
	for row: Array in FAQ:
		var question := Label.new()
		question.text = row[0]
		question.modulate = KEY_TONE
		list.add_child(question)
		var answer := Label.new()
		answer.text = row[1]
		answer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		answer.custom_minimum_size.x = FAQ_WIDTH
		list.add_child(answer)
		list.add_child(Control.new())
	_faq.add_child(list)
	box.add_child(_faq)
	box.move_child(_faq, _table.get_index() + 1)


## One tab or the other: the keys, or the questions.
func _show(questions: bool) -> void:
	_table.visible = not questions
	_faq.visible = questions
	_faq.scroll_vertical = 0
	for i in _tabs.get_child_count():
		var button: Button = _tabs.get_child(i)
		button.set_pressed_no_signal(i == int(questions))


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event.is_action_pressed("ui_cancel"):
		return
	close()
	# Consumed, or the same Escape would go on to open the quit dialog.
	get_viewport().set_input_as_handled()


func open() -> void:
	# Remember what had the keyboard, so closing this hands it back rather than
	# leaving the menu with nothing selected.
	_was_focused = get_viewport().gui_get_focus_owner()
	visible = true
	_show(false)
	_back.grab_focus()


func close() -> void:
	visible = false
	if _was_focused:
		_was_focused.grab_focus()
```
<!-- /código -->

## Pruébalo

Haz un encargo y entrega lo que te piden: la mitad de las veces te dan uno o
dos fósiles. Abre el mapa, sigue el camino del sur hasta el final y gira
hacia la costa. Habla con Grun y compra las sandalias: lo notarás al andar
de vuelta.
