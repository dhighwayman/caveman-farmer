class_name Trader
extends Node2D

## One of the market's traders (`Market.TRADERS`): standing at their stall,
## turning to watch you when you come near (`SEES`), saying hello the first
## time, and a balloon for what they say. They never walk anywhere - the stall
## is the whole of their day - so they are not a `Villager`, which is all
## routine and errands: a sheet of eight headings standing, a body, a balloon.

const SEES := 150.0

var number := 0
var _sprite: Sprite2D
var _speech: Speech
var _greeted := false
## Whoever they look at: set by the market's owner, read, never touched.
var watch: Node2D


func _ready() -> void:
	var sheet: Texture2D = Market.TRADERS[number]["sheet"]
	_sprite = Sprite2D.new()
	_sprite.texture = sheet
	_sprite.vframes = Player.HEADINGS
	_sprite.frame = Player.SOUTH
	_sprite.offset.y = -sheet.get_height() / float(Player.HEADINGS) / 2.0
	add_child(_sprite)
	var body := StaticBody2D.new()
	body.add_child(Grid.disc(Vector2.ZERO, 7.0))
	add_child(body)
	_speech = Speech.new()
	add_child(_speech)


func _process(_delta: float) -> void:
	if not watch:
		return
	var off := watch.global_position - global_position
	if off.length() > SEES:
		return
	_sprite.frame = Player.heading_of(off)
	if not _greeted:
		_greeted = true
		say([[Market.TRADERS[number]["hello"]]])


func say(lines: Array) -> void:
	_speech.say(lines)


func name_of() -> String:
	return Market.TRADERS[number]["name"]
