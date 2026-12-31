extends CanvasLayer

## Everything drawn over the world: what you have left in you, where the day
## is, what the village needs, and what is in your hands.
##
## What you carry is not here. The corner used to count the bag, a column per
## kind of thing; once the inventory held everything carried, in its places,
## the corner was a second copy of it to read while walking. What you pick up
## is said where you pick it up (`Gain`), and when the bag is the trouble - it
## is full, or short of something - the inventory's button shakes, because
## that is where you would go to see why.

## Forwarded from the quick bar, so `main.gd` hears about a slot being clicked
## without having to know the HUD's node names: a tool, or `Toolkit.NONE` for
## the hands; and the last slot, whatever `main.gd` has put in it.
signal tool_picked(kind: int)
signal item_picked

## The gap between the quick bar and the energy beside it.
const BESIDE := 10.0
## And between the village's panel and the clock, which are two things to read
## rather than one line.
const APART := 24.0

## How long the screen takes to go black when you lie down, and to come back.
const BLINK := 0.45

## How long the line saying what is missing stays up, and how long it takes to
## go; and how far above the inventory's button it sits.
const SHORT_FOR := 2.6
const SHORT_FADE := 0.5
const OVER := 4.0

## The spotlight on a key's button, the first time it is worth knowing
## (`Thought.HINTS`' `key`): everything else goes this dark but him and what he
## is saying, the button's frame pulses `GLOW` every `PULSE` seconds, and it all
## goes the moment the key is pressed, the action button says something else, or
## after `SPOT_FOR` seconds of being ignored.
const SPOT_DARK := 0.72
const SPOT_IN := 0.35
const SPOT_FOR := 10.0
const SPOT_MARGIN := 6.0
const PULSE := 0.8
const GLOW := Color(1.00, 0.86, 0.45)
const SPOT_SHADER := """
shader_type canvas_item;
uniform vec2 size;
uniform vec4 key;
uniform vec4 speaker;
uniform vec4 place;
uniform float dark;
// How far outside a rounded rectangle a point is, in pixels.
float outside(vec2 p, vec4 box, float round) {
	vec2 half_size = box.zw * 0.5 - round;
	vec2 d = abs(p - box.xy - box.zw * 0.5) - half_size;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - round;
}
void fragment() {
	vec2 p = UV * size;
	float lit = max(1.0 - smoothstep(0.0, 6.0, outside(p, key, 4.0)),
		1.0 - smoothstep(0.0, 24.0, outside(p, speaker, 16.0)));
	lit = max(lit, 1.0 - smoothstep(0.0, 24.0, outside(p, place, 16.0)));
	COLOR = vec4(0.0, 0.0, 0.0, dark * (1.0 - lit));
}
"""

@onready var _short: Label = $Short
@onready var _energy: EnergyBar = $Vigor/Bars/Energy
@onready var _breath: EnergyBar = $Vigor/Bars/Breath
@onready var _hunger: EnergyBar = $Vigor/Bars/Hunger
@onready var _sleep: EnergyBar = $Vigor/Bars/Sleep
@onready var _vigor: Control = $Vigor
@onready var _bar: Control = $Hotbar
@onready var _upkeep: VillagePanel = $Upkeep
@onready var _clock: Control = $Clock
@onready var _dial: Control = $Clock/Box/Dial
@onready var _day: Label = $Clock/Box/Text/Day
## The day's number and its weather (`show_weather`), written together.
var _day_number := 1
var _sky := ""
@onready var _moment: Label = $Clock/Box/Text/Moment
@onready var _hotbar: ToolRow = $Hotbar/Rows/Bar/Slots
@onready var _hands: ToolRow = $Hotbar/Rows/Bar/Hands
@onready var _seedbar: ToolRow = $Hotbar/Rows/Bar/Seeds
@onready var _fade: ColorRect = $Fade
@onready var _do: KeyPad = $Do/Keys
@onready var _minimap: Minimap = $Mini/Map

## Handed over by `main.gd` rather than looked up. The HUD is a sibling of the
## sound player, and a node that goes hunting through its parent for a cousin is
## the coupling this codebase spends its time avoiding - but every refusal in the
## game already passes through the four `deny_` functions below, so this is the
## one place the refusal noise belongs.
var _sound: Sound = null
var _short_tween: Tween
var _action := "-"
## The spotlight: the dark, the frame round the key, which key (`&""` when
## there is none) and, for the action key, which word, whose balloon it leaves
## lit, and how dark it is now.
var _spot: ColorRect
var _ring: Control
var _spot_key := &""
var _spot_word := ""
var _spot_on: Speech = null
var _spot_level := 0.0
var _spot_tween: Tween
var _spot_since := 0.0
var _spot_place := Callable()

