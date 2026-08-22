extends Control
## 金凯狂揍字形怪：猜对一字，金凯徒手抓住并打倒它，填进诗句。

signal solved(poem_id: String)
signal restarted

const JinkaiScript = preload("res://scripts/gameplay/jinkai_actor.gd")
const WordEnemyScript = preload("res://scripts/gameplay/word_enemy.gd")

@onready var status_label: Label = %StatusLabel
@onready var poem_box: VBoxContainer = %PoemBox
@onready var choices_box: HFlowContainer = %ChoicesBox
@onready var stage: Control = %Stage
@onready var enemy_label: Label = %EnemyLabel
@onready var restart_button: Button = %RestartButton
@onready var celebration: CPUParticles2D = %Celebration
@onready var shout_label: Label = %ShoutLabel

var poem_id: String = ""
var _tokens: Array[Dictionary] = []
var _char_indices: Array[int] = []
var _cursor: int = 0
var _busy: bool = false
var _jinkai: Control
var _word_enemy: Control
var _token_labels: Array[Label] = []
var _all_chars: PackedStringArray = PackedStringArray()
const CRIES := ["喝！", "接招！", "看拳！", "收！", "再来！", "疯了！"]


func _ready() -> void:
	restart_button.pressed.connect(_on_restart_pressed)
	celebration.emitting = false
	shout_label.text = ""
	_style_restart()
	_hide_old_enemy_panel()
	resized.connect(_reposition_fx)
	_reposition_fx()
	_spawn_fighters()
	if not poem_id.is_empty() or not GameState.current_poem_id.is_empty():
		var id := poem_id if not poem_id.is_empty() else GameState.current_poem_id
		setup_from_poem_id(id)


func _hide_old_enemy_panel() -> void:
	var panel := stage.get_node_or_null("EnemyPanel")
	if panel:
		panel.visible = false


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
	restart_button.text = "金凯再战"


func _spawn_fighters() -> void:
	_jinkai = JinkaiScript.new()
	_jinkai.name = "Jinkai"
	_jinkai.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_jinkai.offset_left = 4
	_jinkai.offset_top = -190
	_jinkai.offset_right = 150
	_jinkai.offset_bottom = -4
	stage.add_child(_jinkai)
	_jinkai.attack_finished.connect(_on_jinkai_attack_finished)

	_word_enemy = WordEnemyScript.new()
	_word_enemy.name = "WordEnemy"
	_word_enemy.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_word_enemy.offset_left = -150
	_word_enemy.offset_top = -70
	_word_enemy.offset_right = -20
	_word_enemy.offset_bottom = 60
	stage.add_child(_word_enemy)
	_word_enemy.defeated.connect(_on_word_defeated)


func _reposition_fx() -> void:
	celebration.position = Vector2(size.x * 0.62, size.y * 0.22)


func setup_from_poem_id(id: String) -> void:
	poem_id = id
	var poem := PoemRepository.get_poem(id)
	_build_tokens(poem.get("lines", []))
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
		_tokens.append({"ch": "\n", "punct": true, "revealed": true, "break": true})


func _is_punct(ch: String) -> bool:
	const PUNCT := "，。！？、；：“”‘’（）【】《》—…·,.!?;:()[]<>\"'"
	return PUNCT.find(ch) >= 0 or ch.strip_edges().is_empty()


func _rebuild_ui() -> void:
	_busy = false
	_cursor = 0
	celebration.emitting = false
	shout_label.text = ""
	_clear(poem_box)
	_clear(choices_box)
	_token_labels.clear()

	if _char_indices.is_empty():
		status_label.text = "这首诗没有可打的字形怪。"
		return

	status_label.text = "金凯上场！猜对字，他就徒手抓住字形怪狂揍。"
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
		if bool(token["punct"]) or bool(token["revealed"]):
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
	if _word_enemy == null:
		return
	if ch.is_empty():
		_word_enemy.visible = false
		return
	_word_enemy.visible = true
	_word_enemy.modulate = Color.WHITE
	_word_enemy.rotation = 0.0
	if _word_enemy.has_method("set_glyph"):
		_word_enemy.set_glyph(ch)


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
		shout_label.text = CRIES[randi() % CRIES.size()]
		status_label.text = "金凯抓住「%s」怪，开打！" % ch
		status_label.add_theme_color_override("font_color", Palette.SUCCESS)
		if _jinkai and _jinkai.has_method("play_grab_punch"):
			_jinkai.play_grab_punch()
		else:
			_on_jinkai_attack_finished()
	else:
		status_label.text = "字形怪在笑：不是这个字！"
		status_label.add_theme_color_override("font_color", Palette.WARN)
		shout_label.text = "……"
		if _word_enemy and _word_enemy.has_method("play_taunt"):
			_word_enemy.play_taunt()


func _on_jinkai_attack_finished() -> void:
	# 拳打完 → 字形怪受击倒下
	if _word_enemy and _word_enemy.has_method("play_hit_then_defeat"):
		_word_enemy.play_hit_then_defeat()
	else:
		_on_word_defeated()


func _on_word_defeated() -> void:
	var ti := _current_token_index()
	if ti < 0:
		_busy = false
		return
	_tokens[ti]["revealed"] = true
	var label_i := _token_to_label_index(ti)
	if label_i >= 0 and label_i < _token_labels.size():
		_token_labels[label_i].text = String(_tokens[ti]["ch"])
		_token_labels[label_i].add_theme_color_override("font_color", Palette.INK)
		var lab := _token_labels[label_i]
		lab.pivot_offset = lab.size * 0.5
		var tw := create_tween()
		tw.tween_property(lab, "scale", Vector2(1.3, 1.3), 0.08)
		tw.tween_property(lab, "scale", Vector2.ONE, 0.12)

	_cursor += 1
	shout_label.text = ""
	if _cursor >= _char_indices.size():
		_on_win()
	else:
		_busy = false
		_refresh_enemy()
		_rebuild_choices()
		status_label.text = "打倒一个！下一个字形怪出来了——"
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
	if _word_enemy:
		_word_enemy.visible = false
	shout_label.text = "疯赢！"
	status_label.text = "全胜！金凯把这首诗的字形怪全干翻了。"
	status_label.add_theme_color_override("font_color", Palette.SUCCESS)
	celebration.amount = 40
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
