# 65 - Llueve: el tiempo de cada día, despejado o lluvia, se tira al azar al
# amanecer (un día de cada diez llueve), oscurece el mundo, se ve caer, el
# reloj lo dice y se guarda. Una tabla, para añadir más tiempos después.

CUTS = {
    "scripts/weather.gd": [gone()],
    "scripts/clock.gd": [
        cut('''	# what makes dusk feel like dusk falling. A rainy day greys it all
	# (`Weather.tint`).
	var next := (_phase + 1) % PHASES.size()
	color = PHASES[_phase]["tint"].lerp(PHASES[next]["tint"],
		_elapsed / SECONDS_PER_PHASE) * Weather.tint''',
            '''	# what makes dusk feel like dusk falling.
	var next := (_phase + 1) % PHASES.size()
	color = PHASES[_phase]["tint"].lerp(PHASES[next]["tint"],
		_elapsed / SECONDS_PER_PHASE)'''),
    ],
    "scripts/hud.gd": [
        drop("var _day_number", "var _sky", "func show_weather", "func _write_day"),
        cut('''func show_day(day: int) -> void:
	_day_number = day
	_write_day()''',
            '''func show_day(day: int) -> void:
	_day.text = "Día %d" % day'''),
    ],
    "scripts/main.gd": [
        drop("var _weather"),
        lines('''	_player.get_node("Camera2D").add_child(_weather)''',
            "		_weather.roll()", "	_hud.show_weather(_weather.kind)",
            '''		"weather": _weather.kind,''',
            "	_weather.restore(data.get(\"weather\", Weather.CLEAR))",
            "	_weather.indoors = true", "	_weather.indoors = false"),
    ],
}
