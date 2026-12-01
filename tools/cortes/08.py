# 08 - Prados y abejas: flores por especies que se mecen cuando pasa una racha
# de viento, y abejas que las visitan de día.
CUTS = {
    "scripts/bees.gd": [gone()],
    "scripts/world.gd": [
        drop("const DECOR", "const DECOR_CELL", "const DECOR_BASE", "const DECOR_FRAMES",
             "const ADORNS", "const MEADOWS", "const MIXED", "func adorn_at",
             "func _chance", "func _on_plot", "const PLOT_CLEAR", "func _species", "func _on_earth", "var _most",
             "func _likeliest"),
    ],
    "scripts/ground.gd": [
        drop("var _adorns", "var flowers", "const BREEZE_FPS", "const GUST", "const LAG",
             "var _wind", "var _beat", "var _blooms", "func _breeze", "func _show_flowers",
             "func _pick"),
        cut("## the first time it is asked (`_tiles`, `_adorns`), and a redraw is only drawing:",
            "## the first time it is asked (`_tiles`), and a redraw is only drawing:"),
        cut('''func _process(delta: float) -> void:
	var wanted := _in_view()
	if wanted != _shown:
		_shown = wanted
		queue_redraw()
		_show_flowers()
		if _tiles.size() > KEEP:
			_forget_far()
	_breeze(delta)''', '''func _process(_delta: float) -> void:
	var wanted := _in_view()
	if wanted != _shown:
		_shown = wanted
		queue_redraw()
		if _tiles.size() > KEEP:
			_forget_far()'''),
        cut("	for cache: Dictionary in [_tiles, _adorns, _edges]:",
            "	for cache: Dictionary in [_tiles, _edges]:"),
    ],
    "scripts/main.gd": [
        cut('''	# The flowers stand among everything else, sorted by their base; the ground
	# decides which there are, and puts them here.
	var flowers := Node2D.new()
	flowers.name = "Flowers"
	flowers.y_sort_enabled = true
	_entities.add_child(flowers)
	_ground.flowers = flowers
'''),
        cut('''	# Bees are out in the day only. Theirs is a flag rather than a question,
	# because there are as many of them as there are flowers with bees in view.
	_clock.phase_changed.connect(func(phase: int) -> void:
		Bees.out = not Clock.PHASES[phase]["night"])
'''),
    ],
}
