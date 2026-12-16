# 50. Almacenes de varias cosas

Desde la lección anterior la carpintería guarda madera y roble, y la cantería
piedra y obsidiana; el granero ya guardaba semilla y hierba. Pero cada almacén
pintaba **un solo montón**, tan lleno como todo lo que guardaba junto. Ahora
cada cosa tiene el suyo: el roble se apila al lado de la leña, la obsidiana
junto a los bloques y los manojos de hierba junto a los sacos de semilla, cada
uno tan lleno como esté.

## Los dibujos

Cada montón nuevo es un trozo de suelo vacío de la habitación, al lado del
montón que ya había, repintado por PixelLab (`inpaint_image_pro_flash`) con un
poco y con mucho encima. El nivel vacío es la habitación tal cual, porque ahí no
había nada. `pixellab.py stores` los pone en fila igual que los otros (ver el
apéndice de arte).

## Un montón por cosa

En `Interior.ROOMS`, `heap` sigue siendo el montón de la primera cosa que guarda
el edificio, y `piles` añade los demás: material, su dibujo y dónde va. El trozo
de suelo de cada uno pasa a ser mueble (`blocks`), para no pisar la obsidiana.
`heaps()` los da todos juntos; `fill` recibe cuánto hay de cada cosa y deja caer
solo los que cambian; y al iluminarse el almacén se iluminan también los montones
nuevos.

<!-- código: scripts/interior.gd -->
**`scripts/interior.gd`** (cambios)

