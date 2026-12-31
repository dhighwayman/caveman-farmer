# 62. Una hilera en la mochila

Hasta ahora el inventario tenía tres estantes aparte: la cosecha, los platos y
las obras, una caja por cada cosa que existe, aunque no llevaras ninguna. Y no
había límite: podías ir con cuarenta guisantes y doce bancos a la espalda.

Ahora todo lo que llevas que no es un material, una semilla, una herramienta o
un hallazgo va en **una sola hilera de 10 huecos**, y cada hueco es una pila de
hasta 10 de una misma cosa. Catorce trigos son dos huecos (10 y 4); un banco y
una señal, otros dos. Cuando no queda hueco, no entra nada más:

- una cosecha deja en el campo lo que no te cabe (la semilla sigue su propia
  cuenta, la de la lección 60);
- el cocinero no te guisa un plato, ni Ruma te hace una obra, si no tienes dónde
  meterlo; y no puedes recoger una obra puesta con el hacha.

## La hilera, en la bolsa

`Bag` sabe qué hay en la hilera sin guardarla: los tres diccionarios de antes
(`harvest`, `dishes`, `works`) siguen siendo lo que llevas, y `row()` los
reparte en pilas cada vez que se le pregunta, primero la cosecha, luego los
platos, luego las obras, cada uno en el orden de su tabla. `row_room` es lo que
cabe aún de una cosa: lo que le falta a su última pila, más una pila entera por
cada hueco vacío. `give_harvest` ya no mira `carry`, sino ese hueco:

<!-- código: scripts/bag.gd -->
**`scripts/bag.gd`** (cambios)

```gdscript
## Crop kind -> how much of it harvested, the crop itself rather than its seed:
## what the cook makes dishes of. In the bag as far as the inventory's row has
## room (`row_room`); put away, it goes in the cantina's pots, `harvest_store`,
## which cooking takes from too.
var harvest := {}


const WORK := -3
## The inventory's row (`row`): `ROW` places, each a stack of at most `STACK` of
## one thing - a crop, a dish, a work. Out of places, nothing more is taken:
## a harvest leaves the rest in the field, and the cook or Ruma will not make
## you something you have no room for.
const ROW := 10
const STACK := 10
const ROW_CROP := 0
const ROW_DISH := 1
const ROW_WORK := 2


## Into the bag, as much of a harvest as the row has room for; the rest is
## left in the field.
func give_harvest(kind: int, amount: int) -> void:
	var fits := mini(amount, row_room(ROW_CROP, kind))
	if fits > 0:
		harvest[kind] = harvest.get(kind, 0) + fits


## What the inventory's row holds, what by what: the crops, the dishes, the
## works - everything carried that is not a material, a seed, a tool or a find.
func _row_of(what: int) -> Dictionary:
	match what:
		ROW_DISH:
			return dishes
		ROW_WORK:
			return works
	return harvest


## The row as it stands, a place each: `[what, kind, how many]`, at most
## `STACK` in a place - the crops, then the dishes, then the works, each kind
## in table order and its full stacks first.
func row() -> Array:
	var out := []
	for what: int in [ROW_CROP, ROW_DISH, ROW_WORK]:
		var have := _row_of(what)
		var kinds := have.keys()
		kinds.sort()
		for kind: int in kinds:
			var left: int = have[kind]
			while left > 0:
				out.append([what, kind, mini(left, STACK)])
				left -= STACK
	return out


## How many more of something fit in the row: what its last stack still takes,
## and a stack's worth for every empty place.
func row_room(what: int, kind: int) -> int:
	var have: int = _row_of(what).get(kind, 0)
	return (STACK - have % STACK) % STACK + (ROW - row().size()) * STACK
```
<!-- /código -->

## Sin hueco, no

`_row_full` es la pregunta y la respuesta: si no cabe, cierra el banco (que
para el mundo, y con él el globo), hace parpadear la mochila y lo dice. La
preguntan `_cook`, `_make_work` y `_take_down` antes de gastar nada, como todos
los precios del juego:

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
## Takes a work down with the axe: back into the bag, whole.
func _take_down(cell: Vector2i) -> void:
	var work: Work = _placed.get(cell)
	if not work or _row_full(Bag.ROW_WORK, work.kind) \
			or not _player.act(Toolkit.KINDS[Toolkit.AXE]["acts"]):
		return
	await _player.action_hit
	if not is_instance_valid(work):
		return
	_placed.erase(cell)
	_bag.make_work(work.kind)
	var chips := Puff.of(Puff.WOOD)
	chips.position = work.position
	_entities.add_child(chips)
	work.queue_free()
	_sound.play(&"recoger")
	_refresh_craft()


