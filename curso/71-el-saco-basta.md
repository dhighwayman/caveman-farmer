# 71. El saco basta

Desde la lección 69 todo lo que llevas está en los huecos de la mochila, en el
inventario, con su dibujo y su cantidad. La esquina de arriba a la izquierda
seguía contando lo mismo en columnas: una segunda copia del inventario que
leer mientras andas.

En esta lección la esquina desaparece entera. De lo que hacía se quedan dos
cosas, en mejor sitio:

- **Lo que recoges se dice donde lo recoges**: «+3» y el dibujo de lo que era
  suben del árbol, la roca, el agua o el surco y se desvanecen. Si un golpe da
  dos cosas (hierba y grano, cosecha y semilla), salen una encima de otra.
- **Cuando la mochila es el problema, tiembla el botón de Inventario** y se
  pone rojo: si está llena, si te falta algo para pagar, si se escapa el pez o
  falla la lanza, si no tienes grano que sembrar. Es el sitio adonde irías a
  ver por qué. Si faltan materiales concretos, una línea encima del botón dice
  cuántos.

El saco que lleva a la espalda sigue llenándose como antes: eso no era de la
esquina.

## Lo que sube

`Gain` es un `Node2D` que se dibuja solo, como `Handover`: no cambia nada (la
mochila ya está al día cuando aparece), sube `RISE` píxeles en `UP_FOR`
segundos, se desvanece en la segunda mitad y se libera. El grano no tiene
dibujo propio, así que se pinta con `Crop.draw_seeds`, como en la casilla 7.

Sale encima de lo que lo dio. Pero si eso estaba bajo sus pies, como una
cosecha o un arbusto en el que está metido, sale de su propia cabeza y él lo
tapa. Para eso está `_gained_at`: en ese caso lo sube por encima de él
(`OVERHEAD`).

<!-- código: scripts/gain.gd -->
**`scripts/gain.gd`**

```gdscript
class_name Gain
extends Node2D

## What you just picked up, said where you picked it up: "+3" and its picture,
## rising off the tree, the rock, the water or the furrow and fading.
##
## The corner used to count the bag, and its numbers going up were the news
## that a blow had paid. Once the inventory held everything carried, the
## corner was a second copy of it to read while walking; this is the one part
## of it worth keeping, and it is better here: the number is next to what gave
## it, not across the screen. Like `Handover`, it changes nothing - the bag is
## already settled - and frees itself.

## How far it rises, how long it is up, and when in that it starts to fade.
const RISE := 20.0
const UP_FOR := 1.1
const FADE_FROM := 0.55
## From the cell's middle, where it starts: above the thing, not on it.
const ABOVE := Vector2(0.0, -26.0)
## From his feet, for what came from under them: clear of his head.
const OVERHEAD := Vector2(0.0, -36.0)
## How far up each next gain of the same blow starts (a herb and its seed),
## so the two read as two lines rather than one smudge.
const LINE := 24.0
## The words: the interface's pixel font, pale with a dark rim so it reads on
## grass, sand and snow alike.
const INK := Color(1.0, 0.95, 0.80)
const RIM := Color(0.16, 0.11, 0.07)
const GAP := 2.0
## The box grain is drawn in, the size of the materials' pictures.
const SEEDS := Vector2(24.0, 24.0)

var amount := 0
## What it is a picture of: a texture, or, for grain (which has no picture of
## its own), the crop whose seeds `Crop.draw_seeds` draws.
var picture: Texture2D = null
var crop := Crop.NONE


## `amount` of `picture` (or of `crop`'s grain) gained at `at`; `line` lifts
## the second and later gains of one blow above the first. Nothing for nought.
static func pop(parent: Node, at: Vector2, how_many: int, icon: Texture2D,
		grain := Crop.NONE, line := 0) -> void:
	if how_many <= 0:
		return
	var gain := Gain.new()
	gain.amount = how_many
	gain.picture = icon
	gain.crop = grain
	gain.position = (at + ABOVE + Vector2(0.0, -LINE * line)).round()
	parent.add_child(gain)


func _ready() -> void:
	# Over everything, like a balloon or a piece in flight.
	z_as_relative = false
	z_index = 90
	var start := position
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		position = (start + Vector2(0.0, -RISE * t)).round()
		modulate.a = 1.0 - clampf((t - FADE_FROM) / (1.0 - FADE_FROM), 0.0, 1.0),
		0.0, 1.0, UP_FOR).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(queue_free)


func _draw() -> void:
	var text := "+%d" % amount
	var font := Speech.FONT
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1,
		Speech.FONT_SIZE).x
	var box := picture.get_size() if picture else SEEDS
	var left := -roundf((width + GAP + box.x) * 0.5)
	var base := roundf(font.get_ascent(Speech.FONT_SIZE) * 0.5)
	var spot := Vector2(left, base)
	draw_string_outline(font, spot, text, HORIZONTAL_ALIGNMENT_LEFT, -1,
		Speech.FONT_SIZE, 2, RIM)
	draw_string(font, spot, text, HORIZONTAL_ALIGNMENT_LEFT, -1, Speech.FONT_SIZE, INK)
	var corner := Vector2(left + width + GAP, -roundf(box.y * 0.5))
	if picture:
		draw_texture(picture, corner)
	elif crop != Crop.NONE:
		Crop.draw_seeds(self, crop, Rect2(corner, box))
```
<!-- /código -->

## Dónde sale

Cada vez que algo entra en la mochila, `main.gd` mira cuánto había antes y
cuánto hay después, y saca la diferencia: lo que no cabía se queda en el suelo
y no se cuenta. Para saber dónde, la señal `gathered` de cada planta, árbol o
roca se conecta con la posición de su casilla (`bind`), y la pesca, la caza y
la cosecha pasan la suya: el agua donde estaba el banco, el animal, el surco.

La esquina ya no existe, así que `_show_stock` solo viste el saco de la
espalda, y `Bag.known`, que decía qué columnas enseñar, se va de la mochila.

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
## Listens to a prop the streamer has brought in.
func _wire_prop(prop: Harvestable, cell: Vector2i) -> void:
	prop.gathered.connect(_on_gathered.bind(Grid.cell_to_world(cell)))
	prop.found.connect(_on_found.bind(prop))
	# Both of these write down what the world can no longer tell you: what this
	# cell has turned into, and that it is empty now.
	prop.became.connect(func(next: int) -> void:
		# What it was, read before it is overwritten: by the time `became` arrives
		# the prop has already changed, so asking the prop would compare the new
		# kind with itself and the walls would never come down.
		var was := _prop_kind(cell)
		_worked[cell] = next
		var wait: float = Harvestable.KINDS[next]["after"]
		if wait > 0.0:
			_regrows[cell] = _clock.now() + wait
		# A tree that has just become a log is a wall that has to come down. The
		# walls are otherwise only rebuilt when you cross a chunk, which would
		# leave you shoving at the ghost of something you had already felled.
		if Harvestable.blocks(was) != Harvestable.blocks(next):
			_streamer.retrunk(cell))
	prop.emptied.connect(func() -> void:
		_worked[cell] = Harvestable.GONE
		_streamer.forget(cell))


