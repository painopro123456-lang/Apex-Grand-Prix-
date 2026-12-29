extends RefCounted
class_name ChessCore

const FILES := ["a", "b", "c", "d", "e", "f", "g", "h"]
const PIECE_VALUE := {"p": 100, "n": 320, "b": 335, "r": 500, "q": 900, "k": 20000}
const KNIGHT_STEPS := [Vector2i(1, 2), Vector2i(2, 1), Vector2i(2, -1), Vector2i(1, -2), Vector2i(-1, -2), Vector2i(-2, -1), Vector2i(-2, 1), Vector2i(-1, 2)]
const KING_STEPS := [Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1)]
const BISHOP_DIRS := [Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]
const ROOK_DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

var board: Array[String] = []
var white_to_move := true
var castling := {"K": true, "Q": true, "k": true, "q": true}
var en_passant := -1
var halfmove_clock := 0
var fullmove_number := 1
var move_log: Array[Dictionary] = []
var _repetitions: Dictionary = {}
var _nodes := 0
var _node_limit := 11000


func _init() -> void:
	new_game()


func new_game() -> void:
	board.clear()
	for piece in ["r", "n", "b", "q", "k", "b", "n", "r"]:
		board.append(str(piece))
	for i in range(8):
		board.append("p")
	for i in range(32):
		board.append(".")
	for i in range(8):
		board.append("P")
	for piece in ["R", "N", "B", "Q", "K", "B", "N", "R"]:
		board.append(str(piece))
	white_to_move = true
	castling = {"K": true, "Q": true, "k": true, "q": true}
	en_passant = -1
	halfmove_clock = 0
	fullmove_number = 1
	move_log.clear()
	_repetitions.clear()
	_repetitions[_position_key()] = 1


func legal_moves(from_square: int = -1) -> Array[Dictionary]:
	var candidates: Array[Dictionary] = []
	for square in range(64):
		if from_square >= 0 and square != from_square:
			continue
		var piece := board[square]
		if piece == "." or _is_white_piece(piece) != white_to_move:
			continue
		_generate_piece_moves(square, piece, candidates)
	var legal: Array[Dictionary] = []
	for move in candidates:
		var snapshot := _apply_move(move)
		var safe := not is_in_check(not white_to_move)
		_restore(snapshot)
		if safe:
			legal.append(move)
	return legal


func make_move(move: Dictionary, quality: String = "") -> String:
	var notation := move_to_notation(move)
	var snapshot := _apply_move(move)
	var check := is_in_check(white_to_move)
	if check:
		notation += "#" if legal_moves().is_empty() else "+"
	move_log.append({"move": move.duplicate(), "notation": notation, "quality": quality})
	var key := _position_key()
	_repetitions[key] = int(_repetitions.get(key, 0)) + 1
	return notation


func move_to_notation(move: Dictionary) -> String:
	var from_square := int(move["from"])
	var to_square := int(move["to"])
	var piece := board[from_square]
	var target := board[to_square]
	var piece_type := piece.to_lower()
	if piece_type == "k" and absi(to_square - from_square) == 2:
		return "O-O" if to_square > from_square else "O-O-O"
	var capture := target != "." or (piece_type == "p" and to_square == en_passant)
	var notation := ""
	if piece_type != "p":
		notation += piece_type.to_upper()
	elif capture:
		notation += FILES[from_square % 8]
	if capture:
		notation += "x"
	notation += square_name(to_square)
	if move.has("promotion"):
		notation += "=" + str(move["promotion"]).to_upper()
	return notation


func square_name(square: int) -> String:
	return FILES[square % 8] + str(8 - int(square / 8))


func piece_at(square: int) -> String:
	return board[square] if square >= 0 and square < 64 else "."


func is_in_check(white: bool) -> bool:
	var king := "K" if white else "k"
	var king_square := board.find(king)
	if king_square < 0:
		return true
	return _is_square_attacked(king_square, not white)


func game_status() -> String:
	var moves := legal_moves()
	if moves.is_empty():
		if is_in_check(white_to_move):
			return "BLACK WINS BY CHECKMATE" if white_to_move else "WHITE WINS BY CHECKMATE"
		return "DRAW BY STALEMATE"
	if halfmove_clock >= 100:
		return "DRAW BY 50-MOVE RULE"
	if int(_repetitions.get(_position_key(), 0)) >= 3:
		return "DRAW BY REPETITION"
	if _is_insufficient_material():
		return "DRAW BY INSUFFICIENT MATERIAL"
	return "CHECK" if is_in_check(white_to_move) else "PLAYING"


