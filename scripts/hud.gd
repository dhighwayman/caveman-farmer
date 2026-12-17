extends CanvasLayer

## Everything drawn over the world: what you have, what you carry, what you have
## left in you, where the day is, and what is in your hands.
##
## Two counts of each material, because there are two answers, and they are two
## rows in the corner, each behind the picture of where it is: the bag
## (`Bubble.GLYPHS`' `bag`), what is on his back out of how much he can carry,
## which decides whether he can pick up one more; and the stores (`store`), what
## is put by in the buildings, a material at a time as its store is built. A
## price is paid out of both. They used to be the sum of the two in the corner
## and the bag over the quick bar, which said "you have twelve" and "you have
## three" about the same logs, and left you to work out where the other nine were.

## Forwarded from the quick bar, so `main.gd` hears about a slot being clicked
## without having to know the HUD's node names: a tool, `Toolkit.NONE` for the
## hands, `Bag.GRAIN` for the seed.
signal tool_picked(kind: int)

## How long the screen takes to go black when you lie down, and to come back.
const BLINK := 0.45

## What a counter flashes when it goes up, and what the fish counter flashes when
## the line comes back empty. Bright for a gain, cold for a miss - the same place
## on screen answering "did that work" either way.
const GAIN := Color(2.0, 1.8, 0.6)
const MISS := Color(0.45, 0.60, 0.85)
const SHORT := Color(2.0, 0.6, 0.5)
## How long the line saying what is missing stays up, and how long it takes to go.
const SHORT_FOR := 2.6
const SHORT_FADE := 0.5
## How long a counter hidden for being empty stays up when a refusal is about
## it: long enough to read "0" once the flash has gone.
const BARE_FOR := 1.5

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

@onready var _bag := {
	&"wood": $Panel/Box/Bag/Wood/Count,
	&"oak": $Panel/Box/Bag/Oak/Count,
	&"yew": $Panel/Box/Bag/Yew/Count,
	&"stone": $Panel/Box/Bag/Stone/Count,
	&"obsidian": $Panel/Box/Bag/Obsidian/Count,
	&"resin": $Panel/Box/Bag/Resin/Count,
	&"herb": $Panel/Box/Bag/Herb/Count,
	&"flax": $Panel/Box/Bag/Flax/Count,
	&"fish": $Panel/Box/Bag/Fish/Count,
	&"meat": $Panel/Box/Bag/Meat/Count,
}
@onready var _stored := {
	&"wood": $Panel/Box/Store/Wood/Count,
	&"oak": $Panel/Box/Store/Oak/Count,
	&"yew": $Panel/Box/Store/Yew/Count,
	&"stone": $Panel/Box/Store/Stone/Count,
	&"obsidian": $Panel/Box/Store/Obsidian/Count,
	&"resin": $Panel/Box/Store/Resin/Count,
	&"herb": $Panel/Box/Store/Herb/Count,
	&"flax": $Panel/Box/Store/Flax/Count,
	&"fish": $Panel/Box/Store/Fish/Count,
	&"meat": $Panel/Box/Store/Meat/Count,
}
@onready var _stores: Control = $Panel/Box/Store
## Materials with a store built for them (`show_stores`).
var _open := {}
## Material -> how many times its empty counter was put up for a refusal
## (`_flash_bag`): only the latest may take it down again.
var _bared := {}
@onready var _seed: Label = $Panel/Box/Seed
@onready var _short: Label = $Panel/Box/Short
@onready var _energy: EnergyBar = $Panel/Box/Energy
@onready var _dial: Control = $Clock/Box/Dial
@onready var _day: Label = $Clock/Box/Text/Day
@onready var _moment: Label = $Clock/Box/Text/Moment
@onready var _hotbar: ToolRow = $Hotbar/Rows/Bar/Slots
@onready var _hands: ToolRow = $Hotbar/Rows/Bar/Hands
@onready var _seedbar: ToolRow = $Hotbar/Rows/Bar/Seeds
@onready var _fade: ColorRect = $Fade
@onready var _do: KeyPad = $Do/Keys
@onready var _minimap: Minimap = $Mini/Map
@onready var _box: VBoxContainer = $Panel/Box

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
## The mission followed, under the energy bar: its title, and what it still
## wants in a row, icon and count. Built in code, because how many there are is
## the mission's to say.
var _mission: VBoxContainer
var _shown_mission := {}