## Pulls a ripe plant up. It hands back several grains of itself, which is where
## every seed after the first comes from, and it leaves the cell in `_tilled` -
## a field you broke once stays broken, so the next seed goes straight in.
func _harvest(cell: Vector2i, crop: Crop) -> void:
	# No refusal for a bag full of its grain: what does not fit is left in the
	# field (`Bag.give_seed`), and the crop is worth picking all the same.
	if not _has_energy(HARVEST_ENERGY) or not _player.act(Player.PICK):
		return
	_spend(HARVEST_ENERGY)

	await _player.action_hit

	# Looked up again rather than trusted, like the props: an await is long enough
	# for the world to have moved on.
	var still: Crop = _crops.get(cell)
	if not still:
		return
	_crops.erase(cell)
	_sound.play(&"recoger")
	# The crop itself and its seed, as much of each: the seed to sow again, the
	# crop for the cook - who sets off to find you after the first one.
	var at := _gained_at(Grid.cell_to_world(cell))
	_give_seed(still.kind, still.harvest(), at)
	var had: int = _bag.harvest.get(still.kind, 0)
	_bag.give_harvest(still.kind, still.harvest())
	Gain.pop(_entities, at, _bag.harvest.get(still.kind, 0) - had,
		Dish.CROP_ICONS[still.kind], Crop.NONE, 1)
	_send_for_neighbours(&"cosecha")
	_refresh_craft()
	still.queue_free()


## Where a gain is said: over what gave it, unless that was under his feet - a
## crop, a bush he stands in - where it rose out of his own head and he hid
## it. Then over his head.
func _gained_at(at: Vector2) -> Vector2:
	if Grid.world_to_cell(at) == _player_cell():
		return _player.position + Gain.OVERHEAD
	return at


## Grain into the bag, from a harvest or a bush at `at`, said there (`line`
## up if something else of the same blow is said there too).
func _give_seed(kind: int, amount: int, at: Vector2, line := 0) -> void:
	var had := _bag.seeds_of(kind)
	_bag.give_seed(kind, amount)
	Gain.pop(_entities, at, _bag.seeds_of(kind) - had, null, kind, line)
	_show_seeds()


## The last slot of the quick bar, whatever it holds.
func _show_seeds() -> void:
	var picture: Texture2D = null
	if _bag.item == Bag.DISH and _bag.eating >= 0:
		picture = Dish.ICONS[_bag.eating]
	elif _bag.item == Bag.WORK:
		picture = Work.icon(_bag.placing)
	_hud.show_item(_bag.sowing if _bag.item == Bag.GRAIN else Crop.NONE, picture,
		_bag.items(), _bag.held == _bag.item)


## Casts a line, if there is anything down there to cast at. Bare water is refused
## before a thing is spent, the same way a stripped bush is free to poke at: the
## ripples already said where the fish are, so this is a mistake the game can
## simply decline. It still flashes, or a refusal and a dead key would look
## identical.
##
## Unlike everything else that costs energy, a cast that *is* allowed can still
## come back with nothing - and that miss has to say something too, for the same
## reason. It says it later than it used to: the cast now runs into the wait for a
## bite, so the answer arrives when the rod twitches rather than the instant the
## line hits the water.
func _cast(cell: Vector2i) -> void:
	var shoal := _shoal_by(cell)
	if shoal == NO_SHOAL:
		_hud.deny_catch()
		return
	# Towards the fish before anything else: a cast thrown over your shoulder at
	# water behind you is a cast nobody would make.
	_player.face(Vector2(shoal - cell))
	_player.fish_at(Grid.cell_to_world(shoal))
	if _full(&"fish"):
		return
	if not _has_energy(CAST_ENERGY) \
			or not _player.act(Toolkit.KINDS[Toolkit.ROD]["acts"]):
		return
	_spend(CAST_ENERGY)
	_wear(Toolkit.ROD)
	_sound.play(&"lanzar")
	# One of the shoal's fish comes over to the float once it is down.
	_shoals.lure(Grid.cell_to_world(shoal))

	await _player.action_hit

	var splash := Puff.of(Puff.SPLASH)
	splash.position = Grid.cell_to_world(shoal) + Vector2(0.0, Puff.BASE * 0.5)
	_entities.add_child(splash)
	if randi() % 100 < CATCH_CHANCE:
		_sound.play(&"pica")
		_player.reel(true)
		_on_gathered(&"fish", Toolkit.MASTER_CATCH if _bag.masters.has(Toolkit.ROD) else 1,
			Grid.cell_to_world(shoal))
		# Those fish are caught or scared off: the shoal moves along the water.
		_move_shoal(shoal)
		_streamer.reshoal(_live())
		_reach_key = []
	else:
		_player.reel(false)
		_shoals.scare()
		_hud.deny_catch()


## Throws the spear at an animal: he turns to it, draws back and hurls, and the
## spear flies to where it was (`Handover`, the same arc a gift takes). It wears
## with every throw, landed or not. A hit leaves the animal lying where it fell
## (`_carcasses`), for you to go and pick up (`_pick_meat`), and a miss only
## flashes the meat counter: the animal was already watching you, and runs or
## sits as it would have anyway.
func _hunt(prey: Critter) -> void:
	if not _has_energy(THROW_ENERGY):
		return
	_player.face(prey.position - _player.position)
	if not _player.act(Toolkit.KINDS[Toolkit.SPEAR]["acts"]):
		return
	_spend(THROW_ENERGY)
	_wear(Toolkit.SPEAR)
	var chance := HIT_RUNNING if prey.running() else HIT_SITTING
	if _bag.masters.has(Toolkit.SPEAR):
		chance += Toolkit.MASTER_AIM
	await _player.action_hit
	if not is_instance_valid(prey):
		return
	var spear := Handover.throw(_entities, Toolkit.icon_of(Toolkit.SPEAR, _bag.masters.has(Toolkit.SPEAR)),
		_player.position, prey.position)
	await spear.landed
	if not is_instance_valid(prey):
		return
	if randi() % 100 < chance:
		_sound.play(&"golpe")
		prey.hunted(_player.position)
		_carcasses.append(prey)
	else:
		_hud.deny_catch()


## Picks up what you hunted: he bends for it, it goes, and its meat flies up into
## his hands - asked of the bag first, like everything else you gather, so a full
## bag of meat leaves it lying there for when you have room.
func _pick_meat(body: Critter) -> void:
	_player.face(body.position - _player.position)
	if _full(&"meat") or not _player.act(Player.PICK):
		return
	await _player.action_hit
	if not is_instance_valid(body) or not body.dead:
		return
	_carcasses.erase(body)
	body.taken()
	_sound.play(&"recoger")
	Handover.throw(_entities, Handover.ICONS[&"meat"], body.position, _player.position)
	_on_gathered(&"meat", Critter.KINDS[body.kind]["meat"], body.position)


## A material in the bag changed: the sack on his back shows it. How much is
## the inventory's to say.
func _show_stock(_resource: StringName) -> void:
	_player.carrying = _bag.carried


## Whether the bag has no room for any more of this, and if so, says so: he
## strains under it, sweat flies, the inventory's button shakes, and he says so over
## his head, because the strain only says that something is too much.
func _full(resource: StringName) -> bool:
	if not _bag.full(resource):
		return false
	_bag_is_full(resource)
	return true


func _refresh_craft() -> void:
	var missions := _missions()
	_craft.show_state(_bag.tools, _bag.held, _energy, MAX_ENERGY, _day,
		_bag.sowing if _bag.held == Bag.GRAIN else Crop.NONE, missions, _bag.row(),
		_bag.places, _bag.placing if _bag.held == Bag.WORK else -1,
		_bag.eating if _bag.held == Bag.DISH else -1, _in_stores(), not _homes().is_empty())
	# What was cooked, made or taken down may be what the last slot shows.
	_show_seeds()


## A find worked off something growing - a yew, a resin pine, flax, obsidian:
## into the bag, as much as fits, its picture flying up to his hands, and the
## errand that wants it told.
func _on_found(find: int, amount: int, prop: Harvestable) -> void:
	var given := _bag.give_find(find, amount)
	if given <= 0:
		return
	if is_instance_valid(prop):
		Handover.throw(_entities, Errand.icon(find), prop.position, _player.position)
		Gain.pop(_entities, _gained_at(prop.position), given, Errand.icon(find))
	_refresh_craft()


