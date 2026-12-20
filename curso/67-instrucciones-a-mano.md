# 67. Las instrucciones a mano

La lista de teclas sólo estaba en el menú de inicio. Para recordar, por
ejemplo, cómo se gira una valla había que salir de la partida. Ahora el menú
que abre Esc durante el juego tiene un botón «Instrucciones» que muestra la
misma lista encima del juego parado.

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

<!-- código: scripts/main.gd -->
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
	if SaveGame.resume != SaveGame.NEW:
		_slot = SaveGame.resume
		SaveGame.resume = SaveGame.NEW
		_load(SaveGame.read(_slot))
	else:
		_wake()
```
<!-- /código -->

## Pruébalo

En plena partida pulsa Esc y luego «Instrucciones». Pulsa Esc una vez para
volver al diálogo y otra para volver al juego.
