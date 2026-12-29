extends Control

const CORE_SCRIPT := preload("res://scripts/chess_core.gd")
const COACHES := preload("res://scripts/coach_roster.gd")
const BACKGROUND := Color("0c1318")
const SURFACE := Color("141e23")
const SURFACE_HI := Color("1b292e")
const TEXT := Color("edf2ed")
const MUTED := Color("9aa9a0")
const GREEN := Color("6ea982")
const GOLD := Color("e2bd70")
const PIECE_GLYPHS := {"P": "♙", "N": "♘", "B": "♗", "R": "♖", "Q": "♕", "K": "♔", "p": "♟", "n": "♞", "b": "♝", "r": "♜", "q": "♛", "k": "♚"}
const SETTINGS_PATH := "user://coach_chess.cfg"

var core
var board_grid: GridContainer
var board_buttons: Array[Button] = []
var page_root: Control
var game_panel: Control
var coach_name_label: Label
var coach_tag_label: Label
var coach_avatar_label: Label
var coach_avatar_bg: Panel
var coach_message_label: Label
var grade_label: Label
var level_label: Label
var level_slider: HSlider
var turn_label: Label
var move_list: RichTextLabel
var status_label: Label
var _nav_buttons: Dictionary = {}
var _selected_square := -1
var _selected_moves: Array[Dictionary] = []
var _last_move := {"from": -1, "to": -1}
var _page := "play"
var _waiting_for_coach := false
var _board_flipped := false
var _dark_board := false
var _coach_index := 0
var _coach_level := 2
var _game_number := 1
var _game_generation := 0
var _coach_modal: Control


func _ready() -> void:
	core = CORE_SCRIPT.new()
	_load_settings()
	_build_shell()
	_show_page("play")
	_refresh_board()
	_update_move_list()
	_update_status()
	_update_coach_panel("Welcome. Make a move, and I’ll show you what it does to the position.")


func _build_shell() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var backdrop := ColorRect.new()
	backdrop.color = BACKGROUND
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	var top := Panel.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	top.offset_bottom = -818.0
	var top_style := StyleBoxFlat.new()
	top_style.bg_color = Color("10191e")
	top_style.border_color = Color("2c3937")
	top_style.border_width_bottom = 1
	top.add_theme_stylebox_override("panel", top_style)
	add_child(top)
	var logo := _label(top, "♟  COACH CHESS", 20, TEXT)
	logo.position = Vector2(28, 20)
	logo.size = Vector2(245, 36)
	var logo_sub := _label(top, "PLAY  ·  LEARN  ·  REPEAT", 9, GREEN)
	logo_sub.position = Vector2(30, 52)
	logo_sub.size = Vector2(230, 18)
	var top_note := _label(top, "OFFLINE CHESS  /  UNLIMITED GAMES", 10, MUTED)
	top_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top_note.position = Vector2(1220, 29)
	top_note.size = Vector2(330, 22)
	var sidebar := Panel.new()
	sidebar.anchor_left = 0.0
	sidebar.anchor_top = 0.0
	sidebar.anchor_right = 0.0
	sidebar.anchor_bottom = 1.0
	sidebar.offset_left = 0.0
	sidebar.offset_top = 82.0
	sidebar.offset_right = 218.0
	sidebar.offset_bottom = 0.0
	var side_style := StyleBoxFlat.new()
	side_style.bg_color = Color("10191e")
	side_style.border_color = Color("263431")
	side_style.border_width_right = 1
	sidebar.add_theme_stylebox_override("panel", side_style)
	add_child(sidebar)
	var nav_items := [
		{"id": "play", "text": "PLAY", "key": "01"},
		{"id": "coaches", "text": "COACHES", "key": "02"},
		{"id": "review", "text": "GAME REVIEW", "key": "03"},
		{"id": "settings", "text": "SETTINGS", "key": "04"},
	]
	for index in range(nav_items.size()):
		var item: Dictionary = nav_items[index]
		var button := Button.new()
		button.text = str(item["key"]) + "    " + str(item["text"])
		button.position = Vector2(16, 30 + index * 58)
		button.size = Vector2(186, 47)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.add_theme_font_size_override("font_size", 12)
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(_show_page.bind(str(item["id"])))
		sidebar.add_child(button)
		_nav_buttons[str(item["id"])] = button
	var sidebar_line := ColorRect.new()
	sidebar_line.color = Color("2b3835")
	sidebar_line.position = Vector2(26, 788)
	sidebar_line.size = Vector2(166, 1)
	sidebar.add_child(sidebar_line)
	var sidebar_hint := _label(sidebar, "A QUIET PLACE TO THINK", 9, MUTED)
	sidebar_hint.position = Vector2(25, 806)
	sidebar_hint.size = Vector2(170, 18)
	page_root = Control.new()
	page_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page_root.offset_left = 218.0
	page_root.offset_top = 82.0
	page_root.offset_right = 0.0
	page_root.offset_bottom = 0.0
	add_child(page_root)