## The spotlight has gone, however it went: for a lesson in several steps to
## take the next.
signal spot_ended

## The picture on the action button for each word the key can say
## (`main.gd`'s `_intent`): the pictograms people talk in, so the button and the
## balloons are one language and a glance says which job the key is on. A word
## missing here keeps the button's own hand.
const SIGNS := {
	"Talar": &"axe", "Picar": &"pick", "Recoger": &"bag", "Recolectar": &"herb",
	"Arrancar": &"wood", "Hablar": &"hello", "Cazar": &"spear", "Entregar": &"arrow",
	"Construir": &"house", "Cosechar": &"herb", "Encender": &"fire", "Dormir": &"sleep",
	"Pescar": &"rod", "Sembrar": &"plot", "Arar": &"hoe", "Puente": &"wood",
	"Guardar": &"store", "Golpear": &"fist", "Comer": &"energy",
}


func _ready() -> void:
	_build_spot()
	_hotbar.tool_picked.connect(tool_picked.emit)
	_hands.tool_picked.connect(tool_picked.emit)
	_seedbar.tool_picked.connect(func(_crop: int) -> void: item_picked.emit())
	# The energy is its own panel, left of the quick bar rather than in it: what
	# you have left in you is not one of the things in your hands.
	_bar.item_rect_changed.connect(_beside_bar)
	_vigor.resized.connect(_beside_bar)
	_beside_bar.call_deferred()
	# The village's upkeep, left of the clock, the same way.
	_clock.item_rect_changed.connect(_beside_clock)
	_upkeep.resized.connect(_beside_clock)
	_beside_clock.call_deferred()


## Puts the energy's panel just left of the quick bar, as tall as it, so the
## two read as one line along the bottom. The bar is centred and the energy is
## not part of it, so it follows the bar rather than pushing it off the middle.
func _beside_bar() -> void:
	var width := _vigor.get_combined_minimum_size().x
	_vigor.size = Vector2(width, _bar.size.y)
	_vigor.position = Vector2(_bar.position.x - width - BESIDE, _bar.position.y)


## Puts the village's panel just left of the clock, level with its top and
## at least as tall, so the two read as one strip; unfolded, it grows down.
func _beside_clock() -> void:
	var size := _upkeep.get_combined_minimum_size()
	size.y = maxf(size.y, _clock.size.y)
	_upkeep.size = size
	_upkeep.position = Vector2(_clock.position.x - size.x - APART, _clock.position.y)


## What the village eats a day, what the stores hold, how it feels and what
## tomorrow's dawn will lack: see `VillagePanel`.
func show_village(upkeep: Dictionary, stores: Dictionary, mood: int,
		short: Dictionary) -> void:
	_upkeep.show_village(upkeep, stores, mood, short)


## A villager brought a load of `keeps` home: see `VillagePanel.brought`.
func village_brought(keeps: StringName) -> void:
	_upkeep.brought(keeps)


func use_sound(sound: Sound) -> void:
	_sound = sound


## The bag is full: the inventory's button shakes, with the same refusal noise
## as every other, because the bag is what was wrong.
func deny_bag() -> void:
	if _sound:
		_sound.play(&"negar")
	_do.shake(&"craft")


func show_energy(amount: int, most: int) -> void:
	_energy.show_level(amount, most)


## How much breath is left for running, 0 to 1 (`main.gd`'s stamina).
func show_stamina(part: float) -> void:
	_breath.show_level(roundi(part * 100.0), 100)


## How full he is and how rested, 0 to 1 (`main.gd`'s `_fed`, `_rested`).
func show_hunger(part: float) -> void:
	_hunger.show_level(roundi(part * 100.0), 100)


func show_sleep(part: float) -> void:
	_sleep.show_level(roundi(part * 100.0), 100)


func deny_energy() -> void:
	if _sound:
		_sound.play(&"negar")
	_energy.deny()


