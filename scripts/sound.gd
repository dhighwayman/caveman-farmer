class_name Sound
extends Node

## The sound effects: a table of clips and a handful of players to put them on.
##
## Small because the work was done at import. `import_audio.py` trimmed the
## padding off, cut the footsteps down to one footstep and normalised every clip
## to the same peak, so what is left here is the one thing that is a *game*
## decision rather than a file property: **how loud each sound is next to the
## others**. That is the `db` column, and it is the whole reason the clips were
## normalised rather than left as they arrived - with every file at the same peak,
## this column is the only thing deciding the balance, and there is one place to
## change it.
##
## `VOICES` players in a ring, rather than one. Sounds overlap constantly - a
## footstep under an axe under the fire catching - and a single player would cut
## whatever was already going every time. Eight is more than ever happens at once
## and costs nothing when they are idle.

## Every sound the game makes, and how loud it is relative to the others.
##
## Two footsteps at -18 and an axe at -5 is a thirteen decibel gap on purpose: a
## step happens twice a second for the whole game and a tree falls now and then,
## and the thing you hear constantly has to sit under the thing you hear rarely or
## it is all you hear.
##
## `pensar` sits *under* the footsteps, at -21, and it is the only sound here that
## is not a thing happening in the world. Everything else is a hand hitting
## something; that one is the game speaking. It began at -13, next to the axe,
## which made having an idea about as loud as felling a tree - and unlike the axe
## it arrives with no warning, which is what made it startling rather than loud.
## A sound the interface makes has to be quieter than the world it interrupts.
const CLIPS := {
	&"talar": {"clip": preload("res://assets/audio/sfx/talar.wav"), "db": -5.0},
	&"picar": {"clip": preload("res://assets/audio/sfx/picar.wav"), "db": -6.0},
	&"golpe": {"clip": preload("res://assets/audio/sfx/golpe.wav"), "db": -8.0},
	&"recoger": {"clip": preload("res://assets/audio/sfx/recoger.wav"), "db": -9.0},
	&"sembrar": {"clip": preload("res://assets/audio/sfx/sembrar.wav"), "db": -9.0},
	&"lanzar": {"clip": preload("res://assets/audio/sfx/lanzar.wav"), "db": -8.0},
	&"pica": {"clip": preload("res://assets/audio/sfx/pica.wav"), "db": -6.0},
	&"hoguera": {"clip": preload("res://assets/audio/sfx/hoguera.wav"), "db": -6.0},
	&"craftear": {"clip": preload("res://assets/audio/sfx/craftear.wav"), "db": -7.0},
	&"construir": {"clip": preload("res://assets/audio/sfx/construir.wav"), "db": -6.0},
	&"negar": {"clip": preload("res://assets/audio/sfx/negar.wav"), "db": -10.0},
	&"pensar": {"clip": preload("res://assets/audio/sfx/pensar.wav"), "db": -21.0},
	&"paso_hierba": {"clip": preload("res://assets/audio/sfx/paso_hierba.wav"),
		"db": -18.0},
	&"paso_arena": {"clip": preload("res://assets/audio/sfx/paso_arena.wav"),
		"db": -18.0},
	&"paso_piedra": {"clip": preload("res://assets/audio/sfx/paso_piedra.wav"),
		"db": -17.0},
}

const VOICES := 8

## How much a clip's pitch is allowed to wander, up or down.
##
## Only the footsteps use it, and it is the difference between a game that has
## footsteps and a game that has a *tick*. The same twenty pixels of waveform
## played twice a second for an hour stops being a sound and becomes a metronome;
## six percent either way is not enough to hear as a change of pitch and is enough
## to stop the brain locking onto it.
const WANDER = 0.06

## Which clips get that treatment: the ones you hear hundreds of times.
const WANDERING = [&"paso_hierba", &"paso_arena", &"paso_piedra"]

var _voices: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	# Crafting something in the workshop makes a noise, and the workshop pauses
	# the tree.
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		voice.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(voice)
		_voices.append(voice)


## Makes a noise. Unknown names are ignored rather than an error, so a sound that
## has not been generated yet is silence instead of a crash - which is what lets
## the table be filled in one clip at a time.
func play(name: StringName) -> void:
	if not CLIPS.has(name):
		return
	var voice := _voices[_next]
	_next = (_next + 1) % VOICES
	voice.stream = CLIPS[name]["clip"]
	voice.volume_db = CLIPS[name]["db"]
	voice.pitch_scale = 1.0
	if name in WANDERING:
		voice.pitch_scale = randf_range(1.0 - WANDER, 1.0 + WANDER)
	voice.play()