func _show_page(page: String) -> void:
	_page = page
	for key in _nav_buttons:
		_style_nav_button(_nav_buttons[key] as Button, key == page)
	for child in page_root.get_children():
		child.free()
	match page:
		"coaches":
			_build_coaches_page()
		"review":
			_build_review_page()
		"settings":
			_build_settings_page()
		_:
			_build_play_page()


func _build_play_page() -> void:
	var heading := _label(page_root, "YOUR NEXT GAME", 30, TEXT)
	heading.position = Vector2(38, 19)
	heading.size = Vector2(450, 45)
	var sub := _label(page_root, "No clocks. No daily cap. Play as many practice games as you like.", 12, MUTED)
	sub.position = Vector2(40, 64)
	sub.size = Vector2(640, 22)
	var new_game_button := _button(page_root, "NEW GAME  +", true, 11)
	new_game_button.position = Vector2(1335, 25)
	new_game_button.size = Vector2(180, 46)
	new_game_button.pressed.connect(_new_game)
	var board_frame := _panel(page_root, Rect2(38, 110, 620, 620), Color("111b1e"))
	var board_border := ColorRect.new()
	board_border.color = Color("303c38")
	board_border.position = Vector2(13, 13)
	board_border.size = Vector2(594, 594)
	board_frame.add_child(board_border)
	board_grid = GridContainer.new()
	board_grid.columns = 8
	board_grid.position = Vector2(23, 23)
	board_grid.size = Vector2(574, 574)
	board_grid.add_theme_constant_override("h_separation", 0)
	board_grid.add_theme_constant_override("v_separation", 0)
	board_frame.add_child(board_grid)
	board_buttons.clear()
	board_buttons.resize(64)
	for display_row in range(8):
		for display_col in range(8):
			var actual_row := 7 - display_row if _board_flipped else display_row
			var actual_col := 7 - display_col if _board_flipped else display_col
			var square := actual_row * 8 + actual_col
			var button := Button.new()
			button.custom_minimum_size = Vector2(71.75, 71.75)
			button.size = Vector2(71.75, 71.75)
			button.focus_mode = Control.FOCUS_NONE
			button.add_theme_font_size_override("font_size", 43)
			button.add_theme_color_override("font_color", Color("f8f8ee"))
			button.add_theme_color_override("font_hover_color", Color("ffffff"))
			button.add_theme_color_override("font_pressed_color", Color("ffffff"))
			button.pressed.connect(_on_square_clicked.bind(square))
			board_grid.add_child(button)
			board_buttons[square] = button
	var board_side := _panel(page_root, Rect2(692, 110, 838, 620), Color("111a1e"))
	var current_label := _label(board_side, "COACH SESSION   /   GAME %03d" % _game_number, 10, GREEN)
	current_label.position = Vector2(24, 18)
	current_label.size = Vector2(420, 18)
	turn_label = _label(board_side, "WHITE TO MOVE", 23, TEXT)
	turn_label.position = Vector2(23, 43)
	turn_label.size = Vector2(450, 35)
	status_label = _label(board_side, "Select one of your pieces to see legal moves.", 11, MUTED)
	status_label.position = Vector2(24, 83)
	status_label.size = Vector2(760, 20)
	var divider := ColorRect.new()
	divider.color = Color("2a3733")
	divider.position = Vector2(23, 117)
	divider.size = Vector2(788, 1)
	board_side.add_child(divider)
	var coach_card := _panel(board_side, Rect2(22, 137, 790, 117), Color("172328"))
	coach_avatar_bg = _panel(coach_card, Rect2(16, 17, 68, 68), Color("4b87bd"))
	coach_avatar_bg.add_theme_stylebox_override("panel", _avatar_style(Color("4b87bd")))
	coach_avatar_label = _label(coach_card, "D", 24, TEXT)
	coach_avatar_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coach_avatar_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	coach_avatar_label.position = Vector2(16, 17)
	coach_avatar_label.size = Vector2(68, 68)
	coach_name_label = _label(coach_card, "Coach David", 17, TEXT)
	coach_name_label.position = Vector2(100, 17)
	coach_name_label.size = Vector2(400, 27)
	coach_tag_label = _label(coach_card, "THE FOUNDATIONS", 9, GREEN)
	coach_tag_label.position = Vector2(101, 49)
	coach_tag_label.size = Vector2(340, 18)
	var change_coach := _button(coach_card, "CHANGE COACH", false, 9)
	change_coach.position = Vector2(604, 26)
	change_coach.size = Vector2(160, 42)
	change_coach.pressed.connect(_show_page.bind("coaches"))
	var level_text := _label(board_side, "OPPONENT LEVEL", 9, MUTED)
	level_text.position = Vector2(24, 270)
	level_text.size = Vector2(150, 17)
	level_label = _label(board_side, "LEVEL 02  ·  CASUAL  ·  ~500", 10, TEXT)
	level_label.position = Vector2(595, 270)
	level_label.size = Vector2(205, 17)
	level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	level_slider = HSlider.new()
	level_slider.position = Vector2(24, 293)
	level_slider.size = Vector2(780, 22)
	level_slider.min_value = 1
	level_slider.max_value = 10
	level_slider.step = 1
	level_slider.value = _coach_level
	level_slider.value_changed.connect(_set_level)
	board_side.add_child(level_slider)
	grade_label = _label(board_side, "MOVE FEEDBACK  ·  READY", 10, GOLD)
	grade_label.position = Vector2(24, 331)
	grade_label.size = Vector2(325, 18)
	coach_message_label = _label(board_side, "Welcome. Make a move and I’ll explain the position.", 12, TEXT)
	coach_message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coach_message_label.position = Vector2(24, 357)
	coach_message_label.size = Vector2(780, 57)
	var move_title := _label(board_side, "MOVES", 9, GREEN)
	move_title.position = Vector2(24, 437)
	move_title.size = Vector2(150, 17)
	var flip_button := _button(board_side, "FLIP BOARD", false, 9)
	flip_button.position = Vector2(668, 427)
	flip_button.size = Vector2(136, 34)
	flip_button.pressed.connect(_flip_board)
	var list_box := _panel(board_side, Rect2(22, 463, 790, 133), Color("0d1519"))
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(10, 8)
	scroll.size = Vector2(770, 116)
	list_box.add_child(scroll)
	move_list = RichTextLabel.new()
	move_list.fit_content = true
	move_list.scroll_active = true
	move_list.bbcode_enabled = true
	move_list.add_theme_font_size_override("normal_font_size", 11)
	move_list.add_theme_color_override("default_color", TEXT)
	move_list.custom_minimum_size = Vector2(748, 100)
	scroll.add_child(move_list)
	var reset_button := _button(board_side, "RESTART THIS GAME", false, 10)
	reset_button.position = Vector2(24, 566)
	reset_button.size = Vector2(180, 36)
	reset_button.pressed.connect(_new_game)
	var disclaimer := _label(board_side, "Built-in coaching uses a lightweight local engine. It is for practice, not tournament adjudication.", 9, MUTED)
	disclaimer.position = Vector2(220, 575)
	disclaimer.size = Vector2(578, 20)
	_set_level(float(_coach_level))
	if core.game_status() != "PLAYING":
		_update_status()


