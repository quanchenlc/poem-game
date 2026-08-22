extends Control
## 侠客逐字击破：按顺序猜字，猜对则侠客出剑收下该字，拼完整首诗。

signal solved(poem_id: String)
signal restarted

const SwordsmanScript = preload("res://scripts/gameplay/swordsman_actor.gd")

@onready var status_label: Label = %StatusLabel
@onready var poem_box: VBoxContainer = %PoemBox
@onready var choices_box: HFlowContainer = %ChoicesBox
@onready var stage: Control = %Stage
@onready var enemy_label: Label = %EnemyLabel
@onready var restart_button: Button = %RestartButton
@onready var celebration: CPUParticles2D = %Celebration

var poem_id: String = ""
## 每个元素: { "ch": String, "punct": bool, "revealed": bool }
var _tokens: Array[Dictionary] = []
var _char_indices: Array[int] = []  # 需要猜的字在 _tokens 中的下标
var _cursor: int = 0  # 在 _char_indices 中的进度
var _busy: bool = false
var _swordsman: Control
var _token_labels: Array[Label] = []
var _all_chars: PackedStringArray = PackedStringArray()


func _ready() -> void:
	restart_button.pressed.connect(_on_restart_pressed)
	celebration.emitting = false
	_style_restart()
	_style_enemy_panel()
	resized.connect(_reposition_fx)
	_reposition_fx()
	_spawn_swordsman()
	if not poem_id.is_empty() or not GameState.current_poem_id.is_empty():
		var id := poem_id if not poem_id.is_empty() else GameState.current_poem_id
		setup_from_poem_id(id)


func _style_enemy_panel() -> void:
	var panel: PanelContainer = stage.get_node("EnemyPanel")
	var style := StyleBoxFlat.new()
	style.bg_color = Palette.PANEL
	style.border_color = Palette.WARN
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.content_margin_left = 10
	style.content_margin_top = 8
	style.content_margin_right = 10
	style.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", style)


func _style_restart() -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Palette.BUTTON
	normal.set_corner_radius_all(8)
	normal.set_border_width_all(2)
	normal.border_color = Palette.WOOD_EDGE
	var hover := normal.duplicate()
	hover.bg_color = Palette.BUTTON_HOVER
	restart_button.add_theme_stylebox_override("normal", normal)
	restart_button.add_theme_stylebox_override("hover", hover)
	restart_button.add_theme_stylebox_override("pressed", hover)
	restart_button.add_theme_color_override("font_color", Palette.INK)


func _spawn_swordsman() -> void:
	_swordsman = SwordsmanScript.new()
	_swordsman.name = "Swordsman"
	_swordsman.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_swordsman.offset_left = 8
	_swordsman.offset_top = -170
	_swordsman.offset_right = 128
	_swordsman.offset_bottom = -10
	stage.add_child(_swordsman)
	_swordsman.slash_finished.connect(_on_slash_finished)


func _reposition_fx() -> void:
	celebration.position = Vector2(size.x * 0.62, size.y * 0.22)


func setup_from_poem_id(id: String) -> void:
	poem_id = id
	var poem := PoemRepository.get_poem(id)
	var lines: Array = poem.get("lines", [])
	_build_tokens(lines)
	_rebuild_ui()


func _build_tokens(lines: Array) -> void:
	_tokens.clear()
	_char_indices.clear()
	_all_chars = PackedStringArray()
	for line in lines:
		var text := String(line)
		for i in text.length():
			var ch := text.substr(i, 1)
			var punct := _is_punct(ch)
			_tokens.append({"ch": ch, "punct": punct, "revealed": punct})
			if not punct:
				_char_indices.append(_tokens.size() - 1)
				_all_chars.append(ch)
		# 行末换行标记（仅 UI）
		_tokens.append({"ch": "\n", "punct": true, "revealed": true, "break": true})


func _is_punct(ch: String) -> bool:
	const PUNCT := "，。！？、；：“”‘’（）【】《》—…·,.!?;:()[]<>\"'"
	return PUNCT.find(ch) >= 0 or ch.strip_edges().is_empty()


func _rebuild_ui() -> void:
	_busy = false
	_cursor = 0
	celebration.emitting = false
	_clear(poem_box)
	_clear(choices_box)
	_token_labels.clear()

	if _char_indices.is_empty():
		status_label.text = "这首诗没有可猜的字。"
		enemy_label.text = ""
		return

	status_label.text = "猜下一个字，侠客会一剑把它收下。"
	status_label.add_theme_color_override("font_color", Palette.INK_SOFT)

	var line_row: HFlowContainer = null
	for token in _tokens:
		if bool(token.get("break", false)):
			line_row = null
			continue
		if line_row == null:
			line_row = HFlowContainer.new()
			line_row.add_theme_constant_override("h_separation", 4)
			line_row.add_theme_constant_override("v_separation", 4)
			poem_box.add_child(line_row)
		var lab := Label.new()
		lab.custom_minimum_size = Vector2(36, 40)
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lab.add_theme_font_size_override("font_size", 26)
		lab.add_theme_color_override("font_color", Palette.INK)
		if bool(token["punct"]):
			lab.text = String(token["ch"])
		elif bool(token["revealed"]):
			lab.text = String(token["ch"])
		else:
			lab.text = "□"
			lab.add_theme_color_override("font_color", Palette.SLOT_EDGE)
		line_row.add_child(lab)
		_token_labels.append(lab)

	_refresh_enemy()
	_rebuild_choices()


