# 83. El almacén se ve

Al dejar cosas en un almacén, los materiales volaban al montón. La cosecha
(en la cantina) y el grano (en el granero) no volaban: el cavernícola tendía
las manos a un montón vacío. Pasaba porque sólo los materiales tienen dibujo en
`Handover.ICONS`.

- **La cosecha** vuela con los dibujos de cada cultivo (`Dish.CROP_ICONS`), lo
  mismo que cuando pagas al cocinero.
- **El grano** no tiene dibujo propio. `Handover.throw` acepta ahora un número
  de cultivo en vez de una textura, y entonces pinta su grano con
  `Crop.draw_seeds`, como el "+n" de `Gain`. `pay` con `icons` nulo hace eso
  con cada clave.

`_store` lanza las tres cosas una detrás de otra, cada tanda un poco después
que la anterior.

## El almacén en el panel del pueblo

En el panel del pueblo, cada necesidad decía "-2 (5)". El número entre
paréntesis, lo que hay guardado, parecía parte de lo que se come. Ahora lleva
delante el pictograma del almacén (`store`, recortado de `Bubble.SIGNS` en
`STORE`): "-2 ( [almacén] 5)".

<!-- código: scripts/handover.gd -->
**`scripts/handover.gd`** (cambios)

```gdscript
var texture: Texture2D
## Or, for seed, which has no picture of its own, the crop whose grain is
## drawn (`Crop.draw_seeds`, in `Gain.SEEDS` like a gain of it).
var grain := Crop.NONE


## Throws `texture` from one person's feet to another's, `delay` seconds from
## now; a crop number instead of a picture throws that crop's grain.
static func throw(parent: Node, picture: Variant, from: Vector2, to: Vector2,
		delay := 0.0) -> Handover:
	var item := Handover.new()
	if picture is Texture2D:
		item.texture = picture
	else:
		item.grain = picture
	item.position = from + HANDS
	item.visible = false
	parent.add_child(item)
	item._fly(from + HANDS, to + HANDS, delay)
	return item


## Everything a price is made of, thrown a piece at a time, and the last piece,
## so whoever is waiting knows when it has all arrived (null for nothing).
## `icons` is what each kind of the price is drawn as: the materials, unless it
## is a price in crops (`Dish.CROP_ICONS`), or null for grain: the costs' keys
## are then crops, thrown as their seed.
static func pay(parent: Node, costs: Dictionary, from: Vector2, to: Vector2,
		delay := REACH, icons: Variant = ICONS) -> Handover:
	var last: Handover = null
	for resource: Variant in costs:
		for i in mini(costs[resource], MOST):
			last = throw(parent, resource if icons == null else icons[resource], from, to, delay)
			delay += STAGGER
	return last


func _draw() -> void:
	if texture:
		draw_texture(texture, (-texture.get_size() * 0.5).round())
	else:
		Crop.draw_seeds(self, grain, Rect2((-Gain.SEEDS * 0.5).round(), Gain.SEEDS))
```
<!-- /código -->

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
## What you carry of what this room keeps, onto its heap - all of it at once,
## seed and herbs together in the granary. Handed over like anything else:
## hands out to the heap, and what goes on it flies there. Seed has no picture
## of its own, so only the hands.
func _store(keeps: Array) -> void:
	var heap := _room.store_spot()
	_player.face(heap - _player.position)
	if not _player.act(Player.GIVE):
		return
	# What flies to the heap is what goes on it: the materials as their
	# pictures, the field's crops as theirs and seed as its grain - those two
	# flew nothing, and the hands went out to an empty heap.
	var flying := {}
	var delay := Handover.REACH
	for material: StringName in keeps:
		if Handover.ICONS.has(material):
			flying[material] = _bag.carried[material]
	if not flying.is_empty():
		Handover.pay(_entities, flying, _player.position, heap - Handover.HANDS)
		delay += Handover.STAGGER * flying.size()
	if Bag.HARVEST in keeps:
		Handover.pay(_entities, _bag.harvest, _player.position, heap - Handover.HANDS,
			delay, Dish.CROP_ICONS)
		delay += Handover.STAGGER * _bag.harvest.size()
	if Bag.SEEDS in keeps:
		Handover.pay(_entities, _bag.seeds, _player.position, heap - Handover.HANDS,
			delay, null)
	await _player.action_hit
	_sound.play(&"recoger")
	for material: StringName in keeps:
		_bag.put_away(material)
		if material == Bag.SEEDS:
			_show_seeds()
		elif material == Bag.HARVEST:
			_refresh_craft()
		else:
			_show_stock(material)
```
<!-- /código -->

<!-- código: scripts/village_panel.gd -->
**`scripts/village_panel.gd`** (cambios)

```gdscript
const ICON := Vector2(14, 12)
## The `store` pictogram, cut out of `Bubble.SIGNS`.
static var STORE := _glyph(&"store")


## `upkeep` is store -> eaten a day, `stores` store -> what is in it (every
## material, and `Bag.HARVEST` for the field's pots and grain together),
## `mood` a `Village` mood, `short` what tomorrow's dawn will lack.
func show_village(upkeep: Dictionary, stores: Dictionary, mood: int,
		short: Dictionary) -> void:
	var shown := [upkeep, stores, mood, short]
	if shown == _shown:
		return
	_shown = shown.duplicate(true)
	visible = not upkeep.is_empty()
	_mood.text = MOODS[mood]
	_mood.add_theme_color_override("font_color", TONES[mood])
	_warning.visible = not short.is_empty()
	_clear(_needs)
	for takes: StringName in ORDER:
		if not upkeep.has(takes):
			continue
		var have: int = stores.get(takes, 0)
		var tone := SHORT if short.has(takes) else Color.WHITE
		var need := _count(takes, "-%d (" % upkeep[takes], tone)
		# What is put by is the stores', and says so with their pictogram: a
		# bare number in brackets read as part of what is eaten.
		var store := TextureRect.new()
		store.texture = STORE
		store.custom_minimum_size = ICON
		store.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		store.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		store.mouse_filter = Control.MOUSE_FILTER_IGNORE
		need.add_child(store)
		var kept := Label.new()
		kept.text = "%d)" % have
		kept.add_theme_color_override("font_color", tone)
		need.add_child(kept)
		_needs.add_child(need)
	_clear(_stores)
	for keeps: StringName in stores:
		if stores[keeps] > 0:
			_stores.add_child(_count(keeps, str(stores[keeps]), Color.WHITE))
	if _stores.get_child_count() == 0:
		var none := Label.new()
		none.text = "Almacenes vacíos"
		_stores.add_child(none)


func _clear(box: Container) -> void:
	...


static func _glyph(name: StringName) -> AtlasTexture:
	var cut := AtlasTexture.new()
	cut.atlas = Bubble.SIGNS
	cut.region = Rect2(Vector2(Bubble.GLYPHS.find(name) * Bubble.GLYPH.x, 0.0), Bubble.GLYPH)
	return cut
```
<!-- /código -->