## The cook makes a dish: the crops are paid out of the bag and the pots, and
## the bowl comes back across the room like a tool from a teacher.
func _cook(kind: int) -> void:
	var costs: Dictionary = Dish.KINDS[kind]["costs"]
	if not Bag.enough(_bag.all_harvest(), costs) or _row_full(Bag.ROW_DISH, kind):
		return
	_bag.take_harvest(costs)
	_bag.cook(kind)
	_refresh_craft()
	var cook: Villager = _village.host if _indoors else _village.folk.get(_maker)
	_bench.close()
	if cook:
		await _exchange(cook, costs, Dish.ICONS[kind], Dish.CROP_ICONS)
	_thought.think(&"comer")


## Whether the inventory's row has no room for one more of this (`Bag.row_room`),
## and if so, says so - after closing the bench, which stops the world and
## with it the balloon.
func _row_full(what: int, kind: int) -> bool:
	if _bag.row_room(what, kind) > 0:
		return false
	if _bench.visible:
		_bench.close()
	_hud.deny_materials()
	if not _says.busy():
		_says.say([["No me cabe nada más en la mochila: tiene %d huecos." % Bag.ROW, &"bag", &"full"]])
	return true


## Ruma makes one of his works: paid like a tool, handed over like one, and
## into the bag (`Bag.works`) to be set down from the inventory.
func _make_work(kind: int) -> void:
	var costs: Dictionary = Work.KINDS[kind]["costs"]
	if _maker < 0 or not Folk.KINDS[_maker].has("invents") or not _bag.can_pay(costs) \
			or _offered_works().has(kind) or _row_full(Bag.ROW_WORK, kind):
		return
	_pay(costs)
	_bag.make_work(kind)
	_refresh_craft()
	var maker: Villager = _village.host if _indoors else _village.folk.get(_maker)
	_bench.close()
	if maker:
		await _exchange(maker, costs, Work.icon(kind))
	_thought.think(&"obras")


func _refresh_craft() -> void:
	var missions := _missions()
	_craft.show_state(_bag.carried, _bag.tools, _bag.held, _energy, MAX_ENERGY, _day,
		_bag.all_seeds(), _bag.sowing, missions, _bag.row(),
		_bag.placing if _bag.held == Bag.WORK else -1, _bag.finds,
		_bag.stored, _bag.harvest_store, _bag.seed_store,
		_bag.eating if _bag.held == Bag.DISH else -1, _bag.known)
	# What was cooked, made or taken down may be what the last slot shows.
	_show_seeds()
	_bag.discover()
	_hud.show_known(_bag.known)
```
<!-- /código -->

## La hilera, en pantalla

El inventario cambia sus tres estantes por `_build_row`: un título, «Mochila
(7 de 10)», con lo que hay en las ollas de la cantina detrás, y diez cajas
`ToolSlot` que enseñan un dibujo (`PICTURE`). `show_state` recibe la hilera
ya hecha y pone en cada caja su pila; la del plato o la obra que tienes en la
mano, con el marco dorado. Pinchar un plato o una obra se la pone en la mano y
cierra el inventario; pinchar una cosecha no hace nada, porque la cosecha es
para el cocinero:

<!-- código: scripts/craft_menu.gd -->
**`scripts/craft_menu.gd`**

```gdscript
extends CanvasLayer

## The inventory: who you are, what you carry, and what you are in the middle
## of - two tabs, `Mochila` and `Misiones`, switched with the mouse or `Tab`.
## What a building still wants it says itself, in a balloon over it, but only
## while you are near it; the missions tab is the list you take with you, and
## the one you follow (`mission_tracked`) is marked on the maps.
##
## One screen rather than two, because a character sheet and an inventory answer
## the same question — what have I got. Making things is not here: tools are made
## by the people who know how, on their own bench (`Bench`). It stops the world
## while it is open, like the quit dialog, and for the same reason: reading a
## list is not something to do while the day turns.

signal tool_picked(kind: int)
## Which crop to sow next: the seed slot of the quick bar holds it from then on.
signal seed_picked(kind: int)
## Which mission to follow on the maps: its `id`.
signal mission_tracked(id: int)
## A dish clicked on its shelf: taken in hand, to eat with the action key.
signal dish_picked(kind: int)
## A work clicked on its shelf: taken in hand, to set down.
signal work_picked(kind: int)

