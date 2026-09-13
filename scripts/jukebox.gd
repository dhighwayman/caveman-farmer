class_name Jukebox
extends Node

## The music, and the crossfade between one bed and the next.
##
## Five tracks for thirteen zones, because thirteen would be a record rather than
## a game: the zones are grouped by what they feel like, not by what they are, so
## the quarry, the snowline and the badland share one piece of cold empty music
## and the river, the sea, the beach and the ponds share one of open water. Which
## group a zone belongs to is a `music` column in `World.ZONES`, next to
## everything else about it, so a zone you add arrives with a bed by being a row.
##
## Two players rather than one, and that is the whole of the machinery. Swapping
## the stream on a single player cuts the music dead at the boundary, and a
## boundary is a smudge two cells wide - you would hear it snap back and forth as
## you walked along it. With two, the outgoing one fades while the incoming one
## rises, and crossing a frontier sounds like arriving somewhere.

## Everything there is to play. A table, and every other music decision in the
## game is a reference into it.
const TRACKS := {
	&"menu": preload("res://assets/audio/menu.mp3"),
	&"llanura": preload("res://assets/audio/llanura.mp3"),
	&"bosque": preload("res://assets/audio/bosque.mp3"),
	&"piedra": preload("res://assets/audio/piedra.mp3"),
	&"agua": preload("res://assets/audio/agua.mp3"),
}

## How long a crossfade takes. Long, because this is ambience and not a cue: at
## half a second you notice the machinery, and at two you notice the place.
const FADE := 2.2

## Where a bed sits. Generated music arrives mastered loud, and this is meant to
## be under everything else rather than over it.
const LEVEL := -14.0

## Quiet enough to be off. Godot has no "silent" short of stopping the player, so
## the fade-out runs down to this and then stops it for real.
const SILENT := -40.0

var _players: Array[AudioStreamPlayer] = []
var _playing := &""
var _live := 0
var _fade: Tween


func _ready() -> void:
	# The music does not stop for the workshop or the map. A pause that silences
	# the world is a pause that sounds like the game crashed.
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 2:
		var player := AudioStreamPlayer.new()
		player.process_mode = Node.PROCESS_MODE_ALWAYS
		player.volume_db = SILENT
		add_child(player)
		_players.append(player)


## Puts a track on, fading whatever was playing out underneath it. Asking for the
## one already playing does nothing, which is what lets the caller ask on every
## step without having to remember what it asked last time.
func play(track: StringName) -> void:
	if track == _playing or not TRACKS.has(track):
		return
	_playing = track

	var going := _players[_live]
	_live = 1 - _live
	var coming := _players[_live]

	coming.stream = TRACKS[track]
	# Set on the stream rather than in the import settings, so the table above is
	# the only place a track is mentioned at all.
	coming.stream.loop = true
	coming.volume_db = SILENT
	coming.play()

	if _fade:
		_fade.kill()
	_fade = create_tween()
	_fade.set_parallel(true)
	_fade.tween_property(coming, "volume_db", LEVEL, FADE)
	_fade.tween_property(going, "volume_db", SILENT, FADE)
	# Stopping matters: a player left running at -40 dB is still decoding an mp3
	# for nobody.
	_fade.chain().tween_callback(going.stop)


## Fades everything out and stops, for leaving the field.
func hush() -> void:
	_playing = &""
	if _fade:
		_fade.kill()
	_fade = create_tween()
	for player in _players:
		_fade.parallel().tween_property(player, "volume_db", SILENT, FADE)
	_fade.chain().tween_callback(_stop_all)


func _stop_all() -> void:
	for player in _players:
		player.stop()
