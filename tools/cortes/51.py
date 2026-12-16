# 51 - Marcos de piedra: paneles y botones son marcos de PixelLab, en el tema
# (que es un asset y viaja entero); y la mochila del inventario, a dos columnas,
# para que quepa en la pantalla.

CUTS = {
    "scenes/craft_menu.tscn": [
        cut('''[node name="Counters" type="GridContainer" parent="Center/Panel/Box/Columns/Bag"]
layout_mode = 2
theme_override_constants/h_separation = 12
theme_override_constants/v_separation = 3
columns = 2
''', '''[node name="Counters" type="VBoxContainer" parent="Center/Panel/Box/Columns/Bag"]
layout_mode = 2
theme_override_constants/separation = 3
'''),
    ],
}
