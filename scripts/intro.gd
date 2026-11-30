class_name Intro
extends CanvasLayer

## The opening shot of a new game: a night sky, the words, the camera coming down
## past the mountains to the moor, and in on a fire - which is where the game
## takes over, on the same fire at the same size, and pulls back while he wakes
## up beside it.
##
## It is a painting, not the world. The world is seen from above and the shot is
## seen from the side, and the one thing they share is the fire: the push-in ends
## on it, and the game opens on it - the same width on the screen, in the same
## spot - so the dissolve from one to the other is between two views of the same
## place rather than between two places. `handover_zoom` is the camera zoom that
## makes the widths agree, and `landing` is where on the screen the fire is.
##
## Everything is drawn at `SIZE`, the size of the screen in the game's own pixels,
## and scaled up whole, so the painting has the same pixel the world does. The
## mountains and the moor are PixelLab's (`assets/intro/`); the sky, its stars,
## the clouds and the smoke are drawn here, because they are gradients and
## motion, which is what code does better than a picture.
##
## Nothing in the game moves while this plays: `main.gd` pauses the tree, which is
## why this runs `PROCESS_MODE_ALWAYS`. `revealing` is the moment the painting
## starts to fade and the game should start to move; any key skips to it.

signal revealing

## The screen, in the painting's pixels. 960x540 over three.
const SIZE := Vector2(320.0, 180.0)

const MOUNTAINS := preload("res://assets/intro/mountains.png")
const MOOR := preload("res://assets/intro/plain.png")
## The middle of the fire's ring of stones in `MOOR`, in its pixels, and how wide
## the ring is: what the push-in closes on, and what has to match the game's.
const FIRE := Vector2(172.0, 156.0)
const FIRE_WIDTH := 22.0

## The words, a line each, and when each fades in. Spanish, in the pixel font.
const LINES := ["Hace 12.000 años,", "en unas tierras muy lejanas..."]
const LINE_AT := [1.2, 3.4]
const WORDS_OFF := 8.0

## The timeline, in seconds: fade in from black, the descent, the push-in on the
## fire, and the dissolve into the game. Nothing moves during the dissolve, on
## either side of it, so for that moment it is one fire seen two ways; the game
## pulls back once it is over.
const FADE_IN := 1.5
const DESCENT_AT := 2.6
const DESCENT := 9.0
const PUSH := 2.6
const PUSH_ZOOM := 1.6
const REVEAL := 1.2

## Each layer's top edge at the start of the descent and at the end of it. They
## travel different distances in the same time, and that difference is the whole
## of the depth: the sky barely moves, the moor comes up from far below.
const SKY_TRAVEL := Vector2(0.0, -280.0)
const MOUNTAINS_TRAVEL := Vector2(262.0, -42.0)
const MOOR_TRAVEL := Vector2(480.0, -12.0)

## The sky, top to bottom: night, then the blue before dawn, then the glow along
## the horizon. Drawn in `SKY_BANDS` flat bands, dithered into each other the way
## an old palette would have had to.
const SKY_HEIGHT := 400
const SKY := [
	[0.0, Color("0d1230")], [0.35, Color("223766")], [0.6, Color("4b74a6")],
	[0.8, Color("98b6cf")], [0.92, Color("e8bf8c")], [1.0, Color("f2d6a2")],
]
const SKY_BANDS := 14
const BAYER := [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]
const STARS := 70

## Clouds: where each starts (x, and y at the start of the descent), how wide,
## how fast it drifts, and whether it is behind the mountains or in front.
const CLOUDS := [
	[20.0, 150.0, 70, 2.0, false], [190.0, 210.0, 90, 1.4, false],
	[250.0, 120.0, 50, 2.6, false], [-30.0, 330.0, 110, 3.5, true],
	[170.0, 420.0, 130, 3.0, true], [60.0, 560.0, 90, 4.0, true],
]
## How far the near and far clouds rise over the descent.
const FAR_RISE := 260.0
const NEAR_RISE := 680.0
const CLOUD_LIGHT := Color("f6e6cc")
const CLOUD_BODY := Color("dcd6d6")
const CLOUD_SHADE := Color("a9adca")

## The smoke over the fire, as `House` draws its chimney's: staggered puffs.
const PUFFS := 5
const PUFF_LIFE := 3.0
const PUFF_RISE := 26.0
const SMOKE := Color(0.86, 0.85, 0.82)

var _time := 0.0
var _shown := false
var _sky: ImageTexture
var _clouds: Array[ImageTexture] = []
var _stars: Array[Vector3] = []

var _scale := 3.0
var _veil: ColorRect
var _canvas: Node2D
var _words: Array[Label] = []


