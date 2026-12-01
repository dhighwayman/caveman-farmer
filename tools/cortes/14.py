# 14 - Pensar en dibujos: lo que él cae en la cuenta, en pictogramas sobre una
# losa de roca, con un instante de cámara lenta, una sola vez.
CUTS = {
    "scripts/thought.gd": [gone()],
    "scenes/thought.tscn": [gone()],
    "scenes/main.tscn": [node("Thought"), ext("10_thought")],
    "scripts/main.gd": [
        drop("var _thought", "func _notice"),
        lines("	_thought.use_sound(_sound)", "	_notice(cell)"),
    ],
}