func _on_square_clicked(square: int) -> void:
	var state: String = core.game_status()
	if _waiting_for_coach or state.begins_with("WHITE WINS") or state.begins_with("BLACK WINS") or state.begins_with("DRAW"):
		return
	if not core.white_to_move:
		return
	if _selected_square >= 0:
		for move in _selected_moves:
			if int(move["to"]) == square:
				var san: String = core.move_to_notation(move)
				var feedback: Dictionary = core.evaluate_move_quality(move)
				core.make_move(move, str(feedback["grade"]))
				_last_move = {"from": int(move["from"]), "to": int(move["to"])}
				_selected_square = -1
				_selected_moves.clear()
				grade_label.text = "MOVE FEEDBACK  ·  " + str(feedback["grade"])
				grade_label.add_theme_color_override("font_color", _grade_color(str(feedback["grade"])))
				_update_coach_panel(COACHES.feedback_line(_coach_index, str(feedback["grade"]), san, int(feedback["loss"])))
				_refresh_board()
				_update_move_list()
				_update_status()
				if core.game_status() == "PLAYING" or core.game_status() == "CHECK":
					_waiting_for_coach = true
					status_label.text = "%s is thinking…" % COACHES.COACHES[_coach_index]["name"]
					_play_coach_move.call_deferred()
				return
	if core.piece_at(square) != "." and core.piece_at(square) == core.piece_at(square).to_upper():
		_selected_square = square
		_selected_moves = core.legal_moves(square)
	else:
		_selected_square = -1
		_selected_moves.clear()
	_refresh_board()


