# 58 - El tejo y la resina al almacén: la carpintería guarda también el tejo y
# la cantería la resina, cada uno en su montón.

CUTS = {
    'scripts/house.gd': [
        cut('"stores": [&"wood", &"oak", &"yew"]}', '"stores": [&"wood", &"oak"]}'),
        cut('"stores": [&"stone", &"obsidian", &"resin"]}', '"stores": [&"stone", &"obsidian"]}'),
    ],
    'scripts/interior.gd': [
        cut('Rect2(70, 130, 46, 28),\n\t\t\tRect2(148, 144, 40, 28)],', 'Rect2(70, 130, 46, 28)],'),
        cut('\t\t\t"at": Vector2(60, 112)},\n\t\t\t&"yew": {"art": preload("res://assets/interior/carpentry_yew.png"),\n\t\t\t"at": Vector2(140, 128)}}},',
            '\t\t\t"at": Vector2(60, 112)}}},'),
        cut('Rect2(138, 72, 32, 28), Rect2(54, 188, 32, 28)],', 'Rect2(138, 72, 32, 28)],'),
        cut('\t\t\t"at": Vector2(132, 60)},\n\t\t\t&"resin": {"art": preload("res://assets/interior/stoneyard_resin.png"),\n\t\t\t"at": Vector2(48, 176)}}},',
            '\t\t\t"at": Vector2(132, 60)}}},'),
    ],
}
