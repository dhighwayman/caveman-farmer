# 74 - Un minimapa con detalle: la esquina dibuja el mapa cercano a su tamano,
# con cada arbol y roca, en vez del lejano ampliado al doble.

CUTS = {
    "scripts/minimap.gd": [
        cut('\tvar region := Rect2(corner / times, SIDE / times)\n\tdraw_texture_rect_region(Chart.DETAIL_MAP, window, region)\n\tif _fog:\n',
            '\tvar region := Rect2(corner / times, SIDE / times)\n\tdraw_texture_rect_region(Chart.MAP, window, region)\n\tif _fog:\n'),
        cut('\t\treturn\n\tvar times := SCALE / Chart.DETAIL\n\tvar here: Vector2 = Chart.to_map(you.call(), SCALE)\n',
            '\t\treturn\n\tvar native := float(Chart.ZOOM) / Chart.STEP\n\tvar times := SCALE / native\n\tvar here: Vector2 = Chart.to_map(you.call(), SCALE)\n'),
        cut('func seen(blocks: PackedByteArray) -> void:\n\t_fog = Chart._mist(blocks, Chart.DETAIL_MAP.get_size()) if not blocks.is_empty() else null\n\t_blocks = blocks\n',
            'func seen(blocks: PackedByteArray) -> void:\n\t_fog = Chart._mist(blocks, Chart.MAP.get_size()) if not blocks.is_empty() else null\n\t_blocks = blocks\n'),
        cut("\n## Map pixels a cell: `Chart.DETAIL_MAP`'s own.\nconst SCALE := float(Chart.DETAIL)\n## The window, in screen pixels.\n",
            '\n## Map pixels a cell: `Chart.MAP` is 1.5, so this is it doubled.\nconst SCALE := 3.0\n## The window, in screen pixels.\n'),
        cut("##\n## It is the map screen's close picture (`Chart.DETAIL_MAP`, every tree and rock\n## drawn), at its own size so no pixel is resampled, centred on him and kept\n## inside the world. It used to be the far one (`Chart.MAP`) doubled, which was\n## a mosaic of blocks two pixels wide with nothing on it but colour.\n## What is on it it asks for as it draws, through Callables `main.gd` hands the\n",
            "##\n## It is the map screen's picture (`Chart.MAP`), at a whole multiple of its\n## own size so no pixel is resampled, centred on him and kept inside the world.\n## What is on it it asks for as it draws, through Callables `main.gd` hands the\n"),
    ],
}
