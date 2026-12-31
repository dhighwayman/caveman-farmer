# 59. Las instrucciones a mano, y bancos enteros

La lista de teclas sólo estaba en el menú de inicio. Para recordar, por
ejemplo, cómo se gira una valla había que salir de la partida. Ahora el menú
que abre Esc durante el juego tiene un botón «Instrucciones» que muestra la
misma lista encima del juego parado.

Y los bancos de los artesanos dejan de esconder cosas. Hasta ahora la
herramienta de maestro desaparecía en cuanto la tenías, Bruk sólo enseñaba el
siguiente saco y Ruma sólo la trampa mientras había un oso. Ahora cada banco
enseña todo lo que esa persona sabe hacer, y lo que no se puede hacer ahora sale
en gris con el porqué.

## Un botón más en el diálogo

El diálogo de salir no sabe nada de las instrucciones, igual que no sabe nada
de partidas guardadas: avisa con una señal, `help_requested`, y el botón sólo se
ve en la partida, como «Guardar partida»:

<!-- código: scenes/quit_dialog.tscn -->
**`scenes/quit_dialog.tscn`**

```ini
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

[node name="Save" type="Button" parent="Center/Panel/Box"]
layout_mode = 2
text = "Guardar partida"

[node name="Help" type="Button" parent="Center/Panel/Box"]
layout_mode = 2
text = "Instrucciones"

[node name="Said" type="Label" parent="Center/Panel/Box"]
layout_mode = 2
horizontal_alignment = 1
```
<!-- /código -->

<!-- código: scripts/quit_dialog.gd -->
**`scripts/quit_dialog.gd`**

```gdscript
extends CanvasLayer

## Asks for confirmation before leaving, and pauses the game while it is open.
##
## The same dialog serves both screens: from the menu, leaving means closing the
## game; from the field it means going back to the menu. That is one property and
## two words of text, not two scenes.
##
## In the field it is also where you save, because it is already the screen that
## stops the game and asks you something: one more button, shown only there - on
## the title screen there is nothing to save. The dialog does not know what a game
## is; it asks, and `main.gd`, which owns every piece of state, answers with `say`.
##
## The keys are there too, for the same reason: the menu's list of them, opened
## over the stopped game, so you need not leave it to look one up.

signal save_requested
signal help_requested

## Where "yes" goes. Empty closes the game; a scene path leaves for that scene.
@export_file("*.tscn") var leaves_to := ""

const ASK_QUIT := "¿Quieres salir?"
const ASK_LEAVE := "¿Volver al menú?"

@onready var _question: Label = $Center/Panel/Box/Question
@onready var _yes: Button = $Center/Panel/Box/Buttons/Yes
@onready var _no: Button = $Center/Panel/Box/Buttons/No
@onready var _save: Button = $Center/Panel/Box/Save
@onready var _help: Button = $Center/Panel/Box/Help
@onready var _said: Label = $Center/Panel/Box/Said

var _was_focused: Control = null


func _ready() -> void:
	visible = false
	_question.text = ASK_QUIT if leaves_to.is_empty() else ASK_LEAVE
	_yes.pressed.connect(_on_yes_pressed)
	_no.pressed.connect(close)
	_save.visible = not leaves_to.is_empty()
	_save.pressed.connect(save_requested.emit)
	_help.visible = not leaves_to.is_empty()
	_help.pressed.connect(help_requested.emit)
	_said.visible = false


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
	# Remember what had the keyboard. Without this, cancelling out of the dialog
	# on a menu leaves the focus on a button nobody can see any more, and the
	# arrows stop working.
	_was_focused = get_viewport().gui_get_focus_owner()
	visible = true
	_said.visible = false
	get_tree().paused = true
	Cursor.point(&"")  # the arrowhead: whatever the pointer showed is under this now
	# Focus "No" so a reflexive Enter cannot quit the game by accident.
	_no.grab_focus()


func close() -> void:
	visible = false
	get_tree().paused = false
	if _was_focused:
		_was_focused.grab_focus()


## A line under the buttons: whether the save took.
func say(text: String) -> void:
	_said.text = text
	_said.visible = true


func _on_yes_pressed() -> void:
	if leaves_to.is_empty():
		get_tree().quit()
		return
	# Unpause *before* leaving. `paused` belongs to the tree, not to the scene,
	# so it would still be set when the menu arrived - and a paused menu is a
	# menu whose buttons do nothing.
	get_tree().paused = false
	get_tree().change_scene_to_file(leaves_to)
```
<!-- /código -->

