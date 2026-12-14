class_name SaveGame
extends RefCounted

## The saved games: where they live, and the two ends of putting a game there
## and getting it back.
##
## `SLOTS` of them, each a file of its own, written when you pick one from the
## pause dialog and read when you pick one from "Continuar" on the title screen
## (`Slots`, the same screen both ways). What goes in one is `main.gd`'s to say,
## because `main.gd` is the one script that owns state; this only knows the
## files - and two things about each that the list of slots shows without
## loading a game: the name you gave it and when it was last saved.
##
## `store_var` rather than JSON, because what is being saved is mostly
## dictionaries keyed on `Vector2i` - `_worked`, the crops, the fires - and JSON
## would turn every key into a string to be parsed back. Objects are refused on
## both ends, so a save can only ever hold plain data.

const SLOTS := 5
const PATH := "user://partida_%d.save"

## Bumped when the shape of a save changes, so an old file is turned away rather
## than half read into a game it no longer fits.
const VERSION := 4

## Set by the title screen just before it changes to the field - the slot to
## carry on from, or `NEW` for a new game - and read once by `main.gd` as it
## starts. A static rather than an argument because a scene change takes a
## path, not parameters, and this is the one thing that has to cross it.
const NEW := -1
static var resume := NEW


## Whether any slot holds a game this version can read: "Continuar" is only
## offered when there is something to continue.
static func exists() -> bool:
	for slot in SLOTS:
		if not read(slot).is_empty():
			return true
	return false


## Writes a game into a slot under a name, stamped with the time.
static func write(slot: int, data: Dictionary, title: String) -> bool:
	var file := FileAccess.open(PATH % slot, FileAccess.WRITE)
	if file == null:
		return false
	data["version"] = VERSION
	data["title"] = title
	data["saved"] = int(Time.get_unix_time_from_system())
	file.store_var(data, false)
	return true


## The game in a slot, or an empty dictionary when there is none or it is not
## one this version can read.
static func read(slot: int) -> Dictionary:
	if not FileAccess.file_exists(PATH % slot):
		return {}
	var file := FileAccess.open(PATH % slot, FileAccess.READ)
	if file == null:
		return {}
	var data = file.get_var(false)
	if not data is Dictionary or data.get("version", 0) != VERSION:
		return {}
	return data


## Gives a saved game a new name, and nothing else: it keeps the time it was
## saved at, which is when the game was played, not when it was named.
static func rename(slot: int, title: String) -> bool:
	var data := read(slot)
	if data.is_empty():
		return false
	data["title"] = title
	var file := FileAccess.open(PATH % slot, FileAccess.WRITE)
	if file == null:
		return false
	file.store_var(data, false)
	return true


## Throws a saved game away, file and all.
static func erase(slot: int) -> void:
	if FileAccess.file_exists(PATH % slot):
		DirAccess.remove_absolute(PATH % slot)


## When a game was saved, as people write it here: day, month, year and the
## time, on this computer's clock (the file holds UTC).
static func when(data: Dictionary) -> String:
	var local: int = data["saved"] + Time.get_time_zone_from_system()["bias"] * 60
	var t := Time.get_datetime_dict_from_unix_time(local)
	return "%02d/%02d/%d %02d:%02d" % [t["day"], t["month"], t["year"], t["hour"], t["minute"]]
