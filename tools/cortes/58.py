# 58 - El lino al granero: el lino, que comparte hueco en la bolsa con la
# hierba, se guarda con ella, en su propio montón del granero.

# 58 - Arar el rastrojo: la azada abre surco también donde había hierba (o lino)
# ya recogida, y el rastrojo queda enterrado para siempre; y allana un surco
# vacío, si te has equivocado de sitio.

CUTS = {
    "scripts/house.gd": [
        cut('''		"base": 176.0, "walled": 2, "solid_after": 0, "walls": WALLED_IN,
		"door": DOOR, "inside": Rect2(), "chimney": null, "stores": [Bag.SEEDS, &"herb", &"flax"]},
	FISHERY: {"name": "pesquero", "stages": FISHERY_STAGES,
''', '''		"base": 176.0, "walled": 2, "solid_after": 0, "walls": WALLED_IN,
		"door": DOOR, "inside": Rect2(), "chimney": null, "stores": [Bag.SEEDS, &"herb"]},
	FISHERY: {"name": "pesquero", "stages": FISHERY_STAGES,
'''),
    ],
    "scripts/interior.gd": [
        cut('''## waiting to be split, and the stacked cut blocks, its store. The granary: its
## jars and sacks of seed by the left wall (the store), the herbs and the flax on
## the floor below them, baskets, a big pot and a quern. The fishing hut: the baskets of fish (the store), the drying racks, the
## fire pit, a pot, the nets, a stump and a bucket. The smokehouse: the racks of
''', '''## waiting to be split, and the stacked cut blocks, its store. The granary: its
## jars and sacks of seed by the left wall (the store), baskets, a big pot and a
## quern. The fishing hut: the baskets of fish (the store), the drying racks, the
## fire pit, a pot, the nets, a stump and a bucket. The smokehouse: the racks of
'''),
        cut('''			Rect2(198, 72, 44, 26), Rect2(114, 132, 28, 18), Rect2(204, 160, 38, 74),
			Rect2(78, 168, 36, 30), Rect2(26, 188, 36, 30)],
		"store": Rect2(16, 40, 56, 132), "master": Vector2(160, 112), "hearth": Vector2.INF,
''', '''			Rect2(198, 72, 44, 26), Rect2(114, 132, 28, 18), Rect2(204, 160, 38, 74),
			Rect2(78, 168, 36, 30)],
		"store": Rect2(16, 40, 56, 132), "master": Vector2(160, 112), "hearth": Vector2.INF,
'''),
        cut('''		"piles": {&"herb": {"art": preload("res://assets/interior/granary_herb.png"),
			"at": Vector2(72, 156)},
			&"flax": {"art": preload("res://assets/interior/granary_flax.png"),
			"at": Vector2(20, 176)}}},
	House.FISHERY: {"picture": preload("res://assets/interior/fishery.png"),
''', '''		"piles": {&"herb": {"art": preload("res://assets/interior/granary_herb.png"),
			"at": Vector2(72, 156)}}},
	House.FISHERY: {"picture": preload("res://assets/interior/fishery.png"),
'''),
    ],
    "scripts/harvestable.gd": [
        drop("func ploughed", "func plough"),
    ],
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
        drop("func _untill"),
        cut('''	# ...and smooths over a furrow with nothing in it.
	if held == Toolkit.HOE and _tilled.has(cell) and not _crops.has(cell):
		return ["Allanar", _untill.bind(cell)]
''', ""),
        cut('''&"_till": &"hoe",
	&"_untill": &"hoe", &"_hunt": &"spear",''', '''&"_till": &"hoe",
	&"_hunt": &"spear",'''),
    ],
    "scripts/ground.gd": [drop("func untill")],
}