func _init() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_sky = _paint_sky()
	for cloud: Array in CLOUDS:
		_clouds.append(_paint_cloud(cloud[2], _clouds.size()))
	for i in STARS:
		_stars.append(Vector3(_hash(i, 7) % int(SIZE.x), _hash(i, 13) % 170,
			_hash(i, 29) % 100 / 100.0))
	# Whatever is wider than 320 by 180 sees more sky, not a stretched one.
	var screen := get_viewport().get_visible_rect().size
	_scale = screen.y / SIZE.y
	var back := ColorRect.new()
	back.color = SKY[0][1]
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	_canvas = Node2D.new()
	_canvas.scale = Vector2(_scale, _scale)
	_canvas.position = Vector2((screen.x - SIZE.x * _scale) / 2.0, 0.0)
	_canvas.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_canvas.draw.connect(_draw_shot)
	add_child(_canvas)
	for i in LINES.size():
		var line := Label.new()
		line.text = LINES[i]
		line.add_theme_font_size_override("font_size", 27)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.set_anchors_preset(Control.PRESET_TOP_WIDE)
		line.position.y = screen.y * 0.28 + i * 44.0
		line.modulate.a = 0.0
		add_child(line)
		_words.append(line)
	_veil = ColorRect.new()
	_veil.color = Color.BLACK
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_veil)


func _process(delta: float) -> void:
	_time += delta
	_veil.color.a = 1.0 - clampf(_time / FADE_IN, 0.0, 1.0)
	for i in _words.size():
		var since: float = _time - LINE_AT[i]
		_words[i].modulate.a = clampf(since, 0.0, 1.0) \
			* clampf(WORDS_OFF - _time, 0.0, 1.0)
	if _time >= DESCENT_AT + DESCENT + PUSH:
		_reveal()
	_canvas.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	get_viewport().set_input_as_handled()
	if (event is InputEventKey or event is InputEventMouseButton) and event.is_pressed():
		_reveal()


## The painting lets go: the game starts moving under it and it fades out over
## `REVEAL`, then goes. Guarded, because a key and the timeline can both ask.
func _reveal() -> void:
	if _shown:
		return
	_shown = true
	revealing.emit()
	for word in _words:
		word.hide()
	var tween := create_tween()
	for child in [_canvas, get_child(0), _veil]:
		tween.parallel().tween_property(child, "modulate:a", 0.0, REVEAL)
	tween.tween_callback(queue_free)


## The camera zoom at which the game's fire is as wide on the screen as the
## painted one is at the end of the push-in.
func handover_zoom() -> float:
	return FIRE_WIDTH * PUSH_ZOOM * _scale / Campfire.WIDTH


## Where the fire is at the end of the push-in, from the middle of the screen, in
## screen pixels: where the game has to put its own.
func landing() -> Vector2:
	var fire := Vector2((SIZE.x - MOOR.get_width()) / 2.0, MOOR_TRAVEL.y) + FIRE
	return (fire - SIZE / 2.0) * _scale


## How far down the descent has come, 0 to 1, eased at both ends.
func _descent() -> float:
	return smoothstep(0.0, 1.0, (_time - DESCENT_AT) / DESCENT)


func _draw_shot() -> void:
	var down := _descent()
	var push := smoothstep(0.0, 1.0, (_time - DESCENT_AT - DESCENT) / PUSH)
	# The push-in is a zoom round the fire, done by moving the whole canvas rather
	# than each layer, so every layer agrees about where the fire is.
	var moor_top := lerpf(MOOR_TRAVEL.x, MOOR_TRAVEL.y, down)
	var left := (SIZE.x - MOOR.get_width()) / 2.0
	var fire := Vector2(left, moor_top) + FIRE
	var zoom := lerpf(1.0, PUSH_ZOOM, push)
	# Round the fire, which stays put: it is low on the screen, and closing on it
	# there keeps the moor under the whole frame, where pulling it up to the
	# middle would show what is below the picture.
	_canvas.draw_set_transform(fire - fire * zoom, 0.0, Vector2(zoom, zoom))

	var sky_top := lerpf(SKY_TRAVEL.x, SKY_TRAVEL.y, down)
	var wide := 400.0
	_canvas.draw_texture_rect(_sky, Rect2(-wide, sky_top, SIZE.x + wide * 2.0,
		SKY_HEIGHT), true)
	# The stars go out as the sky lightens: by the time the mountains are up
	# there are none.
	var night := 1.0 - clampf(down * 2.5, 0.0, 1.0)
	for star in _stars:
		var twinkle := 0.55 + 0.45 * sin(_time * 2.0 + star.z * TAU)
		_canvas.draw_rect(Rect2(star.x, sky_top + star.y, 1, 1),
			Color(1.0, 0.97, 0.88, night * twinkle))

	_draw_clouds(down, false)
	_canvas.draw_texture(MOUNTAINS, Vector2((SIZE.x - MOUNTAINS.get_width()) / 2.0,
		lerpf(MOUNTAINS_TRAVEL.x, MOUNTAINS_TRAVEL.y, down)))
	_draw_clouds(down, true)
	_canvas.draw_texture(MOOR, Vector2(left, moor_top))
	_draw_smoke(fire)