@onready var _counts := {
	&"wood": $Center/Panel/Box/Columns/Bag/Counters/Wood/Count,
	&"oak": $Center/Panel/Box/Columns/Bag/Counters/Oak/Count,
	&"yew": $Center/Panel/Box/Columns/Bag/Counters/Yew/Count,
	&"stone": $Center/Panel/Box/Columns/Bag/Counters/Stone/Count,
	&"obsidian": $Center/Panel/Box/Columns/Bag/Counters/Obsidian/Count,
	&"resin": $Center/Panel/Box/Columns/Bag/Counters/Resin/Count,
	&"herb": $Center/Panel/Box/Columns/Bag/Counters/Herb/Count,
	&"flax": $Center/Panel/Box/Columns/Bag/Counters/Flax/Count,
	&"fish": $Center/Panel/Box/Columns/Bag/Counters/Fish/Count,
	&"meat": $Center/Panel/Box/Columns/Bag/Counters/Meat/Count,
}
@onready var _tools: ToolRow = $Center/Panel/Box/Columns/Bag/Tools
@onready var _bag: VBoxContainer = $Center/Panel/Box/Columns/Bag
@onready var _day: Label = $Center/Panel/Box/Columns/Who/Day
@onready var _energy: Control = $Center/Panel/Box/Columns/Who/Energy
@onready var _close: Button = $Center/Panel/Box/Footer/Close
@onready var _columns: Control = $Center/Panel/Box/Columns
@onready var _who: VBoxContainer = $Center/Panel/Box/Columns/Who

## A mission: a title, the step it is on, and a line per thing it still wants - its icon, how many of it you have and how many it wants, green
## once you have enough. A mission is `main.gd`'s to work out (`_missions`);
## this only lays it out, so a mission wanting something other than materials
## is a line with a different icon and nothing new here.
const DONE := Color(0.62, 0.86, 0.45)
const STEP := Color(0.72, 0.66, 0.55)
const TITLE := Color(1.00, 0.86, 0.55)
var _missions: VBoxContainer
## The two pages and their tabs.
var _pages: Array[Control] = []
var _tabs: Array[Button] = []
var _page := 0

var _seed_slots := {}  # Crop kind -> ToolSlot
var _seed_title: Label
## The row (`Bag.row`): `Bag.ROW` boxes, and what is in each as it was last
## shown, `[what, kind, how many]`, for a click to know what it took up.
var _row_slots: Array[ToolSlot] = []
var _row := []
## Over the row: "Mochila", and what is in the cantina's pots after it, the
## way a material has its store after its count.
var _row_title: Label
var _find_slots := {}  # Errand kind -> ToolSlot
## Material -> a label after its count: how much of it is kept in a store.
## The bag column is what is on your back; what you have put away is yours too
## and every price can take it, but it is not in the bag, so it is said apart,
## dimmer, and only when there is some.
var _kept := {}
const KEPT := Color(0.72, 0.66, 0.55)
var _was_focused: Control = null


func _ready() -> void:
	visible = false
	_close.pressed.connect(close)
	_tools.tool_picked.connect(tool_picked.emit)
	for resource: StringName in _counts:
		var kept := Label.new()
		kept.add_theme_color_override("font_color", KEPT)
		kept.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_counts[resource].get_parent().add_child(kept)
		_kept[resource] = kept
	_build_seeds()
	_build_row()
	_build_finds()
	_build_missions()
	_build_tabs()


## `Tab` turns the page. In `_input`, before the GUI, because `Tab` is also
## what moves keyboard focus, and here it should not.
func _input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and not event.echo \
			and event.keycode == KEY_TAB:
		_turn_to((_page + 1) % _pages.size())
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if not (event.is_action_pressed("craft") or event.is_action_pressed("ui_cancel")):
		return
	close()
	# Consumed, or the same Escape would go on to open the quit dialog.
	get_viewport().set_input_as_handled()


func open() -> void:
	# Always on the bag, whichever page it was closed on: the inventory is
	# opened to look at what you have.
	_turn_to(0)
	_was_focused = get_viewport().gui_get_focus_owner()
	visible = true
	get_tree().paused = true
	Cursor.point(&"")  # the arrowhead: whatever the pointer showed is under this now
	_close.grab_focus()


func close() -> void:
	visible = false
	get_tree().paused = false
	if _was_focused:
		_was_focused.grab_focus()