## Into the bag, as much as fits: what does not is left where it fell. The
## refusal is asked before any work starts (`_full`), so this only clips the last
## armful - three logs off a tree with two places left in the bag. What did go in
## is said where it came from (`at`): "+3" and a log rising off the tree.
func _on_gathered(resource: StringName, amount: int, at: Vector2) -> void:
	var had: int = _bag.carried[resource]
	_bag.add(resource, amount)
	_show_stock(resource)
	at = _gained_at(at)
	Gain.pop(_entities, at, _bag.carried[resource] - had, Handover.ICONS[resource])
	# Half the bushes are carrying a seed as well as their herbs, and which seed
	# is a roll rather than a rule: the four crops arrive in the order the field
	# happens to hand them to you.
	if resource == &"herb" and randi() % 100 < SEED_CHANCE:
		_give_seed(randi() % Crop.KINDS.size(), 1, at, 1)
```
<!-- /código -->

<!-- código: scripts/bag.gd -->
**`scripts/bag.gd`**

```gdscript
class_name Bag
extends RefCounted

## What you have: what is on your back, what is in the stores, the tools you have
## made, the seeds you carry, what you harvested and what you have to eat.
##
## Only the arithmetic. `main.gd` owns one and is the only thing that calls it -
## it is still the one place that spends materials, it just does the sums here -
## and it says on screen what changed, because the HUD is its to talk to. Every
## dictionary holds only what exists: an exhausted entry is erased, so `has()` is
## the question.

## The bag is places (`row`): everything he carries - materials, seed, crops,
## dishes, works, finds - is a stack of at most `STACK` of one thing in a place,
## and he starts with `ROW` of them, a small bag: 8, then 16 and 24 with
## Bruk's sacks. Out of places, reaching for more is a man
## bent double wiping his brow (`Player.STRAIN`). The stores are where the rest
## goes: what is in them counts as yours wherever you are (`stock`), and in the
## village the inventory puts everything away at once, so a full bag is a walk
## home, not a ceiling. One rule for everything, where there used to be ten of
## each material, parts of the bag shared, a row for the rest and a limit per
## seed: the one question is whether there is a place left.
const ROW := 8
const STACK := 20

## The sacks Bruk sews (`Folk.KINDS`' `sacks`), one after the other: how many
## places the new one has, and its price in flax and herbs - his own field's -
## so buying one is a bag of his stuff swapped for a bigger bag. A row on his
## bench past everything else (`SACK_ROW` + its number).
const SACKS := [
	{"name": "Saco de lino", "places": 16, "costs": {&"flax": 5, &"herb": 5},
		"does": "El doble de huecos en la mochila: dieciséis.",
		"icon": preload("res://assets/ui/icon_sack_15.png")},
	{"name": "Saco grande", "places": 24, "costs": {&"flax": 8, &"herb": 7},
		"does": "Veinticuatro huecos en la mochila.",
		"icon": preload("res://assets/ui/icon_sack_20.png")},
]
const SACK_ROW := 300

## What to call each resource when a recipe is read out.
const NAMES := {&"wood": "madera", &"stone": "piedra", &"herb": "hierba",
	&"fish": "pescado", &"meat": "carne", &"oak": "roble", &"obsidian": "obsidiana",
	&"resin": "resina", &"flax": "lino", &"yew": "tejo"}


## What a building's store keeps when it keeps seed rather than a material
## (`House.KINDS`' `stores`): every crop's grain at once, in `seed_store`.
const SEEDS := &"seeds"
## And when it keeps what the field gives besides its seed - the cantina's pots:
## every crop at once, in `harvest_store`.
const HARVEST := &"harvest"

## Material -> how many on your back. Always all of them, even at nought,
## because the HUD shows all of them.
var carried := {&"wood": 0, &"oak": 0, &"yew": 0, &"stone": 0, &"obsidian": 0,
	&"resin": 0, &"herb": 0, &"flax": 0, &"fish": 0, &"meat": 0}
## Material -> how many put away in a store: the carpentry's log stack, the
## stoneyard's blocks, the fish on the racks and the meat in the smokehouse.
var stored := {}
## Toolkit kind -> uses left, and what is in your hands: a tool, nothing
## (`Toolkit.NONE`, `0` in the quick bar), or a handful of grain (`GRAIN`).
var tools := {}
var held := Toolkit.NONE
## Seed in the hand, of whichever crop `sowing` says: the one thing held that is
## not a tool. Below `Toolkit.NONE` so it can never be a tool's number.
const GRAIN := -2
## Crop kind -> grains of it in the bag, stacked in places like anything else,
## and which crop the hoe is set to put in the ground. The grain *is*
## the seed: sowing spends one and harvesting hands several back. What does not
## fit goes in the granary's jars, `seed_store`, which sowing takes from too.
var seeds := {}
var seed_store := {}
var sowing := Crop.NONE
## Crop kind -> how much of it harvested, the crop itself rather than its seed:
## what the cook makes dishes of. In the bag as far as it has room
## (`row_room`); put away, it goes in the cantina's pots, `harvest_store`,
## which cooking takes from too.
var harvest := {}
var harvest_store := {}
## Dish kind -> how many cooked and not yet eaten.
var dishes := {}
## Errand kind -> how many found and carried, and how many handed over: what the
## villagers keep of what you brought them, for what they will make of it.
var finds := {}
var finds_given := {}
## Work kind -> how many made and not yet set down (`Work.KINDS`), and which one
## is in your hands when `held` is `WORK`.
var works := {}
var placing := Work.FENCE
## A work in your hands, to set down: below `GRAIN`, so never a tool's number.
const WORK := -3
## What a place holds (`row`), in the order the bag shows them. Out of
## places, nothing more is taken: a harvest leaves the rest in the field, and
## the cook or Ruma will not make you something you have no room for.
const ROW_CROP := 0
const ROW_DISH := 1
const ROW_WORK := 2
const ROW_MATERIAL := 3
const ROW_SEED := 4
const ROW_FIND := 5
const ROW_ORDER := [ROW_MATERIAL, ROW_SEED, ROW_CROP, ROW_DISH, ROW_WORK, ROW_FIND]
## A dish in your hands, to eat: `eating` says which.
const DISH := -4
var eating := -1
## What the quick bar's last slot (`ToolSlot.SEED_KEY`) puts in your hands:
## `GRAIN`, `DISH` or `WORK`, whichever the inventory last gave you. One slot
## for everything you carry to use up, as one is for the seed of every crop.
var item := GRAIN
## Tool kind -> true for the masters' tools you have (`Toolkit.MASTERS`): the
## same slot as the plain one, and it never wears out.
var masters := {}
## How many of Bruk's `SACKS` you have bought, and so how many places the bag
## has: every limit of the bag asks this, never `ROW`.
var sacks := 0
var places: int:
	get:
		return ROW if sacks == 0 else SACKS[sacks - 1]["places"]


## Everything you have of each material, the bag and the stores together: what
## every price is checked against and paid out of.
func stock() -> Dictionary:
	var out := {}
	for resource: StringName in carried:
		out[resource] = carried[resource] + stored.get(resource, 0)
	return out


func can_pay(costs: Dictionary) -> bool:
	return enough(stock(), costs)


func shortfall(costs: Dictionary) -> Dictionary:
	return missing(stock(), costs)


## Pays out of the bag first and the stores after: what is on your back is what
## you would hand over, and the store makes up the rest. Check `can_pay` first.
func take(costs: Dictionary) -> void:
	for resource: StringName in costs:
		var from_bag := mini(costs[resource], carried[resource])
		carried[resource] -= from_bag
		var rest: int = costs[resource] - from_bag
		if rest > 0:
			stored[resource] -= rest
			if stored[resource] <= 0:
				stored.erase(resource)


## Whether there is no room on your back for any more of this. Nothing (`&""`)
## always fits.
func full(resource: StringName) -> bool:
	return resource != &"" and room(resource) <= 0


