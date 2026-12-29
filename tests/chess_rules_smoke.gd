extends SceneTree

const CORE := preload("res://scripts/chess_core.gd")


func _initialize() -> void:
	call_deferred("_run_rules_smoke")


func _run_rules_smoke() -> void:
	var chess = CORE.new()
	if chess.legal_moves().size() != 20:
		_fail("The opening position should have 20 legal moves.")
		return
	if not _play(chess, 52, 36) or not _play(chess, 8, 16) or not _play(chess, 36, 28) or not _play(chess, 11, 27):
		_fail("The en passant setup sequence did not play.")
		return
	var en_passant_move: Dictionary = {}
	for move in chess.legal_moves(28):
		if int(move["to"]) == 19:
			en_passant_move = move
	if en_passant_move.is_empty() or not bool(en_passant_move.get("en_passant", false)):
		_fail("En passant was not generated as a legal move.")
		return
	chess.make_move(en_passant_move)
	if chess.piece_at(19) != "P" or chess.piece_at(27) != ".":
		_fail("En passant did not remove the captured pawn.")
		return

	chess.new_game()
	if not _play(chess, 62, 45) or not _play(chess, 8, 16) or not _play(chess, 54, 46) or not _play(chess, 16, 24) or not _play(chess, 61, 54) or not _play(chess, 9, 17):
		_fail("The castling setup sequence did not play.")
		return
	if not _play(chess, 60, 62) or chess.piece_at(62) != "K" or chess.piece_at(61) != "R":
		_fail("Kingside castling did not move both pieces.")
		return

	chess.new_game()
	if not _play(chess, 53, 45) or not _play(chess, 12, 28) or not _play(chess, 54, 38) or not _play(chess, 3, 39):
		_fail("The checkmate setup sequence did not play.")
		return
	if chess.game_status() != "BLACK WINS BY CHECKMATE":
		_fail("Fool's Mate was not recognized as checkmate.")
		return

	chess.new_game()
	for square in range(64):
		chess.board[square] = "."
	chess.board[60] = "K"
	chess.board[4] = "k"
	chess.board[8] = "P"
	chess.castling = {"K": false, "Q": false, "k": false, "q": false}
	chess.white_to_move = true
	var promotion_count := 0
	for move in chess.legal_moves(8):
		if int(move["to"]) == 0 and move.has("promotion"):
			promotion_count += 1
	if promotion_count != 4:
		_fail("Promotion should offer queen, rook, bishop, and knight moves.")
		return
	print("CHESS RULES PASS")
	quit(0)


func _play(chess, from_square: int, to_square: int) -> bool:
	for move in chess.legal_moves(from_square):
		if int(move["to"]) == to_square:
			chess.make_move(move)
			return true
	return false


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
