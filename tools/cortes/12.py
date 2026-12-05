# 12 - La bolsa: lo que recoges va a la bolsa, diez de cada cosa como mucho;
# con la bolsa llena se dobla y suda. Arriba, lo que tienes; abajo, lo que
# llevas encima.
CUTS = {
    "scripts/bag.gd": [gone()],
    "scripts/sweat.gd": [gone()],
    "scenes/hud.tscn": [
        node("Bag", "Panel/Box"),
        cut('''
[sub_resource type="AtlasTexture" id="AtlasTexture_bag"]
atlas = ExtResource("13_glyphs")
region = Rect2(532, 0, 28, 30)
'''),
        ext("13_glyphs"), ext("8_fish"), ext("2_wood"), ext("3_stone"), ext("4_herb"),
    ],
    "scripts/hud.gd": [
        drop("const GAIN", "const SHORT", "var _bag", "func show_amount",
             "func deny_bag", "func _flash"),
    ],
    "scripts/main.gd": [
        drop("var _bag", "func _show_stock", "func _full", "func _sweat",
             "func _on_gathered"),
        lines("	prop.gathered.connect(_on_gathered)"),
        cut('''	# A bag full of what this gives: he reaches for it and cannot. Before the
	# energy, which a refusal must not cost.
	if _full(recipe["gives"]):
		return
'''),
    ],
}