func _play_coach_move() -> void:
	var generation := _game_generation
	await get_tree().create_timer(0.24).timeout
	if generation != _game_generation or not is_instance_valid(core) or core.white_to_move:
		_waiting_for_coach = false
		return
	var move: Dictionary = core.choose_move(_coach_level)
	if move.is_empty():
		_waiting_for_coach = false
		_update_status()
		return
	var san: String = core.move_to_notation(move)
	core.make_move(move, "COACH")
	_last_move = {"from": int(move["from"]), "to": int(move["to"])}
	_waiting_for_coach = false
	grade_label.text = "COACH MOVE  ·  " + COACHES.LEVEL_NAMES[_coach_level - 1]
	grade_label.add_theme_color_override("font_color", GREEN)
	_update_coach_panel("I played %s. I’m watching for %s in your reply." % [san, COACHES.COACHES[_coach_index]["focus"].to_lower()])
	_refresh_board()
	_update_move_list()
	_update_status()


func _refresh_board() -> void:
	if board_grid == null:
		return
	var legal_targets: Dictionary = {}
	for move in _selected_moves:
		legal_targets[int(move["to"])] = true
	for square in range(64):
		var button := board_buttons[square]
		if button == null:
			continue
		var piece: String = core.piece_at(square)
		button.text = str(PIECE_GLYPHS.get(piece, ""))
		var row := int(square / 8)
		var col := square % 8
		var light := (row + col) % 2 == 0
		var base := Color("a7bda9") if light and not _dark_board else (Color("4d7861") if not light and not _dark_board else (Color("9e9d89") if light else Color("515a4c")))
		var fill := base
		if square == _selected_square:
			fill = Color("d8b858")
		elif square == int(_last_move.get("from", -1)) or square == int(_last_move.get("to", -1)):
			fill = Color("c6a953") if light else Color("8a783f")
		elif legal_targets.has(square):
			fill = Color("79a986") if light else Color("477656")
		var normal := StyleBoxFlat.new()
		normal.bg_color = fill
		normal.corner_radius_top_left = 0
		normal.corner_radius_top_right = 0
		normal.corner_radius_bottom_left = 0
		normal.corner_radius_bottom_right = 0
		var hover := normal.duplicate() as StyleBoxFlat
		hover.bg_color = fill.lightened(0.08)
		button.add_theme_stylebox_override("normal", normal)
		button.add_theme_stylebox_override("hover", hover)
		button.add_theme_stylebox_override("pressed", normal)
		if piece != ".":
			var color := Color("f8f8ed") if piece == piece.to_upper() else Color("202820")
			button.add_theme_color_override("font_color", color)
			button.add_theme_color_override("font_hover_color", color)
		else:
			button.add_theme_color_override("font_color", Color("eff7ee"))


func _update_status() -> void:
	var state: String = core.game_status()
	if turn_label != null:
		if state.begins_with("WHITE WINS") or state.begins_with("BLACK WINS") or state.begins_with("DRAW"):
			turn_label.text = state
			turn_label.add_theme_font_size_override("font_size", 17)
			status_label.text = "Start another game whenever you’re ready."
		elif state == "CHECK":
			turn_label.text = ("WHITE" if core.white_to_move else "BLACK") + " IS IN CHECK"
			status_label.text = "Find a legal way to move your king, block, or capture the attacker."
		else:
			turn_label.text = "YOUR TURN" if core.white_to_move else "COACH TO MOVE"
			status_label.text = "Select a piece. Legal destinations light up on the board." if core.white_to_move else "The coach is calculating a reply."
		turn_label.add_theme_font_size_override("font_size", 22)
		if _page == "play":
			_refresh_board()


