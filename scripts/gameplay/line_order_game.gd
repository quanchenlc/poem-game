extends Control
## 木板拼诗：把打乱的诗句木板按正确顺序装入凹槽。

signal solved(poem_id: String)
signal reshuffled

const BoardPieceScript = preload("res://scripts/gameplay/board_piece.gd")

@onready var status_label: Label = %StatusLabel
@onready var slots_box: VBoxContainer = %SlotsBox
@onready var tray_box: VBoxContainer = %TrayBox
@onready var check_button: Button = %CheckButton
@onready var shuffle_button: Button = %ShuffleButton
@onready var celebration: CPUParticles2D = %Celebration

var poem_id: String = ""
var correct_lines: PackedStringArray = PackedStringArray()
var _slot_hosts: Array[PanelContainer] = []
var _slot_pieces: Array = []
var _busy: bool = false


func _ready() -> void:
	check_button.pressed.connect(_on_check_pressed)
	shuffle_button.pressed.connect(_on_shuffle_pressed)
	celebration.emitting = false
	resized.connect(_reposition_celebration)
	_reposition_celebration()
	_style_action_buttons()
	if not poem_id.is_empty() or not GameState.current_poem_id.is_empty():
		var id := poem_id if not poem_id.is_empty() else GameState.current_poem_id
		setup_from_poem_id(id)


func _reposition_celebration() -> void:
	celebration.position = Vector2(size.x * 0.5, size.y * 0.28)


func _style_action_buttons() -> void:
	for btn in [check_button, shuffle_button]:
		var normal := StyleBoxFlat.new()
		normal.bg_color = Palette.BUTTON
		normal.set_corner_radius_all(8)
		normal.set_border_width_all(2)
		normal.border_color = Palette.WOOD_EDGE
		var hover := normal.duplicate()
		hover.bg_color = Palette.BUTTON_HOVER
		btn.add_theme_stylebox_override("normal", normal)
		btn.add_theme_stylebox_override("hover", hover)
		btn.add_theme_stylebox_override("pressed", hover)
		btn.add_theme_color_override("font_color", Palette.INK)
		btn.add_theme_font_size_override("font_size", 20)


func setup_from_poem_id(id: String) -> void:
	poem_id = id
	var poem := PoemRepository.get_poem(id)
	var lines: Array = poem.get("lines", [])
	correct_lines = PackedStringArray()
	for line in lines:
		correct_lines.append(String(line))
	_rebuild()


func _rebuild() -> void:
	_busy = false
	celebration.emitting = false
	_clear_container(slots_box)
	_clear_container(tray_box)
	_slot_hosts.clear()
	_slot_pieces.clear()

	if correct_lines.is_empty():
		status_label.text = "这首诗没有可拼的句子。"
		return

	status_label.text = "点木板装进凹槽，顺序要对才能拼成诗。"
	status_label.add_theme_color_override("font_color", Palette.INK_SOFT)

	for i in correct_lines.size():
		var host := _make_slot(i)
		slots_box.add_child(host)
		_slot_hosts.append(host)
		_slot_pieces.append(null)

	var order: Array[int] = []
	for i in correct_lines.size():
		order.append(i)
	order.shuffle()
	if _is_same_order(order) and order.size() > 1:
		var a := order[0]
		order[0] = order[order.size() - 1]
		order[order.size() - 1] = a

	for i in order:
		var piece: BoardPiece = BoardPieceScript.new()
		piece.setup(i, correct_lines[i])
		piece.board_pressed.connect(_on_tray_piece_pressed)
		tray_box.add_child(piece)

	_update_buttons()


func _make_slot(index: int) -> PanelContainer:
	var host := PanelContainer.new()
	host.custom_minimum_size = Vector2(0, 72)
	host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.mouse_filter = Control.MOUSE_FILTER_STOP

	var style := StyleBoxFlat.new()
	style.bg_color = Palette.SLOT
	style.border_color = Palette.SLOT_EDGE
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.content_margin_left = 8
	style.content_margin_top = 6
	style.content_margin_right = 8
	style.content_margin_bottom = 6
	host.add_theme_stylebox_override("panel", style)

	var row := HBoxContainer.new()
	row.name = "Row"
	row.add_theme_constant_override("separation", 8)
	host.add_child(row)

	var badge := Label.new()
	badge.text = str(index + 1)
	badge.custom_minimum_size = Vector2(28, 0)
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_theme_color_override("font_color", Palette.INK_SOFT)
	badge.add_theme_font_size_override("font_size", 20)
	row.add_child(badge)

	var drop := MarginContainer.new()
	drop.name = "Drop"
	drop.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	drop.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(drop)

	var placeholder := Label.new()
	placeholder.name = "Placeholder"
	placeholder.text = "空木槽"
	placeholder.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	placeholder.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	placeholder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	placeholder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	placeholder.add_theme_color_override("font_color", Palette.SLOT_EDGE)
	placeholder.add_theme_font_size_override("font_size", 18)
	drop.add_child(placeholder)

	host.gui_input.connect(_on_slot_gui_input.bind(index))
	return host


