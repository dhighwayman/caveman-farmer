# 67 - Preguntas frecuentes: las instrucciones tienen dos pestañas, las teclas
# y las preguntas de quien se ha atascado (cómo se gira una valla, cómo come el
# pueblo, cómo llegan los vecinos...), una fila cada una.

CUTS = {
    "scripts/instructions.gd": [
        drop("const FAQ", "const FAQ_WIDTH", "const FAQ_TALL", "const TAB_ICONS", "var _tabs", "var _faq",
            "func _build_faq", "func _show"),
        cut('''## The keys, from the menu, and the questions somebody stuck asks (`FAQ`).''',
            '''## The keys, from the menu.'''),
        cut('''		_table.add_child(what)
	_build_faq()
	_show(false)
''',
            '''		_table.add_child(what)
'''),
        lines("	_show(false)"),
    ],
}