func _update_move_list() -> void:
	if move_list == null:
		return
	var rows: Array[String] = []
	for index in range(0, core.move_log.size(), 2):
		var white_move: Dictionary = core.move_log[index]
		var white_text := "[color=#eef2ed]%s[/color]" % white_move["notation"]
		if str(white_move["quality"]) != "":
			white_text += "  [color=#e2bd70]%s[/color]" % white_move["quality"]
		var black_text := ""
		if index + 1 < core.move_log.size():
			var black_move: Dictionary = core.move_log[index + 1]
			black_text = "     [color=#a4b6ab]%s[/color]" % black_move["notation"]
		rows.append("[color=#719880]%02d.[/color]  %s%s" % [int(index / 2) + 1, white_text, black_text])
	move_list.text = "\n".join(PackedStringArray(rows)) if not rows.is_empty() else "[color=#9aa9a0]Your moves and coach replies will appear here.[/color]"


func _update_coach_panel(message: String) -> void:
	if coach_message_label == null:
		return
	var coach: Dictionary = COACHES.COACHES[_coach_index]
	coach_name_label.text = str(coach["name"])
	coach_tag_label.text = str(coach["tag"]) + "   ·   " + str(coach["focus"])
	coach_avatar_label.text = str(coach["initials"])
	coach_avatar_bg.add_theme_stylebox_override("panel", _avatar_style(coach["color"]))
	coach_message_label.text = message


func _set_level(value: float) -> void:
	_coach_level = clampi(int(value), 1, 10)
	if level_label != null:
		level_label.text = "LEVEL %02d  ·  %s  ·  ~%d" % [_coach_level, COACHES.LEVEL_NAMES[_coach_level - 1], COACHES.LEVEL_RATINGS[_coach_level - 1]]
	_save_settings()


func _new_game() -> void:
	_game_generation += 1
	_game_number += 1
	core = CORE_SCRIPT.new()
	_selected_square = -1
	_selected_moves.clear()
	_last_move = {"from": -1, "to": -1}
	_waiting_for_coach = false
	grade_label.text = "MOVE FEEDBACK  ·  READY"
	grade_label.add_theme_color_override("font_color", GOLD)
	_update_coach_panel("Fresh board. Take your time and look for checks, captures, and threats.")
	_refresh_board()
	_update_move_list()
	_update_status()


func _flip_board() -> void:
	_board_flipped = not _board_flipped
	if _page == "play":
		_show_page("play")
		_refresh_board()
		_update_move_list()
		_update_status()
		_update_coach_panel("The board is flipped. The position and game are unchanged.")


func _build_coaches_page() -> void:
	var title := _label(page_root, "YOUR COACH TEAM", 30, TEXT)
	title.position = Vector2(38, 18)
	title.size = Vector2(470, 43)
	var sub := _label(page_root, "Pick a guide, set a level, and start an unlimited offline game.", 12, MUTED)
	sub.position = Vector2(40, 63)
	sub.size = Vector2(620, 22)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(38, 108)
	scroll.size = Vector2(1485, 655)
	page_root.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	scroll.add_child(grid)
	for index in range(COACHES.COACHES.size()):
		var coach: Dictionary = COACHES.COACHES[index]
		var card := Button.new()
		card.custom_minimum_size = Vector2(477, 124)
		card.alignment = HORIZONTAL_ALIGNMENT_LEFT
		card.text = ""
		card.focus_mode = Control.FOCUS_NONE
		var style := StyleBoxFlat.new()
		style.bg_color = Color("172328") if index != _coach_index else Color("21352d")
		style.border_color = GREEN if index == _coach_index else Color("304039")
		style.border_width_left = 2 if index == _coach_index else 1
		style.border_width_top = 1
		style.border_width_right = 1
		style.border_width_bottom = 1
		style.corner_radius_top_left = 5
		style.corner_radius_top_right = 5
		style.corner_radius_bottom_left = 5
		style.corner_radius_bottom_right = 5
		card.add_theme_stylebox_override("normal", style)
		card.add_theme_stylebox_override("hover", style)
		card.pressed.connect(_choose_coach.bind(index))
		grid.add_child(card)
		var avatar_back := _panel(card, Rect2(18, 24, 62, 62), coach["color"])
		avatar_back.add_theme_stylebox_override("panel", _avatar_style(coach["color"]))
		var avatar := _label(card, str(coach["initials"]), 18, TEXT)
		avatar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		avatar.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		avatar.position = Vector2(18, 24)
		avatar.size = Vector2(62, 62)
		var name := _label(card, str(coach["name"]), 15, TEXT)
		name.position = Vector2(98, 20)
		name.size = Vector2(350, 26)
		var tag := _label(card, str(coach["tag"]), 9, GREEN)
		tag.position = Vector2(100, 52)
		tag.size = Vector2(335, 18)
		var focus := _label(card, str(coach["focus"]) + "   ·   " + str(coach["tone"]), 10, MUTED)
		focus.position = Vector2(99, 78)
		focus.size = Vector2(345, 19)
	var back := _button(page_root, "BACK TO GAME", false, 10)
	back.position = Vector2(38, 778)
	back.size = Vector2(170, 42)
	back.pressed.connect(_show_page.bind("play"))


