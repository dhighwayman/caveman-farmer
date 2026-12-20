# 66 - Arar el rastrojo: la azada abre surco también donde había hierba (o lino)
# ya recogida, y el rastrojo queda enterrado para siempre.

CUTS = {
    "scripts/harvestable.gd": [drop("func ploughed", "func plough")],
    "scripts/main.gd": [
        drop("func _plough_under"),
        cut('''## nothing grows on it. Stubble is not in the way: the hoe digs it under.
func _sowable(cell: Vector2i) -> bool:
	var prop: Harvestable = _streamer.props.get(cell)
	if not World.sowable(cell) or _crops.has(cell) or _fires.has(cell) \\
			or (prop and not Harvestable.ploughed(prop.kind)):
		return false
''', '''## nothing grows on it.
func _sowable(cell: Vector2i) -> bool:
	if not World.sowable(cell) or _crops.has(cell) or _streamer.props.has(cell) \\
			or _fires.has(cell):
		return false
'''),
        cut('''	await _player.action_hit

	# The stubble may have grown back into a bush while the hoe was up.
	if not _sowable(cell):
		return
	_sound.play(&"sembrar")
	_plough_under(cell)
	_ground.till(cell)
''', '''	await _player.action_hit

	_sound.play(&"sembrar")
	_ground.till(cell)
'''),
        cut('''					_plough_under(furrow)
					_ground.till(furrow)
''', '''					_ground.till(furrow)
'''),
    ],
}
