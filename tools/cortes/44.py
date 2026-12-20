# 44 - El saco a la espalda: lo que llevas se ve, en un saco tan lleno como la
# bolsa y con lo que más llevas asomando por la boca.

# 44 - El puntero: la lanza de los pictogramas en vez de la flecha del sistema.

CUTS = {
    "scripts/player.gd": [
        cut('''@onready var _rod: Rod = $Rod
## The sack on his back, and what pokes out of its mouth: PixelLab equipment,
## drawn for the bare-handed walk and worn over all seven - the stride is the
## same with a tool in his hands, so a layer's frame is the walk's column in the
## heading's row of its block. Children of the walk, so they go when an action
## takes the walk's place: no action was drawn with them. The sack, then the
## second most carried material, then the most carried, each over the last.
@onready var _sacks: Array[Sprite2D] = [$Walk/Sack, $Walk/Poke, $Walk/Topmost]
const SACK_BEHIND := [SOUTH_EAST, SOUTH, SOUTH_WEST]
## The blocks of `player_sack.png`, eight headings each: the sack nearly empty,
## half full and full, then each material sticking out of its mouth. Those were
## drawn on the half-full sack and carry a little of it, so they go on it and
## the full one, which covers that, and not on the flat one - nothing pokes out
## of a nearly empty sack anyway.
const FLAT := 0
const HALF := 1
const FULL := 2
const POKES := {&"wood": 3, &"stone": 4, &"herb": 5, &"fish": 6, &"meat": 7}
## How much in the bag, all materials together, makes the sack half full, and
## full: a fifth and two fifths of all five bags' worth.
const HALF_FROM := 10
const FULL_FROM := 20

## What is in his bag, material -> how many, set from `main.gd`: the sack is the
## bag, so it is on his back only when something is in it, as full as it is,
## with the two things he has most of sticking out.
var carrying := {}:
	set(value):
		carrying = value
		if is_node_ready():
			_pack()
## Which block each of `_sacks` shows, or `NONE`.
var _blocks := [NONE, NONE, NONE]

''',
            '''@onready var _rod: Rod = $Rod

'''),
        cut('''var _facing_left := false


func _ready() -> void:
	_walk.frame_changed.connect(_wear_sack)
	_pack()

''',
            '''var _facing_left := false

'''),
        cut('''	move_child(_rod, 0 if _heading in Rod.AWAY else -1)


## The sack's frame for the walk's. Over him, as PixelLab drew it, except when he
## faces us: then it is behind him, because over him its strap crosses the arms
## that hold a tool, which the layer was drawn without. Sideways it has to be
## over him, or the hide on his back shows through it like a hole.
func _wear_sack() -> void:
	for i in _sacks.size():
		var sack := _sacks[i]
		sack.visible = _blocks[i] != NONE
		if sack.visible:
			sack.frame = (_blocks[i] * HEADINGS + _heading) * sack.hframes \\
				+ _walk.frame % _walk.hframes
			sack.show_behind_parent = _heading in SACK_BEHIND


## Which sack, and what in it shows, for what he is carrying.
func _pack() -> void:
	var total := 0
	var kinds: Array = []
	for material: StringName in carrying:
		if carrying[material] > 0:
			total += carrying[material]
			kinds.append(material)
	kinds.sort_custom(func(a: StringName, b: StringName) -> bool:
		return carrying[a] > carrying[b])
	_blocks = [NONE, NONE, NONE]
	if total > 0:
		_blocks[0] = FULL if total >= FULL_FROM else HALF if total >= HALF_FROM else FLAT
	if _blocks[0] != FLAT and total > 0:
		# The most carried last, so it is the one on top.
		_blocks[2] = POKES.get(kinds[0], NONE)
		if kinds.size() > 1:
			_blocks[1] = POKES.get(kinds[1], NONE)
	_wear_sack()

''',
            '''	move_child(_rod, 0 if _heading in Rod.AWAY else -1)

'''),
    ],
    "scenes/player.tscn": [
        cut('''[gd_scene load_steps=7 format=3]

''',
            '''[gd_scene load_steps=6 format=3]

'''),
        cut('''[ext_resource type="Script" path="res://scripts/rod.gd" id="4_rod"]
[ext_resource type="Texture2D" path="res://assets/player_sack.png" id="5_sack"]

''',
            '''[ext_resource type="Script" path="res://scripts/rod.gd" id="4_rod"]

'''),
        cut('''offset = Vector2(0, -26)

[node name="Sack" type="Sprite2D" parent="Walk"]
visible = false
texture = ExtResource("5_sack")
hframes = 9
vframes = 64
offset = Vector2(0, -27)

[node name="Poke" type="Sprite2D" parent="Walk"]
visible = false
texture = ExtResource("5_sack")
hframes = 9
vframes = 64
offset = Vector2(0, -27)

[node name="Topmost" type="Sprite2D" parent="Walk"]
visible = false
texture = ExtResource("5_sack")
hframes = 9
vframes = 64
offset = Vector2(0, -27)

''',
            '''offset = Vector2(0, -26)

'''),
    ],
    "scripts/main.gd": [
        cut('''		_bag.stored.get(resource, 0))
	_player.carrying = _bag.carried
	# What is carried is what a mission counts.
''',
            '''		_bag.stored.get(resource, 0))
	# What is carried is what a mission counts.
'''),
    ],
    "scripts/cursor.gd": [
        gone(),
    ],
    "scripts/splash.gd": [
        cut('''func _ready() -> void:
	Cursor.wear(get_tree())
	_credit.modulate.a = 0.0''',
            '''func _ready() -> void:
	_credit.modulate.a = 0.0'''),
    ],
}
