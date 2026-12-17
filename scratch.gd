extends SceneTree

func _initialize() -> void:
	_run()

func _run() -> void:
	await process_frame
	change_scene_to_file("res://scenes/main.tscn")
	for i in 30: await process_frame
	var e := InputEventKey.new(); e.keycode = KEY_SPACE; e.pressed = true
	Input.parse_input_event(e)
	for i in 700: await process_frame
	var main := current_scene
	main._on_gathered(&"stone", 5)
	main._on_gathered(&"obsidian", 2)
	main._on_gathered(&"resin", 5)
	print("stone room ", main._bag.room(&"resin"), " carried ", main._bag.carried)
	main._on_gathered(&"herb", 4)
	main._on_gathered(&"flax", 2)
	main._hud.show_action("Hablar con Tarsa")
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/private/tmp/claude-501/s/774282748880/scratchpad/fr_hud.png")
	main._hud.show_action("")
	for i in 3: await process_frame
	print("pad size ", main._hud._do.size)
	main._refresh_craft()
	main._craft.open()
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/private/tmp/claude-501/s/774282748880/scratchpad/fr_inv.png")
	quit()
