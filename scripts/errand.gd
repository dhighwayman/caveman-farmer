class_name Errand
extends RefCounted

## What the villagers send you out for, one row per thing to find: something
## new for their trade that grows, lies or stands somewhere out in the world,
## and that is only there while someone has asked you for it.
##
## The twelfth table, and the same bargain as the others: a find is a row, and
## a villager's `errand` in `Folk.KINDS` points at one. `zones` is where it can
## turn up (`World.ZONES`), `far` the fewest cells from where you woke it can
## be, `acts` the gesture it is taken with, and `asks`/`thanks` what the one
## who wants it says. Its picture is its row of `finds.png` and its icon its
## row of `ui/finds_icons.png`, both PixelLab's (`pixellab.py objects`), so a
## kind's number is both rows, the way a crop's is its row in `crop.png`.
##
## Four of them also grow out in the world (`grows`, a `Harvestable` kind:
## the yew, the resin pine, flax and obsidian), worked like any prop for a
## few at a time; their errand places nothing, asks for `wants` of them and
## points at one of them growing. The rest are only ever the one an errand
## puts down. What is handed over is kept, in `Bag.finds_given`, and a
## master's tool is paid for out of it and then out of the bag. Four of them
## are a `material` besides: obsidian and resin go into the bag like stone, flax
## like herb and yew like wood, so their errands count and hand over the
## material, not a find.

const YEW := 0
const OBSIDIAN := 1
const FLAX := 2
const SHELL := 3
const ANTLERS := 4
const HONEY := 5
const RESIN := 6

const KINDS := {
	YEW: {"name": "madera de tejo", "zones": [World.BOSQUE], "far": 30,
		"acts": Player.SWING, "verb": "Arrancar tejo", "grows": Harvestable.YEW, "wants": 3,
		"material": &"yew",
		"asks": "En el bosque hay tejos viejos, de madera dura y roja. Tala uno y tráeme tres trozos.",
		"thanks": "¡Madera de tejo! Dura como la piedra. Con ella podré hacer cosas nuevas."},
	OBSIDIAN: {"name": "obsidiana", "zones": [World.PARAMO, World.CANTERA], "far": 30,
		"acts": Player.PICK, "verb": "Coger obsidiana", "grows": Harvestable.OBSIDIAN, "wants": 3,
		"material": &"obsidian",
		"asks": "Lejos hay rocas negras que brillan como el agua: obsidiana. Corta más que cualquier otra piedra. Pícala y tráeme tres trozos.",
		"thanks": "¡Obsidiana! Mira cómo brilla. Con esto podré tallar cosas nuevas."},
	FLAX: {"name": "lino", "zones": [World.MARISMA, World.CIENAGA], "far": 30,
		"acts": Player.PICK, "verb": "Arrancar lino", "grows": Harvestable.FLAX, "wants": 4,
		"material": &"flax",
		"asks": "En la marisma crece el lino, de flor azul. Con sus tallos se hacen cuerdas. Tráeme cuatro manojos.",
		"thanks": "¡Lino! Con sus fibras haremos cuerdas y telas."},
	SHELL: {"name": "caracola", "zones": [World.PLAYA], "far": 30,
		"acts": Player.PICK, "verb": "Coger caracola",
		"asks": "Junto al mar, en la playa, el agua deja caracolas grandes. Tráeme una.",
		"thanks": "¡Una caracola! Soplando en ella se oye desde lejos."},
	ANTLERS: {"name": "astas de ciervo", "zones": [World.BOSQUE, World.LLANADA], "far": 40,
		"acts": Player.PICK, "verb": "Coger astas",
		"asks": "Los ciervos dejan caer sus astas lejos de aquí. Tráeme unas: son duras y se trabajan bien.",
		"thanks": "¡Astas de ciervo! Con ellas haré puntas y punzones."},
	HONEY: {"name": "miel", "zones": [World.BOSQUE, World.LLANADA], "far": 30,
		"acts": Player.SWING, "verb": "Sacar miel",
		"asks": "Hay un árbol hueco con un panal de abejas salvajes. Tráeme su miel y cocinaré algo dulce.",
		"thanks": "¡Miel! Huele a flores. Con esto cocinaré cosas nuevas."},
	RESIN: {"name": "resina", "zones": [World.CUMBRES, World.BOSQUE], "far": 30,
		"acts": Player.PICK, "verb": "Coger resina", "grows": Harvestable.RESIN, "wants": 3,
		"material": &"resin",
		"asks": "Algunos pinos lloran resina dorada. Arde despacio y pega. Tráeme tres pellas.",
		"thanks": "¡Resina! Con ella el fuego dura más y las cosas se pegan."},
}

## The finds as they stand in the world: one row of `finds.png` a kind, every
## cell the same size and standing on the same base (`pixellab.py objects`
## prints the offset).
const SHEET := preload("res://assets/finds.png")
const CELL := Vector2(74.0, 86.0)
const OFFSET := Vector2(0.0, -43.0)
const ICONS := preload("res://assets/ui/finds_icons.png")
const ICON_CELL := Vector2(20.0, 22.0)

## How many tries at a random cell before giving up on a spot, and how close
## to him a find is reached from.
const TRIES := 4000
const GROWN_TRIES := 4
const REACH := 40.0

## A mission's id for an errand: past every building's kind, so the two never
## collide in the inventory's list.
const MISSION := 100


## A find's icon, cut from its row.
static func icon(kind: int) -> AtlasTexture:
	var out := AtlasTexture.new()
	out.atlas = ICONS
	out.region = Rect2(Vector2(0.0, kind * ICON_CELL.y), ICON_CELL)
	return out


## Every find's icon, in table order: what the inventory's shelf is drawn from.
static func icons() -> Array:
	return KINDS.keys().map(func(kind: int) -> AtlasTexture: return icon(kind))


## The find standing in the world, at `cell`.
static func make(kind: int, cell: Vector2i) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = SHEET
	sprite.region_enabled = true
	sprite.region_rect = Rect2(Vector2(0.0, kind * CELL.y), CELL)
	sprite.offset = OFFSET
	sprite.position = Grid.cell_to_world(cell) + World.prop_offset(cell)
	return sprite


## Somewhere out in the world for a find of `kind`: a cell of one of its zones,
## open ground with nothing growing on it and no path, far enough from where
## you woke to be a walk, with open ground round it to stand on - or, for a
## find that `grows`, one of them growing there. Random, so every errand is
## somewhere new; `NOWHERE` if nothing fits.
static func spot(kind: int, rng: RandomNumberGenerator) -> Vector2i:
	var row: Dictionary = KINDS[kind]
	# One growing is rarer than open ground, so it is given more tries.
	for i in TRIES * (GROWN_TRIES if row.has("grows") else 1):
		var cell := Vector2i(rng.randi_range(World.BORDER, World.SIZE.x - World.BORDER),
			rng.randi_range(World.BORDER, World.SIZE.y - World.BORDER))
		if Vector2(cell - World.START).length() < row["far"]:
			continue
		if not World.zone_at(cell) in row["zones"] \
				or not (row.has("grows") or World.walkable(cell)):
			continue
		if row.has("grows"):
			# One of them growing, with ground beside it to work it from.
			if World.prop_at(cell) == row["grows"] and World.SIDES.any(
					func(side: Vector2i) -> bool: return World.walkable(cell + side)):
				return cell
			continue
		if World.prop_at(cell) != Harvestable.GONE or World.on_road(cell):
			continue
		if World.SIDES.all(func(side: Vector2i) -> bool: return World.walkable(cell + side)):
			return cell
	return NOWHERE


const NOWHERE := Vector2i(-1, -1)
