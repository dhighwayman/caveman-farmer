# 11 - Energía y cansancio: cada golpe cuesta, la barra se vacía y se pone
# roja, y cansado anda más despacio y ya no golpea.
CUTS = {
    "scripts/energy_bar.gd": [gone()],
    "scenes/hud.tscn": [node("Panel"), ext("5_energy")],
    "scripts/hud.gd": [drop("var _energy", "func show_energy", "func deny_energy")],
    "scripts/player.gd": [
        drop("var tired"),
        cut('''## What is left of that pace once you are worn out.
@export var tired_pace := 0.6
'''),
        cut("	var pace := speed * (tired_pace if tired else 1.0)", "	var pace := speed"),
    ],
    "scripts/main.gd": [
        drop("const MAX_ENERGY", "const TIRED_BELOW", "var _energy", "func _has_energy",
             "func _spend", "func _tired"),
        cut('''	# Too worn out to swing at anything. Picking things up, planting and fishing
	# still work, which is what stops being tired from being a dead end.
	if recipe["action"] == Player.SWING and _tired():
		_hud.deny_energy()
		return
	var cost: int = recipe["energy"]
	var action: int = recipe["action"]
	if not _has_energy(cost) or not _player.act(action):
		return
	_spend(cost)
''', '''	var action: int = recipe["action"]
	if not _player.act(action):
		return
'''),
    ],
}