func _current_token_index() -> int:
	if _cursor >= _char_indices.size():
		return -1
	return _char_indices[_cursor]


func _target_char() -> String:
	var ti := _current_token_index()
	if ti < 0:
		return ""
	return String(_tokens[ti]["ch"])


func _refresh_enemy() -> void:
	var ch := _target_char()
	if ch.is_empty():
		enemy_label.text = "胜"
		enemy_label.add_theme_color_override("font_color", Palette.SUCCESS)
		return
	enemy_label.text = ch
	enemy_label.add_theme_color_override("font_color", Palette.WARN)


func _rebuild_choices() -> void:
	_clear(choices_box)
	var target := _target_char()
	if target.is_empty() or _busy:
		return

	var options: Array[String] = [target]
	var pool: Array[String] = []
	for c in _all_chars:
		if c != target and not pool.has(c):
			pool.append(c)
	pool.shuffle()
	for c in pool:
		if options.size() >= 4:
			break
		options.append(c)
	# 不够则补常见字
	const EXTRA := ["月", "风", "花", "山", "水", "春", "夜", "人"]
	for c in EXTRA:
		if options.size() >= 4:
			break
		if not options.has(c):
			options.append(c)
	options.shuffle()

	for ch in options:
		var btn := Button.new()
		btn.text = ch
		btn.custom_minimum_size = Vector2(72, 64)
		btn.add_theme_font_size_override("font_size", 28)
		_style_choice(btn)
		btn.pressed.connect(_on_choice_pressed.bind(ch))
		choices_box.add_child(btn)


func _style_choice(btn: Button) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Palette.WOOD
	normal.border_color = Palette.WOOD_EDGE
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(8)
	var hover := normal.duplicate()
	hover.bg_color = Palette.EARTH_LIGHT
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.add_theme_color_override("font_color", Palette.INK)


func _on_choice_pressed(ch: String) -> void:
	if _busy:
		return
	var target := _target_char()
	if target.is_empty():
		return
	if ch == target:
		_busy = true
		_set_choices_disabled(true)
		status_label.text = "好剑！收下「%s」" % ch
		status_label.add_theme_color_override("font_color", Palette.SUCCESS)
		if _swordsman and _swordsman.has_method("play_slash"):
			_swordsman.play_slash()
		else:
			_on_slash_finished()
	else:
		status_label.text = "偏了，再猜这个字。"
		status_label.add_theme_color_override("font_color", Palette.WARN)
		var tween := create_tween()
		var base := enemy_label.position.x
		tween.tween_property(enemy_label, "position:x", base + 6.0, 0.04)
		tween.tween_property(enemy_label, "position:x", base - 6.0, 0.04)
		tween.tween_property(enemy_label, "position:x", base, 0.04)


func _on_slash_finished() -> void:
	var ti := _current_token_index()
	if ti < 0:
		_busy = false
		return
	_tokens[ti]["revealed"] = true
	# 同步 label：_token_labels 与非 break tokens 一一对应
	var label_i := _token_to_label_index(ti)
	if label_i >= 0 and label_i < _token_labels.size():
		_token_labels[label_i].text = String(_tokens[ti]["ch"])
		_token_labels[label_i].add_theme_color_override("font_color", Palette.INK)
		# 击中缩放
		var lab := _token_labels[label_i]
		lab.pivot_offset = lab.size * 0.5
		var tw := create_tween()
		tw.tween_property(lab, "scale", Vector2(1.25, 1.25), 0.08)
		tw.tween_property(lab, "scale", Vector2.ONE, 0.12)

	_cursor += 1
	if _cursor >= _char_indices.size():
		_on_win()
	else:
		_busy = false
		_refresh_enemy()
		_rebuild_choices()
		status_label.text = "下一个！继续猜字出剑。"
		status_label.add_theme_color_override("font_color", Palette.INK_SOFT)


func _token_to_label_index(token_index: int) -> int:
	var li := 0
	for i in _tokens.size():
		if bool(_tokens[i].get("break", false)):
			continue
		if i == token_index:
			return li
		li += 1
	return -1


func _on_win() -> void:
	_busy = true
	_set_choices_disabled(true)
	_clear(choices_box)
	enemy_label.text = "胜"
	enemy_label.add_theme_color_override("font_color", Palette.SUCCESS)
	status_label.text = "全胜！侠客把这首诗的字都收下了。"
	status_label.add_theme_color_override("font_color", Palette.SUCCESS)
	celebration.restart()
	celebration.emitting = true
	GameState.mark_completed(poem_id, true)
	solved.emit(poem_id)


func _on_restart_pressed() -> void:
	for t in _tokens:
		if bool(t.get("break", false)):
			continue
		t["revealed"] = bool(t["punct"])
	_cursor = 0
	_busy = false
	_rebuild_ui()
	restarted.emit()


func _set_choices_disabled(disabled: bool) -> void:
	for child in choices_box.get_children():
		if child is Button:
			(child as Button).disabled = disabled


func _clear(node: Node) -> void:
	for child in node.get_children():
		child.queue_free()