## How many more of a material fit on your back.
func room(resource: StringName) -> int:
	return row_room(ROW_MATERIAL, resource)


## Into the bag, as much as fits: what does not is left where it fell.
func add(resource: StringName, amount: int) -> void:
	carried[resource] += clampi(amount, 0, room(resource))


## Takes up to `most` of a material, out of the bag first and then the store,
## and says how many came. What a building is handed: the store is yours
## wherever you are (`stock`), so a log stack in the carpentry builds the house
## as well as anything on your back does.
func take_out(resource: StringName, most: int) -> int:
	var from_bag := mini(most, carried[resource])
	carried[resource] -= from_bag
	var from_store := mini(most - from_bag, stored.get(resource, 0))
	if from_store > 0:
		stored[resource] -= from_store
		if stored[resource] <= 0:
			stored.erase(resource)
	return from_bag + from_store


## What the stores alone hold of `keeps`, for the village's upkeep, which
## never comes out of your bag: for `HARVEST`, the cantina's pots and the
## granary's grain together, because either is something from the field.
func in_stores(keeps: StringName) -> int:
	if keeps == HARVEST:
		return kept(HARVEST) + kept(SEEDS)
	return stored.get(keeps, 0)


## Takes up to `most` of `keeps` out of the stores alone, the pots before the
## grain, and says how many came.
func take_stored(keeps: StringName, most: int) -> int:
	if keeps != HARVEST:
		var got := mini(most, stored.get(keeps, 0))
		if got > 0:
			stored[keeps] -= got
			if stored[keeps] <= 0:
				stored.erase(keeps)
		return got
	var taken := 0
	for store: Dictionary in [harvest_store, seed_store]:
		for kind: int in store.keys():
			var got := mini(most - taken, store[kind])
			store[kind] -= got
			taken += got
			if store[kind] <= 0:
				store.erase(kind)
			if taken >= most:
				return taken
	return taken


## What a villager brings home, onto their store's heap: no limit there.
func store(resource: StringName, amount: int) -> void:
	stored[resource] = stored.get(resource, 0) + amount


## Whether there is anything in the bag a store of `keeps` would take.
func has_for(keeps: StringName) -> bool:
	if keeps == SEEDS:
		return not seeds.is_empty()
	if keeps == HARVEST:
		return not harvest.is_empty()
	return carried.get(keeps, 0) > 0


## How much a store of `keeps` holds: a material's heap, or every grain or
## crop put away, all kinds together.
func kept(keeps: StringName) -> int:
	if keeps == SEEDS:
		return seed_store.values().reduce(func(sum: int, n: int) -> int: return sum + n, 0)
	if keeps == HARVEST:
		return harvest_store.values().reduce(func(sum: int, n: int) -> int: return sum + n, 0)
	return stored.get(keeps, 0)


## Empties what the bag holds of `keeps` into its store - a material, or every
## grain for the granary - and says how much went.
func put_away(keeps: StringName) -> int:
	if keeps == SEEDS:
		var grains := 0
		for kind: int in seeds:
			seed_store[kind] = seed_store.get(kind, 0) + seeds[kind]
			grains += seeds[kind]
		seeds.clear()
		return grains
	if keeps == HARVEST:
		var gathered := 0
		for kind: int in harvest:
			harvest_store[kind] = harvest_store.get(kind, 0) + harvest[kind]
			gathered += harvest[kind]
		harvest.clear()
		return gathered
	var amount: int = carried[keeps]
	carried[keeps] = 0
	if amount > 0:
		stored[keeps] = stored.get(keeps, 0) + amount
	return amount


## The tool in your hands, if it is the one this job wants and has anything left
## in it. Anything else - empty hands, the wrong tool, a broken one - is
## `Toolkit.NONE`, so the caller has one thing to test.
func helping(prop_kind: int) -> int:
	if tools.get(held, 0) <= 0:
		return Toolkit.NONE
	# A yew is felled like any tree and obsidian broken like any rock: the
	# row's `like` is what the tool knows it as.
	var like: int = Harvestable.KINDS.get(prop_kind, {}).get("like", prop_kind)
	return held if Toolkit.KINDS[held]["helps"] == like else Toolkit.NONE


## Every find there is to pay with: what the villagers kept of your errands
## and what you carry.
func all_finds() -> Dictionary:
	var out := finds_given.duplicate()
	for find: int in finds:
		out[find] = out.get(find, 0) + finds[find]
	return out


## Puts finds in the bag, as many as fit, and says how many went in.
func give_find(find: int, amount: int) -> int:
	var room := mini(amount, row_room(ROW_FIND, find))
	if room > 0:
		finds[find] = finds.get(find, 0) + room
	return maxi(room, 0)


## A new one, or one as good as new: making one you already carry renews it,
## because two axes of different wear in the same hands is not a choice worth
## having. Straight into empty hands.
func make(kind: int) -> void:
	tools[kind] = Toolkit.KINDS[kind]["uses"]
	if held == Toolkit.NONE:
		held = kind


## A master's tool, paid for: it takes the plain one's slot for good, and its
## finds are what the villagers kept of your errands, used up, and then what
## you carry of them.
func make_master(kind: int) -> void:
	var finds_cost: Dictionary = Toolkit.MASTERS[kind]["finds"]
	for find: int in finds_cost:
		var owed: int = finds_cost[find]
		for pile: Dictionary in [finds_given, finds]:
			var spent := mini(owed, pile.get(find, 0))
			owed -= spent
			pile[find] = pile.get(find, 0) - spent
			if pile[find] <= 0:
				pile.erase(find)
	masters[kind] = true
	make(kind)


## Uses a tool up by one job, and drops it when there is nothing left of it.
## A master's never wears.
func wear(kind: int) -> void:
	if masters.has(kind):
		return
	tools[kind] -= 1
	if tools[kind] <= 0:
		tools.erase(kind)
		if held == kind:
			held = Toolkit.NONE


## Every grain you have of a crop, in the bag and the granary together: what
## sowing can spend.
func seeds_of(kind: int) -> int:
	return seeds.get(kind, 0) + seed_store.get(kind, 0)


## Crop -> every grain of it you have, only the crops you have any of.
func all_seeds() -> Dictionary:
	var out := {}
	for kind in Crop.KINDS:
		if seeds_of(kind) > 0:
			out[kind] = seeds_of(kind)
	return out


## Takes one grain, out of the bag first and the granary after, and forgets the
## crop entirely when that was the last one.
func take_seed(kind: int) -> void:
	var from := seeds if seeds.has(kind) else seed_store
	from[kind] -= 1
	if from[kind] <= 0:
		from.erase(kind)
	if seeds_of(kind) <= 0:
		sowing = first_seed()
	# The last grain of everything sown: the hand is empty.
	if sowing == Crop.NONE and held == GRAIN:
		held = Toolkit.NONE


## Into the bag, as much as fits; the rest is lost, and nothing is refused for
## it - a bush or a harvest is worth having for its herbs or its crop anyway.
## The first seed you ever see is the one the hoe is set to, so that finding
## one and sowing it is two actions rather than three.
func give_seed(kind: int, amount: int) -> void:
	var room := row_room(ROW_SEED, kind)
	if room > 0:
		seeds[kind] = seeds.get(kind, 0) + mini(amount, room)
	if sowing == Crop.NONE:
		sowing = kind


## Whichever crop you still have grain of, in table order, or `Crop.NONE`.
func first_seed() -> int:
	for kind in Crop.KINDS:
		if seeds_of(kind) > 0:
			return kind
	return Crop.NONE


## Into the bag, as much of a harvest as it has room for; the rest is left in
## the field.
func give_harvest(kind: int, amount: int) -> void:
	var fits := mini(amount, row_room(ROW_CROP, kind))
	if fits > 0:
		harvest[kind] = harvest.get(kind, 0) + fits


