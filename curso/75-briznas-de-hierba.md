# 75. Briznas de hierba

La llanada tiene flores en prados (lección 7), pero entre prado y prado la
hierba es un suelo liso. En esta lección crecen **briznas**: matas pequeñas de
hierba, solo decorativas, que se mecen con la misma brisa que las flores y se
apartan cuando alguien las pisa (lección 72).

## El arte

Son cuatro objetos de PixelLab de 32 píxeles (`create_1_direction_object`, con
un diente de león como imagen de estilo para que compartan paleta), animados
con `animate_object` («grass blades swaying gently in the breeze»), ocho
fotogramas más el de reposo, como las flores. Van en cuatro filas más al final
de `decor.png`, así que las diez filas de flores salen idénticas y la celda no
cambia:

```
python3 tools/pixellab.py objects art_src/pixellab/objects decor.png \
    ...las flores, como en la lección 7... \
    grass_blades_1@swaying grass_blades_2@swaying grass_blades_3@swaying grass_blades_4@swaying
```

## Dónde crecen

Las flores crecen en prados, con un campo de ruido. La hierba no: está en
todas partes. `World.adorn_at` pregunta primero por una flor (lo que antes era
toda la función, ahora `_flower_at`) y, si no hay, por una mata
(`_blades_at`): un dado por casilla contra el `blades` de la zona en
`ADORNS`, y las mismas negativas que las flores (ni en un accesorio, ni en la
orilla, ni en el camino, ni en tierra pelada, ni en una parcela del pueblo).
`blades_from` y `blades_kinds` dicen qué filas de `decor.png` son de hierba.

Como son filas del mismo dibujo, `Ground` las trata igual que a una flor: un
`Sprite2D` en `Flowers`, ordenado por su base, mecido por `_breeze` y apartado
por `brush`. La única diferencia es que las abejas no las visitan:
`World.flowers(picture)` dice si una fila es flor.

<!-- código: scripts/world.gd -->
**`scripts/world.gd`** (cambios)

```gdscript
## The small things that grow on the ground and are only there to be walked over:
## flowers on the plain, for now, and in time a few for every zone.
##
## They are not props. A prop is a node you can work and the streamer keeps fifty
## cells of them alive round you; these are a bare `Sprite2D` each, which `ground.gd`
## makes and frees for exactly the cells it draws, with no body and nothing to
## work. They are Y-sorted in `Entities/Flowers` with everyone else, so a flower
## below his feet stands in front of them, as a real one would.
##
## `ADORNS` is by zone: the first picture of `decor.png` it draws from (`from`),
## and how the pictures after it split into species (`kinds`, a count of pictures
## per species, in order). A picture is a row of the sheet, and its columns are
## `DECOR_FRAMES` frames of it swaying in the breeze, frame 0 at rest - PixelLab
## `animate_object`s of each flower, the same as the grass. The cell is
## `DECOR_CELL`, and every picture stands on its base `DECOR_BASE` pixels down it,
## as `pixellab.py objects` prints them. A zone that is not here has none.
##
## Flowers do not grow evenly, and a roll per cell spread them as if they did: a
## plain sprinkled the same everywhere reads as wallpaper. So how thick they grow
## is a smooth field over the world, the same value noise that lays the rich
## ground (`MEADOWS`, two octaves): where it is over `meadow` they grow at up to
## `thick` percent, thinning to nothing across `edge`, and everywhere else only
## `stray` percent - the odd flower in the open. Each meadow is one species, because
## a field of daisies is a field of daisies: see `_species`. And none grow on
## bare earth - the poor face of the zone's ground, where the grass has worn
## through - which is also where you would least expect one.
##
## Grass grows among them (`blades`, lesson 75): tufts that are only walked
## through like the flowers, sway in the same breeze and are parted by the same
## feet, but evenly over the zone and not in meadows - the pictures after the
## flowers' (`blades_from`, `blades_kinds`), and never visited by bees.
const DECOR := preload("res://assets/decor.png")


const ADORNS := {
	LLANADA: {"from": 0, "kinds": [4, 3, 3], "thick": 55, "stray": 1,
		"meadow": 0.58, "edge": 0.08, "blades": 10, "blades_from": 10, "blades_kinds": 4},
}
## The highest `blades` in `ADORNS`: the cheap roll that says no first.
const BLADES_MOST := 10


## The picture growing on a cell, as a row of `decor.png`, or -1 for none.
##
## Never where something else stands - a prop, or the sand of a bank, which is
## the one place in the plain no flower grows - and the same every time, like
## everything else here: a clump of daisies you noticed is still there tomorrow.
## A flower if one grows there, else perhaps a tuft of grass (`_blades_at`).
static func adorn_at(cell: Vector2i) -> int:
	var flower := _flower_at(cell)
	return flower if flower >= 0 else _blades_at(cell)


## Whether a picture of `decor.png` is a flower, and not grass: bees visit the
## one and not the other.
static func flowers(picture: int) -> bool:
	for adorn: Dictionary in ADORNS.values():
		if adorn.has("blades_from") and picture >= adorn["blades_from"] \
				and picture < adorn["blades_from"] + adorn["blades_kinds"]:
			return false
	return true


## A tuft of grass blades where no flower grows: `blades` percent of the cells
## of a zone that has them, scattered evenly - grass is everywhere, not in
## meadows - one of `blades_kinds` pictures from `blades_from`. The same places
## as flowers refuse them refuse it, and the village's plots.
static func _blades_at(cell: Vector2i) -> int:
	var dice := roll(cell, 39916801)
	if dice >= BLADES_MOST:
		return -1
	var zone := zone_at(cell)
	if not ADORNS.has(zone) or not ADORNS[zone].has("blades"):
		return -1
	var adorn: Dictionary = ADORNS[zone]
	if dice >= adorn["blades"] or (in_clearing(cell) and _on_plot(cell)):
		return -1
	if prop_at(cell) != Harvestable.GONE or _water_ring(cell) != 0 or on_road(cell):
		return -1
	if _on_earth(cell, ZONES[zone]["lush"]):
		return -1
	return int(adorn["blades_from"]) + roll(cell, 15485867) % int(adorn["blades_kinds"])


## The roll comes before the zone and the field, because it is the cheap question
## and it says no to nearly half the cells before anything is eased.
static func _flower_at(cell: Vector2i) -> int:
	var dice := roll(cell, 86028121)
	if dice >= _likeliest():
		return -1
	var zone := zone_at(cell)
	if not ADORNS.has(zone):
		return -1
	var adorn: Dictionary = ADORNS[zone]
	# The village is not a meadow: the odd flower, and none where a building is
	# to go.
	if in_clearing(cell):
		if dice >= adorn["stray"] or _on_plot(cell):
			return -1
	elif dice >= _chance(cell, adorn):
		return -1
	if prop_at(cell) != Harvestable.GONE or _water_ring(cell) != 0 or on_road(cell):
		return -1
	if _on_earth(cell, ZONES[zone]["lush"]):
		return -1
	var kinds: Array = adorn["kinds"]
	var species := _species(cell, kinds.size())
	if roll(cell, 50331653) < MIXED:
		species = roll(cell, 25165843) % kinds.size()
	var first := 0
	for i in species:
		first += kinds[i]
	return int(adorn["from"]) + first + roll(cell, 104729) % int(kinds[species])
```
<!-- /código -->

