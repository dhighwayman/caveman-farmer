# 60 - La mochila en columnas: en la esquina, lo que comparte hueco en la bolsa
# va en una columna, y las semillas cuentan como un recurso más (lo que no cabe
# se pierde, sin rechazar la cosecha). La energía sale de la barra rápida a su
# lado, y el 7 es lo que llevas para gastar: semilla, un plato o una obra.
# Y el menú de Esc lleva iconos, como el de inicio.

CUTS = {
    "scenes/hud.tscn": [
        cut('''[node name="Bag" type="HBoxContainer" parent="Panel/Box"]
layout_mode = 2
theme_override_constants/separation = 6

[node name="Sign" type="TextureRect" parent="Panel/Box/Bag"]
custom_minimum_size = Vector2(14, 15)
layout_mode = 2
size_flags_vertical = 0
texture = SubResource("AtlasTexture_bag")
expand_mode = 1
stretch_mode = 5

[node name="Timber" type="VBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 1

[node name="Wood" type="HBoxContainer" parent="Panel/Box/Bag/Timber"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Timber/Wood"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2
texture = ExtResource("2_wood")
expand_mode = 1
stretch_mode = 5

[node name="Count" type="Label" parent="Panel/Box/Bag/Timber/Wood"]
custom_minimum_size = Vector2(30, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Oak" type="HBoxContainer" parent="Panel/Box/Bag/Timber"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Timber/Oak"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2
texture = ExtResource("15_oak")
expand_mode = 1
stretch_mode = 5

[node name="Count" type="Label" parent="Panel/Box/Bag/Timber/Oak"]
custom_minimum_size = Vector2(30, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Yew" type="HBoxContainer" parent="Panel/Box/Bag/Timber"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Timber/Yew"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2
texture = ExtResource("19_yew")
expand_mode = 1
stretch_mode = 5

[node name="Count" type="Label" parent="Panel/Box/Bag/Timber/Yew"]
custom_minimum_size = Vector2(30, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Gap" type="Control" parent="Panel/Box/Bag/Timber"]
layout_mode = 2
size_flags_vertical = 3

[node name="Rule" type="HSeparator" parent="Panel/Box/Bag/Timber"]
layout_mode = 2

[node name="Total" type="Label" parent="Panel/Box/Bag/Timber"]
layout_mode = 2
text = "0/10"
horizontal_alignment = 2

[node name="Line1" type="VSeparator" parent="Panel/Box/Bag"]
layout_mode = 2

[node name="Rock" type="VBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 1

[node name="Stone" type="HBoxContainer" parent="Panel/Box/Bag/Rock"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Rock/Stone"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2
texture = ExtResource("3_stone")
expand_mode = 1
stretch_mode = 5

[node name="Count" type="Label" parent="Panel/Box/Bag/Rock/Stone"]
custom_minimum_size = Vector2(30, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Obsidian" type="HBoxContainer" parent="Panel/Box/Bag/Rock"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Rock/Obsidian"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2
texture = ExtResource("16_obsidian")
expand_mode = 1
stretch_mode = 5

[node name="Count" type="Label" parent="Panel/Box/Bag/Rock/Obsidian"]
custom_minimum_size = Vector2(30, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Resin" type="HBoxContainer" parent="Panel/Box/Bag/Rock"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Rock/Resin"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2
texture = ExtResource("17_resin")
expand_mode = 1
stretch_mode = 5

[node name="Count" type="Label" parent="Panel/Box/Bag/Rock/Resin"]
custom_minimum_size = Vector2(30, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Gap" type="Control" parent="Panel/Box/Bag/Rock"]
layout_mode = 2
size_flags_vertical = 3

[node name="Rule" type="HSeparator" parent="Panel/Box/Bag/Rock"]
layout_mode = 2

[node name="Total" type="Label" parent="Panel/Box/Bag/Rock"]
layout_mode = 2
text = "0/10"
horizontal_alignment = 2

[node name="Line2" type="VSeparator" parent="Panel/Box/Bag"]
layout_mode = 2

[node name="Greens" type="VBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 1

[node name="Herb" type="HBoxContainer" parent="Panel/Box/Bag/Greens"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Greens/Herb"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2
texture = ExtResource("4_herb")
expand_mode = 1
stretch_mode = 5

[node name="Count" type="Label" parent="Panel/Box/Bag/Greens/Herb"]
custom_minimum_size = Vector2(30, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Flax" type="HBoxContainer" parent="Panel/Box/Bag/Greens"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Greens/Flax"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2
texture = ExtResource("18_flax")
expand_mode = 1
stretch_mode = 5

[node name="Count" type="Label" parent="Panel/Box/Bag/Greens/Flax"]
custom_minimum_size = Vector2(30, 0)
layout_mode = 2
text = "0"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Gap" type="Control" parent="Panel/Box/Bag/Greens"]
layout_mode = 2
size_flags_vertical = 3

[node name="Rule" type="HSeparator" parent="Panel/Box/Bag/Greens"]
layout_mode = 2

[node name="Total" type="Label" parent="Panel/Box/Bag/Greens"]
layout_mode = 2
text = "0/10"
horizontal_alignment = 2

[node name="Line3" type="VSeparator" parent="Panel/Box/Bag"]
layout_mode = 2

[node name="Food" type="VBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 1

[node name="Fish" type="HBoxContainer" parent="Panel/Box/Bag/Food"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Food/Fish"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2
texture = ExtResource("8_fish")
expand_mode = 1
stretch_mode = 5

[node name="Count" type="Label" parent="Panel/Box/Bag/Food/Fish"]
custom_minimum_size = Vector2(30, 0)
layout_mode = 2
text = "0/10"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Meat" type="HBoxContainer" parent="Panel/Box/Bag/Food"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Food/Meat"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2
texture = ExtResource("12_meat")
expand_mode = 1
stretch_mode = 5

[node name="Count" type="Label" parent="Panel/Box/Bag/Food/Meat"]
custom_minimum_size = Vector2(30, 0)
layout_mode = 2
text = "0/10"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Line4" type="VSeparator" parent="Panel/Box/Bag"]
layout_mode = 2

[node name="Grain" type="VBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 1

[node name="Trigo" type="HBoxContainer" parent="Panel/Box/Bag/Grain"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="Control" parent="Panel/Box/Bag/Grain/Trigo"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2

[node name="Count" type="Label" parent="Panel/Box/Bag/Grain/Trigo"]
custom_minimum_size = Vector2(30, 0)
layout_mode = 2
text = "0/10"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Cebada" type="HBoxContainer" parent="Panel/Box/Bag/Grain"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="Control" parent="Panel/Box/Bag/Grain/Cebada"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2

[node name="Count" type="Label" parent="Panel/Box/Bag/Grain/Cebada"]
custom_minimum_size = Vector2(30, 0)
layout_mode = 2
text = "0/10"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Lentejas" type="HBoxContainer" parent="Panel/Box/Bag/Grain"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="Control" parent="Panel/Box/Bag/Grain/Lentejas"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2

[node name="Count" type="Label" parent="Panel/Box/Bag/Grain/Lentejas"]
custom_minimum_size = Vector2(30, 0)
layout_mode = 2
text = "0/10"
horizontal_alignment = 2
vertical_alignment = 1

[node name="Guisantes" type="HBoxContainer" parent="Panel/Box/Bag/Grain"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="Control" parent="Panel/Box/Bag/Grain/Guisantes"]
custom_minimum_size = Vector2(14, 12)
layout_mode = 2

[node name="Count" type="Label" parent="Panel/Box/Bag/Grain/Guisantes"]
custom_minimum_size = Vector2(30, 0)
layout_mode = 2
text = "0/10"
horizontal_alignment = 2
vertical_alignment = 1

''',
            '''[node name="Bag" type="HBoxContainer" parent="Panel/Box"]
layout_mode = 2
theme_override_constants/separation = 8

[node name="Sign" type="TextureRect" parent="Panel/Box/Bag"]
layout_mode = 2
texture = SubResource("AtlasTexture_bag")
stretch_mode = 3

[node name="Wood" type="HBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Wood"]
layout_mode = 2
texture = ExtResource("2_wood")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Bag/Wood"]
layout_mode = 2
text = "0/10"
vertical_alignment = 1

[node name="Oak" type="HBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Oak"]
layout_mode = 2
texture = ExtResource("15_oak")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Bag/Oak"]
layout_mode = 2
text = "0/10"
vertical_alignment = 1

[node name="Yew" type="HBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Yew"]
layout_mode = 2
texture = ExtResource("19_yew")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Bag/Yew"]
layout_mode = 2
text = "0/10"
vertical_alignment = 1

[node name="Stone" type="HBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Stone"]
layout_mode = 2
texture = ExtResource("3_stone")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Bag/Stone"]
layout_mode = 2
text = "0/10"
vertical_alignment = 1

[node name="Obsidian" type="HBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Obsidian"]
layout_mode = 2
texture = ExtResource("16_obsidian")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Bag/Obsidian"]
layout_mode = 2
text = "0/10"
vertical_alignment = 1

[node name="Resin" type="HBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Resin"]
layout_mode = 2
texture = ExtResource("17_resin")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Bag/Resin"]
layout_mode = 2
text = "0/10"
vertical_alignment = 1

[node name="Herb" type="HBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Herb"]
layout_mode = 2
texture = ExtResource("4_herb")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Bag/Herb"]
layout_mode = 2
text = "0/10"
vertical_alignment = 1

[node name="Flax" type="HBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Flax"]
layout_mode = 2
texture = ExtResource("18_flax")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Bag/Flax"]
layout_mode = 2
text = "0/10"
vertical_alignment = 1

[node name="Fish" type="HBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Fish"]
layout_mode = 2
texture = ExtResource("8_fish")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Bag/Fish"]
layout_mode = 2
text = "0/10"
vertical_alignment = 1

[node name="Meat" type="HBoxContainer" parent="Panel/Box/Bag"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Icon" type="TextureRect" parent="Panel/Box/Bag/Meat"]
layout_mode = 2
texture = ExtResource("12_meat")
stretch_mode = 3

[node name="Count" type="Label" parent="Panel/Box/Bag/Meat"]
layout_mode = 2
text = "0/10"
vertical_alignment = 1

'''),
        cut('''theme_override_constants/separation = 10

[node name="Hands" type="HBoxContainer" parent="Hotbar/Rows/Bar"]
layout_mode = 2
''',
            '''theme_override_constants/separation = 10

[node name="Energy" type="Control" parent="Hotbar/Rows/Bar"]
custom_minimum_size = Vector2(120, 30)
layout_mode = 2
size_flags_vertical = 4
script = ExtResource("5_energy")

[node name="Hands" type="HBoxContainer" parent="Hotbar/Rows/Bar"]
layout_mode = 2
'''),
        cut('''script = ExtResource("7_row")
holds = 2

[node name="Vigor" type="PanelContainer" parent="."]

[node name="Energy" type="Control" parent="Vigor"]
custom_minimum_size = Vector2(96, 30)
layout_mode = 2
script = ExtResource("5_energy")

[node name="Do" type="PanelContainer" parent="."]
''',
            '''script = ExtResource("7_row")
holds = 2

[node name="Do" type="PanelContainer" parent="."]
'''),
    ],
    "scripts/hud.gd": [
        cut('''## One count of each material in the corner, behind the picture of the bag
## (`Bubble.GLYPHS`' `bag`): what is on his back out of how much he can carry,
## which decides whether he can pick up one more. A column for each part of the
## bag (`Bag.SHARES`: the woods, the stones, the herbs), each material's count
## down it and, under a rule, how full the part is; then the food, then the
## grain of each crop - seed is carried like anything else, so it is counted
## like anything else. Lines between the columns, numbers flush right and the
## pictures at half their size keep it a table rather than a heap. What is
## put by in the buildings is told where it is - the heap in the room, the
## inventory - and a price is paid out of both all the same; a second row of
## numbers in the corner was one more thing to read while walking for
## something you only need to know at a bench.

## Forwarded from the quick bar, so `main.gd` hears about a slot being clicked
## without having to know the HUD's node names: a tool, or `Toolkit.NONE` for
## the hands; and the last slot, whatever `main.gd` has put in it.
signal tool_picked(kind: int)
signal item_picked

## The gap between the quick bar and the energy beside it.
const BESIDE := 10.0

## How long the screen takes to go black when you lie down, and to come back.
''',
            '''## One count of each material in the corner, behind the picture of the bag
## (`Bubble.GLYPHS`' `bag`): what is on his back out of how much he can carry,
## which decides whether he can pick up one more. What is put by in the
## buildings is told where it is - the heap in the room, the inventory - and a
## price is paid out of both all the same; a second row of numbers in the
## corner was one more thing to read while walking for something you only
## need to know at a bench.

## Forwarded from the quick bar, so `main.gd` hears about a slot being clicked
## without having to know the HUD's node names: a tool, `Toolkit.NONE` for the
## hands, `Bag.GRAIN` for the seed.
signal tool_picked(kind: int)

## How long the screen takes to go black when you lie down, and to come back.
'''),
        cut('''
@onready var _bag := {
	&"wood": $Panel/Box/Bag/Timber/Wood/Count,
	&"oak": $Panel/Box/Bag/Timber/Oak/Count,
	&"yew": $Panel/Box/Bag/Timber/Yew/Count,
	&"stone": $Panel/Box/Bag/Rock/Stone/Count,
	&"obsidian": $Panel/Box/Bag/Rock/Obsidian/Count,
	&"resin": $Panel/Box/Bag/Rock/Resin/Count,
	&"herb": $Panel/Box/Bag/Greens/Herb/Count,
	&"flax": $Panel/Box/Bag/Greens/Flax/Count,
	&"fish": $Panel/Box/Bag/Food/Fish/Count,
	&"meat": $Panel/Box/Bag/Food/Meat/Count,
}
## A shared part of the bag (`Bag.SHARES`' part, the first material of it) ->
## the line under its column saying how full it is.
@onready var _totals := {
	&"wood": $Panel/Box/Bag/Timber/Total,
	&"stone": $Panel/Box/Bag/Rock/Total,
	&"herb": $Panel/Box/Bag/Greens/Total,
}
## Crop -> its grain's count, the same "n/carry" as a material.
@onready var _grain := {
	Crop.TRIGO: $Panel/Box/Bag/Grain/Trigo/Count,
	Crop.CEBADA: $Panel/Box/Bag/Grain/Cebada/Count,
	Crop.LENTEJA: $Panel/Box/Bag/Grain/Lentejas/Count,
	Crop.GUISANTE: $Panel/Box/Bag/Grain/Guisantes/Count,
}
@onready var _short: Label = $Panel/Box/Short
@onready var _energy: EnergyBar = $Vigor/Energy
@onready var _panel: Control = $Panel
@onready var _vigor: Control = $Vigor
@onready var _bar: Control = $Hotbar
@onready var _dial: Control = $Clock/Box/Dial
@onready var _day: Label = $Clock/Box/Text/Day
''',
            '''
@onready var _bag := {
	&"wood": $Panel/Box/Bag/Wood/Count,
	&"oak": $Panel/Box/Bag/Oak/Count,
	&"yew": $Panel/Box/Bag/Yew/Count,
	&"stone": $Panel/Box/Bag/Stone/Count,
	&"obsidian": $Panel/Box/Bag/Obsidian/Count,
	&"resin": $Panel/Box/Bag/Resin/Count,
	&"herb": $Panel/Box/Bag/Herb/Count,
	&"flax": $Panel/Box/Bag/Flax/Count,
	&"fish": $Panel/Box/Bag/Fish/Count,
	&"meat": $Panel/Box/Bag/Meat/Count,
}
@onready var _short: Label = $Panel/Box/Short
@onready var _energy: EnergyBar = $Hotbar/Rows/Bar/Energy
@onready var _dial: Control = $Clock/Box/Dial
@onready var _day: Label = $Clock/Box/Text/Day
'''),
        cut('''	"Construir": &"house", "Cosechar": &"herb", "Encender": &"fire", "Dormir": &"sleep",
	"Pescar": &"rod", "Sembrar": &"plot", "Arar": &"hoe", "Puente": &"wood",
	"Guardar": &"store", "Golpear": &"fist", "Comer": &"energy",
}

''',
            '''	"Construir": &"house", "Cosechar": &"herb", "Encender": &"fire", "Dormir": &"sleep",
	"Pescar": &"rod", "Sembrar": &"plot", "Arar": &"hoe", "Puente": &"wood",
	"Guardar": &"store", "Golpear": &"fist",
}

'''),
        cut('''	_hotbar.tool_picked.connect(tool_picked.emit)
	_hands.tool_picked.connect(tool_picked.emit)
	_seedbar.tool_picked.connect(func(_crop: int) -> void: item_picked.emit())
	# The energy is its own panel, left of the quick bar rather than in it: what
	# you have left in you is not one of the things in your hands.
	_bar.item_rect_changed.connect(_beside_bar)
	_vigor.resized.connect(_beside_bar)
	_beside_bar.call_deferred()
	# The grain's pictures are drawn, as the seed slot's are (`Crop.draw_seeds`),
	# at half the size, like every picture in the corner.
	for kind: int in _grain:
		var icon: Control = _grain[kind].get_parent().get_node(^"Icon")
		icon.draw.connect(func() -> void:
			icon.draw_set_transform(Vector2.ZERO, 0.0, Vector2(0.5, 0.5))
			Crop.draw_seeds(icon, kind, Rect2(Vector2.ZERO, icon.size * 2.0)))


## Puts the energy's panel just left of the quick bar, as tall as it, so the
## two read as one line along the bottom. The bar is centred and the energy is
## not part of it, so it follows the bar rather than pushing it off the middle.
func _beside_bar() -> void:
	var width := _vigor.get_combined_minimum_size().x
	_vigor.size = Vector2(width, _bar.size.y)
	_vigor.position = Vector2(_bar.position.x - width - BESIDE, _bar.position.y)


''',
            '''	_hotbar.tool_picked.connect(tool_picked.emit)
	_hands.tool_picked.connect(tool_picked.emit)
	_seedbar.tool_picked.connect(func(_crop: int) -> void: tool_picked.emit(Bag.GRAIN))


'''),
        cut('''

## How full a shared part of the bag is (`part`, its first material), under
## its column. It flashes only when it changed.
func show_part(part: StringName, load: String) -> void:
	if _totals[part].text != load:
		_flash(_totals[part], GAIN)
	_totals[part].text = load


## Shows only what you have ever found (`Bag.known`): a material's row, a
## crop's grain, the line under a column once two of its part are there, a
## column once anything in it is and the rules between the columns that are
## up. The corner itself, the bag's sign in it, is always up: it is where what
## you pick up will go.
func show_known(known: Dictionary) -> void:
	for resource: StringName in _bag:
		_bag[resource].get_parent().visible = known.has(resource)
	for kind: int in _grain:
		_grain[kind].get_parent().visible = known.has(kind)
	for part: StringName in _totals:
		var found := ([part] + Bag.SHARES.keys().filter(func(other: StringName) -> bool:
			return Bag.SHARES[other] == part)).filter(func(other: StringName) -> bool:
				return known.has(other)).size()
		var column: Node = _totals[part].get_parent()
		for line: StringName in [&"Gap", &"Rule", &"Total"]:
			column.get_node(NodePath(line)).visible = found > 1
	var row := _panel.get_node(^"Box/Bag")
	var children := row.get_children()
	for column in children:
		if column is VBoxContainer:
			column.visible = column.get_children().any(func(child: Control) -> bool:
				return child is HBoxContainer and child.visible)
	var seen := false
	for i in children.size():
		var child: Control = children[i]
		if child is VSeparator:
			child.visible = seen and children[i + 1].visible
		elif child is VBoxContainer and child.visible:
			seen = true


## The bag is full of this: its count flashes, the same refusal noise as every
## other, because the bag is what was wrong.
''',
            '''

## The bag is full of this: its count flashes, the same refusal noise as every
## other, because the bag is what was wrong.
'''),
        cut('''	if _sound:
		_sound.play(&"negar")
	var part: StringName = Bag.SHARES.get(resource, resource)
	_flash(_totals[part] if _totals.has(part) else _bag[resource], SHORT)


''',
            '''	if _sound:
		_sound.play(&"negar")
	_flash(_bag[resource], SHORT)


'''),
        cut('''	_short.text = Bag.lacking(missing)
	_short.visible = true
	# The line is in the corner, which is not up before anything is found.
	_panel.visible = true
	if _short_tween:
		_short_tween.kill()
''',
            '''	_short.text = Bag.lacking(missing)
	_short.visible = true
	if _short_tween:
		_short_tween.kill()
'''),
        cut('''

## What the quick bar's last slot holds (`Bag.item`) and how many of it: the
## seed of `crop`, or a dish's or a work's `picture`; lit when it is in your
## hands. Its name is the inventory's to say, where it is chosen; a line in the
## corner saying it again was one more thing to read while walking.
func show_item(crop: int, picture: Texture2D, count: int, in_hand: bool) -> void:
	_seedbar.show_seed(crop, count, in_hand, picture)


## How much grain of each crop is in the bag, out of how much fits. What does
## not fit is left in the field, so a count stuck at the top is the whole story.
func show_grain(seeds: Dictionary, carry: int) -> void:
	for kind: int in _grain:
		var count := "%d/%d" % [seeds.get(kind, 0), carry]
		if _grain[kind].text != count:
			_flash(_grain[kind], GAIN)
		_grain[kind].text = count


''',
            '''

## Which seed you would sow and how much of it you have: the seed slot in the
## quick bar, lit when it is in your hands. Its name is the inventory's to say,
## where it is chosen; a line in the corner saying it again was one more thing
## to read while walking.
func show_seeds(seeds: Dictionary, sowing: int, in_hand: bool) -> void:
	_seedbar.show_seed(sowing, seeds.get(sowing, 0), in_hand)


'''),
        cut('''	_hotbar.show_tools(tools, held, masters)
	_hands.show_tools({Toolkit.NONE: 1}, held)


''',
            '''	_hotbar.show_tools(tools, held, masters)
	_hands.show_tools({Toolkit.NONE: 1}, held)



'''),
    ],
    "scripts/bag.gd": [
        cut('''	&"flax": &"herb"}

## Everything you have ever had some of, for good: a material, or a crop's grain
## (by its number). What you have never found is not shown, in the corner or the
## inventory - a counter at nought for something you cannot have yet is one
## more thing to read and a spoiler besides.
var known := {}

## What a building's store keeps when it keeps seed rather than a material
## (`House.KINDS`' `stores`): every crop's grain at once, in `seed_store`.
''',
            '''	&"flax": &"herb"}

## What a building's store keeps when it keeps seed rather than a material
## (`House.KINDS`' `stores`): every crop's grain at once, in `seed_store`.
'''),
        cut('''## A work in your hands, to set down: below `GRAIN`, so never a tool's number.
const WORK := -3
## A dish in your hands, to eat: `eating` says which.
const DISH := -4
var eating := -1
## What the quick bar's last slot (`ToolSlot.SEED_KEY`) puts in your hands:
## `GRAIN`, `DISH` or `WORK`, whichever the inventory last gave you. One slot
## for everything you carry to use up, as one is for the seed of every crop.
var item := GRAIN
## Tool kind -> true for the masters' tools you have (`Toolkit.MASTERS`): the
## same slot as the plain one, and it never wears out.
''',
            '''## A work in your hands, to set down: below `GRAIN`, so never a tool's number.
const WORK := -3
## Tool kind -> true for the masters' tools you have (`Toolkit.MASTERS`): the
## same slot as the plain one, and it never wears out.
'''),
        cut('''	get:
		return CARRY if sacks == 0 else SACKS[sacks - 1]["carry"]


## Notes as known whatever you now have any of, in the bag or the stores.
func discover() -> void:
	for resource: StringName in carried:
		if carried[resource] + stored.get(resource, 0) > 0:
			known[resource] = true
	for kind: int in Crop.KINDS:
		if seeds_of(kind) > 0:
			known[kind] = true


''',
            '''	get:
		return CARRY if sacks == 0 else SACKS[sacks - 1]["carry"]


'''),
        cut('''

## Into the bag, as much as fits; the rest is lost, and nothing is refused for
## it - a bush or a harvest is worth having for its herbs or its crop anyway.
## The first seed you ever see is the one the hoe is set to, so that finding
## one and sowing it is two actions rather than three.
func give_seed(kind: int, amount: int) -> void:
	var room: int = carry - seeds.get(kind, 0)
''',
            '''

## Into the bag, as much as fits. The first seed you ever see is the one the hoe
## is set to, so that finding one and sowing it is two actions rather than three.
func give_seed(kind: int, amount: int) -> void:
	var room: int = carry - seeds.get(kind, 0)
'''),
        cut('''	if sowing == Crop.NONE:
		sowing = kind


''',
            '''	if sowing == Crop.NONE:
		sowing = kind


## Whether there is no room on your back for any more of this crop's grain.
func seeds_full(kind: int) -> bool:
	return seeds.get(kind, 0) >= carry


'''),
        cut('''

## One more of a dish, cooked; the first is the one the last slot holds.
func cook(kind: int) -> void:
	dishes[kind] = dishes.get(kind, 0) + 1
	if eating < 0:
		eating = kind


## One fewer, eaten; the hand moves on to another dish, or is empty when
## that was the last of any.
func eat(kind: int) -> void:
	dishes[kind] -= 1
	if dishes[kind] <= 0:
		dishes.erase(kind)
	if dishes.has(eating):
		return
	eating = dishes.keys().min() if not dishes.is_empty() else -1
	if eating < 0 and held == DISH:
		held = Toolkit.NONE


## How many of what the last slot holds you have, and whether it is any:
## grain of the crop sown, the dish, the work.
func items() -> int:
	match item:
		DISH:
			return dishes.get(eating, 0)
		WORK:
			return works.get(placing, 0)
	return seeds_of(sowing) if sowing != Crop.NONE else 0


''',
            '''

## One more of a dish, cooked.
func cook(kind: int) -> void:
	dishes[kind] = dishes.get(kind, 0) + 1


## One fewer, eaten.
func eat(kind: int) -> void:
	dishes[kind] -= 1
	if dishes[kind] <= 0:
		dishes.erase(kind)


'''),
        cut('''		"harvest": harvest, "harvest_store": harvest_store, "dishes": dishes,
		"finds": finds, "finds_given": finds_given, "works": works, "placing": placing,
		"masters": masters, "sacks": sacks, "eating": eating, "item": item,
		"known": known}


''',
            '''		"harvest": harvest, "harvest_store": harvest_store, "dishes": dishes,
		"finds": finds, "finds_given": finds_given, "works": works, "placing": placing,
		"masters": masters, "sacks": sacks}


'''),
        cut('''	# And before Bruk's sacks, with the bag they started with.
	sacks = data.get("sacks", 0)
	# And before the last slot held more than seed.
	eating = data.get("eating", -1)
	item = data.get("item", GRAIN)
	# Games saved before then know what they have, at least.
	known = data.get("known", {})
	discover()
	# And obsidian, resin, flax and yew carried as finds are materials now, as
	# much as fits.
''',
            '''	# And before Bruk's sacks, with the bag they started with.
	sacks = data.get("sacks", 0)
	# And obsidian, resin, flax and yew carried as finds are materials now, as
	# much as fits.
'''),
    ],
    "scripts/tool_slot.gd": [
        cut('''## start of the row - putting everything down is where you begin.
const HANDS_KEY := 10
## The seed's, after the tools: six tools take `1` to `6`, so it is `7`. It is
## the key of whatever you carry to use up (`Bag.item`): seed, a dish, a work.
const SEED_KEY := 7

''',
            '''## start of the row - putting everything down is where you begin.
const HANDS_KEY := 10
## The seed's, after the tools: six tools take `1` to `6`, so it is `7`.
const SEED_KEY := 7

'''),
        cut('''			Bubble.draw_glyph(self, &"fist", box)
		PICTURE:
			_draw_picture(box, faint)
		SEED:
			# The quick bar's last slot holds a dish or a work as a picture.
			if picture:
				_draw_picture(box, faint)
			# No seed yet: an empty box, the key still over it.
			elif kind != Crop.NONE:
				Crop.draw_seeds(self, kind, box.grow(-PADDING), faint)
		_:
''',
            '''			Bubble.draw_glyph(self, &"fist", box)
		PICTURE:
			var inner := box.grow(-1.0)
			draw_texture(picture, (inner.position + (inner.size - picture.get_size()) * 0.5).round(),
				Color(1.0, 1.0, 1.0, faint))
		SEED:
			# No seed yet: an empty box, the key still over it.
			if kind != Crop.NONE:
				Crop.draw_seeds(self, kind, box.grow(-PADDING), faint)
		_:
'''),
        cut('''	draw_rect(Rect2(bar.position, Vector2(floorf(bar.size.x * left), bar.size.y)),
		WEAR_LOW if left <= WARN else WEAR_FULL)


func _draw_picture(box: Rect2, faint: float) -> void:
	var inner := box.grow(-1.0)
	draw_texture(picture, (inner.position + (inner.size - picture.get_size()) * 0.5).round(),
		Color(1.0, 1.0, 1.0, faint))
''',
            '''	draw_rect(Rect2(bar.position, Vector2(floorf(bar.size.x * left), bar.size.y)),
		WEAR_LOW if left <= WARN else WEAR_FULL)
'''),
    ],
    "scripts/tool_row.gd": [
        cut('''
## The seed row's one slot: which crop, how many grains of it, and whether it is
## in your hands - or, with a `picture`, a dish or a work and how many.
func show_seed(kind: int, grains: int, held: bool, picture: Texture2D = null) -> void:
	var slot: ToolSlot = _slots.values()[0]
	slot.kind = kind
	slot.picture = picture
	slot.show_tool(grains, held)
''',
            '''
## The seed row's one slot: which crop, how many grains of it, and whether it is
## in your hands.
func show_seed(kind: int, grains: int, held: bool) -> void:
	var slot: ToolSlot = _slots.values()[0]
	slot.kind = kind
	slot.show_tool(grains, held)
'''),
    ],
    "scripts/thought.gd": [
        cut('''		"draws": [&"house", &"plus", &"sleep", &"arrow", &"full"], "key": &"gather",
		"word": "Dormir"},
	&"comer": {"says": "Cuando me falten fuerzas, lo cojo del inventario {craft} y me lo como {gather}.",
		"draws": [preload("res://assets/ui/icon_dish_3.png"), &"arrow", &"energy"],
		"key": &"craft"},
''',
            '''		"draws": [&"house", &"plus", &"sleep", &"arrow", &"full"], "key": &"gather",
		"word": "Dormir"},
	&"comer": {"says": "Cuando me falten fuerzas, me lo como desde el inventario {craft}.",
		"draws": [preload("res://assets/ui/icon_dish_3.png"), &"arrow", &"energy"],
		"key": &"craft"},
'''),
    ],
    "scripts/main.gd": [
        cut('''	_clock.announce()
	_hud.tool_picked.connect(_hold)
	_hud.item_picked.connect(func() -> void: _hold(_bag.item))
	_craft.tool_picked.connect(_hold)
	_bench.craft_requested.connect(_on_craft_requested)
	_craft.seed_picked.connect(_sow_with)
	_craft.dish_picked.connect(_take_dish)
	_craft.work_picked.connect(_take_up)
	_craft.mission_tracked.connect(func(id: int) -> void:
''',
            '''	_clock.announce()
	_hud.tool_picked.connect(_hold)
	_craft.tool_picked.connect(_hold)
	_bench.craft_requested.connect(_on_craft_requested)
	_craft.seed_picked.connect(_sow_with)
	_craft.dish_eaten.connect(_eat)
	_craft.work_picked.connect(_take_up)
	_craft.mission_tracked.connect(func(id: int) -> void:
'''),
        cut('''		return
	# A key for each thing the hands can hold: `0` for nothing, a tool's number
	# plus one for the tool, and `SEED_KEY` for whatever the inventory last gave
	# you (`Bag.item`) - a crop's seed, a dish, a work - so one key however many
	# things there are.
	var keys := {"slot_%d" % ToolSlot.HANDS_KEY: Toolkit.NONE,
		"slot_%d" % ToolSlot.SEED_KEY: _bag.item}
	for kind in Toolkit.KINDS:
		keys["slot_%d" % (kind + 1)] = kind
''',
            '''		return
	# A key for each thing the hands can hold: `0` for nothing, a tool's number
	# plus one for the tool, and `SEED_KEY` for the seed - whichever crop the
	# inventory is set to, so one key however many crops there are.
	var keys := {"slot_%d" % ToolSlot.HANDS_KEY: Toolkit.NONE,
		"slot_%d" % ToolSlot.SEED_KEY: Bag.GRAIN}
	for kind in Toolkit.KINDS:
		keys["slot_%d" % (kind + 1)] = kind
'''),
        cut('''	# the key means. One key for all of it, because what he can do is always
	# plain from where he is.
	# A dish in your hands is eaten, wherever you are - but not when full, which
	# would be throwing it away.
	if _bag.held == Bag.DISH and _bag.dishes.has(_bag.eating) and _energy < MAX_ENERGY:
		return ["Comer", _eat.bind(_bag.eating)]
	# Beside a burning fire, you lie down to sleep.
	if _fire_near(cell):
''',
            '''	# the key means. One key for all of it, because what he can do is always
	# plain from where he is.
	# Beside a burning fire, you lie down to sleep.
	if _fire_near(cell):
'''),
        cut('''## a field you broke once stays broken, so the next seed goes straight in.
func _harvest(cell: Vector2i, crop: Crop) -> void:
	# No refusal for a bag full of its grain: what does not fit is left in the
	# field (`Bag.give_seed`), and the crop is worth picking all the same.
	if not _has_energy(HARVEST_ENERGY) or not _player.act(Player.PICK):
		return
''',
            '''## a field you broke once stays broken, so the next seed goes straight in.
func _harvest(cell: Vector2i, crop: Crop) -> void:
	# Grain goes in the bag like anything else, ten of a crop at most: a full
	# bag of it is a walk to the granary first.
	if _bag.seeds_full(crop.kind):
		if _player.act(Player.STRAIN):
			_sweat()
		_hud.deny_seed()
		# Said, or the strain is a refusal with no reason: it is the grain that is
		# full, not the crop.
		if not _says.busy():
			_says.say([["No me caben más semillas de %s en la bolsa."
				% Crop.KINDS[crop.kind]["name"].to_lower(), &"bag"]])
		return
	if not _has_energy(HARVEST_ENERGY) or not _player.act(Player.PICK):
		return
'''),
        cut('''		return
	_bag.sowing = kind
	_bag.item = Bag.GRAIN
	_bag.held = Bag.GRAIN
	_show_tools()
''',
            '''		return
	_bag.sowing = kind
	_bag.held = Bag.GRAIN
	_show_tools()
'''),
        cut('''

## The last slot of the quick bar, whatever it holds, and the corner's grain.
func _show_seeds() -> void:
	var picture: Texture2D = null
	if _bag.item == Bag.DISH and _bag.eating >= 0:
		picture = Dish.ICONS[_bag.eating]
	elif _bag.item == Bag.WORK:
		picture = Work.icon(_bag.placing)
	_hud.show_item(_bag.sowing if _bag.item == Bag.GRAIN else Crop.NONE, picture,
		_bag.items(), _bag.held == _bag.item)
	_hud.show_grain(_bag.seeds, _bag.carry)


''',
            '''

func _show_seeds() -> void:
	_hud.show_seeds(_bag.all_seeds(), _bag.sowing, _bag.held == Bag.GRAIN)


'''),
        cut('''## The corner's count of a material in the bag.
## Materials that share their part of the bag (`Bag.SHARES`) show each their own,
## and under their column how full the part is: "6", "2", then "8/10".
## Alone it is just "6/10". Every counter is always up, nought included, so
## the corner never changes size under you.
func _show_stock(resource: StringName) -> void:
	_bag.discover()
	_hud.show_known(_bag.known)
	# Only what you have found shares the part on screen: one found alone is
	# counted as if it were alone.
	var sharing := _bag.sharing(resource).filter(func(other: StringName) -> bool:
		return _bag.known.has(other))
	for other: StringName in sharing:
		_hud.show_amount(other, str(_bag.carried[other]) if sharing.size() > 1
			else "%d/%d" % [_bag.carried[other], _bag.carry])
	if sharing.size() > 1:
		_hud.show_part(sharing[0], "%d/%d" % [_bag.load_of(resource), _bag.carry])
	_player.carrying = _bag.carried

''',
            '''## The corner's count of a material in the bag.
## Materials that share their part of the bag (`Bag.SHARES`) show each their own,
## and after the last of them, how full the part is: "6", then "2 = 8/10".
## Alone it is just "6/10". Every counter is always up, nought included, so
## the corner never changes size under you.
func _show_stock(resource: StringName) -> void:
	var sharing := _bag.sharing(resource)
	for other: StringName in sharing:
		var bag := "%d/%d" % [_bag.carried[other], _bag.carry]
		if sharing.size() > 1:
			bag = str(_bag.carried[other]) if other != sharing[-1] \\
				else "%d = %d/%d" % [_bag.carried[other], _bag.load_of(other), _bag.carry]
		_hud.show_amount(other, bag)
	_player.carrying = _bag.carried

'''),
        cut('''		_says.say([["No me cabe más %s en la bolsa." % Bag.NAMES[resource],
			&"bag", _bag.carry, resource]])
	# The HUD flashes the part's line when it is shared, the count when not.
	_hud.deny_bag(resource)
	return true

''',
            '''		_says.say([["No me cabe más %s en la bolsa." % Bag.NAMES[resource],
			&"bag", _bag.carry, resource]])
	# The count that says the part is full: the last of those sharing it.
	_hud.deny_bag(_bag.sharing(resource)[-1])
	return true

'''),
        cut('''# --------------------------------------------------------------------------

## Puts something in your hands: a tool, what the last slot holds (seed, a
## dish, a work: `Bag.item`), or nothing (`Toolkit.NONE`, the `0` key) - which
## is what bare-handed work is done with, so it is a choice of its own rather
## than pressing a tool's key again to put it down. Reaching for a tool you have
## not made does nothing at all; for a last slot with none left, it says so,
## the slot flashing.
func _hold(kind: int) -> void:
	if kind < Toolkit.NONE and _bag.items() <= 0:
		_hud.deny_seed()
		return
''',
            '''# --------------------------------------------------------------------------

## Puts something in your hands: a tool, the seed, or nothing (`Toolkit.NONE`,
## the `0` key) - which is what bare-handed work is done with, so it is a
## choice of its own rather than pressing a tool's key again to put it down.
## Reaching for a tool you have not made does nothing at all; for seed you have
## none of, it says so, like every refusal about seed.
func _hold(kind: int) -> void:
	if kind == Bag.GRAIN and _bag.sowing == Crop.NONE:
		_hud.deny_seed()
		return
'''),
        cut('''	for resource: StringName in _bag.carried:
		_show_stock(resource)
	_show_seeds()
	_refresh_craft()
	var maker: Villager = _village.host if _indoors else _village.folk.get(_maker)
''',
            '''	for resource: StringName in _bag.carried:
		_show_stock(resource)
	_refresh_craft()
	var maker: Villager = _village.host if _indoors else _village.folk.get(_maker)
'''),
        cut('''

## A work picked off the inventory's shelf: in your hands, to set down, and in
## the last slot of the quick bar to take up again.
func _take_up(kind: int) -> void:
	_bag.item = Bag.WORK
	_bag.held = Bag.WORK
	_bag.placing = kind
''',
            '''

## A work picked off the inventory's shelf: in your hands, to set down.
func _take_up(kind: int) -> void:
	_bag.held = Bag.WORK
	_bag.placing = kind
'''),
        cut('''

## A dish picked off the inventory's shelf: in your hands, to eat with the
## action key, and in the last slot like a work.
func _take_dish(kind: int) -> void:
	if not _bag.dishes.has(kind):
		return
	_bag.item = Bag.DISH
	_bag.held = Bag.DISH
	_bag.eating = kind
	_show_tools()
	_refresh_craft()


## Eats the dish in your hands: its energy back at once, as far as full.
## Not when he is full already - that would be throwing it away.
func _eat(kind: int) -> void:
''',
            '''

## Eats a dish, from the inventory: its energy back at once, as far as full.
## Not when he is full already - that would be throwing it away.
func _eat(kind: int) -> void:
'''),
        cut('''	_player.tired = _tired()
	_sound.play(&"recoger")
	_show_tools()
	_refresh_craft()

''',
            '''	_player.tired = _tired()
	_sound.play(&"recoger")
	_refresh_craft()

'''),
        cut('''		_bag.all_seeds(), _bag.sowing, missions, _bag.harvest, _bag.dishes,
		_bag.works, _bag.placing if _bag.held == Bag.WORK else -1, _bag.finds,
		_bag.stored, _bag.harvest_store, _bag.seed_store,
		_bag.eating if _bag.held == Bag.DISH else -1, _bag.known)
	# What was cooked, made or taken down may be what the last slot shows.
	_show_seeds()
	_bag.discover()
	_hud.show_known(_bag.known)


''',
            '''		_bag.all_seeds(), _bag.sowing, missions, _bag.harvest, _bag.dishes,
		_bag.works, _bag.placing if _bag.held == Bag.WORK else -1, _bag.finds,
		_bag.stored, _bag.harvest_store, _bag.seed_store)


'''),
    ],
    "scripts/craft_menu.gd": [
        cut('''## Which mission to follow on the maps: its `id`.
signal mission_tracked(id: int)
## A dish clicked on its shelf: taken in hand, to eat with the action key.
signal dish_picked(kind: int)
## A work clicked on its shelf: taken in hand, to set down.
signal work_picked(kind: int)
''',
            '''## Which mission to follow on the maps: its `id`.
signal mission_tracked(id: int)
## A dish clicked on the shelf: eaten, there and then.
signal dish_eaten(kind: int)
## A work clicked on its shelf: taken in hand, to set down.
signal work_picked(kind: int)
'''),
        cut('''		energy: int, most: int, day: int, seeds := {}, sowing := Crop.NONE,
		missions := [], harvest := {}, dishes := {}, works := {}, placing := -1,
		finds := {}, stored := {}, potted := {}, granary := {}, eating := -1,
		known := {}) -> void:
	_show_missions(missions)
	for resource in _counts:
		# Nothing you have never found: its row, and its seed's box.
		_counts[resource].get_parent().visible = known.has(resource)
		_counts[resource].text = str(carried[resource])
		var kept: int = stored.get(resource, 0)
''',
            '''		energy: int, most: int, day: int, seeds := {}, sowing := Crop.NONE,
		missions := [], harvest := {}, dishes := {}, works := {}, placing := -1,
		finds := {}, stored := {}, potted := {}, granary := {}) -> void:
	_show_missions(missions)
	for resource in _counts:
		_counts[resource].text = str(carried[resource])
		var kept: int = stored.get(resource, 0)
'''),
        cut('''	# the name the pictures do not.
	for kind in _seed_slots:
		_seed_slots[kind].visible = known.has(kind)
		_seed_slots[kind].show_tool(seeds.get(kind, 0), kind == sowing)
	_seed_title.text = "Semillas" if sowing == Crop.NONE \\
''',
            '''	# the name the pictures do not.
	for kind in _seed_slots:
		_seed_slots[kind].show_tool(seeds.get(kind, 0), kind == sowing)
	_seed_title.text = "Semillas" if sowing == Crop.NONE \\
'''),
        cut('''	_harvest_title.text = "Cosecha +%d en la cantina" % pots if pots > 0 else "Cosecha"
	for kind in _dish_slots:
		_dish_slots[kind].show_tool(dishes.get(kind, 0), kind == eating)
	for kind in _work_slots:
		_work_slots[kind].show_tool(works.get(kind, 0), kind == placing)
''',
            '''	_harvest_title.text = "Cosecha +%d en la cantina" % pots if pots > 0 else "Cosecha"
	for kind in _dish_slots:
		_dish_slots[kind].show_tool(dishes.get(kind, 0), false)
	for kind in _work_slots:
		_work_slots[kind].show_tool(works.get(kind, 0), kind == placing)
'''),
        cut('''## What the field gave besides its seed, and what the cook made of it: two more
## shelves of the same boxes, a picture each and how many under it. Clicking a
## dish puts it in your hands and in the quick bar's last slot, to eat - the
## one way to get your strength back without a night's sleep - and clicking a
## crop does nothing, because a crop is for the cook.
func _build_harvest() -> void:
	_harvest_slots = _shelf("Cosecha", Crop.KINDS, Dish.CROP_ICONS,
''',
            '''## What the field gave besides its seed, and what the cook made of it: two more
## shelves of the same boxes, a picture each and how many under it. Clicking a
## dish is eating it - the one way to get your strength back without a night's
## sleep - and clicking a crop does nothing, because a crop is for the cook.
func _build_harvest() -> void:
	_harvest_slots = _shelf("Cosecha", Crop.KINDS, Dish.CROP_ICONS,
'''),
        cut('''	# The title `_shelf` has just put in, before the shelf.
	_harvest_title = _bag.get_child(_bag.get_child_count() - 2)
	_dish_slots = _shelf("Platos (clic para llevar)", Dish.KINDS, Dish.ICONS,
		func(kind: int) -> String:
			return "%s: +%d energía" % [Dish.KINDS[kind]["name"], Dish.KINDS[kind]["energy"]])
	for kind: int in _dish_slots:
		_dish_slots[kind].picked.connect(func(picked: int) -> void:
			dish_picked.emit(picked)
			close())


''',
            '''	# The title `_shelf` has just put in, before the shelf.
	_harvest_title = _bag.get_child(_bag.get_child_count() - 2)
	_dish_slots = _shelf("Platos (clic para comer)", Dish.KINDS, Dish.ICONS,
		func(kind: int) -> String:
			return "%s: +%d energía" % [Dish.KINDS[kind]["name"], Dish.KINDS[kind]["energy"]])
	for kind: int in _dish_slots:
		_dish_slots[kind].picked.connect(dish_eaten.emit)


'''),
    ],
    "scenes/quit_dialog.tscn": [
        ext("2_quit"), ext("3_play"), ext("4_save"), ext("5_help"),
        lines('icon = ExtResource("2_quit")', 'icon = ExtResource("3_play")',
              'icon = ExtResource("4_save")', 'icon = ExtResource("5_help")'),
        regex(r"custom_minimum_size = Vector2\(72, 0\)", "custom_minimum_size = Vector2(56, 0)"),
    ],
}
