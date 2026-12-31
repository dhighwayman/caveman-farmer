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
	var kinds: Array = Dish.KINDS.keys().filter(func(kind: int) -> bool:
		return not Dish.KINDS[kind].has("roasts")) if _cooks else [row["teaches"]]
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