## La misma escena que el menú

`main.tscn` añade una instancia de `instructions.tscn` después de
`QuitDialog`. Así recibe Esc antes que el diálogo, porque Godot reparte
`_unhandled_input` de abajo arriba: el primer Esc cierra las instrucciones y
el segundo, el diálogo. Además lleva `process_mode = 3` (*Always*), porque se
abre con el árbol en pausa y un nodo en pausa no oye las teclas:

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

[node name="MapScreen" parent="." instance=ExtResource("11_map")]

[node name="Thought" parent="." instance=ExtResource("10_thought")]
```
<!-- /código -->

<!-- código: scripts/main.gd _help _ready -->
**`scripts/main.gd`** (cambios)

```gdscript
@onready var _slots: Slots = $Slots
@onready var _help: CanvasLayer = $Instructions


func _ready() -> void:
	# A faint light of his own, for the night: see `NightLight`.
	_player.add_child(NightLight.aura())
	# The corner map asks for what it shows as it draws, like the villagers'
	# `can_stand`: where he is, the buildings, and the mission being followed.
	_hud.watch_map(func() -> Vector2: return _player.position, _snapshots,
		func() -> Array: return _fires.keys(),
		func() -> Dictionary: return _tracked_mission(_missions()))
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
	_village.door = Grid.world_to_cell(_house.position + House.OUTSIDE)
	add_child(_village)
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
	# The cook keeps his fire in: it is what he cooks on.
	_rooms[House.CANTINA].lit = true
	_clock.phase_changed.connect(_hud.show_phase)
	# Every two minutes, and at dawn after a night slept through, which is often
	# enough for something that takes a day.
	_clock.phase_changed.connect(func(_phase: int) -> void: _regrow())
	_clock.phase_changed.connect(func(_phase: int) -> void: _spring_trap())
	_clock.phase_changed.connect(_village.send)
	# Bees are out in the day only. Theirs is a flag rather than a question,
	# because there are as many of them as there are flowers with bees in view.
	_clock.phase_changed.connect(func(phase: int) -> void:
		Bees.out = not Clock.PHASES[phase]["night"])
	_clock.day_changed.connect(_on_day_changed)
	_clock.announce()
	_hud.tool_picked.connect(_hold)
	_craft.tool_picked.connect(_hold)
	_bench.craft_requested.connect(_on_craft_requested)
	_craft.seed_picked.connect(_sow_with)
	_craft.dish_eaten.connect(_eat)
	_craft.work_picked.connect(_take_up)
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
```
<!-- /código -->

## Todo lo que sabe hacer

`Bench.open` ya no decide qué filas hay según lo que tienes: pone siempre la
herramienta, la de maestro, todos los sacos y todas las obras. Lo que tienes lo
guarda (`_masters`, `_sacks`, `_works`) y `show_state` lo usa para cada fila:
la de maestro que ya tienes dice «Ya la tienes», el saco hecho «Ya lo tienes»,
el siguiente se vende y el de después pide antes el anterior; la herramienta
corriente avisa de que la tuya está nueva. En todos esos casos el botón queda
desactivado.

<!-- código: scripts/bench.gd -->
**`scripts/bench.gd`**

```gdscript
class_name Bench
extends CanvasLayer