## Everything on the screen at once, because everything on it comes from the same
## place and there is no point letting the halves drift apart.
func show_state(carried: Dictionary, tools: Dictionary, held: int,
		energy: int, most: int, day: int, seeds := {}, sowing := Crop.NONE,
		missions := [], row := [], placing := -1,
		finds := {}, stored := {}, potted := {}, granary := {}, eating := -1,
		known := {}) -> void:
	_show_missions(missions)
	for resource in _counts:
		# Nothing you have never found: its row, and its seed's box.
		_counts[resource].get_parent().visible = known.has(resource)
		_counts[resource].text = str(carried[resource])
		var kept: int = stored.get(resource, 0)
		_kept[resource].text = "+%d en almacén" % kept if kept > 0 else ""
	_tools.show_tools(tools, held)
	_day.text = "Día %d" % day
	_energy.show_level(energy, most)
	# Ghosted with none of it, framed in gold when it is the one you sow: the
	# shelf says both what you can choose and what you chose, and its title says
	# the name the pictures do not.
	for kind in _seed_slots:
		_seed_slots[kind].visible = known.has(kind)
		_seed_slots[kind].show_tool(seeds.get(kind, 0), kind == sowing)
	_seed_title.text = "Semillas" if sowing == Crop.NONE \
		else "Semillas - %s" % Crop.KINDS[sowing]["name"]
	# The boxes count the granary's grain too, because sowing takes it; so what
	# was put away there is said after the title, or putting it away would
	# change nothing on this screen.
	var sacks: int = granary.values().reduce(func(sum: int, n: int) -> int: return sum + n, 0)
	if sacks > 0:
		_seed_title.text += " +%d en el granero" % sacks
	# The row: each place its stack, framed in gold when it is the dish or the
	# work in your hands; the empty places empty.
	_row = row
	for i in _row_slots.size():
		var slot := _row_slots[i]
		if i >= row.size():
			slot.picture = null
			slot.tooltip_text = ""
			slot.show_tool(0, false)
			continue
		var what: int = row[i][0]
		var kind: int = row[i][1]
		slot.picture = _row_picture(what, kind)
		slot.tooltip_text = _row_name(what, kind)
		slot.show_tool(row[i][2], what == Bag.ROW_DISH and kind == eating
			or what == Bag.ROW_WORK and kind == placing)
	var pots: int = potted.values().reduce(func(sum: int, n: int) -> int: return sum + n, 0)
	_row_title.text = "Mochila (%d de %d)" % [row.size(), Bag.ROW]
	if pots > 0:
		_row_title.text += " +%d en la cantina" % pots
	for kind in _find_slots:
		_find_slots[kind].show_tool(finds.get(kind, 0), false)


func _build_missions() -> void:
	_missions = VBoxContainer.new()
	_missions.add_theme_constant_override("separation", 4)
	_missions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# The scroll clips at its edge, and a button flush against it loses the
	# right side of its frame.
	var inset := MarginContainer.new()
	inset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inset.add_theme_constant_override("margin_right", 6)
	inset.add_child(_missions)
	scroll.add_child(inset)
	scroll.visible = false
	_columns.get_parent().add_child(scroll)
	_columns.get_parent().move_child(scroll, _columns.get_index() + 1)
	_pages = [_columns, scroll]


## The tabs, under the title: one button a page, one of them pressed. They
## never take the keyboard, so `Cerrar` keeps it.
func _build_tabs() -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 4)
	var group := ButtonGroup.new()
	for name in ["Mochila", "Misiones"]:
		var tab := Button.new()
		tab.text = name
		tab.toggle_mode = true
		tab.button_group = group
		tab.focus_mode = Control.FOCUS_NONE
		tab.custom_minimum_size.x = 90.0
		tab.pressed.connect(_turn_to.bind(_tabs.size()))
		row.add_child(tab)
		_tabs.append(tab)
	_columns.get_parent().add_child(row)
	_columns.get_parent().move_child(row, _columns.get_index())
	_turn_to(0)


## Shows a page. The missions page takes the bag page's size, measured while
## it was up, so the window does not jump from one to the other.
func _turn_to(page: int) -> void:
	if _pages[0].visible and _columns.size != Vector2.ZERO:
		_pages[1].custom_minimum_size = _columns.size
	_page = page
	for i in _pages.size():
		_pages[i].visible = i == page
		# The theme draws a pressed button barely apart from the others, so the
		# open tab says so in the titles' gold.
		if i == page:
			_tabs[i].add_theme_color_override("font_color", TITLE)
			_tabs[i].add_theme_color_override("font_pressed_color", TITLE)
		else:
			_tabs[i].remove_theme_color_override("font_color")
			_tabs[i].remove_theme_color_override("font_pressed_color")
	_tabs[page].button_pressed = true


