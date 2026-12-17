# 50 - Almacenes de varias cosas: el que guarda dos cosas enseña dos montones,
# cada uno tan lleno como esté (el roble junto a la leña, la obsidiana junto a
# los bloques, la hierba junto a los sacos de semilla).

CUTS = {
    "scripts/interior.gd": [
        cut('''##
## A store that keeps more than one thing shows each: `heap` is the first of its
## building's `stores`, and `piles` the rest, material -> its picture (`art`, at
## the same three levels) and where it goes (`at`), a patch of bare floor beside
## the heap with the pile inpainted on it - so its bare level is the room
## itself. The pile's patch is furniture too, in `blocks`.
const ROOMS := {''', '''const ROOMS := {'''),
        cut('''			Rect2(188, 100, 46, 26), Rect2(26, 204, 46, 22), Rect2(70, 130, 46, 28)],''',
            '''			Rect2(188, 100, 46, 26), Rect2(26, 204, 46, 22)],'''),
        cut('''		"heap": preload("res://assets/interior/carpentry_store.png"), "heap_at": Vector2(8, 76),
		"piles": {&"oak": {"art": preload("res://assets/interior/carpentry_oak.png"),
			"at": Vector2(60, 112)}}},''',
            '''		"heap": preload("res://assets/interior/carpentry_store.png"), "heap_at": Vector2(8, 76)},'''),
        cut('''			Rect2(16, 98, 28, 76), Rect2(66, 124, 28, 20), Rect2(212, 190, 26, 22),
			Rect2(138, 72, 32, 28)],''',
            '''			Rect2(16, 98, 28, 76), Rect2(66, 124, 28, 20), Rect2(212, 190, 26, 22)],'''),
        cut('''		"heap": preload("res://assets/interior/stoneyard_store.png"), "heap_at": Vector2(160, 36),
		"piles": {&"obsidian": {"art": preload("res://assets/interior/stoneyard_obsidian.png"),
			"at": Vector2(132, 60)}}},''',
            '''		"heap": preload("res://assets/interior/stoneyard_store.png"), "heap_at": Vector2(160, 36)},'''),
        cut('''			Rect2(198, 72, 44, 26), Rect2(114, 132, 28, 18), Rect2(204, 160, 38, 74),
			Rect2(78, 168, 36, 30)],''',
            '''			Rect2(198, 72, 44, 26), Rect2(114, 132, 28, 18), Rect2(204, 160, 38, 74)],'''),
        cut('''		"heap": preload("res://assets/interior/granary_store.png"), "heap_at": Vector2(8, 36),
		"piles": {&"herb": {"art": preload("res://assets/interior/granary_herb.png"),
			"at": Vector2(72, 156)}}},''',
            '''		"heap": preload("res://assets/interior/granary_store.png"), "heap_at": Vector2(8, 36)},'''),
        cut('''## How full each heap looks, material -> an index into its picture's levels,
## and the ones they are turning from, faded out as `_settle` goes from 0 to 1.
var _level := {}
var _was := {}''',
            '''## How full the heap looks: an index into `heap`'s levels, and the one it is
## turning from, faded out as `_settle` goes from 0 to 1.
var _level := -1
var _was := -1'''),
        cut('''## Shows each heap as full as `amounts` (material -> how many) says: bare at
## nothing, piled up from a bag's worth (`Bag.CARRY`), a little in between.
## `settle` drops what changed in, for something just put away; without it, as
## when you walk in, it is simply there.
func fill(amounts: Dictionary, settle := true) -> void:
	var was := {}
	for keeps: StringName in heaps():
		var amount: int = amounts.get(keeps, 0)
		var level := 0 if amount <= 0 else (HEAP_LEVELS - 1 if amount >= Bag.CARRY else 1)
		if level != _level.get(keeps, -1):
			was[keeps] = _level.get(keeps, -1) if settle else -1
			_level[keeps] = level
	if was.is_empty():
		return
	_was = was
	_settle = 0.0 if settle and was.values().any(func(level: int) -> bool: return level >= 0) \\
		else 1.0''',
            '''## Shows the heap as full as `amount` is: bare at nothing, piled up from a
## bag's worth (`Bag.CARRY`), a little in between. `settle` drops the new heap
## in, for something just put away; without it, as when you walk in, it is
## simply there.
func fill(amount: int, settle := true) -> void:
	if not ROOMS[kind].has("heap"):
		return
	var level := 0 if amount <= 0 else (HEAP_LEVELS - 1 if amount >= Bag.CARRY else 1)
	if level == _level:
		return
	_was = _level if settle else -1
	_level = level
	_settle = 0.0 if settle and _was >= 0 else 1.0'''),
        drop("func heaps"),
        cut('''	var store: Rect2 = ROOMS[kind]["store"]
	var heaps := heaps()
	for keeps: StringName in heaps:
		if not _level.has(keeps):
			continue
		var heap: Texture2D = heaps[keeps]["art"]
		var at: Vector2 = heaps[keeps]["at"]
		var size := Vector2(heap.get_width() / float(HEAP_LEVELS), heap.get_height())
		var level: int = _level[keeps]
		var turning: bool = _settle < 1.0 and _was.get(keeps, -1) >= 0
		if turning:
			draw_texture_rect_region(heap, Rect2(at, size),
				Rect2(Vector2(size.x * _was[keeps], 0), size))
		var falls := DROP * (1.0 - _settle) if turning else 0.0
		draw_texture_rect_region(heap, Rect2(at + Vector2(0, -falls), size),
			Rect2(Vector2(size.x * level, 0), size), Color(1, 1, 1, _settle if turning else 1.0))
		if not store_lit:
			continue
		# Lit: the store's own corner of the main heap, and a pile whole.
		var lit := store if keeps == heaps.keys()[0] else Rect2(at, size)
		draw_texture_rect_region(heap, lit,
			Rect2(lit.position - at + Vector2(size.x * level, 0), lit.size), Harvestable.LIT)
	if heaps.is_empty() and store_lit:
		draw_texture_rect_region(picture, store, store, Harvestable.LIT)''',
            '''	var store: Rect2 = ROOMS[kind]["store"]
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
		draw_texture_rect_region(picture, store, store, Harvestable.LIT)'''),
    ],
    "scripts/main.gd": [
        cut('''## How much a building's store holds of each thing it keeps, for its heaps.
func _heap_of(building: House) -> Dictionary:
	var out := {}
	for keeps: StringName in building.row()["stores"]:
		out[keeps] = _bag.kept(keeps)
	return out''',
            '''## How much a building's store holds, everything it keeps together.
func _heap_of(building: House) -> int:
	return (building.row()["stores"] as Array).reduce(
		func(sum: int, keeps: StringName) -> int: return sum + _bag.kept(keeps), 0)'''),
    ],
}
