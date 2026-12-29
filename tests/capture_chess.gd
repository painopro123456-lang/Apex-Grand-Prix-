extends SceneTree


func _initialize() -> void:
	call_deferred("_capture")


func _capture() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		push_error("Coach Chess scene could not be loaded for screenshot.")
		quit(1)
		return
	var game := packed.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	var image := root.get_texture().get_image()
	var result := image.save_png("/tmp/coach-chess.png")
	if result != OK:
		push_error("Could not save Coach Chess screenshot.")
		quit(1)
		return
	print("COACH CHESS SCREENSHOT SAVED")
	quit(0)
