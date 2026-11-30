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
##                               Mediodía:   río-norte   pasear
##
## A moment that has no line keeps the one before it, round the clock, so a
## routine says only when something changes. A person with no file at all does
## what everybody did before routines: wanders round home.
##
## Nothing here moves anybody. It answers "where should this person be in this
## phase", and `Villager` walks there; `main.gd` asks when the phase changes and
## when somebody comes into view.

const PLACES := "res://data/lugares.txt"
const FOLDER := "res://data/rutinas/"

## What a person can be doing once they are there, and how far they stray from
## the spot while doing it: a number of cells, or `ROAM` for their own `roam`
## from `Folk.KINDS`. A row per verb, so a new one is a line here - and `quieto`
## is the one that needs no art, which is why it is there.
const ROAM := -1
const DOES := {
	"pasear": ROAM,
	"quieto": 0,
}

## Every place the routines can name besides `casa`, which is each person's own
## home and so is not a cell anyone can write down once for everybody.
static var _places := {}
static var _routines := {}


## The routine of one person: one `[cell, reach]` per phase of `Clock.PHASES`,
## or an empty array if they have no file.
static func of(who: int) -> Array:
	if not _routines.has(who):
		_routines[who] = _read(who)
	return _routines[who]


## Where someone should be, and how far they wander there, in a phase: their
## routine's answer, or home and their own `roam` if they have none.
static func at(who: int, phase: int) -> Array:
	var day := of(who)
	if day.is_empty():
		return [Folk.KINDS[who]["home"], Folk.KINDS[who]["roam"]]
	return day[phase]


## Forgets what was read, so the next question reads the files again. For
## editing routines while the game runs.
static func reload() -> void:
	_places.clear()
	_routines.clear()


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
		var cell: Variant = _place(words[0], who)
		if cell == null:
			push_warning("%s: no conozco el lugar «%s»" % [where, words[0]])
			continue
		var does := words[1] if words.size() > 1 else "pasear"
		if not DOES.has(does):
			push_warning("%s: no sé «%s», así que pasea" % [where, does])
			does = "pasear"
		var reach: int = DOES[does]
		said[phase] = [cell, Folk.KINDS[who]["roam"] if reach == ROAM else reach]
	if said.is_empty():
		return []
	# Each moment without a line of its own keeps the last one that had one,
	# going round the clock: start from the last phase written and walk forward.
	var day := []
	var last: Array = said[said.keys().max()]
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