## Lays the missions out again from scratch: there are a handful, and they
## change a stage at a time.
func _show_missions(missions: Array) -> void:
	for child in _missions.get_children():
		child.queue_free()
	if missions.is_empty():
		_missions.add_child(_label("Nada pendiente.", STEP))
	for mission: Dictionary in missions:
		if mission != missions[0]:
			var gap := Control.new()
			gap.custom_minimum_size.y = 6.0
			_missions.add_child(gap)
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 8)
		var title := _label(mission["title"], TITLE)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(title)
		if mission["tracked"]:
			head.add_child(_label("En el HUD", DONE))
		else:
			var follow := Button.new()
			follow.text = "Seguir"
			follow.pressed.connect(mission_tracked.emit.bind(mission["id"]))
			head.add_child(follow)
		_missions.add_child(head)
		_missions.add_child(_label(mission["step"], STEP))
		for need: Dictionary in mission["needs"]:
			var line := HBoxContainer.new()
			line.add_theme_constant_override("separation", 4)
			var icon := TextureRect.new()
			icon.texture = need["icon"]
			icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
			line.add_child(icon)
			var enough: bool = need["have"] >= need["want"]
			var count := _label("%d/%d %s" % [mini(need["have"], need["want"]), need["want"],
				need["name"]], DONE if enough else Color.WHITE)
			count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			line.add_child(count)
			_missions.add_child(line)


