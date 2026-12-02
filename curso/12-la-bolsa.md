# 12. La bolsa

Al terminar esta lección, lo que suelta cada golpe ya no se pierde: va a la
bolsa del cavernícola, que admite diez de cada material como mucho. Arriba a la
izquierda, junto a la barra de energía, unos contadores dicen cuánto tienes de
cada cosa; abajo en el centro, otra fila dice cuánto llevas encima de las diez
que caben. Con la bolsa llena de algo, intentar coger más hace que se doble bajo
el peso, se seque la frente y le salten unas gotas de sudor.

## La bolsa

Crea `scripts/bag.gd`. Es un `RefCounted`, no un nodo: sólo hace cuentas. Las
decisiones siguen en `main.gd`, que es el único que gasta materiales o cambia lo
que llevas; la bolsa le hace las sumas. La cabecera ya habla de almacenes,
herramientas y semillas, que llegarán más adelante; por ahora sólo existe
`carried`.

<!-- código: scripts/bag.gd -->
**`scripts/bag.gd`**

```gdscript
class_name Bag
extends RefCounted

## What you have: what is on your back, what is in the stores, the tools you have
## made and the seeds you carry.
##
## Only the arithmetic. `main.gd` owns one and is the only thing that calls it -
## it is still the one place that spends materials, it just does the sums here -
## and it says on screen what changed, because the HUD is its to talk to. Every
## dictionary holds only what exists: an exhausted entry is erased, so `has()` is
## the question.

## The most of any one material he can carry. Past it, reaching for more is a
## man bent double wiping his brow (`Player.STRAIN`).
const CARRY := 10

## What to call each resource when a recipe is read out.
const NAMES := {&"wood": "madera", &"stone": "piedra", &"herb": "hierba",
	&"fish": "pescado"}

## Material -> how many on your back. Always all four, even at nought, because
## the HUD shows all four.
var carried := {&"wood": 0, &"stone": 0, &"herb": 0, &"fish": 0}


## Everything you have of each material: what every price is checked against
## and paid out of.
func stock() -> Dictionary:
	return carried.duplicate()


func can_pay(costs: Dictionary) -> bool:
	return enough(stock(), costs)


func shortfall(costs: Dictionary) -> Dictionary:
	return missing(stock(), costs)


## Pays out of the bag. Check `can_pay` first.
func take(costs: Dictionary) -> void:
	for resource: StringName in costs:
		carried[resource] -= costs[resource]


## Whether there is no room on your back for any more of this. Nothing (`&""`)
## always fits.
func full(resource: StringName) -> bool:
	return resource != &"" and carried.get(resource, 0) >= CARRY


## Into the bag, as much as fits: what does not is left where it fell.
func add(resource: StringName, amount: int) -> void:
	carried[resource] = mini(carried[resource] + amount, CARRY)


## Takes up to `most` of a material out of the bag, and says how many came.
## What a building is handed.
func take_out(resource: StringName, most: int) -> int:
	var amount := mini(most, carried[resource])
	carried[resource] -= amount
	return amount


# --------------------------------------------------------------------------
# Prices, for anything that has one
# --------------------------------------------------------------------------

## A bill of materials as one line of text: "1 madera + 2 piedra". Takes the costs
## rather than a kind, because the house's building stages are priced in the same
## materials and there is no reason for them to be read out differently.
static func bill(costs: Dictionary) -> String:
	var parts := PackedStringArray()
	for resource in costs:
		parts.append("%d %s" % [costs[resource], NAMES[resource]])
	return " + ".join(parts)


## Whether some amounts are enough for a bill. Lives here rather than in each of
## the places that ask, so a greyed-out button and the refusal behind it can
## never disagree.
static func enough(carried: Dictionary, costs: Dictionary) -> bool:
	for resource in costs:
		if carried.get(resource, 0) < costs[resource]:
			return false
	return true


## What some amounts are short of a bill: resource -> how many more, only the
## ones that are short. Empty is "you can pay", which is `enough` said the other
## way round, and the two are written next to each other so they cannot come
## apart.
static func missing(carried: Dictionary, costs: Dictionary) -> Dictionary:
	var missing := {}
	for resource in costs:
		var short: int = costs[resource] - carried.get(resource, 0)
		if short > 0:
			missing[resource] = short
	return missing


## A shortfall as one line of Spanish: "Falta 1 madera", "Faltan 2 madera y 1
## piedra". Plural on the verb when more than one thing is missing in all, which
## is how anybody would say it.
static func lacking(missing: Dictionary) -> String:
	var total := 0
	for resource in missing:
		total += missing[resource]
	return ("Faltan " if total > 1 else "Falta ") + listed(missing)


## Amounts as they would be said: "1 madera", "1 madera y 2 piedra", "2 madera,
## 1 piedra y 1 hierba".
static func listed(amounts: Dictionary) -> String:
	var parts := PackedStringArray()
	for resource in amounts:
		parts.append("%d %s" % [amounts[resource], NAMES[resource]])
	if parts.size() == 1:
		return parts[0]
	return ", ".join(parts.slice(0, parts.size() - 1)) + " y " + parts[-1]
```
<!-- /código -->

