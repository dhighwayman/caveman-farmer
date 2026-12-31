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
## Fish or meat clicked: in your hands, to eat or roast (`Dish.RAW`).
signal food_picked(material: StringName)
## "Guardar todo": everything with a store into it (`main.gd`'s `_store_all`).
signal store_all
@onready var _tools: ToolRow = $Center/Panel/Box/Columns/Bag/Tools
@onready var _bag: VBoxContainer = $Center/Panel/Box/Columns/Bag
@onready var _day: Label = $Center/Panel/Box/Columns/Who/Day
@onready var _energy: Control = $Center/Panel/Box/Columns/Who/Energy
@onready var _close: Button = $Center/Panel/Box/Footer/Close
@onready var _columns: Control = $Center/Panel/Box/Columns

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

## The bag (`Bag.row`): a box per place, as many as the biggest sack has, the
## ones the bag you have does not shown; and what is in each as it was last
## shown, `[what, kind, how many]`, for a click to know what it took up.
var _row_slots: Array[ToolSlot] = []
var _row := []
## How many places to a line.
const ACROSS := 8
## Over the bag: "Mochila (7 de 16)".
var _row_title: Label
## How many fossils you have (`Bag.fossils`), set before `show_state`: said
## after the bag's title, since they take none of its places.
var fossils := 0
var _store_button: Button
## What is in the stores, under the bag: yours too and every price can take
## it, but it is not on your back, so it is said apart, dimmer.
var _stores: GridContainer
const KEPT := Color(0.72, 0.66, 0.55)
var _was_focused: Control = null


func _ready() -> void:
	visible = false
	_close.pressed.connect(close)
	_tools.tool_picked.connect(tool_picked.emit)
	_build_row()
	_build_stores()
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


## Everything you carry but the tools, in the bag's places, a stack of up to
## `Bag.STACK` in each: materials, seed, the crops the field gave, the dishes
## the cook made, the works Ruma made, the errands' finds (`Bag.ROW_ORDER`).
## Clicking a seed, a dish or a work puts it in your hands and in the quick
## bar's last slot, and shuts the inventory, so the next thing you see is where
## it goes; a dish is the one way to get your strength back without a night's
## sleep. Clicking anything else does nothing: a material is for paying, a crop
## for the cook. Each box is a seed slot (`ToolSlot.SEED`), which draws the
## grain of its crop when it has no picture.
func _build_row() -> void:
	_row_title = Label.new()
	_bag.add_child(_row_title)
	var shelf := GridContainer.new()
	shelf.columns = ACROSS
	shelf.add_theme_constant_override("h_separation", 4)
	shelf.add_theme_constant_override("v_separation", 4)
	for i in (Bag.SACKS[-1]["places"] as int):
		var slot := ToolSlot.new()
		slot.holds = ToolSlot.SEED
		slot.kind = Crop.NONE
		slot.keyed = false
		slot.picked.connect(func(_kind: int) -> void: _row_picked(i))
		shelf.add_child(slot)
		_row_slots.append(slot)
	_bag.add_child(shelf)
	_store_button = Button.new()
	_store_button.text = "Guardar todo"
	_store_button.tooltip_text = "En el pueblo: cada cosa a su almacén"
	_store_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_store_button.pressed.connect(store_all.emit)
	_bag.add_child(_store_button)


## What the stores hold, under the bag: a picture and a number each.
func _build_stores() -> void:
	var title := Label.new()
	title.text = "En los almacenes"
	_bag.add_child(title)
	_stores = GridContainer.new()
	_stores.columns = 6
	_stores.add_theme_constant_override("h_separation", 10)
	_bag.add_child(_stores)


func _show_stores(stores: Dictionary) -> void:
	for child in _stores.get_children():
		_stores.remove_child(child)
		child.queue_free()
	for keeps: StringName in stores:
		if stores[keeps] <= 0:
			continue
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 3)
		var icon := TextureRect.new()
		icon.texture = Dish.CROP_ICONS[0] if keeps == Bag.HARVEST else Handover.ICONS[keeps]
		icon.custom_minimum_size = Vector2(14, 12)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		line.add_child(icon)
		line.add_child(_label(str(stores[keeps]), KEPT))
		_stores.add_child(line)
	if _stores.get_child_count() == 0:
		_stores.add_child(_label("Nada guardado", KEPT))


func _row_picked(place: int) -> void:
	if place >= _row.size():
		return
	match _row[place][0]:
		Bag.ROW_SEED:
			seed_picked.emit(_row[place][1])
		Bag.ROW_DISH:
			dish_picked.emit(_row[place][1])
		Bag.ROW_WORK:
			work_picked.emit(_row[place][1])
		Bag.ROW_MATERIAL when Dish.RAW.has(_row[place][1]):
			food_picked.emit(_row[place][1])
		_:
			return
	close()


static func _row_picture(what: int, kind: Variant) -> Texture2D:
	match what:
		Bag.ROW_MATERIAL:
			return Handover.ICONS[kind]
		Bag.ROW_FIND:
			return Errand.icon(kind)
		Bag.ROW_DISH:
			return Dish.ICONS[kind]
		Bag.ROW_WORK:
			return Work.icon(kind)
	return Dish.CROP_ICONS[kind]


static func _row_name(what: int, kind: Variant) -> String:
	match what:
		Bag.ROW_MATERIAL when Dish.RAW.has(kind):
			return "%s: a la mano, para comer o asar en un fuego" % Bag.NAMES[kind].capitalize()
		Bag.ROW_MATERIAL:
			return Bag.NAMES[kind].capitalize()
		Bag.ROW_SEED:
			return "Semilla de %s" % Crop.KINDS[kind]["name"].to_lower()
		Bag.ROW_FIND:
			return Errand.KINDS[kind]["name"]
		Bag.ROW_DISH:
			return "%s: +%d energía" % [Dish.KINDS[kind]["name"], Dish.KINDS[kind]["energy"]]
		Bag.ROW_WORK:
			return Work.KINDS[kind]["name"]
	return Crop.KINDS[kind]["name"]