<!-- código: scripts/ground.gd -->
**`scripts/ground.gd`** (cambios)

```gdscript
## Brings the flowers in view into being and lets the ones out of view go.
func _show_flowers() -> void:
	if not flowers:
		return
	for cell: Vector2i in _blooms.keys():
		if not _shown.has_point(cell):
			_blooms[cell].queue_free()
			_blooms.erase(cell)
	for y in range(_shown.position.y, _shown.end.y):
		for x in range(_shown.position.x, _shown.end.x):
			var cell := Vector2i(x, y)
			if _blooms.has(cell) or _changed.has(cell) or _covered.has(cell):
				continue
			var frame: int = _adorns.get(cell, -2)
			if frame == -2:
				frame = World.adorn_at(cell)
				_adorns[cell] = frame
			if frame < 0:
				continue
			var bloom := Sprite2D.new()
			bloom.texture = World.DECOR
			bloom.hframes = World.DECOR_FRAMES
			bloom.vframes = int(World.DECOR.get_height() / World.DECOR_CELL.y)
			bloom.frame_coords = Vector2i(0, frame)
			# The node on its base, which is what it is sorted by: in the lower
			# half of the cell, and shoved about a little like the props, so a
			# meadow is not planted in rows.
			bloom.position = Grid.cell_to_world(cell) \
				+ (World.prop_offset(cell) * 0.5).round() + Vector2(0.0, 8.0)
			bloom.offset.y = World.DECOR_CELL.y * 0.5 - World.DECOR_BASE
			if World.flowers(frame) and World.roll(cell, 7727) < Bees.SHARE:
				var bees := Bees.new()
				bees.salt = World.roll(cell, 9091) / 100.0
				bees.count = 1 + World.roll(cell, 6133) % 2
				bloom.add_child(bees)
			flowers.add_child(bloom)
			_blooms[cell] = bloom
```
<!-- /código -->

## Pruébalo

Pulsa F5 y sal a la llanada: entre las flores hay matas de hierba sueltas, que
se mecen cuando pasa la ráfaga y se apartan cuando las cruzas. Ninguna abeja
se para en ellas.