## What the bag holds, what by what: everything carried but the tools, which
## are in your hands or on your belt (the quick bar), not in a place.
func _row_of(what: int) -> Dictionary:
	match what:
		ROW_MATERIAL:
			return carried
		ROW_SEED:
			return seeds
		ROW_DISH:
			return dishes
		ROW_WORK:
			return works
		ROW_FIND:
			return finds
	return harvest


## The bag as it stands, a place each: `[what, kind, how many]`, at most
## `STACK` in a place - `ROW_ORDER`, each kind in table order (the materials
## in `carried`'s) and its full stacks first.
func row() -> Array:
	var out := []
	for what: int in ROW_ORDER:
		var have := _row_of(what)
		var kinds := have.keys()
		if what != ROW_MATERIAL:
			kinds.sort()
		for kind: Variant in kinds:
			var left: int = have[kind]
			while left > 0:
				out.append([what, kind, mini(left, STACK)])
				left -= STACK
	return out


## How many more of something fit in the bag: what its last stack still takes,
## and a stack's worth for every empty place.
func row_room(what: int, kind: Variant) -> int:
	var have: int = _row_of(what).get(kind, 0)
	return (STACK - have % STACK) % STACK + maxi(0, places - row().size()) * STACK


## Every crop you have, the bag and the cantina's pots together: what the cook
## checks a dish against.
func all_harvest() -> Dictionary:
	var out := {}
	for kind in Crop.KINDS:
		var have: int = harvest.get(kind, 0) + harvest_store.get(kind, 0)
		if have > 0:
			out[kind] = have
	return out


## Pays a dish's price in crops, out of the bag first and the pots after.
## Check `enough(all_harvest(), costs)` first.
func take_harvest(costs: Dictionary) -> void:
	for kind: int in costs:
		var rest: int = costs[kind]
		for from: Dictionary in [harvest, harvest_store]:
			var taken := mini(rest, from.get(kind, 0))
			rest -= taken
			if taken > 0:
				from[kind] -= taken
				if from[kind] <= 0:
					from.erase(kind)


## One more of a dish, cooked; the first is the one the last slot holds.
func cook(kind: int) -> void:
	dishes[kind] = dishes.get(kind, 0) + 1
	if eating < 0:
		eating = kind


## One fewer, eaten; the hand moves on to another dish, or is empty when
## that was the last of any.
func eat(kind: int) -> void:
	dishes[kind] -= 1
	if dishes[kind] <= 0:
		dishes.erase(kind)
	if dishes.has(eating):
		return
	eating = dishes.keys().min() if not dishes.is_empty() else -1
	if eating < 0 and held == DISH:
		held = Toolkit.NONE


## How many of what the last slot holds you have, and whether it is any:
## grain of the crop sown, the dish, the work.
func items() -> int:
	match item:
		DISH:
			return dishes.get(eating, 0)
		WORK:
			return works.get(placing, 0)
	return seeds_of(sowing) if sowing != Crop.NONE else 0


## One more work made, into the bag.
func make_work(kind: int) -> void:
	works[kind] = works.get(kind, 0) + 1


## One work set down out of the bag; out of your hands too when it was the last.
func set_down(kind: int) -> void:
	works[kind] -= 1
	if works[kind] <= 0:
		works.erase(kind)
		if held == WORK and placing == kind:
			held = Toolkit.NONE


## The bag for a saved game, under the keys saves have always used.
func save() -> Dictionary:
	return {"carried": carried, "stored": stored, "tools": tools, "held": held,
		"seeds": seeds, "seed_store": seed_store, "sowing": sowing,
		"harvest": harvest, "harvest_store": harvest_store, "dishes": dishes,
		"finds": finds, "finds_given": finds_given, "works": works, "placing": placing,
		"masters": masters, "sacks": sacks, "eating": eating, "item": item}


## And back.
func restore(data: Dictionary) -> void:
	# Games saved before oak and obsidian were materials have none of them: the
	# saved bag goes over the noughts, not in place of them.
	for resource: StringName in data["carried"]:
		carried[resource] = data["carried"][resource]
	stored = data["stored"]
	tools = data["tools"]
	held = data["held"]
	seeds = data["seeds"]
	seed_store = data["seed_store"]
	sowing = data["sowing"]
	# Games saved before the cantina have no harvest in them: nothing yet.
	harvest = data.get("harvest", {})
	harvest_store = data.get("harvest_store", {})
	dishes = data.get("dishes", {})
	finds = data.get("finds", {})
	finds_given = data.get("finds_given", {})
	# Games saved before Ruma's workshop have made nothing of his.
	works = data.get("works", {})
	placing = data.get("placing", Work.FENCE)
	# Games saved before the masters' tools have none of them.
	masters = data.get("masters", {})
	# And before Bruk's sacks, with the bag they started with.
	sacks = data.get("sacks", 0)
	# And before the last slot held more than seed.
	eating = data.get("eating", -1)
	item = data.get("item", GRAIN)
	# And obsidian, resin, flax and yew carried as finds are materials now, as
	# much as fits.
	for find: int in [Errand.OBSIDIAN, Errand.RESIN, Errand.FLAX, Errand.YEW]:
		if finds.has(find):
			add(Errand.KINDS[find]["material"], finds[find])
			finds.erase(find)


# --------------------------------------------------------------------------
# Prices, for anything that has one
# --------------------------------------------------------------------------

## A bill of materials as one line of text: "1 madera + 2 piedra". Takes the costs
## rather than a kind, because the house's building stages are priced in the same
## materials and there is no reason for them to be read out differently.
static func bill(costs: Dictionary) -> String:
	var parts := PackedStringArray()
	for resource in costs:
		parts.append("%d %s" % [costs[resource], NAMES[resource]])
	return " + ".join(parts)


## Whether some amounts are enough for a bill. Lives here rather than in each of
## the places that ask, so a greyed-out button and the refusal behind it can
## never disagree.
static func enough(carried: Dictionary, costs: Dictionary) -> bool:
	for resource in costs:
		if carried.get(resource, 0) < costs[resource]:
			return false
	return true


## What some amounts are short of a bill: resource -> how many more, only the
## ones that are short. Empty is "you can pay", which is `enough` said the other
## way round, and the two are written next to each other so they cannot come
## apart.
static func missing(carried: Dictionary, costs: Dictionary) -> Dictionary:
	var missing := {}
	for resource in costs:
		var short: int = costs[resource] - carried.get(resource, 0)
		if short > 0:
			missing[resource] = short
	return missing


## A shortfall as one line of Spanish: "Falta 1 madera", "Faltan 2 madera y 1
## piedra". Plural on the verb when more than one thing is missing in all, which
## is how anybody would say it.
static func lacking(missing: Dictionary) -> String:
	var total := 0
	for resource in missing:
		total += missing[resource]
	return ("Faltan " if total > 1 else "Falta ") + listed(missing)


## Amounts as they would be said: "1 madera", "1 madera y 2 piedra", "2 madera,
## 1 piedra y 1 hierba".
static func listed(amounts: Dictionary) -> String:
	var parts := PackedStringArray()
	for resource in amounts:
		parts.append("%d %s" % [amounts[resource], NAMES[resource]])
	if parts.size() == 1:
		return parts[0]
	return ", ".join(parts.slice(0, parts.size() - 1)) + " y " + parts[-1]
```
<!-- /código -->

## El botón que tiembla

`KeyPad.shake` mueve un botón a un lado y a otro, cada vez menos, y lo tiñe de
rojo mientras vuelve a su color. Mueve `position.x` a mano dentro de una
columna, que es quien coloca los botones: al acabar le pide que los recoloque
(`queue_sort`), por si algo lo ha movido mientras tanto. Usa `self_modulate`
para el rojo, porque `modulate` ya lo usa `say` para apagar un botón que no
haría nada.

<!-- código: scripts/key_pad.gd -->
**`scripts/key_pad.gd`** (cambios)

```gdscript
const DOWN := &"do"

