extends Control

## Opening credits: the studio's card, the author card, then the game title,
## then the menu. The studio's emblem (PixelLab, `ui/sixseven.png`) weighs one
## open palm against the other, a row of frames played round and round.

const MENU := "res://scenes/menu.tscn"

## Seconds each card takes to fade in or out.
const FADE := 0.6
## Seconds each card stays fully visible.
const HOLD := 1.4
## The emblem's frames, and how many of them a second.
const EMBLEM_FRAMES := 9
const EMBLEM_FPS := 10.0
## The studio's card stays longer, for the gesture to be seen twice or so.
const STUDIO_HOLD := 2.2

@onready var _credit: Label = $Credit
@onready var _title: Label = $Title
@onready var _studio: Control = $Studio
@onready var _emblem: AtlasTexture = $Studio/Emblem.texture

var _leaving := false
var _time := 0.0


func _ready() -> void:
	Cursor.wear(get_tree())
	_credit.modulate.a = 0.0
	_title.modulate.a = 0.0
	_studio.modulate.a = 0.0

	# One tween chained end to end: every step waits for the previous one.
	var tween := create_tween()
	tween.tween_property(_studio, "modulate:a", 1.0, FADE)
	tween.tween_interval(STUDIO_HOLD)
	tween.tween_property(_studio, "modulate:a", 0.0, FADE)
	for card in [_credit, _title]:
		tween.tween_property(card, "modulate:a", 1.0, FADE)
		tween.tween_interval(HOLD)
		tween.tween_property(card, "modulate:a", 0.0, FADE)
	tween.tween_callback(_go_to_menu)


func _process(delta: float) -> void:
	_time += delta
	var frame := int(_time * EMBLEM_FPS) % EMBLEM_FRAMES
	_emblem.region.position.x = frame * _emblem.region.size.x


func _unhandled_input(event: InputEvent) -> void:
	# Any key or click skips the credits.
	if (event is InputEventKey or event is InputEventMouseButton) and event.is_pressed():
		_go_to_menu()


func _go_to_menu() -> void:
	# Guarded because the tween and a keypress can both ask to leave.
	if _leaving:
		return
	_leaving = true
	get_tree().change_scene_to_file(MENU)
