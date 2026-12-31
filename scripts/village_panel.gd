class_name VillagePanel
extends PanelContainer

## Beside the clock: what the village eats a day out of the stores
## (`main.gd`'s `_upkeep`), against what the stores hold of it, and whether it
## is content. A click unfolds every store - the one place out of doors that
## says what is put by, because the upkeep is paid out of the stores alone and
## you need to know what is in them without walking into each building. A need
## that tomorrow's dawn will not meet, counting what is still to come home
## today (`main.gd`'s `_tomorrow`), is drawn in the warning colour, and a line
## under them says so: the day before, not the morning after.
##
## Hidden until somebody's upkeep has started: before then the village eats
## nothing, and a panel of noughts would be one more thing to read.

## The order the needs are shown in: the houses' first, then the mouths'.
const ORDER := [&"wood", &"stone", &"fish", &"meat", Bag.HARVEST]
## The mood's words and colours, by `Village` mood.
const MOODS := ["Pueblo contento", "Pueblo descontento", "Pueblo enfadado"]
const TONES := [Color(0.62, 0.86, 0.45), Color(1.00, 0.82, 0.42), Color(1.00, 0.62, 0.50)]
const SHORT := Color(1.00, 0.62, 0.50)
## The pictures at half their size, as in the corner.
const ICON := Vector2(14, 12)
## The `store` pictogram, cut out of `Bubble.SIGNS`.
static var STORE := _glyph(&"store")
## A load brought home (`brought`): its count lights up this colour, and a
## "+1" with its picture rises up to the panel's foot and fades, `RISE`
## pixels over `RISING` seconds.
const LIT := Color(1.00, 0.86, 0.40)
const RISE := 14.0
const RISING := 1.2

var _mood: Label
var _needs: HBoxContainer
var _warning: Label
var _stores: GridContainer
## What was last shown, so a refresh that changes nothing rebuilds nothing.
var _shown := []


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	tooltip_text = "Clic: lo que hay en los almacenes"
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	_mood = Label.new()
	box.add_child(_mood)
	_needs = HBoxContainer.new()
	_needs.add_theme_constant_override("separation", 8)
	_needs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_needs)
	_warning = Label.new()
	_warning.text = "Mañana faltará"
	_warning.add_theme_color_override("font_color", SHORT)
	box.add_child(_warning)
	_stores = GridContainer.new()
	_stores.columns = 3
	_stores.add_theme_constant_override("h_separation", 8)
	_stores.visible = false
	_stores.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_stores)


## `upkeep` is store -> eaten a day, `stores` store -> what is in it (every
## material, and `Bag.HARVEST` for the field's pots and grain together),
## `mood` a `Village` mood, `short` what tomorrow's dawn will lack.
func show_village(upkeep: Dictionary, stores: Dictionary, mood: int,
		short: Dictionary) -> void:
	var shown := [upkeep, stores, mood, short]
	if shown == _shown:
		return
	_shown = shown.duplicate(true)
	visible = not upkeep.is_empty()
	_mood.text = MOODS[mood]
	_mood.add_theme_color_override("font_color", TONES[mood])
	_warning.visible = not short.is_empty()
	_clear(_needs)
	for takes: StringName in ORDER:
		if not upkeep.has(takes):
			continue
		var have: int = stores.get(takes, 0)
		var tone := SHORT if short.has(takes) else Color.WHITE
		var need := _count(takes, "-%d (" % upkeep[takes], tone)
		# What is put by is the stores', and says so with their pictogram: a
		# bare number in brackets read as part of what is eaten.
		var store := TextureRect.new()
		store.texture = STORE
		store.custom_minimum_size = ICON
		store.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		store.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		store.mouse_filter = Control.MOUSE_FILTER_IGNORE
		need.add_child(store)
		var kept := Label.new()
		kept.text = "%d)" % have
		kept.add_theme_color_override("font_color", tone)
		need.add_child(kept)
		_needs.add_child(need)
	_clear(_stores)
	for keeps: StringName in stores:
		if stores[keeps] > 0:
			_stores.add_child(_count(keeps, str(stores[keeps]), Color.WHITE))
	if _stores.get_child_count() == 0:
		var none := Label.new()
		none.text = "Almacenes vacíos"
		_stores.add_child(none)


## A villager brought a load of `keeps` home: the panel says so, for each one.
## Called after the stores have been shown with it in.
func brought(keeps: StringName) -> void:
	if not visible:
		return
	for box: Container in [_needs, _stores]:
		for row: Node in box.get_children():
			if row.get_meta(&"keeps", &"") == keeps:
				row.modulate = LIT
				create_tween().tween_property(row, "modulate", Color.WHITE, RISING)
	var plus := _count(keeps, "+1", LIT)
	plus.top_level = true
	add_child(plus)
	plus.reset_size()
	plus.global_position = global_position + Vector2((size.x - plus.size.x) / 2.0, size.y + RISE)
	var tween := create_tween().set_parallel()
	tween.tween_property(plus, "global_position:y", plus.global_position.y - RISE, RISING)
	tween.tween_property(plus, "modulate:a", 0.0, RISING).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(plus.queue_free)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT:
		_stores.visible = not _stores.visible
		accept_event()


## A store's picture and a number after it.
func _count(keeps: StringName, text: String, tone: Color) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.set_meta(&"keeps", keeps)
	row.add_theme_constant_override("separation", 3)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon := TextureRect.new()
	icon.texture = Dish.CROP_ICONS[0] if keeps == Bag.HARVEST else Handover.ICONS[keeps]
	icon.custom_minimum_size = ICON
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", tone)
	row.add_child(label)
	return row


func _clear(box: Container) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()


static func _glyph(name: StringName) -> AtlasTexture:
	var cut := AtlasTexture.new()
	cut.atlas = Bubble.SIGNS
	cut.region = Rect2(Vector2(Bubble.GLYPHS.find(name) * Bubble.GLYPH.x, 0.0), Bubble.GLYPH)
	return cut