## Somebody's bench: what this one person can do for you, and nothing else.
##
## Talking to a teacher who has taught you used to open the workshop screen -
## your portrait, your bag, your seeds - with their tool somewhere in a corner
## of it. That is your inventory, and the teacher was a reason to open it rather
## than the thing on screen. So the two are apart: the inventory is yours (`I`),
## and this is theirs - their face, their name, and a row for each thing they
## make, with its price and what of it you are short.
##
## The cook's bench is the same screen with dishes on it instead of a tool
## (`Folk.KINDS`' `cooks`, `Dish.KINDS`): priced in crops, and nothing to renew.
## The inventor's has his tool and, under it, the things you set down yourself
## (`invents`, `Work.KINDS`), each keyed past every tool (`Work.ROW`). Under
## a teacher's tool, the master's version of it (`Toolkit.MASTERS`), keyed past
## those (`Toolkit.MASTER_ROW`); and at Bruk's, his sacks (`Bag.SACKS`), past
## those (`Bag.SACK_ROW`). Everything they can make is always there, greyed
## with the reason when it cannot be made now - one you already have, a sack
## that wants the one before - so a bench says all a person knows how to do.
##
## It stops the world while it is open, like the inventory, and closes itself on
## its own key or `Esc` for the same reason the inventory does: a paused node
## hears nothing, so `main.gd` can open it but not close it.

signal craft_requested(kind: int)

const COST_TONE := Color(1.0, 1.0, 1.0, 0.65)

@onready var _portrait: TextureRect = $Center/Panel/Box/Head/Portrait
@onready var _name: Label = $Center/Panel/Box/Head/Name
@onready var _rows_box: VBoxContainer = $Center/Panel/Box/Rows
@onready var _close: Button = $Center/Panel/Box/Footer/Close

## Toolkit (or Dish) kind -> [row, price label, button], for whoever is at the
## bench now, and whether it is the cook's.
var _rows := {}
var _cooks := false
## What the villagers keep of your errands (`Bag.finds_given`): what a master's
## tool is paid in besides materials.
var _finds := {}
## What you already have of their better things, and which works can be made
## now (work -> "", or why not), as `open` was told.
var _masters := {}
var _sacks := 0
var _works := {}
var _was_focused: Control = null


func _ready() -> void:
	visible = false
	_close.pressed.connect(close)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if not (event.is_action_pressed("gather") or event.is_action_pressed("ui_cancel")
			or event.is_action_pressed("craft")):
		return
	close()
	# Consumed, or the same Escape would go on to open the quit dialog.
	get_viewport().set_input_as_handled()


## Opens on `who`'s bench, with what you have (`stock`), the tools you carry
## and the crops you have (`harvest`), which are what the cook's prices are in;
## an inventor shows every work, and `works` says why one cannot be made now
## (work -> reason; "" or missing, it can). A teacher also shows the master's
## version of their tool (`Toolkit.MASTERS`), done once you have it (`masters`),
## priced partly in `finds`; one who `sacks` every one of `Bag.SACKS`, the
## `sacks` you have done and only the next one for sale.
func open(who: int, stock: Dictionary, tools: Dictionary, harvest := {},
		works := {}, finds := {}, masters := {}, sacks := 0) -> void:
	var row: Dictionary = Folk.KINDS[who]
	_name.text = row["name"]
	# Their own drawing, standing and facing you: frame 0 of the south row, on
	# a sheet of eight frames by eight headings.
	var sheet := Folk.sheet_of(who)
	var cell := sheet.get_size() / float(Player.HEADINGS)
	var face := AtlasTexture.new()
	face.atlas = sheet
	face.region = Rect2(Vector2(0.0, Player.SOUTH * cell.y), cell)
	_portrait.texture = face
	for kind: int in _rows:
		_rows[kind][0].queue_free()
	_rows.clear()
	_cooks = row.has("cooks")
	var kinds: Array = Dish.KINDS.keys() if _cooks else [row["teaches"]]
	if row.has("invents"):
		kinds += Work.KINDS.keys().map(func(work: int) -> int: return Work.ROW + work)
	if row.has("teaches") and Toolkit.MASTERS.has(row["teaches"]):
		kinds.append(Toolkit.MASTER_ROW + row["teaches"])
	if row.get("sacks", false):
		for sack: int in Bag.SACKS.size():
			kinds.append(Bag.SACK_ROW + sack)
	_finds = finds
	_masters = masters
	_sacks = sacks
	_works = works
	for kind: int in kinds:
		_rows[kind] = _build_row(kind)
	show_state(stock, tools, harvest)
	_was_focused = get_viewport().gui_get_focus_owner()
	visible = true
	get_tree().paused = true
	Cursor.point(&"")  # the arrowhead: whatever the pointer showed is under this now
	for kind: int in _rows:
		if not _rows[kind][2].disabled:
			_rows[kind][2].grab_focus()
			return
	_close.grab_focus()