## A refusal that the screen a button opens would explain - the bag is full,
## something is missing - shakes that button `SHAKE` pixels for `SHAKE_FOR`
## seconds and flushes it `SORE`, fading back.
const SHAKE := 3.0
const SHAKE_FOR := 0.4
const SORE := Color(2.0, 0.6, 0.5)


var _keys := {}
## Action -> the shake running on its button, and where the button rests.
var _shaking := {}
var _rest := {}


func say(action: StringName, word: String, sign: Texture2D = null) -> void:
	...


## Shakes a key's button and flushes it red (`SORE`): what it opens is where
## the trouble is. Shaken again before it stops, it starts over from rest.
func shake(action: StringName) -> void:
	var button: Button = _buttons.get(action)
	if not button:
		return
	if _shaking.has(action):
		_shaking[action].kill()
	else:
		_rest[action] = button.position.x
	var rest: float = _rest[action]
	var tween := create_tween()
	_shaking[action] = tween
	tween.tween_method(func(t: float) -> void:
		button.position.x = rest + roundf(sin(t * TAU * 3.0) * SHAKE * (1.0 - t))
		button.self_modulate = SORE.lerp(Color.WHITE, t),
		0.0, 1.0, SHAKE_FOR)
	tween.tween_callback(func() -> void:
		_shaking.erase(action)
		queue_sort())
```
<!-- /código -->

El HUD pierde la esquina y sus contadores. Las cuatro negativas (`deny_bag`,
`deny_materials`, `deny_catch` y `deny_seed`) hacen ahora lo mismo: el ruido de
siempre y el botón de Inventario que tiembla. La línea de lo que falta,
`Short`, pasa a ser hija directa del HUD y se coloca encima del botón.

<!-- código: scripts/hud.gd -->
**`scripts/hud.gd`**

```gdscript
extends CanvasLayer

## Everything drawn over the world: what you have left in you, where the day
## is, what the village needs, and what is in your hands.
##
## What you carry is not here. The corner used to count the bag, a column per
## kind of thing; once the inventory held everything carried, in its places,
## the corner was a second copy of it to read while walking. What you pick up
## is said where you pick it up (`Gain`), and when the bag is the trouble - it
## is full, or short of something - the inventory's button shakes, because
## that is where you would go to see why.

## Forwarded from the quick bar, so `main.gd` hears about a slot being clicked
## without having to know the HUD's node names: a tool, or `Toolkit.NONE` for
## the hands; and the last slot, whatever `main.gd` has put in it.
signal tool_picked(kind: int)
signal item_picked

## The gap between the quick bar and the energy beside it.
const BESIDE := 10.0
## And between the village's panel and the clock, which are two things to read
## rather than one line.
const APART := 24.0

## How long the screen takes to go black when you lie down, and to come back.
const BLINK := 0.45

## How long the line saying what is missing stays up, and how long it takes to
## go; and how far above the inventory's button it sits.
const SHORT_FOR := 2.6
const SHORT_FADE := 0.5
const OVER := 4.0

## The spotlight on a key's button, the first time it is worth knowing
## (`Thought.HINTS`' `key`): everything else goes this dark but him and what he
## is saying, the button's frame pulses `GLOW` every `PULSE` seconds, and it all
## goes the moment the key is pressed, the action button says something else, or
## after `SPOT_FOR` seconds of being ignored.
const SPOT_DARK := 0.72
const SPOT_IN := 0.35
const SPOT_FOR := 10.0
const SPOT_MARGIN := 6.0
const PULSE := 0.8
const GLOW := Color(1.00, 0.86, 0.45)
const SPOT_SHADER := """
shader_type canvas_item;
uniform vec2 size;
uniform vec4 key;
uniform vec4 speaker;
uniform vec4 place;
uniform float dark;
// How far outside a rounded rectangle a point is, in pixels.
float outside(vec2 p, vec4 box, float round) {
	vec2 half_size = box.zw * 0.5 - round;
	vec2 d = abs(p - box.xy - box.zw * 0.5) - half_size;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - round;
}
void fragment() {
	vec2 p = UV * size;
	float lit = max(1.0 - smoothstep(0.0, 6.0, outside(p, key, 4.0)),
		1.0 - smoothstep(0.0, 24.0, outside(p, speaker, 16.0)));
	lit = max(lit, 1.0 - smoothstep(0.0, 24.0, outside(p, place, 16.0)));
	COLOR = vec4(0.0, 0.0, 0.0, dark * (1.0 - lit));
}
"""

@onready var _short: Label = $Short
@onready var _energy: EnergyBar = $Vigor/Energy
@onready var _vigor: Control = $Vigor
@onready var _bar: Control = $Hotbar
@onready var _upkeep: VillagePanel = $Upkeep
@onready var _clock: Control = $Clock
@onready var _dial: Control = $Clock/Box/Dial
@onready var _day: Label = $Clock/Box/Text/Day
## The day's number and its weather (`show_weather`), written together.
var _day_number := 1
var _sky := ""
@onready var _moment: Label = $Clock/Box/Text/Moment
@onready var _hotbar: ToolRow = $Hotbar/Rows/Bar/Slots
@onready var _hands: ToolRow = $Hotbar/Rows/Bar/Hands
@onready var _seedbar: ToolRow = $Hotbar/Rows/Bar/Seeds
@onready var _fade: ColorRect = $Fade
@onready var _do: KeyPad = $Do/Keys
@onready var _minimap: Minimap = $Mini/Map

## Handed over by `main.gd` rather than looked up. The HUD is a sibling of the
## sound player, and a node that goes hunting through its parent for a cousin is
## the coupling this codebase spends its time avoiding - but every refusal in the
## game already passes through the four `deny_` functions below, so this is the
## one place the refusal noise belongs.
var _sound: Sound = null
var _short_tween: Tween
var _action := "-"
## The spotlight: the dark, the frame round the key, which key (`&""` when
## there is none) and, for the action key, which word, whose balloon it leaves
## lit, and how dark it is now.
var _spot: ColorRect
var _ring: Control
var _spot_key := &""
var _spot_word := ""
var _spot_on: Speech = null
var _spot_level := 0.0
var _spot_tween: Tween
var _spot_since := 0.0
var _spot_place := Callable()

## The spotlight has gone, however it went: for a lesson in several steps to
## take the next.
signal spot_ended

## The picture on the action button for each word the key can say
## (`main.gd`'s `_intent`): the pictograms people talk in, so the button and the
## balloons are one language and a glance says which job the key is on. A word
## missing here keeps the button's own hand.
const SIGNS := {
	"Talar": &"axe", "Picar": &"pick", "Recoger": &"bag", "Recolectar": &"herb",
	"Arrancar": &"wood", "Hablar": &"hello", "Cazar": &"spear", "Entregar": &"arrow",
	"Construir": &"house", "Cosechar": &"herb", "Encender": &"fire", "Dormir": &"sleep",
	"Pescar": &"rod", "Sembrar": &"plot", "Arar": &"hoe", "Puente": &"wood",
	"Guardar": &"store", "Golpear": &"fist", "Comer": &"energy",
}


func _ready() -> void:
	_build_spot()
	_hotbar.tool_picked.connect(tool_picked.emit)
	_hands.tool_picked.connect(tool_picked.emit)
	_seedbar.tool_picked.connect(func(_crop: int) -> void: item_picked.emit())
	# The energy is its own panel, left of the quick bar rather than in it: what
	# you have left in you is not one of the things in your hands.
	_bar.item_rect_changed.connect(_beside_bar)
	_vigor.resized.connect(_beside_bar)
	_beside_bar.call_deferred()
	# The village's upkeep, left of the clock, the same way.
	_clock.item_rect_changed.connect(_beside_clock)
	_upkeep.resized.connect(_beside_clock)
	_beside_clock.call_deferred()


