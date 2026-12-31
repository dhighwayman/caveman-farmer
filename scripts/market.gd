class_name Market
extends Node2D

## The market by the south-east shore: three stalls round a fire that never
## goes out, a trader at each, a long walk down the south path from the village.
##
## What they want is fossils (`Bag.fossils`), the one thing that is money: the
## stone shells you are paid with now and then for an errand, for the bear and
## the mammoth, and that turn up in the rock of the caves. What they sell is
## strange things from far off, a row each in `GOODS`, bought once and kept
## for good (`main.gd`'s `_bought`), each changing one thing about you.
##
## It is a node like `Statue`: the stalls (`market.png`, a PixelLab object each,
## stacked in rows) with their tables' feet blocking the way, and the traders
## (`Trader`), made here and never streamed, since it is only ever the one
## place. `main.gd` asks it who is near (`trader_near`) and opens their stall
## (`Stall`).

const WATERSKIN := 0
const FANG := 1
const FIRESTONE := 2
const SANDALS := 3

## The strange things: `price` in fossils, what it `does` (said at the stall),
## and its picture, the column after the fossil's in `ICONS`.
const GOODS := {
	WATERSKIN: {"name": "Odre de piel", "price": 4,
		"does": "Al dejar de correr recuperas el aliento mucho antes."},
	FANG: {"name": "Amuleto de colmillo", "price": 6,
		"does": "Las fieras te ven desde la mitad de lejos."},
	FIRESTONE: {"name": "Piedra de fuego", "price": 5,
		"does": "Enciendes las hogueras apagadas sin gastar madera."},
	SANDALS: {"name": "Sandalias de piel", "price": 5,
		"does": "Andas y corres algo más deprisa."},
}
## What each bought thing changes, read where the change is made: how much
## faster breath comes back, how far a beast sees you, how much faster you go.
const WATERSKIN_BREATH := 1.7
const FANG_SIGHT := 0.5
const SANDALS_PACE := 1.12

## The fossil and the goods, a column each (`pixellab.py objects`).
const ICONS := preload("res://assets/ui/market_goods.png")
const ICON := Vector2(32.0, 30.0)

## The traders: who they are (a PixelLab character at 48, standing only, eight
## headings in rows), which stall is theirs - a row of `market.png` - where it
## stands from the fire, in cells, and what they sell; and what they say when
## you first walk up.
const TRADERS := [
	{"name": "Olo", "sheet": preload("res://assets/trader_0.png"), "stall": Vector2i(-5, -3),
		"sells": [WATERSKIN], "hello": "Vengo de la costa, de donde el mar escupe fósiles. ¿Traes alguno?"},
	{"name": "Ixa", "sheet": preload("res://assets/trader_1.png"), "stall": Vector2i(0, -5),
		"sells": [FANG], "hello": "Ámbar, pieles, colmillos. Todo se paga en fósiles, nada en madera."},
	{"name": "Grun", "sheet": preload("res://assets/trader_2.png"), "stall": Vector2i(5, -3),
		"sells": [FIRESTONE, SANDALS], "hello": "Bajo de las colinas lejanas con cosas que aquí nadie sabe hacer."},
]
const STALLS := preload("res://assets/market.png")
const STALL_ROWS := 3
## Where a stall's picture stands on its cell, and the table's feet that
## block the way, from the cell's middle, in pixels; where its trader stands,
## from the stall, in pixels: at its front corner, facing out.
const STALL_BASE := 45.0
const TABLE := Rect2(-34.0, -26.0, 68.0, 26.0)
const MINDS := Vector2(30.0, 16.0)
## How close you go to talk to a trader.
const TALK := 44.0

## How many fossils things pay, and how often.
## An errand pays `ERRAND_PAYS` now and then (`ERRAND_CHANCE` percent), the bear
## and the mammoth `HUNT_PAYS` each; one rock in `ROCK_ODDS` in a cave has one.
const ERRAND_CHANCE := 50
const ERRAND_PAYS := Vector2i(1, 2)
const HUNT_PAYS := 4
const ROCK_ODDS := 6

var traders: Array[Trader] = []
## Who the traders turn to look at.
var watch: Node2D


## A good's picture, or the fossil's with -1.
static func icon(good: int) -> AtlasTexture:
	var picture := AtlasTexture.new()
	picture.atlas = ICONS
	picture.region = Rect2(Vector2((good + 1) * ICON.x, 0.0), ICON)
	return picture


func _ready() -> void:
	position = Grid.cell_to_world(World.MARKET)
	# In `Entities` and sorted with it: the stalls and the traders stand in
	# front of him or behind as he walks round them.
	y_sort_enabled = true
	var body := StaticBody2D.new()
	add_child(body)
	for number in TRADERS.size():
		var row: Dictionary = TRADERS[number]
		var at := Vector2(row["stall"]) * Grid.TILE_SIZE.x
		var stall := Sprite2D.new()
		stall.texture = STALLS
		stall.vframes = STALL_ROWS
		stall.frame = number
		stall.offset.y = -STALL_BASE
		stall.position = at
		add_child(stall)
		body.add_child(Grid.box(Rect2(at + TABLE.position, TABLE.size)))
		var trader := Trader.new()
		trader.number = number
		trader.position = at + MINDS
		trader.watch = watch
		add_child(trader)
		traders.append(trader)


## The trader within talking distance, roughly in front of you, or null.
func trader_near(at: Vector2) -> Trader:
	for trader in traders:
		if trader.global_position.distance_to(at) < TALK:
			return trader
	return null


## Whether a point is in the market: where its first thought comes.
static func within(cell: Vector2i) -> bool:
	var off := (cell - World.MARKET).abs()
	return maxi(off.x, off.y) <= World.MARKET_CLEAR
