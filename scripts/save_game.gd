class_name SaveGame
extends RefCounted

## The one saved game: where it lives, and the two ends of putting a game there
## and getting it back.
##
## One slot, written when you ask for it from the pause dialog and read when you
## pick "Continuar" on the title screen. What goes in it is `main.gd`'s to say,
## because `main.gd` is the one script that owns state; this only knows the file.
##
## `store_var` rather than JSON, because what is being saved is mostly
## dictionaries keyed on `Vector2i` - `_worked`, the crops, the fires - and JSON
## would turn every key into a string to be parsed back. Objects are refused on
## both ends, so a save can only ever hold plain data.

const PATH := "user://partida.save"

## Bumped when the shape of a save changes, so an old file is turned away rather
## than half read into a game it no longer fits.
const VERSION := 1

## Set by the title screen just before it changes to the field, and read once by
## `main.gd` as it starts. A static rather than an argument because a scene change
## takes a path, not parameters, and this is the one thing that has to cross it.
static var resume := false


static func exists() -> bool:
	return not read().is_empty()


static func write(data: Dictionary) -> bool:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	if file == null:
		return false
	data["version"] = VERSION
	file.store_var(data, false)
	return true


## The saved game, or an empty dictionary when there is none or it is not one this
## version can read.
static func read() -> Dictionary:
	if not FileAccess.file_exists(PATH):
		return {}
	var file := FileAccess.open(PATH, FileAccess.READ)
	if file == null:
		return {}
	var data = file.get_var(false)
	if not data is Dictionary or data.get("version", 0) != VERSION:
		return {}
	return data