## The picture on the action button for each word the key can say
## (`main.gd`'s `_intent`): the pictograms people talk in, so the button and the
## balloons are one language and a glance says which job the key is on. A word
## missing here keeps the button's own hand.
const SIGNS := {
	"Talar": &"axe", "Picar": &"pick", "Recoger": &"bag", "Recolectar": &"herb",
	"Arrancar": &"wood", "Hablar": &"hello", "Cazar": &"spear", "Entregar": &"arrow",
	"Construir": &"house", "Cosechar": &"herb", "Encender": &"fire", "Dormir": &"sleep",
	"Pescar": &"rod", "Sembrar": &"plot", "Arar": &"hoe", "Puente": &"wood",
	"Guardar": &"store", "Golpear": &"fist",
}


func _ready() -> void:
	_build_spot()
	# Empty-handed until `main.gd` says otherwise: a new game never shows the
	# scene's placeholder counts.
	for resource: StringName in _bag:
		_bag[resource].text = ""
		_bag[resource].get_parent().hide()
	_mission = VBoxContainer.new()
	_mission.add_theme_constant_override("separation", 2)
	_mission.hide()
	_box.add_child(_mission)
	_hotbar.tool_picked.connect(tool_picked.emit)
	_hands.tool_picked.connect(tool_picked.emit)
	_seedbar.tool_picked.connect(func(_crop: int) -> void: tool_picked.emit(Bag.GRAIN))


func use_sound(sound: Sound) -> void:
	_sound = sound


## How much of something is in the bag, as `main.gd` words it, and how much is stored.
## Each flashes only when it changed, so putting wood in the store lights both.
## A counter with nothing to say is hidden - "" in the bag, 0 in a store - so
## the corner is only as wide as what you have.
func show_amount(resource: StringName, bag: String, stored: int) -> void:
	if _bag[resource].text != bag:
		_flash(_bag[resource], GAIN)
	_bag[resource].text = bag
	_bag[resource].get_parent().visible = bag != ""
	if _stored[resource].text != str(stored):
		_flash(_stored[resource], GAIN)
	_stored[resource].text = str(stored)
	_show_kept()


## Which materials have a store built for them: only those show in the stores'
## row, the ones with something in it, and the row only once one has.
func show_stores(open: Dictionary) -> void:
	_open = open
	_show_kept()


func _show_kept() -> void:
	var any := false
	for resource: StringName in _stored:
		var shown: bool = _open.has(resource) and _stored[resource].text != "0"
		_stored[resource].get_parent().visible = shown
		any = any or shown
	_stores.visible = any


## The bag is full of this: its count flashes, the same refusal noise as every
## other, because the bag is what was wrong.
func deny_bag(resource: StringName) -> void:
	if _sound:
		_sound.play(&"negar")
	_flash_bag(resource, SHORT)


func show_energy(amount: int, most: int) -> void:
	_energy.show_level(amount, most)


func deny_energy() -> void:
	if _sound:
		_sound.play(&"negar")
	_energy.deny()


## Flashes what a building stage wanted and did not get. The counters rather than
## the energy bar, because those are the numbers that were short - a refusal that
## points at the wrong thing is worse than a silent one.
##
## `missing` is `Bag.shortfall`: only those counters flash, and a line under
## them says how many more of each, because "not enough" sends you off to fetch
## you do not know how much. Empty is a refusal that was not about the bag at all
## (the wrong place for a fire, say), and then every counter flashes as before.
func deny_materials(missing := {}) -> void:
	if _sound:
		_sound.play(&"negar")
	for resource in _bag:
		if missing.has(resource):
			_flash_bag(resource, SHORT)
			_flash(_stored[resource], SHORT)
		elif missing.is_empty():
			_flash(_bag[resource], SHORT)
			_flash(_stored[resource], SHORT)
	if missing.is_empty():
		return
	_short.text = Bag.lacking(missing)
	_short.visible = true
	if _short_tween:
		_short_tween.kill()
	_short_tween = create_tween()
	_short_tween.tween_property(_short, "modulate:a", 1.0, 0.1).from(1.0)
	_short_tween.tween_interval(SHORT_FOR)
	_short_tween.tween_property(_short, "modulate:a", 0.0, SHORT_FADE)
	_short_tween.tween_callback(_short.hide)


## The line came back empty, or the spear went wide. Nothing changed, so the
## flash on what you were after *is* the news.
func deny_catch(resource := &"fish") -> void:
	if _sound:
		_sound.play(&"negar")
	_flash_bag(resource, MISS)


