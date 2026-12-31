class_name Clock
extends CanvasModulate

## The day, as eight moments of two minutes each.
##
## It *is* a CanvasModulate rather than owning one: tinting the world is most of
## what a clock does in a game with no sky. A CanvasModulate only stains the
## canvas it belongs to, so sitting in the world layer it leaves the HUD and the
## quit dialog alone - they stay readable at midnight without any extra work.

signal phase_changed(phase: int)
signal day_changed(day: int)

const SECONDS_PER_PHASE := 120.0

## A whole day, in the same seconds. What "it grows back tomorrow" is measured in.
const DAY := SECONDS_PER_PHASE * 8

## Every moment of the day: what to call it, what the world looks like then, and
## whether the sky has a moon in it.
##
## The night tints are dim but blue-shifted rather than merely dark - the blue
## channel stays about twice the red - which reads as moonlight instead of as a
## screen someone turned down. Midnight sits at a quarter of noon's brightness:
## unmistakably night, but you can still see what you are chopping.
const PHASES := [
	{"name": "Amanecer", "tint": Color(1.00, 0.84, 0.74), "night": false},
	{"name": "Mediodía", "tint": Color(1.00, 1.00, 1.00), "night": false},
	{"name": "Tarde", "tint": Color(1.00, 0.97, 0.90), "night": false},
	{"name": "Atardecer", "tint": Color(1.00, 0.76, 0.58), "night": false},
	{"name": "Anochecer", "tint": Color(0.58, 0.50, 0.62), "night": true},
	{"name": "Noche", "tint": Color(0.30, 0.34, 0.56), "night": true},
	{"name": "Medianoche", "tint": Color(0.20, 0.24, 0.46), "night": true},
	{"name": "Madrugada", "tint": Color(0.33, 0.37, 0.56), "night": true},
]

## The tint the world is under right now, for whatever has to stay out of it:
## a balloon over somebody's head is read, not lit (`Speech`).
static var tint := Color.WHITE

var _phase := 0
var _elapsed := 0.0
var _day := 1


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= SECONDS_PER_PHASE:
		_elapsed -= SECONDS_PER_PHASE
		_advance()

	# Slide towards the next moment's colour instead of cutting to it. Two
	# minutes is long enough that a jump would read as a bug, and the slide is
	# what makes dusk feel like dusk falling. A rainy day greys it all
	# (`Weather.tint`), and a cave is dark whatever the hour (`Cave.shade`).
	var next := (_phase + 1) % PHASES.size()
	color = PHASES[_phase]["tint"].lerp(PHASES[next]["tint"],
		_elapsed / SECONDS_PER_PHASE) * Weather.tint * Cave.shade
	tint = color


## Announces the current state to whoever has just connected. A child's `_ready`
## runs *before* its parent's, so emitting from `_ready` would shout the first
## moment of the first day into an empty room.
func announce() -> void:
	phase_changed.emit(_phase)
	day_changed.emit(_day)


## Sleeps the night off: jumps to the next dawn and says so.
##
## Always a day later, even if you lie down at dawn — you slept, and a night that
## did not pass would make "wake up" a lie. It emits the same two signals
## `_advance` does, so nothing downstream has to know a night was skipped rather
## than lived through.
func skip_to_dawn() -> void:
	_phase = 0
	_elapsed = 0.0
	_day += 1
	color = PHASES[_phase]["tint"]
	phase_changed.emit(_phase)
	day_changed.emit(_day)


## A rest that is not a night: on to the start of the next moment of the day,
## said the way `_advance` says it.
func pass_phase() -> void:
	_elapsed = 0.0
	_advance()
	color = PHASES[_phase]["tint"]


## How long the world has been going, in seconds of the day rather than of the
## wall clock: a night slept through counts as the night it skipped, which is
## what something that grows back by tomorrow has to be measured against. A timer
## would not know you had slept.
func now() -> float:
	return ((_day - 1) * PHASES.size() + _phase) * SECONDS_PER_PHASE + _elapsed


## Where in the days it is, for a saved game.
func moment() -> Array:
	return [_day, _phase, _elapsed]


## Puts the clock back where a saved game left it, and says so to whoever is
## listening, the way `skip_to_dawn` does.
func resume(day: int, phase: int, elapsed: float) -> void:
	_day = day
	_phase = phase
	_elapsed = elapsed
	color = PHASES[_phase]["tint"]
	announce()


func _advance() -> void:
	_phase = (_phase + 1) % PHASES.size()
	# The day turns over before anybody hears about the phase, or a listener
	# asking `now()` at dawn would be told it was still the dawn before.
	if _phase == 0:
		_day += 1
	phase_changed.emit(_phase)
	if _phase == 0:
		day_changed.emit(_day)