func close() -> void:
	visible = false
	get_tree().paused = false
	if _was_focused:
		_was_focused.grab_focus()


## What each row costs against what you have. Greyed either because you are
## short, or because the one you carry is already as good as new: making one you
## own renews it, and renewing a new one is not a choice worth having.
func show_state(stock: Dictionary, tools: Dictionary, harvest := {}) -> void:
	for kind: int in _rows:
		if _cooks:
			var price: Dictionary = Dish.KINDS[kind]["costs"]
			var short := Bag.missing(harvest, price)
			_rows[kind][1].text = Dish.bill(price) if short.is_empty() \
				else "%s (faltan %s)" % [Dish.bill(price), Dish.listed(short)]
			_rows[kind][2].disabled = not short.is_empty()
			continue
		if kind >= Bag.SACK_ROW:
			var sack := kind - Bag.SACK_ROW
			var cost: Dictionary = Bag.SACKS[sack]["costs"]
			if sack != _sacks:
				_rows[kind][1].text = "Ya lo tienes" if sack < _sacks \
					else "%s (antes, el %s)" % [Bag.bill(cost),
						Bag.SACKS[sack - 1]["name"].to_lower()]
				_rows[kind][2].disabled = true
				continue
			var lack := Bag.missing(stock, cost)
			_rows[kind][1].text = Bag.bill(cost) if lack.is_empty() \
				else "%s (%s)" % [Bag.bill(cost), Bag.lacking(lack).to_lower()]
			_rows[kind][2].disabled = not lack.is_empty()
			continue
		if kind >= Toolkit.MASTER_ROW:
			var master: Dictionary = Toolkit.MASTERS[kind - Toolkit.MASTER_ROW]
			if _masters.has(kind - Toolkit.MASTER_ROW):
				_rows[kind][1].text = "Ya la tienes"
				_rows[kind][2].disabled = true
				continue
			# Some are all materials now: no finds, and no " + " after them.
			var bill := Bag.bill(master["costs"])
			if not master["finds"].is_empty():
				bill += " + " + Toolkit.finds_bill(master["finds"])
			var short := Bag.missing(stock, master["costs"])
			var far := Bag.missing(_finds, master["finds"])
			var lacking := PackedStringArray()
			if not short.is_empty():
				lacking.append(Bag.lacking(short).to_lower())
			if not far.is_empty():
				# Finds are not bought: they come from errands, so say so.
				lacking.append("y " + Toolkit.finds_bill(far) + " de un encargo" if lacking.size()
					else "falta " + Toolkit.finds_bill(far) + " de un encargo")
			_rows[kind][1].text = bill if lacking.is_empty() \
				else "%s (%s)" % [bill, " ".join(lacking)]
			_rows[kind][2].disabled = not (short.is_empty() and far.is_empty())
			continue
		if kind >= Work.ROW:
			var price: Dictionary = Work.KINDS[kind - Work.ROW]["costs"]
			var why: String = _works.get(kind - Work.ROW, "")
			if why != "":
				_rows[kind][1].text = "%s (%s)" % [Bag.bill(price), why]
				_rows[kind][2].disabled = true
				continue
			var lacking := Bag.missing(stock, price)
			_rows[kind][1].text = Bag.bill(price) if lacking.is_empty() \
				else "%s (%s)" % [Bag.bill(price), Bag.lacking(lacking).to_lower()]
			_rows[kind][2].disabled = not lacking.is_empty()
			continue
		var costs: Dictionary = Toolkit.KINDS[kind]["costs"]
		var missing := Bag.missing(stock, costs)
		var new: bool = tools.get(kind, 0) >= Toolkit.KINDS[kind]["uses"]
		_rows[kind][1].text = "%s (la tuya está nueva)" % Bag.bill(costs) if new \
			else Bag.bill(costs) if missing.is_empty() \
			else "%s (%s)" % [Bag.bill(costs), Bag.lacking(missing).to_lower()]
		_rows[kind][2].disabled = not missing.is_empty() or new


