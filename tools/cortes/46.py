# 46 - El puntero: la lanza de los pictogramas en vez de la flecha del sistema.

CUTS = {
    "scripts/cursor.gd": [gone()],
    "scripts/splash.gd": [
        cut('''func _ready() -> void:
	Cursor.wear(get_tree())
	_credit.modulate.a = 0.0''',
            '''func _ready() -> void:
	_credit.modulate.a = 0.0'''),
    ],
}
