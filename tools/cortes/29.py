# 29 - La música: una pieza por clase de sitio, con fundido cruzado.
CUTS = {
    "scripts/jukebox.gd": [gone()],
    "scenes/main.tscn": [node("Jukebox"), ext("12_jukebox")],
    "scripts/main.gd": [
        drop("var _jukebox", "var _zone"),
        cut('''	var zone := World.zone_at(cell)
	# Somewhere too small to be a place - a brook - is the place either side.
	if World.ZONES[zone].get("quiet", false) and _zone >= 0:
		zone = _zone
	if zone != _zone:
		_zone = zone
		# Asked rather than remembered, because the jukebox already ignores
		# being asked for what it is playing.
		_jukebox.play(World.ZONES[zone]["music"])
'''),
    ],
    "scripts/world.gd": [
        regex(r' "music": &"[a-z]+",$', "", 16),
        cut('''##
## `music` is which of the four beds plays there. Four for sixteen zones, because
## sixteen pieces would be a record rather than a game: what a place sounds like
## is coarser than what it is, and the quarry, the snowline, the badland and the crags
## are all the same kind of empty.
'''),
        cut('''	# A brook: shallow enough to wade, so a line of water across the plain is
	# not a wall, and `quiet` so that stepping over one does not change the
	# music - the place is still the place on both sides.''', '''	# A brook: shallow enough to wade, so a line of water across the plain is
	# not a wall.'''),
        cut('''
		"quiet": true,'''),
    ],
}