- `carried` tiene siempre los cuatro materiales (madera, piedra, hierba y
  pescado), aunque estén a cero, porque el HUD enseña los cuatro.
- `CARRY` es el máximo de cada uno: 10. `full` dice si no cabe ni uno más, y
  `add` mete lo que quepa; lo que no cabe se queda donde cayó.
- `stock()` es todo lo que tienes de cada material, lo que se mira para pagar
  cualquier precio. Hoy es una copia de la bolsa; cuando haya almacenes, será la
  bolsa más los almacenes, y nada más tendrá que cambiar.
- `enough` y `missing` comparan unas cantidades con una lista de precios, y
  `bill`, `lacking` y `listed` la escriben en castellano. Viven aquí, una al lado
  de la otra, para que un botón gris y la negativa que hay detrás no puedan
  discrepar nunca.

## El sudor

Crea `scripts/sweat.gd`: una gota que sale de la frente hacia un lado, cae y se
desvanece, dibujada en `_draw()`. La animación de esforzarse (`Player.STRAIN`) le
enseña doblado y secándose la frente, y a este tamaño eso se lee igual de bien
como «cansado» que como «demasiado cargado»; las gotas son lo que dice que está
haciendo un esfuerzo. Son código y no dibujo porque tienen que separarse de él,
y los fotogramas de un sprite no pueden.

<!-- código: scripts/sweat.gd -->
**`scripts/sweat.gd`**

```gdscript
class_name Sweat
extends Node2D

## A drop of sweat flicked off his brow: up and out to one `side`, then down,
## fading. The strain animation has him bent double and wiping his forehead, and
## at 48 pixels that reads as tired as easily as overloaded; the drops are what
## say he is working too hard. Drawn rather than drawn by PixelLab because they
## have to leave him, and a sprite's frames cannot.

const COLOR := Color(0.72, 0.88, 1.0)
const OUTLINE := Color(0.20, 0.30, 0.45)
const LIFE := 0.7
## How fast it leaves, in pixels a second, and how hard it falls.
const FLING := Vector2(28.0, -46.0)
const FALL := 150.0

## Which way it flies: -1 left, 1 right. Set before adding it.
var side := 1.0
## How long it waits before it appears, so a few drops come one after another.
var delay := 0.0

var _age := 0.0


func _ready() -> void:
	z_as_relative = false
	z_index = 90
	visible = delay <= 0.0


func _process(delta: float) -> void:
	if delay > 0.0:
		delay -= delta
		visible = delay <= 0.0
		return
	_age += delta
	if _age >= LIFE:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	if delay > 0.0:
		return
	var at := Vector2(FLING.x * side * _age, FLING.y * _age + FALL * 0.5 * _age * _age)
	var alpha := 1.0 - _age / LIFE
	at = at.round()
	# A teardrop three pixels wide: a point on top, round underneath.
	draw_rect(Rect2(at + Vector2(-1, -2), Vector2(3, 4)), Color(OUTLINE, alpha))
	draw_rect(Rect2(at + Vector2(0, -3), Vector2(1, 1)), Color(OUTLINE, alpha))
	draw_rect(Rect2(at + Vector2(0, -1), Vector2(1, 2)), Color(COLOR, alpha))
```
<!-- /código -->

