extends Control

## Opening credits: the author card, then the game title, then the menu.

const MENU := "res://scenes/menu.tscn"

## Seconds each card takes to fade in or out.
const FADE := 0.6
## Seconds each card stays fully visible.
const HOLD := 1.4

@onready var _credit: Label = $Credit
@onready var _title: Label = $Title

var _leaving := false


func _ready() -> void:
	Cursor.wear(get_tree())
	_credit.modulate.a = 0.0
	_title.modulate.a = 0.0

	# One tween chained end to end: every step waits for the previous one.
	var tween := create_tween()
	for card in [_credit, _title]:
		tween.tween_property(card, "modulate:a", 1.0, FADE)
		tween.tween_interval(HOLD)
		tween.tween_property(card, "modulate:a", 0.0, FADE)
	tween.tween_callback(_go_to_menu)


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
