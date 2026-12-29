extends SceneTree


func _initialize() -> void:
	call_deferred("_run_gameplay_smoke")


func _run_gameplay_smoke() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		_fail("Coach Chess main scene could not be loaded.")
		return
	var game := packed.instantiate()
	root.add_child(game)
	await process_frame
	var chess = game.get("core")
	if chess == null or chess.legal_moves().size() != 20:
		_fail("The game did not create a valid chess position.")
		return
	if game.get("board_buttons").size() != 64:
		_fail("The game board did not create 64 squares.")
		return
	game.call("_on_square_clicked", 52)
	game.call("_on_square_clicked", 36)
	await create_timer(1.5).timeout
	if chess.move_log.size() < 2 or chess.white_to_move != true:
		_fail("A player move and coach reply did not complete.")
		return
	if game.get("coach_message_label") == null:
		_fail("The coach feedback panel was not created.")
		return
	game.call("_show_page", "coaches")
	await process_frame
	game.call("_choose_coach", 12)
	if game.get("_coach_index") != 12 or game.get("_page") != "play":
		_fail("Coach selection did not return to the board.")
		return
	print("CHESS GAMEPLAY PASS")
	quit(0)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
