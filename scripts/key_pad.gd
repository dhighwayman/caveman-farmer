class_name KeyPad
extends BoxContainer

## The on-screen buttons: the one key you do things with, and the screens you open.
##
## The whole of this file is one idea, and it is the reason there is no second
## copy of anything here. A button does not call `main.gd`, and it does not emit a
## signal that something has to be wired to. **It presses the key.**
##
## ```gdscript
## var press := InputEventAction.new()
## press.action = action
## press.pressed = true
## Input.parse_input_event(press)
## ```
##
## That goes through Godot's own input pipeline, so `_unhandled_input` sees it
## exactly as it sees the keyboard and `event.is_action_pressed("craft")` is true
## for both. Every rule about what a key does - that `E` means a cast with the rod
## out and a bridge on a bank, that the workshop closes itself because
## it is paused - keeps working without knowing that buttons exist, and there is
## no second path to keep in step with the first.
##
## `Input.action_press()` is the nearby function that does *not* work: it sets the
## action's state for polling, which is what `Input.get_axis` reads for walking,
## but dispatches no event, so nothing listening in `_unhandled_input` ever hears
## it.

## The two groups, and what is in them. Rows rather than two hand-laid-out rows of
## buttons, so adding a key to the game is a line here and a line in the input map.
##
## `label` is the word and `key` is what is written on the keyboard - both, because
## the word is what you press with a mouse and the key is how you learn to stop.
const PADS := {
	&"do": [
		{"label": "Inventario", "key": "I", "action": &"craft",
			"icon": preload("res://assets/ui/icon_workshop.png")},
		{"label": "Mapa", "key": "M", "action": &"map",
			"icon": preload("res://assets/ui/icon_map.png")},
		{"label": "Actuar", "key": "E", "action": &"gather",
			"icon": preload("res://assets/ui/icon_act.png")},
	],
}

## How wide a button of each kind is: enough for the longest word the action
## key says ("Hablar con Tarsa"), and never wider - a button that grew with its
## word pushed the whole column about every time something came within reach.
## How tall is the same rule: always the height a pictogram needs (`say`'s
## `sign`, `Bubble.GLYPH`, taller than the buttons' own 24-pixel icons), so the
## action button does not grow when it has something to do.
const WIDE := {&"do": 148.0}
## The plank round each button's picture and words (`PAD`), tighter than the
## theme's: the column sits on its own, with no panel round it, and the three
## planks are the frame - a quarter of the corner was frame and margin.
const PAD := Vector2(6.0, 3.0)

## Which of the two runs down the screen instead of across it.
##
## Once the buttons carried pictures they got wide enough that a row of them
## across the bottom left reached into the quick bar, which is centred there.
## Stacking them is not a workaround for that - it is the better shape anyway: the
## one you press all day stays under your right hand, and the ones you open things
## with are a column you scan rather than a row you read.
const DOWN := &"do"

## A refusal that the screen a button opens would explain - the bag is full,
## something is missing - shakes that button `SHAKE` pixels for `SHAKE_FOR`
## seconds and flushes it `SORE`, fading back.
const SHAKE := 3.0
const SHAKE_FOR := 0.4
const SORE := Color(2.0, 0.6, 0.5)

## Which group this row holds. Set it in the scene.
@export var pad := &"do"

## Action -> its button and its row, for `say` to find.
var _buttons := {}
var _keys := {}
## Action -> the shake running on its button, and where the button rests.
var _shaking := {}
var _rest := {}


func _ready() -> void:
	vertical = pad == DOWN
	add_theme_constant_override("separation", 2)
	for key in PADS[pad]:
		_buttons[key["action"]] = _build(key)
		_keys[key["action"]] = key
		add_child(_buttons[key["action"]])
		# Its frame is the theme's, known only once it is in the tree.
		var button: Button = _buttons[key["action"]]
		for look: StringName in [&"normal", &"hover", &"pressed", &"disabled"]:
			var plank: StyleBox = button.get_theme_stylebox(look).duplicate()
			plank.content_margin_left = PAD.x
			plank.content_margin_right = PAD.x
			plank.content_margin_top = PAD.y
			plank.content_margin_bottom = PAD.y
			button.add_theme_stylebox_override(look, plank)
		button.custom_minimum_size = Vector2(WIDE[pad], PAD.y * 2.0 + Bubble.GLYPH.y)


