class_name Routine
extends RefCounted

## Where each villager goes at each moment of the day, and what they do there,
## read from text files rather than written into the code.
##
## Every other table in the game is a `const` in a script, because the person who
## changes it is the person who writes the code. Routines are not like that: they
## are a village's life, written and rewritten as people are added to it, and
## they want to be edited by someone thinking about Ameka going down to the river
## at noon, not about GDScript. So they are two plain files in Spanish:
##
##     data/lugares.txt          a name for a cell:   hoguera   90,178
##     data/rutinas/ameka.txt    a moment, a place and what to do there:
##                               Mediodía:   laguna   trabajar
##                               Tarde:      casa>hoguera>laguna   ronda
##
## A moment that has no line keeps the one before it, round the clock, so a
## routine says only when something changes. A person with no file at all does
## what everybody did before routines: wanders round home.
##
## `ronda` and `trabajar` are what replaced most of the wandering. A walk round
## a few cells at random looked like twenty people who had lost something: a
## round (`a>b>c`) is somewhere to go, then somewhere else, the same every day,
## and work is the trip a trade makes - out to where it is done, at it for a
## while, and home with what it got. Until they have somewhere to take it home
## to, `trabajar` is only the walk there and back.
##
## Nothing here moves anybody. It answers "where should this person be in this
## phase", and `Villager` walks there; `main.gd` asks when the phase changes and
## when somebody comes into view.

const PLACES := "res://data/lugares.txt"
const FOLDER := "res://data/rutinas/"

## What a person can be doing once they are there, and how far they stray from
## the spot while doing it: a number of cells, or `ROAM` for their own `roam`
## from `Folk.KINDS`. A row per verb, so a new one is a line here; what each
## means on the ground is `Villager`'s.
const ROAM := -1
const DOES := {
	"pasear": ROAM,
	"quieto": 0,
	"ronda": 0,
	"trabajar": 0,
	"corro": 0,
	"dormir": 0,
}

## Where each person sits in a `corro`, round the place named: a seat each, two
## cells out, so the village gathered round the fire is a ring of people and
## not six of them stood on one cell. In `Folk.KINDS` order; a seventh villager
## would need an eighth seat here.
const SEATS: Array[Vector2i] = [Vector2i(0, 2), Vector2i(-2, 1), Vector2i(2, 1),
	Vector2i(-2, -1), Vector2i(2, -1), Vector2i(0, -2), Vector2i(-1, 2), Vector2i(1, -2)]

## Every place the routines can name besides `casa`, which is each person's own
## home and so is not a cell anyone can write down once for everybody.
static var _places := {}
static var _routines := {}


## The routine of one person: one plan per phase of `Clock.PHASES` (see `at`),
## or an empty array if they have no file.
static func of(who: int) -> Array:
	if not _routines.has(who):
		_routines[who] = _read(who)
	return _routines[who]


## What someone is about in a phase, as a plan: `at`, where they go first,
## `reach`, how far they wander there, `does`, the verb, and `stops`, every place
## the line named in order - one, unless it is a round. Their routine's answer,
## or a wander round home if they have none.
static func at(who: int, phase: int) -> Dictionary:
	var day := of(who)
	if day.is_empty():
		return plan(Folk.KINDS[who]["home"], Folk.KINDS[who]["roam"])
	return day[phase]


## A plan of one place, for those with nowhere particular to be.
static func plan(cell: Vector2i, reach: int, does := "pasear") -> Dictionary:
	return {"at": cell, "reach": reach, "does": does, "stops": [cell]}


## A place of `data/lugares.txt` by name, or the origin if there is none.
static func named(word: StringName) -> Vector2i:
	if _places.is_empty():
		_places = _read_places()
	return _places.get(String(word), Vector2i.ZERO)


