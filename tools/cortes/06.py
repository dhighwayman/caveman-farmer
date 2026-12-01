# 06 - El reloj: ocho momentos del día que tiñen el mundo, los días que pasan y
# el reloj en una esquina de la pantalla.
CUTS = {
    "scripts/clock.gd": [gone()],
    "scripts/clock_dial.gd": [gone()],
    "scripts/hud.gd": [gone()],
    "scenes/hud.tscn": [gone()],
    "scenes/main.tscn": [node("Clock"), node("HUD"), ext("5_hud"), ext("6_clock")],
    "scripts/main.gd": [
        drop("var _hud", "var _clock", "var _day", "func _on_day_changed"),
        cut('''	_clock.phase_changed.connect(_hud.show_phase)
	_clock.day_changed.connect(_on_day_changed)
	_clock.announce()
'''),
        cut('''
# --------------------------------------------------------------------------
# What you carry and what you have made
# --------------------------------------------------------------------------
'''),
    ],
}