## Puts the energy's panel just left of the quick bar, as tall as it, so the
## two read as one line along the bottom. The bar is centred and the energy is
## not part of it, so it follows the bar rather than pushing it off the middle.
func _beside_bar() -> void:
	var width := _vigor.get_combined_minimum_size().x
	_vigor.size = Vector2(width, _bar.size.y)
	_vigor.position = Vector2(_bar.position.x - width - BESIDE, _bar.position.y)


## Puts the village's panel just left of the clock, level with its top.
func _beside_clock() -> void:
	var size := _upkeep.get_combined_minimum_size()
	_upkeep.size = size
	_upkeep.position = Vector2(_clock.position.x - size.x - APART, _clock.position.y)


## What the village eats a day, what the stores hold, how it feels and what
## tomorrow's dawn will lack: see `VillagePanel`.
func show_village(upkeep: Dictionary, stores: Dictionary, mood: int,
		short: Dictionary) -> void:
	_upkeep.show_village(upkeep, stores, mood, short)


## A villager brought a load of `keeps` home: see `VillagePanel.brought`.
func village_brought(keeps: StringName) -> void:
	_upkeep.brought(keeps)


func use_sound(sound: Sound) -> void:
	_sound = sound


## The bag is full: the inventory's button shakes, with the same refusal noise
## as every other, because the bag is what was wrong.
func deny_bag() -> void:
	if _sound:
		_sound.play(&"negar")
	_do.shake(&"craft")


func show_energy(amount: int, most: int) -> void:
	_energy.show_level(amount, most)


func deny_energy() -> void:
	if _sound:
		_sound.play(&"negar")
	_energy.deny()


## Something wanted materials you do not have: the inventory's button shakes
## rather than the energy bar, because the bag is what was short - a refusal
## that points at the wrong thing is worse than a silent one.
##
## `missing` is `Bag.shortfall`: a line over the button says how many more of
## each, because "not enough" sends you off to fetch you do not know how much.
## Empty is a refusal that was not about amounts (the wrong place for a fire,
## say), and then the button only shakes.
func deny_materials(missing := {}) -> void:
	if _sound:
		_sound.play(&"negar")
	_do.shake(&"craft")
	if missing.is_empty():
		return
	_short.text = Bag.lacking(missing)
	_short.size = _short.get_combined_minimum_size()
	var button := _do.rect_of(&"craft")
	_short.position = Vector2(button.end.x - _short.size.x,
		button.position.y - _short.size.y - OVER).round()
	_short.visible = true
	if _short_tween:
		_short_tween.kill()
	_short_tween = create_tween()
	_short_tween.tween_property(_short, "modulate:a", 1.0, 0.1).from(1.0)
	_short_tween.tween_interval(SHORT_FOR)
	_short_tween.tween_property(_short, "modulate:a", 0.0, SHORT_FADE)
	_short_tween.tween_callback(_short.hide)


## The line came back empty, or the spear went wide: the inventory's button
## shakes, where the catch would have gone.
func deny_catch() -> void:
	if _sound:
		_sound.play(&"negar")
	_do.shake(&"craft")


## What the quick bar's last slot holds (`Bag.item`) and how many of it: the
## seed of `crop`, or a dish's or a work's `picture`; lit when it is in your
## hands. Its name is the inventory's to say, where it is chosen; a line in the
## corner saying it again was one more thing to read while walking.
func show_item(crop: int, picture: Texture2D, count: int, in_hand: bool) -> void:
	_seedbar.show_seed(crop, count, in_hand, picture)


## Nothing in the bag to put in the furrow: the inventory's button shakes,
## because the inventory is where grain is chosen.
func deny_seed() -> void:
	if _sound:
		_sound.play(&"negar")
	_do.shake(&"craft")


func show_phase(phase: int) -> void:
	_moment.text = Clock.PHASES[phase]["name"]
	_dial.show_phase(phase, Clock.PHASES[phase]["night"])


func show_day(day: int) -> void:
	_day_number = day
	_write_day()


## The day's weather beside its number: nothing for a clear day.
func show_weather(kind: int) -> void:
	_sky = "" if kind == Weather.CLEAR else Weather.KINDS[kind]["name"].to_lower()
	_write_day()


func _write_day() -> void:
	_day.text = "Día %d" % _day_number + (", %s" % _sky if _sky != "" else "")


## What the action key would do now, on its button, or nothing: the word and
## its picture.
func show_action(word: String) -> void:
	if _spot_key == &"gather" and _spot_word != "" and word != _spot_word:
		_unspot()
	if word == _action:
		return
	_action = word
	var sign: Texture2D = null
	if SIGNS.has(word):
		var glyph := AtlasTexture.new()
		glyph.atlas = Bubble.SIGNS
		glyph.region = Rect2(Vector2(Bubble.GLYPHS.find(SIGNS[word]) * Bubble.GLYPH.x, 0.0),
			Bubble.GLYPH)
		sign = glyph
	_do.say(&"gather", word, sign)


func show_tools(tools: Dictionary, held: int, masters := {}) -> void:
	_hotbar.show_tools(tools, held, masters)
	_hands.show_tools({Toolkit.NONE: 1}, held)


## Lights up `key`'s button - the action key's only while it says `word` - and
## `voice`'s balloon with whoever is under it, and darkens the rest; see
## `SPOT_DARK`.
##
## `word` empty is the action key whatever it says, for a lesson about what to
## walk up to; `place`, if given, answers a rect on screen to light as well -
## something in the world being pointed out, not the one talking about it.
func spotlight(key: StringName, word: String, voice: Speech, place := Callable()) -> void:
	if key == &"gather" and word != "" and _action != word:
		return
	_spot_key = key
	_spot_word = word
	_spot_on = voice
	_spot_place = place
	_spot_since = 0.0
	_spot.show()
	_ring.show()
	_fade_spot(1.0)


## Ends the spotlight from outside: whatever it lit has gone, or Esc put it
## away. Whether there was one to end.
func unspot() -> bool:
	if _spot_key == &"":
		return false
	_unspot()
	return true


func _unspot() -> void:
	_spot_key = &""
	# Deferred: whoever is waiting may light the next thing at once, and the
	# fade out started below must not swallow it.
	spot_ended.emit.call_deferred()
	_fade_spot(0.0).tween_callback(func() -> void:
		if _spot_key == &"":
			_spot.hide()
			_ring.hide())


## Where the lit key's button is.
func _key_rect() -> Rect2:
	return _do.rect_of(_spot_key)


func _fade_spot(level: float) -> Tween:
	if _spot_tween:
		_spot_tween.kill()
	_spot_tween = create_tween()
	_spot_tween.tween_property(self, "_spot_level", level, SPOT_IN)
	return _spot_tween


## The dark and the frame, made here rather than in the scene because they are
## one shader and one `_draw` that nothing else touches. Over everything but
## the blink, which has to cover them too.
func _build_spot() -> void:
	_spot = ColorRect.new()
	_spot.set_anchors_preset(Control.PRESET_FULL_RECT)
	_spot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = SPOT_SHADER
	_spot.material = ShaderMaterial.new()
	_spot.material.shader = shader
	_spot.hide()
	add_child(_spot)
	_ring = Control.new()
	_ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.draw.connect(_draw_ring)
	_ring.hide()
	add_child(_ring)
	move_child(_fade, -1)


