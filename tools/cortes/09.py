# 09 - Animales: conejos que saltan y ardillas que suben a su árbol, que viven
# donde el mundo dice y huyen cuando te acercas.
CUTS = {
    "scripts/critter.gd": [gone()],
    "scripts/world.gd": [drop("func critter_at", "func refuge")],
    "scripts/streamer.gd": [
        drop("var critters", "var fled", "var clock", "var untouched", "func _add_critter"),
        cut('''## one pass: walls a row of runs at a time, and in the same row every prop and
## animal.''', '''## one pass: walls a row of runs at a time, and in the same row every prop.'''),
        cut('''	for home: Vector2i in critters.keys():
		if not live.has_point(home):
			critters[home].queue_free()
			critters.erase(home)
'''),
        cut('''	var homes := []
	var now := clock.now()
'''),
        cut('''			if not critters.has(cell):
				var animal := World.critter_at(cell)
				if animal != Critter.NONE \\
						and now - fled.get(cell, -Critter.HIDES) >= Critter.HIDES \\
						and untouched.call(cell):
					homes.append([cell, animal])
'''),
        cut('''	# Animals after props, because a squirrel's tree may be further down the
	# square than its home.
	for home: Array in homes:
		_add_critter(home[0], home[1])
'''),
    ],
    "scripts/main.gd": [
        lines("	_streamer.clock = _clock"),
        cut('''	_streamer.untouched = func(_cell: Vector2i) -> bool:
		return true
'''),
    ],
}