## Puts a word on a key's button, and a picture: what pressing it would do right
## now, or the row's own `label` and icon, faded, when it would do nothing.
## `main.gd` says which - the button only shows it, so it cannot promise what the
## key will not do.
func say(action: StringName, word: String, sign: Texture2D = null) -> void:
	var button: Button = _buttons.get(action)
	if not button:
		return
	var key: Dictionary = _keys[action]
	button.text = "%s  %s" % [word if word != "" else key["label"], key["key"]]
	button.icon = sign if sign else key["icon"]
	button.modulate.a = 1.0 if word != "" else 0.55


## Shakes a key's button and flushes it red (`SORE`): what it opens is where
## the trouble is. Shaken again before it stops, it starts over from rest.
func shake(action: StringName) -> void:
	var button: Button = _buttons.get(action)
	if not button:
		return
	if _shaking.has(action):
		_shaking[action].kill()
	else:
		_rest[action] = button.position.x
	var rest: float = _rest[action]
	var tween := create_tween()
	_shaking[action] = tween
	tween.tween_method(func(t: float) -> void:
		button.position.x = rest + roundf(sin(t * TAU * 3.0) * SHAKE * (1.0 - t))
		button.self_modulate = SORE.lerp(Color.WHITE, t),
		0.0, 1.0, SHAKE_FOR)
	tween.tween_callback(func() -> void:
		_shaking.erase(action)
		queue_sort())


## Where a key's button is, in the HUD's coordinates, for a spotlight to leave
## it lit; empty if this row has no such key.
func rect_of(action: StringName) -> Rect2:
	var button: Button = _buttons.get(action)
	return button.get_global_rect() if button else Rect2()


## A line with its keys written in: `{gather}` becomes "(E)", `{map}` "(M)",
## read off `PADS` so a line that tells you which key to press can never name a
## different one from the button that presses it; any other action's
## `{name}`, off the input map.
static func keyed(text: String) -> String:
	for group: StringName in PADS:
		for key: Dictionary in PADS[group]:
			text = text.replace("{%s}" % key["action"], "(%s)" % key["key"])
	# A key with no button, like the fence's turn: its first key in the input map.
	for action: StringName in InputMap.get_actions():
		var tag := "{%s}" % action
		if not text.contains(tag):
			continue
		var events := InputMap.action_get_events(action)
		if not events.is_empty() and events[0] is InputEventKey:
			var key: InputEventKey = events[0]
			var code := key.physical_keycode if key.physical_keycode else key.keycode
			text = text.replace(tag, "(%s)" % OS.get_keycode_string(code))
	return text


func _build(key: Dictionary) -> Button:
	var button := Button.new()
	button.text = "%s  %s" % [key["label"], key["key"]]
	button.icon = key["icon"]
	# Never scaled: the icons were imported at 24 and the button is built around
	# them, which is the same deal the quick-bar slots get.
	button.expand_icon = false
	button.clip_text = true
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	# Never takes the keyboard. A button with focus would swallow the very key it
	# stands for: press `E` once with the mouse and every `E` after that would be
	# "activate the focused button" instead of "swing".
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(_tap.bind(key["action"]))
	return button


## Presses a key, and lets go of it on the next frame.
##
## Both halves are needed. The press is what everything listening in
## `_unhandled_input` reacts to; the release is what stops the action reading as
## held down for ever, which would leave `Input.is_action_pressed` true and, for a
## direction, walk you off the map.
func _tap(action: StringName) -> void:
	var press := InputEventAction.new()
	press.action = action
	press.pressed = true
	Input.parse_input_event(press)

	await get_tree().process_frame

	var let_go := InputEventAction.new()
	let_go.action = action
	let_go.pressed = false
	Input.parse_input_event(let_go)