func _choose_coach(index: int) -> void:
	_coach_index = clampi(index, 0, COACHES.COACHES.size() - 1)
	_save_settings()
	_show_page("play")
	_update_coach_panel("I’m ready. Make a move, then we’ll look at what changed.")


func _build_review_page() -> void:
	var title := _label(page_root, "GAME REVIEW", 30, TEXT)
	title.position = Vector2(38, 18)
	title.size = Vector2(430, 43)
	var sub := _label(page_root, "Move grades and notation for your current practice game.", 12, MUTED)
	sub.position = Vector2(40, 63)
	sub.size = Vector2(620, 22)
	var panel := _panel(page_root, Rect2(38, 110, 1000, 620), Color("131e22"))
	var moves_label := _label(panel, "MOVES PLAYED", 10, GREEN)
	moves_label.position = Vector2(24, 22)
	moves_label.size = Vector2(250, 20)
	var list := RichTextLabel.new()
	list.bbcode_enabled = true
	list.position = Vector2(24, 57)
	list.size = Vector2(950, 520)
	list.add_theme_font_size_override("normal_font_size", 14)
	list.add_theme_color_override("default_color", TEXT)
	var rows: Array[String] = []
	for index in range(core.move_log.size()):
		var item: Dictionary = core.move_log[index]
		var side := "WHITE" if index % 2 == 0 else "COACH"
		var grade := str(item["quality"])
		var grade_text := "  ·  " + grade if grade != "" else ""
		rows.append("[color=#719880]%02d.[/color]  [color=#9aa9a0]%-6s[/color]  [b]%s[/b][color=#e2bd70]%s[/color]" % [int(index / 2) + 1, side, item["notation"], grade_text])
	list.text = "\n\n".join(PackedStringArray(rows)) if not rows.is_empty() else "[color=#9aa9a0]No moves yet. Play a game and every turn will appear here.[/color]"
	panel.add_child(list)
	var note := _panel(page_root, Rect2(1070, 110, 450, 235), Color("172328"))
	var note_title := _label(note, "HOW GRADES WORK", 11, GREEN)
	note_title.position = Vector2(20, 20)
	note_title.size = Vector2(350, 20)
	var note_body := _label(note, "The local analysis compares your move with a shallow search of the position.\n\nIt marks blunders, mistakes, inaccuracies, good moves, best moves, and rare brilliant moves.", 12, TEXT)
	note_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note_body.position = Vector2(20, 57)
	note_body.size = Vector2(407, 158)
	var new_game := _button(page_root, "START ANOTHER GAME", true, 11)
	new_game.position = Vector2(1070, 377)
	new_game.size = Vector2(280, 50)
	new_game.pressed.connect(func() -> void:
		_new_game()
		_show_page("play")
	)


