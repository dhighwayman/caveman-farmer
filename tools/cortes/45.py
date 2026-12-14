# 45 - El saco a la espalda: lo que llevas se ve, en un saco que aparece en
# cuanto hay algo en la bolsa.

CUTS = {
    "scripts/player.gd": [
        cut('''@onready var _rod: Rod = $Rod
## The sack on his back: PixelLab equipment, drawn for the bare-handed walk and
## worn over all seven - the stride is the same with a tool in his hands, so its
## frame is the walk's column in the heading's row. A child of the walk, so it
## goes when an action takes the walk's place: no action was drawn with it.
@onready var _sack: Sprite2D = $Walk/Sack
const SACK_BEHIND := [SOUTH_EAST, SOUTH, SOUTH_WEST]

## Whether there is anything in his bag, set from `main.gd`: the sack is the bag,
## so it is on his back only when something is in it.
var laden := false:
	set(value):
		laden = value
		if is_node_ready():
			_sack.visible = value

''',
            '''@onready var _rod: Rod = $Rod

'''),
        cut('''var _facing_left := false


func _ready() -> void:
	_walk.frame_changed.connect(_wear_sack)
	_sack.visible = laden
	_wear_sack()

''',
            '''var _facing_left := false

'''),
        cut('''	move_child(_rod, 0 if _heading in Rod.AWAY else -1)


## The sack's frame for the walk's. Over him, as PixelLab drew it, except when he
## faces us: then it is behind him, because over him its strap crosses the arms
## that hold a tool, which the layer was drawn without. Sideways it has to be
## over him, or the hide on his back shows through it like a hole.
func _wear_sack() -> void:
	_sack.frame = _heading * _sack.hframes + _walk.frame % _walk.hframes
	_sack.show_behind_parent = _heading in SACK_BEHIND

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
vframes = 8
offset = Vector2(0, -25)

''',
            '''offset = Vector2(0, -26)

'''),
    ],
    "scripts/main.gd": [
        cut('''		_bag.stored.get(resource, 0))
	_player.laden = _bag.carried.values().any(func(n: int) -> bool: return n > 0)
	# What is carried is what a mission counts.
''',
            '''		_bag.stored.get(resource, 0))
	# What is carried is what a mission counts.
'''),
    ],
}