func choose_move(level: int) -> Dictionary:
	var moves := legal_moves()
	if moves.is_empty():
		return {}
	var skill := clampi(level, 1, 10)
	_nodes = 0
	_node_limit = 2400 + skill * 850
	var depth := 1 if skill <= 3 else (2 if skill <= 7 else 3)
	var root_side := white_to_move
	var scored: Array[Dictionary] = []
	var best_score := -1.0e9
	for move in moves:
		var snapshot := _apply_move(move)
		var score := _search(depth - 1, root_side, 1, -1.0e9, 1.0e9)
		_restore(snapshot)
		scored.append({"move": move, "score": score})
		if score > best_score:
			best_score = score
	scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["score"]) > float(b["score"])
	)
	# Lower levels intentionally sample from a wider set of legal moves.
	var candidates := 1 if skill >= 9 else (2 if skill >= 7 else (3 if skill >= 5 else (5 if skill >= 3 else 8)))
	var picked := randi_range(0, mini(candidates, scored.size()) - 1)
	var chosen: Dictionary = scored[picked]["move"]
	return chosen.duplicate()


func evaluate_move_quality(move: Dictionary) -> Dictionary:
	var root_side := white_to_move
	var candidate_moves := legal_moves()
	var best_score := -1.0e9 if root_side else 1.0e9
	for candidate in candidate_moves:
		var snapshot := _apply_move(candidate)
		var score := _evaluate_position()
		_restore(snapshot)
		if (root_side and score > best_score) or (not root_side and score < best_score):
			best_score = score
	var piece := board[int(move["from"])]
	var original_value := int(PIECE_VALUE[piece.to_lower()])
	var snapshot := _apply_move(move)
	var played_score := _evaluate_position()
	var gives_check := is_in_check(white_to_move)
	var attacked_after := _is_square_attacked(int(move["to"]), white_to_move)
	_restore(snapshot)
	var loss := maxf(0.0, (best_score - played_score) if root_side else (played_score - best_score))
	var grade := "BEST"
	if original_value >= 300 and attacked_after and gives_check and loss <= 32.0:
		grade = "BRILLIANT"
	elif loss <= 7.0:
		grade = "GREAT"
	elif loss <= 20.0:
		grade = "BEST"
	elif loss <= 45.0:
		grade = "EXCELLENT"
	elif loss <= 85.0:
		grade = "GOOD"
	elif loss <= 150.0:
		grade = "INACCURACY"
	elif loss <= 280.0:
		grade = "MISTAKE"
	else:
		grade = "BLUNDER"
	return {"grade": grade, "loss": int(loss), "check": gives_check, "best_score": best_score, "played_score": played_score}


func _search(depth: int, root_side: bool, ply: int, alpha_start: float, beta_start: float) -> float:
	_nodes += 1
	if _nodes >= _node_limit:
		return _evaluate_position() if root_side else -_evaluate_position()
	if depth <= 0:
		return _evaluate_position() if root_side else -_evaluate_position()
	var moves := legal_moves()
	if moves.is_empty():
		if not is_in_check(white_to_move):
			return 0.0
		return (-100000.0 + ply) if white_to_move == root_side else (100000.0 - ply)
	var maximizing := white_to_move == root_side
	var best := -1.0e9 if maximizing else 1.0e9
	var alpha := alpha_start
	var beta := beta_start
	for move in moves:
		var snapshot := _apply_move(move)
		var value := _search(depth - 1, root_side, ply + 1, alpha, beta)
		_restore(snapshot)
		if maximizing:
			best = maxf(best, value)
			alpha = maxf(alpha, best)
		else:
			best = minf(best, value)
			beta = minf(beta, best)
		if beta <= alpha:
			break
	return best


func _generate_piece_moves(square: int, piece: String, moves: Array[Dictionary]) -> void:
	var row := int(square / 8)
	var col := square % 8
	var white := _is_white_piece(piece)
	var kind := piece.to_lower()
	if kind == "p":
		var direction := -1 if white else 1
		var next_row := row + direction
		if _inside(next_row, col) and board[next_row * 8 + col] == ".":
			_add_pawn_move(square, next_row * 8 + col, moves, white)
			var start_row := 6 if white else 1
			var double_row := row + direction * 2
			if row == start_row and board[double_row * 8 + col] == ".":
				moves.append({"from": square, "to": double_row * 8 + col})
		for file_delta in [-1, 1]:
			var capture_col: int = col + int(file_delta)
			if not _inside(next_row, capture_col):
				continue
			var target: int = next_row * 8 + capture_col
			if board[target] != "." and _is_white_piece(board[target]) != white:
				_add_pawn_move(square, target, moves, white)
			elif target == en_passant:
				moves.append({"from": square, "to": target, "en_passant": true})
		return
	if kind == "n":
		for step in KNIGHT_STEPS:
			_add_step(square, row + step.y, col + step.x, moves)
		return
	if kind == "k":
		for step in KING_STEPS:
			_add_step(square, row + step.y, col + step.x, moves)
		_add_castles(square, white, moves)
		return
	if kind == "b" or kind == "q":
		_add_sliding_moves(square, BISHOP_DIRS, moves)
	if kind == "r" or kind == "q":
		_add_sliding_moves(square, ROOK_DIRS, moves)