## Los contadores

En `scenes/hud.tscn` hay dos grupos nuevos. Los iconos son
`assets/ui/icon_wood.png`, `icon_stone.png`, `icon_herb.png` e
`icon_fish.png`.

- Dentro de `Panel/Box`, encima de `Energy` (el primer hijo de `Box`), un
  **`HBoxContainer`** llamado **`Counters`** (separación `10`) con cuatro
  **`HBoxContainer`** (`Wood`, `Stone`, `Herb`, `Fish`, separación `3`). Cada uno
  lleva un **`TextureRect`** `Icon` con su icono y *Stretch Mode* `Keep Centered`,
  y un **`Label`** `Count` con texto `0` y alineación vertical centrada. La barra
  de energía, debajo, se estira hasta lo ancho que sea esta fila.
- Abajo en el centro, como hijo de `HUD`, un **`PanelContainer`** llamado
  **`Hotbar`** anclado abajo al centro (*Anchors Preset* `Center Bottom`, offsets
  arriba y abajo a `-4`), con un **`VBoxContainer`** `Rows` (separación `3`) y
  dentro un **`HBoxContainer`** `Bag` (separación `12`, centrado) con los mismos
  cuatro grupos de icono y `Label` (separación `2`), esta vez con texto `0/10`. Se llama `Hotbar` porque
  más adelante tendrá también la barra de herramientas.

<!-- código: scenes/hud.tscn -->
**`scenes/hud.tscn`**

```ini
[gd_scene load_steps=8 format=3]

[ext_resource type="Script" path="res://scripts/hud.gd" id="1_hud"]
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
custom_minimum_size = Vector2(120, 7)
layout_mode = 2
script = ExtResource("5_energy")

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
```
<!-- /código -->

En `scripts/hud.gd`, `show_amount` pone los dos números de un material, el total
de arriba y el `n/10` de abajo, y hace destellar (`_flash`) sólo el que ha
cambiado: un número que cambia en una esquina es fácil de perder de vista
mientras miras a tus pies. `deny_bag` es la negativa de la bolsa llena: el mismo
sonido que todas, y el destello rojo en el contador de la bolsa, porque lo que
falla es la bolsa.

<!-- código: scripts/hud.gd -->
**`scripts/hud.gd`** (cambios)

```gdscript
## What a counter flashes when it goes up.
const GAIN := Color(2.0, 1.8, 0.6)
const SHORT := Color(2.0, 0.6, 0.5)

@onready var _counts := {
	&"wood": $Panel/Box/Counters/Wood/Count,
	&"stone": $Panel/Box/Counters/Stone/Count,
	&"herb": $Panel/Box/Counters/Herb/Count,
	&"fish": $Panel/Box/Counters/Fish/Count,
}
@onready var _bag := {
	&"wood": $Hotbar/Rows/Bag/Wood/Count,
	&"stone": $Hotbar/Rows/Bag/Stone/Count,
	&"herb": $Hotbar/Rows/Bag/Herb/Count,
	&"fish": $Hotbar/Rows/Bag/Fish/Count,
}
@onready var _energy: EnergyBar = $Panel/Box/Energy


func use_sound(sound: Sound) -> void:
	...


## How much of something you have, bag and stores together, and how much of it
## is in the bag, out of `most`. Each flashes only when it changed, so putting
## wood in the store lights the bag and leaves the corner alone.
func show_amount(resource: StringName, amount: int, carried: int, most: int) -> void:
	if _counts[resource].text != str(amount):
		_flash(_counts[resource], GAIN)
	_counts[resource].text = str(amount)
	var bag := "%d/%d" % [carried, most]
	if _bag[resource].text != bag:
		_flash(_bag[resource], GAIN)
	_bag[resource].text = bag


## The bag is full of this: its count flashes, the same refusal noise as every
## other, because the bag is what was wrong.
func deny_bag(resource: StringName) -> void:
	if _sound:
		_sound.play(&"negar")
	_flash(_bag[resource], SHORT)


func show_day(day: int) -> void:
	...


## Flashes a label back down from `tone`. A number ticking over in a corner is
## easy to miss while you are looking at your feet.
func _flash(label: Label, tone: Color) -> void:
	var tween := create_tween()
	tween.tween_property(label, "modulate", Color.WHITE, 0.3).from(tone)
```
<!-- /código -->

