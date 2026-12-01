extends CanvasLayer

## Everything drawn over the world: what you have, what you carry, what you have
## left in you, where the day is, and what is in your hands.
##
## Two counts of each material, because there are two answers now. The counters
## in the corner are everything you have - the bag and the stores together, which
## is what a price is paid out of - and the bag in the quick bar is what is on his
## back, out of how much he can carry, which is what decides whether he can pick
## up one more.

## Forwarded from the quick bar, so `main.gd` hears about a slot being clicked
## without having to know the HUD's node names.
signal tool_picked(kind: int)
signal seed_picked(kind: int)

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
@onready var _seed: Label = $Panel/Box/Seed
@onready var _short: Label = $Panel/Box/Short
@onready var _energy: EnergyBar = $Panel/Box/Energy
@onready var _dial: Control = $Clock/Box/Dial
@onready var _day: Label = $Clock/Box/Text/Day
@onready var _moment: Label = $Clock/Box/Text/Moment
@onready var _hotbar: ToolRow = $Hotbar/Rows/Bar/Slots
@onready var _seedbar: ToolRow = $Hotbar/Rows/Bar/Seeds
@onready var _notice: Notice = $Notice
@onready var _fade: ColorRect = $Fade

## Handed over by `main.gd` rather than looked up. The HUD is a sibling of the
## sound player, and a node that goes hunting through its parent for a cousin is
## the coupling this codebase spends its time avoiding - but every refusal in the
## game already passes through the four `deny_` functions below, so this is the
## one place the refusal noise belongs.
var _sound: Sound = null
var _short_tween: Tween


func _ready() -> void:
	_hotbar.tool_picked.connect(tool_picked.emit)
	_seedbar.tool_picked.connect(seed_picked.emit)


func use_sound(sound: Sound) -> void:
	_sound = sound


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
## `missing` is `Toolkit.shortfall`: only those counters flash, and a line under
## them says how many more of each, because "not enough" sends you off to fetch
## you do not know how much. Empty is a refusal that was not about the bag at all
## (the wrong place for a fire, say), and then every counter flashes as before.
func deny_materials(missing := {}) -> void:
	if _sound:
		_sound.play(&"negar")
	for resource in _counts:
		if missing.is_empty() or missing.has(resource):
			_flash(_counts[resource], SHORT)
	if missing.is_empty():
		return
	_short.text = Toolkit.lacking(missing)
	_short.visible = true
	if _short_tween:
		_short_tween.kill()
	_short_tween = create_tween()
	_short_tween.tween_property(_short, "modulate:a", 1.0, 0.1).from(1.0)
	_short_tween.tween_interval(SHORT_FOR)
	_short_tween.tween_property(_short, "modulate:a", 0.0, SHORT_FADE)
	_short_tween.tween_callback(_short.hide)


## The line came back empty. Nothing changed, so the flash *is* the news.
func deny_catch() -> void:
	if _sound:
		_sound.play(&"negar")
	_flash(_counts[&"fish"], MISS)


## What is in the bag and which of it you are about to sow, said twice on
## purpose: four slots in the quick bar you can point at, and the name of the
## chosen one in the corner.
##
## Two places for one fact, which is usually the thing this codebase avoids - and
## here it is right, because they answer different questions. The slots answer
## "which key", and the four crops shrunk into a 22 pixel box are four coloured
## heaps that you can tell apart but cannot *name*. The line answers "which one is
## that", once, for the only one it matters for.
func show_seeds(seeds: Dictionary, sowing: int) -> void:
	_seedbar.show_tools(seeds, sowing)
	if sowing == Crop.NONE:
		_seed.text = "Sin semillas"
		return
	_seed.text = "%s %d" % [Crop.KINDS[sowing]["name"], seeds.get(sowing, 0)]


## Says where you have just arrived. `line` is what the place is for, and is empty
## on every visit after the first.
func show_place(place: String, line := "") -> void:
	_notice.show_place(place, line)


## No hoe in your hands. The quick bar is what was wrong, so the quick bar is what
## flashes - the same rule the material counters follow, which is that a refusal
## has to point at the thing that was missing.
func deny_tool() -> void:
	if _sound:
		_sound.play(&"negar")
	var tween := create_tween()
	tween.tween_property(_hotbar, "modulate", Color.WHITE, 0.35) \
		.from(Color(2.0, 0.6, 0.5))


## Nothing in the bag to put in the furrow. The slots flash as well as the line,
## because the slots are where you would go to fix it.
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


func show_tools(tools: Dictionary, held: int) -> void:
	_hotbar.show_tools(tools, held)


## Blinks the screen black and back. Awaited, so whoever is sleeping wakes up
## while the screen is dark and the night lands as a cut rather than as teleport.
func blink() -> void:
	var down := create_tween()
	down.tween_property(_fade, "color", Color(0.0, 0.0, 0.0, 1.0), BLINK)
	await down.finished
	# The way back is not awaited: the world is already the next morning, and
	# there is no reason to make you wait to walk around in it.
	create_tween().tween_property(_fade, "color", Color(0.0, 0.0, 0.0, 0.0), BLINK)


## Flashes a label back down from `tone`. A number ticking over in a corner is
## easy to miss while you are looking at your feet.
func _flash(label: Label, tone: Color) -> void:
	var tween := create_tween()
	tween.tween_property(label, "modulate", Color.WHITE, 0.3).from(tone)