func _add_pawn_move(from_square: int, to_square: int, moves: Array[Dictionary], white: bool) -> void:
	var promotion_row := 0 if white else 7
	if int(to_square / 8) == promotion_row:
		var choices := ["Q", "R", "B", "N"] if white else ["q", "r", "b", "n"]
		for choice in choices:
			moves.append({"from": from_square, "to": to_square, "promotion": choice})
	else:
		moves.append({"from": from_square, "to": to_square})


func _add_step(from_square: int, row: int, col: int, moves: Array[Dictionary]) -> void:
	if not _inside(row, col):
		return
	var target := row * 8 + col
	var piece := board[target]
	if piece == "." or _is_white_piece(piece) != white_to_move:
		moves.append({"from": from_square, "to": target})


func _add_sliding_moves(from_square: int, directions: Array, moves: Array[Dictionary]) -> void:
	var row := int(from_square / 8)
	var col := from_square % 8
	for direction in directions:
		var target_row: int = row + int(direction.y)
		var target_col: int = col + int(direction.x)
		while _inside(target_row, target_col):
			var target: int = target_row * 8 + target_col
			if board[target] == ".":
				moves.append({"from": from_square, "to": target})
			else:
				if _is_white_piece(board[target]) != white_to_move:
					moves.append({"from": from_square, "to": target})
				break
			target_row += direction.y
			target_col += direction.x


func _add_castles(square: int, white: bool, moves: Array[Dictionary]) -> void:
	var home_row := 7 if white else 0
	var home_square := home_row * 8 + 4
	if square != home_square or is_in_check(white):
		return
	var king_right := "K" if white else "k"
	var queen_right := "Q" if white else "q"
	var opponent := not white
	var king_rook := board[home_row * 8 + 7]
	if bool(castling[king_right]) and board[home_row * 8 + 5] == "." and board[home_row * 8 + 6] == "." and king_rook.to_lower() == "r" and _is_white_piece(king_rook) == white:
		if not _is_square_attacked(home_row * 8 + 5, opponent) and not _is_square_attacked(home_row * 8 + 6, opponent):
			moves.append({"from": square, "to": home_row * 8 + 6, "castle": "king"})
	var queen_rook := board[home_row * 8]
	if bool(castling[queen_right]) and board[home_row * 8 + 1] == "." and board[home_row * 8 + 2] == "." and board[home_row * 8 + 3] == "." and queen_rook.to_lower() == "r" and _is_white_piece(queen_rook) == white:
		if not _is_square_attacked(home_row * 8 + 3, opponent) and not _is_square_attacked(home_row * 8 + 2, opponent):
			moves.append({"from": square, "to": home_row * 8 + 2, "castle": "queen"})


func _apply_move(move: Dictionary) -> Dictionary:
	var snapshot := {"board": board.duplicate(), "white": white_to_move, "castle": castling.duplicate(), "ep": en_passant, "halfmove": halfmove_clock, "fullmove": fullmove_number}
	var from_square := int(move["from"])
	var to_square := int(move["to"])
	var piece := board[from_square]
	var target := board[to_square]
	var pawn_move := piece.to_lower() == "p"
	var capture := target != "." or bool(move.get("en_passant", false))
	if bool(move.get("en_passant", false)):
		board[to_square + (8 if white_to_move else -8)] = "."
	if move.has("promotion"):
		piece = str(move["promotion"])
	board[to_square] = piece
	board[from_square] = "."
	if piece.to_lower() == "k" and absi(to_square - from_square) == 2:
		var row := int(from_square / 8)
		if to_square > from_square:
			board[row * 8 + 5] = board[row * 8 + 7]
			board[row * 8 + 7] = "."
		else:
			board[row * 8 + 3] = board[row * 8]
			board[row * 8] = "."
	var old_board: Array = snapshot["board"]
	_update_castling_rights(from_square, to_square, old_board)
	en_passant = int((from_square + to_square) / 2) if pawn_move and absi(to_square - from_square) == 16 else -1
	halfmove_clock = 0 if pawn_move or capture else halfmove_clock + 1
	if not white_to_move:
		fullmove_number += 1
	white_to_move = not white_to_move
	return snapshot