func _build_row(kind: int) -> Array:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var icon := ToolSlot.new()
	icon.kind = kind
	if _cooks:
		icon.holds = ToolSlot.PICTURE
		icon.picture = Dish.ICONS[kind]
	elif kind >= Bag.SACK_ROW:
		icon.holds = ToolSlot.PICTURE
		icon.picture = Bag.SACKS[kind - Bag.SACK_ROW]["icon"]
	elif kind >= Toolkit.MASTER_ROW:
		icon.holds = ToolSlot.PICTURE
		icon.picture = Toolkit.MASTERS[kind - Toolkit.MASTER_ROW]["icon"]
	elif kind >= Work.ROW:
		icon.holds = ToolSlot.PICTURE
		icon.picture = Work.icon(kind - Work.ROW)
	icon.in_bar = false
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 0)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var title := Label.new()
	if _cooks:
		title.text = "%s (+%d energía)" % [Dish.KINDS[kind]["name"], Dish.KINDS[kind]["energy"]]
	elif kind >= Bag.SACK_ROW:
		title.text = Bag.SACKS[kind - Bag.SACK_ROW]["name"]
	elif kind >= Toolkit.MASTER_ROW:
		title.text = Toolkit.MASTERS[kind - Toolkit.MASTER_ROW]["name"]
	elif kind >= Work.ROW:
		title.text = Work.KINDS[kind - Work.ROW]["name"]
	else:
		title.text = Toolkit.KINDS[kind]["name"]
	var price := Label.new()
	price.modulate = COST_TONE
	text.add_child(title)
	text.add_child(price)
	# A master's tool says what is better about it, which its name alone does
	# not, and so does a sack.
	if kind >= Toolkit.MASTER_ROW:
		var does := Label.new()
		does.text = Bag.SACKS[kind - Bag.SACK_ROW]["does"] if kind >= Bag.SACK_ROW \
			else Toolkit.MASTERS[kind - Toolkit.MASTER_ROW]["does"]
		does.modulate = COST_TONE
		text.add_child(does)
	row.add_child(text)
	var button := Button.new()
	button.text = "Cocinar" if _cooks else "Crear"
	button.custom_minimum_size.x = 52.0
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(craft_requested.emit.bind(kind))
	row.add_child(button)
	_rows_box.add_child(row)
	return [row, price, button]
```
<!-- /código -->

Las obras son el único caso en que el porqué lo sabe `main.gd`, porque
depende del oso. `_offered_works` deja de ser la lista de lo que se ofrece y
pasa a ser un diccionario obra → motivo, sólo con las que no se pueden hacer.
`_make_work` lo vuelve a preguntar antes de cobrar: el botón gris no basta,
quien decide es `main.gd`.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
## Ruma makes one of his works: paid like a tool, handed over like one, and
## into the bag (`Bag.works`) to be set down from the inventory.
func _make_work(kind: int) -> void:
	var costs: Dictionary = Work.KINDS[kind]["costs"]
	if _maker < 0 or not Folk.KINDS[_maker].has("invents") or not _bag.can_pay(costs) \
			or _offered_works().has(kind):
		return
	_pay(costs)
	_bag.make_work(kind)
	_refresh_craft()
	var maker: Villager = _village.host if _indoors else _village.folk.get(_maker)
	_bench.close()
	if maker:
		await _exchange(maker, costs, Work.icon(kind))
	_thought.think(&"obras")


## What Ruma's bench offers: every work, and the trap only while there is a
## bear to set it for and you have none. Work -> why not, for the ones it
## shows greyed; the rest are not in it.
func _offered_works() -> Dictionary:
	if _bag.works.has(Work.TRAP):
		return {Work.TRAP: "ya tienes una"}
	if _bear.get("stage", -1) != Bear.HUNTING:
		return {Work.TRAP: "solo con un oso que cazar"}
	return {}
```
<!-- /código -->

## Pruébalo

En plena partida pulsa Esc y luego «Instrucciones». Pulsa Esc una vez para
volver al diálogo y otra para volver al juego.

Habla con Bruk después de comprarle el saco de lino: verás el de lino como
«Ya lo tienes» y el grande a la venta. En el banco de Ruma, la trampa sale en
gris hasta que Dako te mande a por el oso.