func _process(delta: float) -> void:
	if not _spot.visible:
		return
	if _spot_key != &"":
		_spot_since += delta
		if _spot_since > SPOT_FOR:
			_unspot()
	var key := _key_rect().grow(SPOT_MARGIN)
	var speaker := Rect2()
	if is_instance_valid(_spot_on):
		speaker = _spot_on.on_screen().grow(SPOT_MARGIN)
	var size := _spot.get_rect().size
	_spot.material.set_shader_parameter("size", size)
	_spot.material.set_shader_parameter("key",
		Vector4(key.position.x, key.position.y, key.size.x, key.size.y))
	_spot.material.set_shader_parameter("speaker",
		Vector4(speaker.position.x, speaker.position.y, speaker.size.x, speaker.size.y))
	var place := Rect2()
	if _spot_place.is_valid():
		place = (_spot_place.call() as Rect2).grow(SPOT_MARGIN)
	_spot.material.set_shader_parameter("place",
		Vector4(place.position.x, place.position.y, place.size.x, place.size.y))
	_spot.material.set_shader_parameter("dark", SPOT_DARK * _spot_level)
	_ring.queue_redraw()


## A frame round the action button, breathing, on top of the dark.
func _draw_ring() -> void:
	var box := _key_rect().grow(3.0)
	var breath := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * TAU / PULSE)
	var colour := GLOW
	colour.a = _spot_level * (0.45 + 0.55 * breath)
	_ring.draw_rect(box, colour, false, 2.0)
	_ring.draw_rect(box.grow(2.0 + roundf(breath * 2.0)),
		Color(GLOW, colour.a * 0.4), false, 1.0)


## Pressing the key ends it, at once, whatever the key was going to do: what it
## was about has been understood, and a key that opens a screen over this one
## pauses the fade. Not handled, so the key still does it.
func _input(event: InputEvent) -> void:
	if _spot_key != &"" and event.is_action_pressed(_spot_key):
		_unspot()
		_spot_tween.kill()
		_spot_level = 0.0
		_spot.hide()
		_ring.hide()


## Blinks the screen black and back. Awaited, so whoever is sleeping wakes up
## while the screen is dark and the night lands as a cut rather than as teleport.
func blink() -> void:
	var down := create_tween()
	down.tween_property(_fade, "color", Color(0.0, 0.0, 0.0, 1.0), BLINK)
	await down.finished
	# The way back is not awaited: the world is already the next morning, and
	# there is no reason to make you wait to walk around in it.
	create_tween().tween_property(_fade, "color", Color(0.0, 0.0, 0.0, 0.0), BLINK)


## What the corner map shows, asked for as it draws: see `Minimap`.
func watch_map(you: Callable, buildings: Callable, fires: Callable,
		mission: Callable) -> void:
	_minimap.you = you
	_minimap.buildings = buildings
	_minimap.fires = fires
	_minimap.mission = mission


## And the villagers on it: see `Minimap`.
func watch_people(people: Callable, beckoning: Callable) -> void:
	_minimap.people = people
	_minimap.beckoning = beckoning


## The blocks of the world seen so far, for the corner map's fog.
func map_seen(blocks: PackedByteArray) -> void:
	_minimap.seen(blocks)


## Off indoors, where there is no world round him to show.
func show_minimap(on: bool) -> void:
	$Mini.visible = on
```
<!-- /código -->

<!-- código: scenes/hud.tscn -->
**`scenes/hud.tscn`**

```ini
[gd_scene load_steps=9 format=3]

[ext_resource type="Script" path="res://scripts/hud.gd" id="1_hud"]
[ext_resource type="Script" path="res://scripts/tool_row.gd" id="7_row"]
[ext_resource type="Script" path="res://scripts/key_pad.gd" id="9_pad"]
[ext_resource type="Script" path="res://scripts/minimap.gd" id="14_mini"]
[ext_resource type="Script" path="res://scripts/energy_bar.gd" id="5_energy"]
[ext_resource type="Script" path="res://scripts/clock_dial.gd" id="6_dial"]
[ext_resource type="Script" path="res://scripts/village_panel.gd" id="20_village"]

[sub_resource type="StyleBoxEmpty" id="StyleBoxEmpty_do"]

[node name="HUD" type="CanvasLayer"]
script = ExtResource("1_hud")

[node name="Short" type="Label" parent="."]
visible = false
theme_override_colors/font_color = Color(1, 0.62, 0.5, 1)

[node name="Clock" type="PanelContainer" parent="."]
anchors_preset = 1
anchor_left = 1.0
anchor_right = 1.0
offset_left = -4.0
offset_top = 4.0
offset_right = -4.0
offset_bottom = 4.0
grow_horizontal = 0

[node name="Box" type="HBoxContainer" parent="Clock"]
layout_mode = 2
theme_override_constants/separation = 6

[node name="Dial" type="Control" parent="Clock/Box"]
custom_minimum_size = Vector2(32, 32)
layout_mode = 2
script = ExtResource("6_dial")

[node name="Text" type="VBoxContainer" parent="Clock/Box"]
layout_mode = 2
theme_override_constants/separation = 2
alignment = 1

[node name="Day" type="Label" parent="Clock/Box/Text"]
layout_mode = 2
text = "Día 1"

[node name="Moment" type="Label" parent="Clock/Box/Text"]
layout_mode = 2
text = "Amanecer"

[node name="Upkeep" type="PanelContainer" parent="."]
script = ExtResource("20_village")

[node name="Hotbar" type="PanelContainer" parent="."]
anchors_preset = 7
anchor_left = 0.5
anchor_top = 1.0
anchor_right = 0.5
anchor_bottom = 1.0
offset_top = -4.0
offset_bottom = -4.0
grow_horizontal = 2
grow_vertical = 0

[node name="Rows" type="VBoxContainer" parent="Hotbar"]
layout_mode = 2
theme_override_constants/separation = 3

[node name="Bar" type="HBoxContainer" parent="Hotbar/Rows"]
layout_mode = 2
theme_override_constants/separation = 10

[node name="Hands" type="HBoxContainer" parent="Hotbar/Rows/Bar"]
layout_mode = 2
script = ExtResource("7_row")
holds = 1

[node name="Slots" type="HBoxContainer" parent="Hotbar/Rows/Bar"]
layout_mode = 2
theme_override_constants/separation = 4
script = ExtResource("7_row")

[node name="Seeds" type="HBoxContainer" parent="Hotbar/Rows/Bar"]
layout_mode = 2
theme_override_constants/separation = 4
script = ExtResource("7_row")
holds = 2

[node name="Vigor" type="PanelContainer" parent="."]

[node name="Energy" type="Control" parent="Vigor"]
custom_minimum_size = Vector2(96, 30)
layout_mode = 2
script = ExtResource("5_energy")

[node name="Do" type="PanelContainer" parent="."]
anchors_preset = 3
anchor_left = 1.0
anchor_top = 1.0
anchor_right = 1.0
anchor_bottom = 1.0
offset_left = -4.0
offset_top = -4.0
offset_right = -4.0
offset_bottom = -4.0
grow_horizontal = 0
grow_vertical = 0
theme_override_styles/panel = SubResource("StyleBoxEmpty_do")

[node name="Keys" type="BoxContainer" parent="Do"]
layout_mode = 2
script = ExtResource("9_pad")
pad = &"do"

[node name="Mini" type="PanelContainer" parent="."]
anchors_preset = 2
anchor_top = 1.0
anchor_bottom = 1.0
offset_left = 4.0
offset_top = -4.0
offset_right = 4.0
offset_bottom = -4.0
grow_vertical = 0

[node name="Map" type="Control" parent="Mini"]
layout_mode = 2
mouse_filter = 2
script = ExtResource("14_mini")

[node name="Fade" type="ColorRect" parent="."]
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
mouse_filter = 2
color = Color(0, 0, 0, 0)
```
<!-- /código -->

## Pruébalo

Empieza una partida: arriba a la izquierda ya no hay nada. Arranca un arbusto
y verás «+n» con la hierba subir de él, y a veces otro con el grano encima.
Llena la mochila y sigue recogiendo: tu personaje se queja y el botón de
Inventario tiembla en rojo. Intenta encender una hoguera apagada sin madera y
encima del botón saldrá cuánta falta.