func _restore(snapshot: Dictionary) -> void:
	board.clear()
	for piece in snapshot["board"]:
		board.append(str(piece))
	white_to_move = bool(snapshot["white"])
	castling = snapshot["castle"].duplicate()
	en_passant = int(snapshot["ep"])
	halfmove_clock = int(snapshot["halfmove"])
	fullmove_number = int(snapshot["fullmove"])


func _update_castling_rights(from_square: int, to_square: int, old_board: Array) -> void:
	var piece := str(old_board[from_square])
	if piece == "K":
		castling["K"] = false
		castling["Q"] = false
	elif piece == "k":
		castling["k"] = false
		castling["q"] = false
	if from_square == 63 or to_square == 63:
		castling["K"] = false
	if from_square == 56 or to_square == 56:
		castling["Q"] = false
	if from_square == 7 or to_square == 7:
		castling["k"] = false
	if from_square == 0 or to_square == 0:
		castling["q"] = false


func _is_square_attacked(square: int, by_white: bool) -> bool:
	var target_row := int(square / 8)
	var target_col := square % 8
	for from_square in range(64):
		var piece := board[from_square]
		if piece == "." or _is_white_piece(piece) != by_white:
			continue
		var row := int(from_square / 8)
		var col := from_square % 8
		var row_delta := target_row - row
		var col_delta := target_col - col
		match piece.to_lower():
			"p":
				var direction := -1 if by_white else 1
				if row_delta == direction and absi(col_delta) == 1:
					return true
			"n":
				if (absi(row_delta) == 2 and absi(col_delta) == 1) or (absi(row_delta) == 1 and absi(col_delta) == 2):
					return true
			"k":
				if maxi(absi(row_delta), absi(col_delta)) == 1:
					return true
			"b":
				if absi(row_delta) == absi(col_delta) and row_delta != 0 and _ray_is_clear(from_square, square):
					return true
			"r":
				if (row_delta == 0 or col_delta == 0) and (row_delta != 0 or col_delta != 0) and _ray_is_clear(from_square, square):
					return true
			"q":
				var diagonal := absi(row_delta) == absi(col_delta) and row_delta != 0
				var straight := (row_delta == 0 or col_delta == 0) and (row_delta != 0 or col_delta != 0)
				if (diagonal or straight) and _ray_is_clear(from_square, square):
					return true
	return false


func _ray_is_clear(from_square: int, to_square: int) -> bool:
	var from_row := int(from_square / 8)
	var from_col := from_square % 8
	var to_row := int(to_square / 8)
	var to_col := to_square % 8
	var row_step := signi(to_row - from_row)
	var col_step := signi(to_col - from_col)
	var row := from_row + row_step
	var col := from_col + col_step
	while row != to_row or col != to_col:
		if board[row * 8 + col] != ".":
			return false
		row += row_step
		col += col_step
	return true


func _evaluate_position() -> float:
	var score := 0.0
	for square in range(64):
		var piece := board[square]
		if piece == ".":
			continue
		var white := _is_white_piece(piece)
		var kind := piece.to_lower()
		var value := float(PIECE_VALUE[kind])
		var row := int(square / 8)
		var col := square % 8
		var center_bonus := 7.0 - float(absi(col * 2 - 7) + absi(row * 2 - 7)) * 0.75
		if kind == "p":
			value += float(6 - row if white else row - 1) * 7.0
		elif kind == "n" or kind == "b":
			value += center_bonus * 2.0
		if kind == "k" and (col == 2 or col == 6) and ((white and row == 7) or (not white and row == 0)):
			value += 22.0
		score += value if white else -value
	return score


func _is_insufficient_material() -> bool:
	var non_kings := 0
	var minor_count := 0
	for piece in board:
		if piece == "." or piece.to_lower() == "k":
			continue
		non_kings += 1
		if piece.to_lower() == "b" or piece.to_lower() == "n":
			minor_count += 1
		else:
			return false
	return non_kings == 0 or (non_kings == 1 and minor_count == 1)


func _position_key() -> String:
	var placement := ""
	for piece in board:
		placement += piece
	var rights := ""
	for key in ["K", "Q", "k", "q"]:
		if bool(castling.get(key, false)):
			rights += key
	return placement + ("w" if white_to_move else "b") + rights + str(en_passant)


func _inside(row: int, col: int) -> bool:
	return row >= 0 and row < 8 and col >= 0 and col < 8


func _is_white_piece(piece: String) -> bool:
	return piece == piece.to_upper()