## Something wanted materials you do not have: the inventory's button shakes
## rather than the energy bar, because the bag is what was short - a refusal
## that points at the wrong thing is worse than a silent one.
##
## `missing` is `Bag.shortfall`: a line over the button says how many more of
## each, because "not enough" sends you off to fetch you do not know how much.
## Empty is a refusal that was not about amounts (the wrong place for a fire,
## say), and then the button only shakes.
func deny_materials(missing := {}) -> void:
	if _sound:
		_sound.play(&"negar")
	_do.shake(&"craft")
	if missing.is_empty():
		return
	_short.text = Bag.lacking(missing)
	_short.size = _short.get_combined_minimum_size()
	var button := _do.rect_of(&"craft")
	_short.position = Vector2(button.end.x - _short.size.x,
		button.position.y - _short.size.y - OVER).round()
	_short.visible = true
	if _short_tween:
		_short_tween.kill()
	_short_tween = create_tween()
	_short_tween.tween_property(_short, "modulate:a", 1.0, 0.1).from(1.0)
	_short_tween.tween_interval(SHORT_FOR)
	_short_tween.tween_property(_short, "modulate:a", 0.0, SHORT_FADE)
	_short_tween.tween_callback(_short.hide)


## The line came back empty, or the spear went wide: the inventory's button
## shakes, where the catch would have gone.
func deny_catch() -> void:
	if _sound:
		_sound.play(&"negar")
	_do.shake(&"craft")


## What the quick bar's last slot holds (`Bag.item`) and how many of it: the
## seed of `crop`, or a dish's or a work's `picture`; lit when it is in your
## hands. Its name is the inventory's to say, where it is chosen; a line in the
## corner saying it again was one more thing to read while walking.
func show_item(crop: int, picture: Texture2D, count: int, in_hand: bool) -> void:
	_seedbar.show_seed(crop, count, in_hand, picture)


## Nothing in the bag to put in the furrow: the inventory's button shakes,
## because the inventory is where grain is chosen.
func deny_seed() -> void:
	if _sound:
		_sound.play(&"negar")
	_do.shake(&"craft")


func show_phase(phase: int) -> void:
	_moment.text = Clock.PHASES[phase]["name"]
	_dial.show_phase(phase, Clock.PHASES[phase]["night"])


func show_day(day: int) -> void:
	_day_number = day
	_write_day()


## The day's weather beside its number: nothing for a clear day.
func show_weather(kind: int) -> void:
	_sky = "" if kind == Weather.CLEAR else Weather.KINDS[kind]["name"].to_lower()
	_write_day()


func _write_day() -> void:
	_day.text = "Día %d" % _day_number + (", %s" % _sky if _sky != "" else "")


## What the action key would do now, on its button, or nothing: the word and
## its picture.
func show_action(word: String) -> void:
	if _spot_key == &"gather" and _spot_word != "" and word != _spot_word:
		_unspot()
	if word == _action:
		return
	_action = word
	var sign: Texture2D = null
	if SIGNS.has(word):
		var glyph := AtlasTexture.new()
		glyph.atlas = Bubble.SIGNS
		glyph.region = Rect2(Vector2(Bubble.GLYPHS.find(SIGNS[word]) * Bubble.GLYPH.x, 0.0),
			Bubble.GLYPH)
		sign = glyph
	_do.say(&"gather", word, sign)


func show_tools(tools: Dictionary, held: int, masters := {}) -> void:
	_hotbar.show_tools(tools, held, masters)
	_hands.show_tools({Toolkit.NONE: 1}, held)


## Lights up `key`'s button - the action key's only while it says `word` - and
## `voice`'s balloon with whoever is under it, and darkens the rest; see
## `SPOT_DARK`.
##
## `word` empty is the action key whatever it says, for a lesson about what to
## walk up to; `place`, if given, answers a rect on screen to light as well -
## something in the world being pointed out, not the one talking about it.
func spotlight(key: StringName, word: String, voice: Speech, place := Callable()) -> void:
	if key == &"gather" and word != "" and _action != word:
		return
	_spot_key = key
	_spot_word = word
	_spot_on = voice
	_spot_place = place
	_spot_since = 0.0
	_spot.show()
	_ring.show()
	_fade_spot(1.0)


## Ends the spotlight from outside: whatever it lit has gone, or Esc put it
## away. Whether there was one to end.
func unspot() -> bool:
	if _spot_key == &"":
		return false
	_unspot()
	return true


func _unspot() -> void:
	_spot_key = &""
	# Deferred: whoever is waiting may light the next thing at once, and the
	# fade out started below must not swallow it.
	spot_ended.emit.call_deferred()
	_fade_spot(0.0).tween_callback(func() -> void:
		if _spot_key == &"":
			_spot.hide()
			_ring.hide())