```gdscript
## Everything the rooms differ in, in the picture's pixels. `blocks` are the
## feet of the furniture - only their feet, so you can stand a little behind
## them; `store` the heap you put things in, or an empty rect; `master` where
## the one who works there stands (a whole cell, so they do not walk off to the
## middle of one). The doorway and where you appear are PixelLab's own (its
## door's `trigger` and `arrive`), and the same in every room.
##
## The hut: the pots, the baskets, the ring of stones and the woodpile; the
## straw bed is left out, it is for lying on. The carpentry: the workbench, the
## sawhorse, the chopping stump and the log stack, which is its store. The
## stoneyard: the stone table, the water trough, a block to sit on, a boulder
## waiting to be split, and the stacked cut blocks, its store. The granary: its
## jars and sacks of seed by the left wall (the store), baskets, a big pot and a
## quern. The fishing hut: the baskets of fish (the store), the drying racks, the
## fire pit, a pot, the nets, a stump and a bucket. The smokehouse: the racks of
## meat along the back wall (the store), the tripod, the fire ring, the hides,
## the spears and the baskets. The cantina is the hut's picture again, for
## now: the clay pots at the back are its store, and the hearth is where the
## cook cooks, always burning. Ruma's workshop: the workbench with a wheel on
## it, the pile of poles, the logs and a stool, the coils of rope and the
## baskets of pegs; it keeps nothing, and he stands at his bench.
##
## A store's heap is drawn as full as it is: `heap` is that corner of the
## picture at each of `HEAP_LEVELS` - bare, a little, piled up - side by side
## (`pixellab.py stores`), laid over the picture at `heap_at`. The bare and
## the little are PixelLab inpaintings of the corner, because the room was
## painted with its store full (the cantina's with its pots bare).
##
## A store that keeps more than one thing shows each: `heap` is the first of its
## building's `stores`, and `piles` the rest, material -> its picture (`art`, at
## the same three levels) and where it goes (`at`), a patch of bare floor beside
## the heap with the pile inpainted on it - so its bare level is the room
## itself. The pile's patch is furniture too, in `blocks`.
const ROOMS := {
	House.HOME: {"picture": preload("res://assets/interior/hut.png"),
		"blocks": [Rect2(144, 56, 40, 18), Rect2(18, 120, 22, 38),
			Rect2(98, 118, 60, 34), Rect2(212, 122, 28, 30)],
		"store": Rect2(), "master": Vector2.ZERO, "hearth": Vector2(128, 145)},
	House.WORKSHOP: {"picture": preload("res://assets/interior/carpentry.png"),
		"blocks": [Rect2(90, 64, 76, 24), Rect2(16, 96, 40, 68),
			Rect2(188, 100, 46, 26), Rect2(26, 204, 46, 22), Rect2(64, 128, 36, 36)],
		"store": Rect2(16, 88, 40, 78), "master": Vector2(128, 96), "hearth": Vector2.INF,
		"heap": preload("res://assets/interior/carpentry_store.png"), "heap_at": Vector2(8, 76),
		"piles": {&"oak": {"art": preload("res://assets/interior/carpentry_oak.png"),
			"at": Vector2(60, 112)}}},
	House.STONEYARD: {"picture": preload("res://assets/interior/stoneyard.png"),
		"blocks": [Rect2(178, 48, 62, 80), Rect2(112, 128, 64, 25),
			Rect2(16, 98, 28, 76), Rect2(66, 124, 28, 20), Rect2(212, 190, 26, 22),
			Rect2(138, 72, 32, 28)],
		"store": Rect2(178, 40, 62, 88), "master": Vector2(128, 160), "hearth": Vector2.INF,
		"heap": preload("res://assets/interior/stoneyard_store.png"), "heap_at": Vector2(160, 36),
		"piles": {&"obsidian": {"art": preload("res://assets/interior/stoneyard_obsidian.png"),
			"at": Vector2(132, 60)}}},
	House.GRANARY: {"picture": preload("res://assets/interior/granary.png"),
		"blocks": [Rect2(18, 62, 52, 28), Rect2(16, 132, 54, 40), Rect2(108, 60, 54, 16),
			Rect2(198, 72, 44, 26), Rect2(114, 132, 28, 18), Rect2(204, 160, 38, 74),
			Rect2(78, 168, 36, 30)],
		"store": Rect2(16, 40, 56, 132), "master": Vector2(160, 112), "hearth": Vector2.INF,
		"heap": preload("res://assets/interior/granary_store.png"), "heap_at": Vector2(8, 36),
		"piles": {&"herb": {"art": preload("res://assets/interior/granary_herb.png"),
			"at": Vector2(72, 156)}}},
	House.FISHERY: {"picture": preload("res://assets/interior/fishery.png"),
		"blocks": [Rect2(16, 110, 32, 84), Rect2(102, 140, 56, 26), Rect2(20, 80, 64, 10),
			Rect2(100, 80, 70, 10), Rect2(214, 100, 26, 22), Rect2(196, 150, 44, 46),
			Rect2(44, 200, 32, 24), Rect2(78, 210, 20, 14)],
		"store": Rect2(16, 96, 34, 98), "master": Vector2(176, 112), "hearth": Vector2.INF,
		"heap": preload("res://assets/interior/fishery_store.png"), "heap_at": Vector2(8, 92)},
	House.SMOKEHOUSE: {"picture": preload("res://assets/interior/smokehouse.png"),
		"blocks": [Rect2(22, 80, 50, 18), Rect2(156, 142, 54, 28), Rect2(200, 75, 40, 90),
			Rect2(16, 175, 30, 60), Rect2(190, 195, 50, 30)],
		"store": Rect2(64, 40, 152, 32), "master": Vector2(96, 144), "hearth": Vector2.INF,
		"heap": preload("res://assets/interior/smokehouse_store.png"), "heap_at": Vector2(56, 32)},
	House.CANTINA: {"picture": preload("res://assets/interior/hut.png"),
		"blocks": [Rect2(144, 56, 40, 18), Rect2(18, 120, 22, 38),
			Rect2(98, 118, 60, 34), Rect2(212, 122, 28, 30)],
		"store": Rect2(140, 36, 48, 40), "master": Vector2(176, 104), "hearth": Vector2(128, 145),
		"heap": preload("res://assets/interior/cantina_store.png"), "heap_at": Vector2(128, 28)},
	House.INVENTOR: {"picture": preload("res://assets/interior/inventor.png"),
		"blocks": [Rect2(88, 52, 64, 22), Rect2(20, 60, 52, 38), Rect2(198, 56, 42, 22),
			Rect2(218, 84, 20, 12), Rect2(22, 124, 24, 46), Rect2(218, 118, 22, 40)],
		"store": Rect2(), "master": Vector2(120, 96), "hearth": Vector2.INF},
}


## How full each heap looks, material -> an index into its picture's levels,
## and the ones they are turning from, faded out as `_settle` goes from 0 to 1.
var _level := {}


var _was := {}


## Shows each heap as full as `amounts` (material -> how many) says: bare at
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
	_settle = 0.0 if settle and was.values().any(func(level: int) -> bool: return level >= 0) \
		else 1.0
	if _settle < 1.0:
		create_tween().tween_property(self, "_settle", 1.0, SETTLE) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	queue_redraw()


## The heaps of this room, material -> its picture and where it goes: the main
## one, for the first thing its building stores, and its `piles`.
func heaps() -> Dictionary:
	if not ROOMS[kind].has("heap"):
		return {}
	var out := {(House.KINDS[kind]["stores"] as Array)[0]:
		{"art": ROOMS[kind]["heap"], "at": ROOMS[kind]["heap_at"]}}
	out.merge(ROOMS[kind].get("piles", {}))
	return out


func _draw() -> void:
	# Dark all round, so there is no world to see past the walls whatever size the
	# screen is.
	var picture: Texture2D = ROOMS[kind]["picture"]
	var room := picture.get_size()
	draw_rect(Rect2(-room * 4.0, room * 9.0), OUTSIDE)
	draw_texture(picture, Vector2.ZERO)
	var store: Rect2 = ROOMS[kind]["store"]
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
		draw_texture_rect_region(picture, store, store, Harvestable.LIT)
	if lit:
		var at: Vector2 = ROOMS[kind]["hearth"] + Vector2(0, -8)
		for ring in GLOW_RINGS:
			draw_circle(at, GLOW_REACH * (1.0 - float(ring) / GLOW_RINGS), GLOW)
```
<!-- /código -->

`main.gd` le pasa lo guardado de cada cosa en vez de la suma.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
## How much a building's store holds of each thing it keeps, for its heaps.
func _heap_of(building: House) -> Dictionary:
	var out := {}
	for keeps: StringName in building.row()["stores"]:
		out[keeps] = _bag.kept(keeps)
	return out
```
<!-- /código -->

Guarda roble en la carpintería: aparece su montón junto a la leña.