## Which seed you would sow and how much of it you have, said twice on purpose:
## the seed slot in the quick bar, lit when it is in your hands, and its name in
## the corner.
##
## Two places for one fact, which is usually the thing this codebase avoids - and
## here it is right, because they answer different questions. The slot answers
## "which key", and a crop shrunk into a 22 pixel box is a coloured heap you can
## see but cannot *name*. The line answers "which one is that".
func show_seeds(seeds: Dictionary, sowing: int, in_hand: bool) -> void:
	_seedbar.show_seed(sowing, seeds.get(sowing, 0), in_hand)
	# No seed, no line: the empty slot already says so.
	_seed.visible = sowing != Crop.NONE
	if sowing == Crop.NONE:
		_seed.text = "Sin semillas"
		return
	_seed.text = "%s %d" % [Crop.KINDS[sowing]["name"], seeds.get(sowing, 0)]


## Nothing in the bag to put in the furrow. The slot flashes as well as the line,
## because the slot is where you would go to fix it.
func deny_seed() -> void:
	if _sound:
		_sound.play(&"negar")
	_flash(_seed, SHORT)
	var tween := create_tween()
	tween.tween_property(_seedbar, "modulate", Color.WHITE, 0.35) \
		.from(Color(2.0, 0.6, 0.5))


func show_phase(phase: int) -> void:
	_moment.text = Clock.PHASES[phase]["name"]
	_dial.show_phase(phase, Clock.PHASES[phase]["night"])


func show_day(day: int) -> void:
	_day.text = "Día %d" % day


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


## The mission being followed (`main.gd`'s `_missions` row), or nothing. A
## count that is enough goes green, like on the missions page.
func show_mission(mission: Dictionary) -> void:
	if mission == _shown_mission:
		return
	_shown_mission = mission
	for child in _mission.get_children():
		child.queue_free()
	_mission.visible = not mission.is_empty()
	if mission.is_empty():
		return
	var title := Label.new()
	title.text = mission["title"]
	title.add_theme_color_override("font_color", Color(1.00, 0.86, 0.55))
	_mission.add_child(title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	if mission["needs"].is_empty():
		var ready := Label.new()
		ready.text = "Lista para construir"
		ready.add_theme_color_override("font_color", Color(0.62, 0.86, 0.45))
		row.add_child(ready)
	for need: Dictionary in mission["needs"]:
		var pair := HBoxContainer.new()
		pair.add_theme_constant_override("separation", 3)
		var icon := TextureRect.new()
		icon.texture = need["icon"]
		icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		pair.add_child(icon)
		var count := Label.new()
		count.text = "%d/%d" % [mini(need["have"], need["want"]), need["want"]]
		count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		if need["have"] >= need["want"]:
			count.add_theme_color_override("font_color", Color(0.62, 0.86, 0.45))
		pair.add_child(count)
		row.add_child(pair)
	_mission.add_child(row)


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


## A refusal about a material: its bag counter flashes, and if it is hidden for
## being empty it comes up as "0" for `BARE_FOR` first - a refusal about
## something you have none of still has to point at something. "0" is never
## what `show_amount` says (empty is ""), so it marks the counter as up for this.
func _flash_bag(resource: StringName, tone: Color) -> void:
	var count: Label = _bag[resource]
	if count.text == "" or count.text == "0":
		count.text = "0"
		count.get_parent().show()
		_bared[resource] = _bared.get(resource, 0) + 1
		var mine: int = _bared[resource]
		get_tree().create_timer(BARE_FOR).timeout.connect(func() -> void:
			if count.text == "0" and _bared[resource] == mine:
				count.text = ""
				count.get_parent().hide())
	_flash(count, tone)


## Flashes a label back down from `tone`. A number ticking over in a corner is
## easy to miss while you are looking at your feet.
func _flash(label: Label, tone: Color) -> void:
	var tween := create_tween()
	tween.tween_property(label, "modulate", Color.WHITE, 0.3).from(tone)


## What the corner map shows, asked for as it draws: see `Minimap`.
func watch_map(you: Callable, buildings: Callable, fires: Callable,
		mission: Callable) -> void:
	_minimap.you = you
	_minimap.buildings = buildings
	_minimap.fires = fires
	_minimap.mission = mission


## The blocks of the world seen so far, for the corner map's fog.
func map_seen(blocks: PackedByteArray) -> void:
	_minimap.seen(blocks)


## Off indoors, where there is no world round him to show.
func show_minimap(on: bool) -> void:
	$Mini.visible = on