## Where the lit key's button is.
func _key_rect() -> Rect2:
	return _do.rect_of(_spot_key)


func _fade_spot(level: float) -> Tween:
	if _spot_tween:
		_spot_tween.kill()
	_spot_tween = create_tween()
	_spot_tween.tween_property(self, "_spot_level", level, SPOT_IN)
	return _spot_tween


## The dark and the frame, made here rather than in the scene because they are
## one shader and one `_draw` that nothing else touches. Over everything but
## the blink, which has to cover them too.
func _build_spot() -> void:
	_spot = ColorRect.new()
	_spot.set_anchors_preset(Control.PRESET_FULL_RECT)
	_spot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = SPOT_SHADER
	_spot.material = ShaderMaterial.new()
	_spot.material.shader = shader
	_spot.hide()
	add_child(_spot)
	_ring = Control.new()
	_ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.draw.connect(_draw_ring)
	_ring.hide()
	add_child(_ring)
	move_child(_fade, -1)


func _process(delta: float) -> void:
	if not _spot.visible:
		return
	if _spot_key != &"":
		_spot_since += delta
		if _spot_since > SPOT_FOR:
			_unspot()
	var key := _key_rect().grow(SPOT_MARGIN)
	var speaker := Rect2()
	if is_instance_valid(_spot_on):
		speaker = _spot_on.on_screen().grow(SPOT_MARGIN)
	var size := _spot.get_rect().size
	_spot.material.set_shader_parameter("size", size)
	_spot.material.set_shader_parameter("key",
		Vector4(key.position.x, key.position.y, key.size.x, key.size.y))
	_spot.material.set_shader_parameter("speaker",
		Vector4(speaker.position.x, speaker.position.y, speaker.size.x, speaker.size.y))
	var place := Rect2()
	if _spot_place.is_valid():
		place = (_spot_place.call() as Rect2).grow(SPOT_MARGIN)
	_spot.material.set_shader_parameter("place",
		Vector4(place.position.x, place.position.y, place.size.x, place.size.y))
	_spot.material.set_shader_parameter("dark", SPOT_DARK * _spot_level)
	_ring.queue_redraw()


## A frame round the action button, breathing, on top of the dark.
func _draw_ring() -> void:
	var box := _key_rect().grow(3.0)
	var breath := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * TAU / PULSE)
	var colour := GLOW
	colour.a = _spot_level * (0.45 + 0.55 * breath)
	_ring.draw_rect(box, colour, false, 2.0)
	_ring.draw_rect(box.grow(2.0 + roundf(breath * 2.0)),
		Color(GLOW, colour.a * 0.4), false, 1.0)


## Pressing the key ends it, at once, whatever the key was going to do: what it
## was about has been understood, and a key that opens a screen over this one
## pauses the fade. Not handled, so the key still does it.
func _input(event: InputEvent) -> void:
	if _spot_key != &"" and event.is_action_pressed(_spot_key):
		_unspot()
		_spot_tween.kill()
		_spot_level = 0.0
		_spot.hide()
		_ring.hide()


## Blinks the screen black and back. Awaited, so whoever is sleeping wakes up
## while the screen is dark and the night lands as a cut rather than as teleport.
func blink() -> void:
	var down := create_tween()
	down.tween_property(_fade, "color", Color(0.0, 0.0, 0.0, 1.0), BLINK)
	await down.finished
	# The way back is not awaited: the world is already the next morning, and
	# there is no reason to make you wait to walk around in it.
	create_tween().tween_property(_fade, "color", Color(0.0, 0.0, 0.0, 0.0), BLINK)


## What the corner map shows, asked for as it draws: see `Minimap`.
func watch_map(you: Callable, buildings: Callable, fires: Callable,
		mission: Callable) -> void:
	_minimap.you = you
	_minimap.buildings = buildings
	_minimap.fires = fires
	_minimap.mission = mission


## And the villagers on it: see `Minimap`.
func watch_people(people: Callable, beckoning: Callable) -> void:
	_minimap.people = people
	_minimap.beckoning = beckoning


## The blocks of the world seen so far, for the corner map's fog.
func map_seen(blocks: PackedByteArray) -> void:
	_minimap.seen(blocks)


## Off indoors, where there is no world round him to show.
func show_minimap(on: bool) -> void:
	$Mini.visible = on