func _build_settings_page() -> void:
	var title := _label(page_root, "SETTINGS", 30, TEXT)
	title.position = Vector2(38, 18)
	title.size = Vector2(430, 43)
	var sub := _label(page_root, "A few options for your offline practice setup.", 12, MUTED)
	sub.position = Vector2(40, 63)
	sub.size = Vector2(620, 22)
	var appearance := _panel(page_root, Rect2(38, 110, 720, 228), Color("131e22"))
	var board_title := _label(appearance, "BOARD APPEARANCE", 11, GREEN)
	board_title.position = Vector2(22, 19)
	board_title.size = Vector2(250, 20)
	var classic := _button(appearance, "SAGE CLASSIC", not _dark_board, 10)
	classic.position = Vector2(22, 63)
	classic.size = Vector2(205, 48)
	classic.pressed.connect(func() -> void:
		_dark_board = false
		_show_page("settings")
	)
	var night := _button(appearance, "STONE NIGHT", _dark_board, 10)
	night.position = Vector2(244, 63)
	night.size = Vector2(205, 48)
	night.pressed.connect(func() -> void:
		_dark_board = true
		_show_page("settings")
	)
	var sound_note := _label(appearance, "The game is silent and works offline. Games and move feedback have no daily limit.", 11, MUTED)
	sound_note.position = Vector2(23, 137)
	sound_note.size = Vector2(650, 38)
	var controls := _panel(page_root, Rect2(38, 364, 720, 240), Color("131e22"))
	var controls_title := _label(controls, "BOARD CONTROLS", 11, GREEN)
	controls_title.position = Vector2(22, 19)
	controls_title.size = Vector2(250, 20)
	var controls_body := _label(controls, "Click a piece to view legal squares. Click a highlighted square to move.\n\nPromotion automatically chooses a queen. Castling and en passant are supported. Use Flip Board to switch the view.", 12, TEXT)
	controls_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	controls_body.position = Vector2(23, 61)
	controls_body.size = Vector2(660, 140)
	var back := _button(page_root, "BACK TO GAME", false, 10)
	back.position = Vector2(38, 645)
	back.size = Vector2(175, 45)
	back.pressed.connect(_show_page.bind("play"))


func _grade_color(grade: String) -> Color:
	if grade == "BRILLIANT" or grade == "GREAT":
		return Color("74d5a0")
	if grade == "BLUNDER":
		return Color("ed7774")
	if grade == "MISTAKE" or grade == "INACCURACY":
		return Color("e0a961")
	return GOLD


func _avatar_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = 31
	style.corner_radius_top_right = 31
	style.corner_radius_bottom_left = 31
	style.corner_radius_bottom_right = 31
	return style


func _style_nav_button(button: Button, active: bool) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("1b292e") if active else Color(0, 0, 0, 0)
	style.border_color = GREEN if active else Color(0, 0, 0, 0)
	style.border_width_left = 3 if active else 0
	style.corner_radius_top_left = 3
	style.corner_radius_top_right = 3
	style.corner_radius_bottom_left = 3
	style.corner_radius_bottom_right = 3
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", style)
	button.add_theme_stylebox_override("pressed", style)
	button.add_theme_color_override("font_color", TEXT if active else MUTED)
	button.add_theme_color_override("font_hover_color", TEXT)


func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		_coach_index = clampi(int(config.get_value("coach", "index", 0)), 0, COACHES.COACHES.size() - 1)
		_coach_level = clampi(int(config.get_value("coach", "level", 2)), 1, 10)


func _save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("coach", "index", _coach_index)
	config.set_value("coach", "level", _coach_level)
	config.save(SETTINGS_PATH)


func _label(parent: Control, value: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.clip_text = true
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func _panel(parent: Control, rect: Rect2, color: Color) -> Panel:
	var panel := Panel.new()
	panel.position = rect.position
	panel.size = rect.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color("2a3934")
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.corner_radius_top_left = 4
	style.corner_radius_top_right = 4
	style.corner_radius_bottom_left = 4
	style.corner_radius_bottom_right = 4
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	return panel


func _button(parent: Control, value: String, primary: bool, font_size: int) -> Button:
	var button := Button.new()
	button.text = value
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", TEXT)
	button.add_theme_color_override("font_hover_color", TEXT)
	var style := StyleBoxFlat.new()
	style.bg_color = GREEN if primary else Color("19252a")
	style.border_color = GREEN if primary else Color("34443e")
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.corner_radius_top_left = 4
	style.corner_radius_top_right = 4
	style.corner_radius_bottom_left = 4
	style.corner_radius_bottom_right = 4
	var hover := style.duplicate() as StyleBoxFlat
	hover.bg_color = Color("7db58d") if primary else Color("223239")
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", style)
	parent.add_child(button)
	return button
