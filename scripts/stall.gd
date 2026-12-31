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
