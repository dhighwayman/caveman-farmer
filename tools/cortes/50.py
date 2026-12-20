# 50 - La admiración: quien tiene algo que encargarte lo lleva encima de la
# cabeza, y en el mapa; y un encargo hecho solo se repite mientras sirva para
# alguna herramienta de maestro.

CUTS = {
    "scripts/villager.gd": [
        cut('''
## A PixelLab exclamation mark over their head while they have something to send
## you off on (`main.gd`'s `_beckoning`), bobbing so it is seen from afar.
const BECKON := preload("res://assets/ui/icon_beckon.png")
const BECKON_BOB := 2.0
const BECKON_SPEED := 4.0
var beckons := false
var _beckon: Sprite2D
''', ""),
        cut('''	_beckon = Sprite2D.new()
	_beckon.texture = BECKON
	_beckon.centered = false
	_beckon.visible = false
	add_child(_beckon)
''', ""),
        lines("	_show_beckon()"),
        drop("func _show_beckon"),
    ],
    "scripts/main.gd": [
        drop("func _errand_wanted"),
        cut('''	if not _errand_done.has(who):
		return true
	# Once done, asked again only while it is still good for something - a
	# master's tool not made yet that wants more of it than you have - and a
	# day after the last: otherwise they would send you for what nobody needs.
	return _errand_wanted(Folk.KINDS[who]["errand"]) \\
		and _clock.now() - _errand_done[who] >= Clock.DAY
''', '''	return not _errand_done.has(who) or _clock.now() - _errand_done[who] >= Clock.DAY
'''),
        cut('''func _errand_due(who: int, person: Villager) -> bool:
	return person != _village.host and _errand_waits(who)


## The same, wherever they are: whether talking to them out of doors would send
## you on an errand now.
func _errand_waits(who: int) -> bool:
	if not Folk.KINDS[who].has("errand"):
		return false
''', '''func _errand_due(who: int, person: Villager) -> bool:
	if not Folk.KINDS[who].has("errand") or person == _village.host:
		return false
'''),
        drop("func _beckoning"),
        cut(''', _tracked_mission(_missions()), _beckoning())''',
            ''', _tracked_mission(_missions()))'''),
        cut('''	var beckoning := _beckoning()
	for who: int in _village.folk:
		_village.folk[who].beckons = who in beckoning
''', ""),
    ],
    "scripts/map_screen.gd": [
        cut('''		seen := PackedByteArray(), mission := {}, beckoning := []) -> void:''',
            '''		seen := PackedByteArray(), mission := {}) -> void:'''),
        cut(''', seen, mission, beckoning)''', ''', seen, mission)'''),
    ],
    "scripts/chart.gd": [
        drop("var _beckoning"),
        cut('''mission := {}, beckoning := []) -> void:''', '''mission := {}) -> void:'''),
        lines("	_beckoning = beckoning"),
        cut('''	if who in _beckoning:
		# At its own size: a mark shrunk with the person would be a speck.
		var mark := Villager.BECKON.get_size()
		draw_texture(Villager.BECKON, (Vector2(middle.x - mark.x * 0.5,
			maxf(box.y - mark.y - 1.0, at.y))).round())
''', ""),
    ],
}