func _label(text: String, colour: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", colour)
	return label


## The seed shelf: a box per crop, the grain drawn in it and how much you have
## under it, the same slot the quick bar's seed is. Clicking one is choosing it:
## it goes into the bar's seed slot and into your hands, with no button to say
## so, because picking the grain up is what saying so would mean.
##
## Built here rather than laid out in the scene - `Crop.KINDS` decides how many
## boxes there are, so a fifth crop is a row in a table and nothing else. And it
## lives in the bag column rather than on the bench because a seed is something
## you carry, not something you make.
func _build_seeds() -> void:
	_seed_title = Label.new()
	_bag.add_child(_seed_title)
	var shelf := HBoxContainer.new()
	shelf.add_theme_constant_override("separation", 4)
	for kind in Crop.KINDS:
		var slot := ToolSlot.new()
		slot.holds = ToolSlot.SEED
		slot.kind = kind
		slot.keyed = false
		slot.tooltip_text = Crop.KINDS[kind]["name"]
		slot.picked.connect(seed_picked.emit)
		shelf.add_child(slot)
		_seed_slots[kind] = slot
	_bag.add_child(shelf)


## Everything you carry that is not a material, a seed or a tool, in one row
## of `Bag.ROW` places, a stack of up to `Bag.STACK` in each: the crops the
## field gave, the dishes the cook made, the works Ruma made. Clicking a dish
## or a work puts it in your hands and in the quick bar's last slot, and shuts
## the inventory, so the next thing you see is where it goes; a dish is the one
## way to get your strength back without a night's sleep. Clicking a crop does
## nothing, because a crop is for the cook.
func _build_row() -> void:
	_row_title = Label.new()
	_bag.add_child(_row_title)
	var shelf := HBoxContainer.new()
	shelf.add_theme_constant_override("separation", 4)
	for i in Bag.ROW:
		var slot := ToolSlot.new()
		slot.holds = ToolSlot.PICTURE
		slot.keyed = false
		slot.picked.connect(func(_kind: int) -> void: _row_picked(i))
		shelf.add_child(slot)
		_row_slots.append(slot)
	_bag.add_child(shelf)


func _row_picked(place: int) -> void:
	if place >= _row.size():
		return
	match _row[place][0]:
		Bag.ROW_DISH:
			dish_picked.emit(_row[place][1])
		Bag.ROW_WORK:
			work_picked.emit(_row[place][1])
		_:
			return
	close()


static func _row_picture(what: int, kind: int) -> Texture2D:
	match what:
		Bag.ROW_DISH:
			return Dish.ICONS[kind]
		Bag.ROW_WORK:
			return Work.icon(kind)
	return Dish.CROP_ICONS[kind]


static func _row_name(what: int, kind: int) -> String:
	match what:
		Bag.ROW_DISH:
			return "%s: +%d energía" % [Dish.KINDS[kind]["name"], Dish.KINDS[kind]["energy"]]
		Bag.ROW_WORK:
			return Work.KINDS[kind]["name"]
	return Crop.KINDS[kind]["name"]


## What you carry of the errands' finds - a shell or antlers on your way to
## whoever asked. Not yew, obsidian, resin or flax, which are materials and
## counted with them. Under him, three to a row: the bag's column is already
## the height of the screen.
func _build_finds() -> void:
	var finds := {}
	for kind: int in Errand.KINDS:
		if not Errand.KINDS[kind].has("material"):
			finds[kind] = Errand.KINDS[kind]
	_find_slots = _shelf("Hallazgos", finds, Errand.icons(),
		func(kind: int) -> String: return Errand.KINDS[kind]["name"], _who, FIND_ROW)


## How many finds to a row under the portrait.
const FIND_ROW := 3


func _shelf(title: String, table: Dictionary, pictures: Array, tip: Callable,
		into: Container = null, across := 0) -> Dictionary:
	if into == null:
		into = _bag
	var label := Label.new()
	label.text = title
	into.add_child(label)
	var shelf: Container
	if across > 0:
		var grid := GridContainer.new()
		grid.columns = across
		grid.add_theme_constant_override("v_separation", 4)
		grid.add_theme_constant_override("h_separation", 4)
		shelf = grid
	else:
		shelf = HBoxContainer.new()
		shelf.add_theme_constant_override("separation", 4)
	var slots := {}
	for kind: int in table:
		var slot := ToolSlot.new()
		slot.holds = ToolSlot.PICTURE
		slot.picture = pictures[kind]
		slot.kind = kind
		slot.keyed = false
		slot.tooltip_text = tip.call(kind)
		shelf.add_child(slot)
		slots[kind] = slot
	into.add_child(shelf)
	return slots
```
<!-- /código -->

Una caja vacía de la hilera no tiene dibujo, y `ToolSlot` aprende a no pintar
lo que no hay:

<!-- código: scripts/tool_slot.gd -->
**`scripts/tool_slot.gd`** (cambios)

```gdscript
func _draw() -> void:
	var top := 0.0
	if in_bar and keyed:
		top = KEY_HEIGHT
		var font := get_theme_default_font()
		var font_size := get_theme_default_font_size()
		draw_string(font, Vector2(0.0, font.get_ascent(font_size)),
			str(key() % 10), HORIZONTAL_ALIGNMENT_CENTER, WIDTH, font_size,
			FRAME_HELD if _held else KEY)

	var box := Rect2(0.0, top, WIDTH, BOX_HEIGHT)
	draw_rect(box, BACK_HELD if _held else BACK)
	draw_rect(box, FRAME_HELD if _held else FRAME, false, 1.0)
	var faint := 1.0 if _uses > 0 or not in_bar else GHOST
	match holds:
		HANDS:
			Bubble.draw_glyph(self, &"fist", box)
		PICTURE:
			# An empty place in the inventory's row has no picture.
			if picture:
				_draw_picture(box, faint)
		SEED:
			# The quick bar's last slot holds a dish or a work as a picture.
			if picture:
				_draw_picture(box, faint)
			# No seed yet: an empty box, the key still over it.
			elif kind != Crop.NONE:
				Crop.draw_seeds(self, kind, box.grow(-PADDING), faint)
		_:
			Toolkit.draw_icon(self, kind, box.grow(-PADDING), faint, _master)

	if not in_bar or _uses <= 0 or holds == HANDS:
		return

	# What is left, under the box. A tool gets a bar and a seed gets a number, and
	# the difference is not a style choice: a tool's life is a fraction of a known
	# whole, which a bar says at a glance, and a handful of grain has no maximum to
	# be a fraction of - a bar would need one invented.
	if holds == SEED or holds == PICTURE:
		var font := get_theme_default_font()
		var font_size := get_theme_default_font_size()
		draw_string(font, Vector2(0.0, box.end.y + font.get_ascent(font_size) - 1.0),
			str(_uses), HORIZONTAL_ALIGNMENT_CENTER, WIDTH, font_size,
			FRAME_HELD if _held else KEY)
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

## Pruébalo

Cosecha un campo grande de trigo: el inventario enseña «10» y «4» en dos huecos.
Llena los diez huecos y pide al cocinero un plato que no tenga sitio (uno de
una clase nueva, o de una cuya pila ya tiene 10): se cierra el banco y te dice
que no te cabe nada más. Cómete uno y vuelve a caber.