func _draw_clouds(down: float, near: bool) -> void:
	for i in CLOUDS.size():
		var cloud: Array = CLOUDS[i]
		if cloud[4] != near:
			continue
		var rise := NEAR_RISE if near else FAR_RISE
		var x: float = wrapf(cloud[0] + _time * cloud[3], -160.0, SIZE.x + 40.0)
		_canvas.draw_texture(_clouds[i], Vector2(roundf(x), roundf(cloud[1] - rise * down)))


func _draw_smoke(fire: Vector2) -> void:
	for i in PUFFS:
		var age := fmod(_time / PUFF_LIFE + float(i) / PUFFS, 1.0)
		var at := fire + Vector2(sin(age * 5.0 + i) * 2.0 + age * 6.0,
			-6.0 - age * PUFF_RISE)
		_canvas.draw_circle(at.round(), 1.0 + age * 2.5,
			Color(SMOKE, 0.7 * (1.0 - age)))
	# The fire breathes: a glow that is never quite the same size twice.
	var glow := 6.0 + sin(_time * 7.0) * 0.8 + sin(_time * 11.3) * 0.5
	_canvas.draw_circle(fire, glow, Color(1.0, 0.6, 0.2, 0.18))


## The sky as an image, once: the gradient cut into flat bands and the bands
## dithered into each other with a 4x4 ordered pattern.
func _paint_sky() -> ImageTexture:
	var image := Image.create(4, SKY_HEIGHT, false, Image.FORMAT_RGBA8)
	for y in SKY_HEIGHT:
		for x in 4:
			var t := float(y) / (SKY_HEIGHT - 1)
			var step: float = t * SKY_BANDS + (BAYER[y % 4][x] / 16.0 - 0.5)
			image.set_pixel(x, y, _sky_at(clampf(roundf(step) / SKY_BANDS, 0.0, 1.0)))
	# Four pixels wide and tiled across (`texture_repeat` on the canvas): the
	# pattern repeats every four pixels anyway, and stretched it would smear.
	return ImageTexture.create_from_image(image)


func _sky_at(t: float) -> Color:
	for i in range(1, SKY.size()):
		if t <= SKY[i][0]:
			var from: Array = SKY[i - 1]
			var to: Array = SKY[i]
			return from[1].lerp(to[1], (t - from[0]) / (to[0] - from[0]))
	return SKY[-1][1]


## A cloud as an image: a long low ellipse with round puffs heaped on it,
## biggest in the middle. Lit from above, by its own outline: a bright rim
## wherever there is sky just above, shadow wherever there is sky just below.
func _paint_cloud(width: int, salt: int) -> ImageTexture:
	var height := width * 2 / 5
	var image := Image.create(width, height, false, Image.FORMAT_RGBA8)
	var base := Vector4(width / 2.0, height * 0.72, width * 0.47, height * 0.24)
	var puffs: Array[Vector3] = []
	var count := 3 + width / 14
	for i in count:
		var along := 0.12 + 0.76 * (i + 0.5) / count
		var r: float = height * (0.14 + 0.24 * sin(along * PI)) \
			* (0.8 + _hash(salt * 31 + i, 5) % 40 / 100.0)
		puffs.append(Vector3(along * width + _hash(salt, i) % 7 - 3,
			height * 0.6 - r * 0.15, r))
	for y in height:
		for x in width:
			if not _in_cloud(base, puffs, x, y):
				continue
			var tone := CLOUD_BODY
			if not _in_cloud(base, puffs, x, y - 2):
				tone = CLOUD_LIGHT
			elif not _in_cloud(base, puffs, x, y + 3):
				tone = CLOUD_SHADE
			image.set_pixel(x, y, tone)
	return ImageTexture.create_from_image(image)


func _in_cloud(base: Vector4, puffs: Array[Vector3], x: int, y: int) -> bool:
	var dx := (x - base.x) / base.z
	var dy := (y - base.y) / base.w
	if dx * dx + dy * dy <= 1.0:
		return true
	for puff in puffs:
		if Vector2(x - puff.x, y - puff.y).length() <= puff.z:
			return true
	return false


## A small integer from two, the same every time: where the stars are.
func _hash(a: int, b: int) -> int:
	return absi((a * 73856093) ^ (b * 19349663)) % 1000