## Llenar la bolsa

En `scripts/main.gd`, `_bag` es la bolsa. `_wire_prop` conecta ahora también la
señal `gathered` de cada objeto, que hasta ahora no escuchaba nadie. Y en
`_on_gather_requested`, antes de nada, `_full` pregunta si la bolsa tiene sitio
para lo que da el objeto (la columna `gives`). Va **antes** de comprobar la
energía: una negativa no puede costarte nada.

<!-- código: scripts/main.gd _bag _wire_prop _on_gather_requested -->
**`scripts/main.gd`** (cambios)

```gdscript
var _veiled := {}
## What you carry, have stored, have made and can sow.
var _bag := Bag.new()


## Listens to a prop the streamer has brought in.
func _wire_prop(prop: Harvestable, cell: Vector2i) -> void:
	prop.gathered.connect(_on_gathered)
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
		_streamer.forget(cell))


func _on_gather_requested() -> void:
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
	var cost: int = recipe["energy"]
	var action: int = recipe["action"]
	if not _has_energy(cost) or not _player.act(action):
		return
	_spend(cost)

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

`_full` es la negativa entera: si la bolsa está llena de eso, el jugador hace
`STRAIN`, salen tres gotas de sudor (`_sweat`, una tras otra y a lados
alternos) y el contador de la bolsa destella. `_on_gathered` mete en la bolsa lo
que ha soltado el golpe y actualiza los dos números con `_show_stock`. Que
`_full` pregunte antes de empezar el trabajo hace que aquí sólo haya que recortar
la última brazada: tres troncos de un árbol con dos huecos en la bolsa.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
func _tired() -> bool:
	...


## The corner's count of a material and the bag's, from the bag.
func _show_stock(resource: StringName) -> void:
	_hud.show_amount(resource, _bag.stock()[resource], _bag.carried[resource], Bag.CARRY)


## Whether the bag has no room for any more of this, and if so, says so: he
## strains under it, sweat flies, and the bag's count flashes.
func _full(resource: StringName) -> bool:
	if not _bag.full(resource):
		return false
	if _player.act(Player.STRAIN):
		_sweat()
	_hud.deny_bag(resource)
	return true


## Drops of sweat off his brow, a few, either side.
func _sweat() -> void:
	for i in 3:
		var drop := Sweat.new()
		drop.position = _player.position + Vector2(randf_range(-7.0, 7.0), -40.0)
		drop.side = -1.0 if i % 2 == 0 else 1.0
		drop.delay = i * 0.35
		_entities.add_child(drop)
```

**`scripts/main.gd`** (cambios)

```gdscript
func _on_day_changed(day: int) -> void:
	...


## Into the bag, as much as fits: what does not is left where it fell. The
## refusal is asked before any work starts (`_full`), so this only clips the last
## armful - three logs off a tree with two places left in the bag.
func _on_gathered(resource: StringName, amount: int) -> void:
	_bag.add(resource, amount)
	_show_stock(resource)
```
<!-- /código -->

## Pruébalo

Pulsa **F5**. Arriba a la izquierda hay cuatro contadores a cero y, debajo, la
barra de energía con su misma anchura; abajo en el centro, cuatro `0/10`.

Tala un árbol: al caer, los dos contadores de madera destellan y marcan 3.
Recoge su tocón: 5. Sigue hasta llegar a 10 y pulsa **E** sobre otro tronco:
el cavernícola se dobla, le saltan gotas de sudor, el `10/10` destella en rojo y
no gasta energía. Las piedras y la hierba siguen entrando, cada una con su
propio límite.