static func _read(who: int) -> Array:
	var name: String = Folk.KINDS[who]["name"]
	var path := FOLDER + _plain(name) + ".txt"
	if not FileAccess.file_exists(path):
		return []
	var lines := FileAccess.get_file_as_string(path).split("\n")
	var said := {}
	for n in lines.size():
		var line := lines[n].get_slice("#", 0).strip_edges()
		if line.is_empty():
			continue
		var where := "%s:%d" % [path, n + 1]
		var phase := _phase(line.get_slice(":", 0).strip_edges())
		if phase < 0 or line.get_slice_count(":") < 2:
			push_warning("%s: no sé qué momento del día es «%s»" % [where, line])
			continue
		var words := line.get_slice(":", 1).strip_edges().split(" ", false)
		if words.is_empty():
			push_warning("%s: falta el lugar" % where)
			continue
		# A round names its stops one after another: `casa>hoguera>laguna`.
		var stops: Array[Vector2i] = []
		for word in words[0].split(">", false):
			var cell: Variant = _place(word, who)
			if cell == null:
				push_warning("%s: no conozco el lugar «%s»" % [where, word])
				continue
			stops.append(cell)
		if stops.is_empty():
			continue
		var does := words[1] if words.size() > 1 else "pasear"
		if not DOES.has(does):
			push_warning("%s: no sé «%s», así que pasea" % [where, does])
			does = "pasear"
		# A round of one place is the way there from home and back.
		if does == "ronda" and stops.size() == 1:
			stops.push_front(Folk.KINDS[who]["home"])
		var reach: int = DOES[does]
		said[phase] = plan(stops[0], Folk.KINDS[who]["roam"] if reach == ROAM else reach, does)
		said[phase]["stops"] = stops
		# A ring round the place: their own seat, looking in at the middle.
		if does == "corro":
			var seat := SEATS[Folk.KINDS.keys().find(who) % SEATS.size()]
			said[phase]["at"] = stops[0] + seat
			said[phase]["stops"] = [stops[0] + seat]
			said[phase]["face"] = stops[0]
	if said.is_empty():
		return []
	# Each moment without a line of its own keeps the last one that had one,
	# going round the clock: start from the last phase written and walk forward.
	var day := []
	var last: Dictionary = said[said.keys().max()]
	for phase in Clock.PHASES.size():
		if said.has(phase):
			last = said[phase]
		day.append(last)
	return day


## A place by name, `casa`, or a cell written out as `x,y`.
static func _place(word: String, who: int) -> Variant:
	if word == "casa":
		return Folk.KINDS[who]["home"]
	if word.contains(","):
		var parts := word.split(",")
		if parts.size() == 2 and parts[0].is_valid_int() and parts[1].is_valid_int():
			return Vector2i(parts[0].to_int(), parts[1].to_int())
		return null
	if _places.is_empty():
		_places = _read_places()
	return _places.get(word)


static func _read_places() -> Dictionary:
	var places := {}
	if not FileAccess.file_exists(PLACES):
		return places
	for line in FileAccess.get_file_as_string(PLACES).split("\n"):
		var words := line.get_slice("#", 0).strip_edges().split(" ", false)
		if words.size() != 2:
			continue
		var parts := words[1].split(",")
		if parts.size() == 2 and parts[0].is_valid_int() and parts[1].is_valid_int():
			places[words[0]] = Vector2i(parts[0].to_int(), parts[1].to_int())
		else:
			push_warning("%s: «%s» no es una casilla x,y" % [PLACES, words[1]])
	return places


## Which phase a word names, matched without caring about capitals or accents,
## so `mediodia` and `Mediodía` are the same moment.
static func _phase(word: String) -> int:
	for phase in Clock.PHASES.size():
		if _plain(Clock.PHASES[phase]["name"]) == _plain(word):
			return phase
	return -1


static func _plain(word: String) -> String:
	var out := word.to_lower()
	for pair in [["á", "a"], ["é", "e"], ["í", "i"], ["ó", "o"], ["ú", "u"], ["ü", "u"], ["ñ", "n"]]:
		out = out.replace(pair[0], pair[1])
	return out
