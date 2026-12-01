# 18 - Aldeanos: la tabla de la gente, cuerpos que andan, rutinas escritas en
# texto, huellas que se borran y la aldea que los trae y se los lleva.
CUTS = {
    "scripts/folk.gd": [gone()],
    "scripts/villager.gd": [gone()],
    "scenes/villager.tscn": [gone()],
    "scripts/routine.gd": [gone()],
    "scripts/village.gd": [gone()],
    "scripts/tracks.gd": [gone()],
    "scripts/world.gd": [drop("func print_of")],
    "data/lugares.txt": [gone()],
    "data/rutinas/ameka.txt": [gone()],
    "scripts/main.gd": [
        drop("var _village", "var _tracks", "func _footprint", "func _room_for_folk",
             "func _blocked", "func _walkable"),
        cut('''	# Footprints go on the ground, over the grass and under whatever stands on it.
	_tracks = Tracks.new()
	_ground.add_child(_tracks)
'''),
        cut('''	# Told what it may not work out for itself, and kept as a child so it goes
	# with the scene.
	_village.entities = _entities
	_village.player = _player
	_village.clock = _clock
	_village.tracks = _tracks
	_village.room_for = _room_for_folk
	_village.footprint = _footprint
	add_child(_village)
'''),
        lines("	_clock.phase_changed.connect(_village.send)", "	_footprint(_player)",
              "	_village.stream(live)"),
        cut('''## Brings the square of world around you into being, and lets the rest go: the
## props you could reach, the animals among them, the walls that make water
## water, the ripples that say where the fish are (`Streamer`), and the people
## who live nearby (`Village`). None of them is saved, because `World` can always
## say what belongs there, `_worked` says what you did to it, and `Folk` says who
## lives where.''', '''## Brings the square of world around you into being, and lets the rest go: the
## props you could reach, the animals among them, the walls that make water
## water, the ripples that say where the fish are (`Streamer`). None of them is
## saved, because `World` can always say what belongs there and `_worked` says
## what you did to it.'''),
    ],
}