func _on_slot_gui_input(event: InputEvent, slot_index: int) -> void:
	if _busy:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		# 点空槽无效；点有木板的槽在木板自身处理
		if _slot_pieces[slot_index] == null:
			status_label.text = "先点下面托盘里的木板。"


func _on_tray_piece_pressed(piece: BoardPiece) -> void:
	if _busy or piece.locked:
		return
	var empty := _first_empty_slot()
	if empty < 0:
		status_label.text = "凹槽已满，点槽里的木板可以拿下来。"
		return
	_place_piece_in_slot(piece, empty)


func _place_piece_in_slot(piece: BoardPiece, slot_index: int) -> void:
	if piece.get_parent():
		piece.get_parent().remove_child(piece)

	var drop := _find_drop(_slot_hosts[slot_index])
	var placeholder := drop.get_node_or_null("Placeholder")
	if placeholder:
		placeholder.visible = false

	piece.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	piece.size_flags_vertical = Control.SIZE_EXPAND_FILL
	piece.custom_minimum_size = Vector2(0, 56)

	_disconnect_board_signals(piece)
	piece.board_pressed.connect(_on_slotted_piece_pressed.bind(slot_index))
	drop.add_child(piece)
	_slot_pieces[slot_index] = piece
	_update_buttons()

	if _first_empty_slot() < 0:
		_try_auto_check()


func _on_slotted_piece_pressed(piece: BoardPiece, slot_index: int) -> void:
	if piece.locked or _busy:
		return
	_return_slot_to_tray(slot_index)


func _return_slot_to_tray(slot_index: int) -> void:
	if _busy:
		return
	var piece: Variant = _slot_pieces[slot_index]
	if piece == null:
		return
	var board: BoardPiece = piece
	_slot_pieces[slot_index] = null
	if board.get_parent():
		board.get_parent().remove_child(board)

	var drop := _find_drop(_slot_hosts[slot_index])
	var placeholder := drop.get_node_or_null("Placeholder")
	if placeholder:
		placeholder.visible = true

	_disconnect_board_signals(board)
	board.board_pressed.connect(_on_tray_piece_pressed)
	board.custom_minimum_size = Vector2(0, 64)
	tray_box.add_child(board)
	status_label.text = "木板已拿回托盘，继续拼吧。"
	status_label.add_theme_color_override("font_color", Palette.INK_SOFT)
	_update_buttons()


func _disconnect_board_signals(piece: BoardPiece) -> void:
	for conn in piece.board_pressed.get_connections():
		piece.board_pressed.disconnect(conn.callable)


func _find_drop(host: PanelContainer) -> MarginContainer:
	var row := host.get_node_or_null("Row")
	if row:
		var drop: MarginContainer = row.get_node_or_null("Drop")
		if drop:
			return drop
	push_error("slot drop not found")
	return MarginContainer.new()


func _first_empty_slot() -> int:
	for i in _slot_pieces.size():
		if _slot_pieces[i] == null:
			return i
	return -1


func _filled_count() -> int:
	var n := 0
	for p in _slot_pieces:
		if p != null:
			n += 1
	return n


func _current_order_correct() -> bool:
	for i in _slot_pieces.size():
		var piece: Variant = _slot_pieces[i]
		if piece == null:
			return false
		if (piece as BoardPiece).line_index != i:
			return false
	return true


func _is_same_order(order: Array[int]) -> bool:
	for i in order.size():
		if order[i] != i:
			return false
	return true


func _update_buttons() -> void:
	var full := _filled_count() == correct_lines.size() and correct_lines.size() > 0
	check_button.disabled = (not full) or (_busy and _current_order_correct())
	shuffle_button.disabled = false


func _try_auto_check() -> void:
	_on_check_pressed()


func _on_check_pressed() -> void:
	if _busy and _current_order_correct():
		return
	if _filled_count() != correct_lines.size():
		status_label.text = "先把木板都装进凹槽。"
		return

	if _current_order_correct():
		_on_success()
	else:
		_on_wrong()


func _on_wrong() -> void:
	status_label.text = "顺序还不对，点凹槽里的木板拿下来再试。"
	status_label.add_theme_color_override("font_color", Palette.WARN)
	var tween := create_tween()
	var base_x := position.x
	tween.tween_property(self, "position:x", base_x + 8.0, 0.04)
	tween.tween_property(self, "position:x", base_x - 8.0, 0.04)
	tween.tween_property(self, "position:x", base_x + 6.0, 0.04)
	tween.tween_property(self, "position:x", base_x, 0.04)


func _on_success() -> void:
	_busy = true
	_update_buttons()
	status_label.text = "拼好了！先贤的诗句装齐啦。"
	status_label.add_theme_color_override("font_color", Palette.SUCCESS)

	for piece in _slot_pieces:
		if piece != null:
			(piece as BoardPiece).set_locked(true)

	celebration.restart()
	celebration.emitting = true
	GameState.mark_completed(poem_id, true)
	solved.emit(poem_id)


func _on_shuffle_pressed() -> void:
	_busy = false
	status_label.add_theme_color_override("font_color", Palette.INK_SOFT)
	_rebuild()
	reshuffled.emit()


func _clear_container(node: Node) -> void:
	for child in node.get_children():
		child.queue_free()
