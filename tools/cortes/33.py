# 33 - Almacenes que se llenan: el montón de cada almacén se ve vacío, con un
# poco o lleno, según lo que guarda.

CUTS = {
    "scripts/interior.gd": [
        regex(r',\n\t\t"heap": preload\("res://assets/interior/\w+\.png"\), "heap_at": Vector2\(\d+, \d+\)\}',
              "}", 6),
        drop("const HEAP_LEVELS", "const DROP", "const SETTLE", "var _level", "var _was",
             "var _settle", "func fill"),
        cut('''##
## A store's heap is drawn as full as it is: `heap` is that corner of the
## picture at each of `HEAP_LEVELS` - bare, a little, piled up - side by side
## (`pixellab.py stores`), laid over the picture at `heap_at`. The bare and
## the little are PixelLab inpaintings of the corner, because the room was
## painted with its store full (the cantina's with its pots bare).
'''),
        cut('''	var store: Rect2 = ROOMS[kind]["store"]
	if _level >= 0:
		var heap: Texture2D = ROOMS[kind]["heap"]
		var at: Vector2 = ROOMS[kind]["heap_at"]
		var size := Vector2(heap.get_width() / float(HEAP_LEVELS), heap.get_height())
		if _was >= 0 and _settle < 1.0:
			draw_texture_rect_region(heap, Rect2(at, size), Rect2(Vector2(size.x * _was, 0), size))
		draw_texture_rect_region(heap, Rect2(at + Vector2(0, -DROP * (1.0 - _settle)), size),
			Rect2(Vector2(size.x * _level, 0), size), Color(1, 1, 1, _settle))
		if store_lit:
			draw_texture_rect_region(heap, store,
				Rect2(store.position - at + Vector2(size.x * _level, 0), store.size), Harvestable.LIT)
	elif store_lit:
		draw_texture_rect_region(picture, store, store, Harvestable.LIT)
''', '''	if store_lit:
		var store: Rect2 = ROOMS[kind]["store"]
		draw_texture_rect_region(picture, store, store, Harvestable.LIT)
'''),
    ],
    "scripts/bag.gd": [
        drop("func kept"),
    ],
    "scripts/main.gd": [
        drop("func _heap_of"),
        cut('''		# And it is as full as it is: spending what is in it, anywhere, empties it.
		_room.fill(_heap_of(_inside_of))
'''),
        cut('''	_room.fill(_heap_of(building), false)
'''),
    ],
}
