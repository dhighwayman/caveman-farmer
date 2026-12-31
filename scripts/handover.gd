class_name Handover
extends Node2D

## Something changing hands: a log, a stone, a tool, flying in a short arc from
## one pair of hands to another.
##
## Paying a teacher used to be numbers going down in a corner and a tool
## appearing in the quick bar - true, and invisible. This is the same exchange
## played out where it happens: what you pay leaves your hands one piece at a
## time and lands in theirs, and what they made comes back the same way. It
## carries the thing itself - the HUD's own icon for a material, the quick bar's
## for a tool - so what flies is what you will see counted.
##
## It changes nothing: `main.gd` has already done the sums by the time anything
## is thrown, so a game saved mid-flight is whole. It only says when it lands.

signal landed

## The materials as the HUD draws them, so a log in the air is the log in the
## corner.
const ICONS := {
	&"wood": preload("res://assets/ui/icon_wood.png"),
	&"stone": preload("res://assets/ui/icon_stone.png"),
	&"herb": preload("res://assets/ui/icon_herb.png"),
	&"fish": preload("res://assets/ui/icon_fish.png"),
	&"meat": preload("res://assets/ui/icon_meat.png"),
	&"oak": preload("res://assets/ui/icon_oak.png"),
	&"obsidian": preload("res://assets/ui/icon_obsidian.png"),
	&"resin": preload("res://assets/ui/icon_resin.png"),
	&"yew": preload("res://assets/ui/icon_yew.png"),
	&"flax": preload("res://assets/ui/icon_flax.png"),
}

## Where the hands are, from the feet: chest height on a 48-pixel figure, where
## `Player.GIVE` holds them out.
const HANDS := Vector2(0.0, -22.0)
## How high it rises over the straight line between the two, at the middle.
const ARC := 16.0
## How long a throw takes, how far apart the pieces of one payment set off, and
## the most pieces of one material that fly - past a handful, more is not more.
const FLIGHT := 0.45
const STAGGER := 0.1
const MOST := 4
## How long after `GIVE` begins his arms are out: the first piece leaves then.
const REACH := 0.3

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


func _ready() -> void:
	# Over everything, like a balloon: it is in the air between two people, not
	# standing anywhere for the Y sort to put it behind.
	z_as_relative = false
	z_index = 90


func _fly(from: Vector2, to: Vector2, delay: float) -> void:
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
	visible = true
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		position = (from.lerp(to, t) + Vector2(0.0, -ARC * 4.0 * t * (1.0 - t))).round(),
		0.0, 1.0, FLIGHT).set_trans(Tween.TRANS_SINE)
	await tween.finished
	landed.emit()
	queue_free()


func _draw() -> void:
	if texture:
		draw_texture(texture, (-texture.get_size() * 0.5).round())
	else:
		Crop.draw_seeds(self, grain, Rect2((-Gain.SEEDS * 0.5).round(), Gain.SEEDS))
