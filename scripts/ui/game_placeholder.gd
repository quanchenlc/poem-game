extends Control
## 拼诗页：标题作者 + 侠客逐字击破玩法。

const CHAR_BATTLE_SCENE := preload("res://scenes/gameplay/char_battle_game.tscn")
const POEM_LIST := "res://scenes/poem_list.tscn"

@onready var title_label: Label = %TitleLabel
@onready var meta_label: Label = %MetaLabel
@onready var hint_label: Label = %HintLabel
@onready var reveal_label: Label = %RevealLabel
@onready var gameplay_root: Control = %GameplayRoot
@onready var back_button: Button = $Margin/VBox/Header/BackButton
@onready var header_title: Label = $Margin/VBox/Header/HeaderTitle

var _game: Control


func _ready() -> void:
	reveal_label.visible = false
	header_title.text = "金凯打字"
	_style_wood_button(back_button)
	_show_header()
	_mount_game()


func _style_wood_button(btn: Button) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Palette.BUTTON
	normal.border_color = Palette.WOOD_EDGE
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(10)
	var hover := normal.duplicate()
	hover.bg_color = Palette.BUTTON_HOVER
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.add_theme_color_override("font_color", Palette.INK)


func _show_header() -> void:
	var poem_id := GameState.current_poem_id
	var poem := PoemRepository.get_poem(poem_id)
	if poem.is_empty():
		title_label.text = "未选择古诗"
		meta_label.text = ""
		hint_label.text = "请返回诗单重新选择。"
		return

	title_label.text = String(poem.get("title", ""))
	meta_label.text = "%s · %s" % [String(poem.get("dynasty", "")), String(poem.get("author", ""))]
	if GameState.is_completed(poem_id):
		hint_label.text = "已通关：可再看金凯狂揍字形怪。"
		_show_reveal(poem)
	else:
		hint_label.text = "猜对字 → 金凯徒手抓住字形怪痛打，字就归你。"


func _mount_game() -> void:
	for child in gameplay_root.get_children():
		child.queue_free()
	if GameState.current_poem_id.is_empty():
		return
	_game = CHAR_BATTLE_SCENE.instantiate()
	_game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gameplay_root.add_child(_game)
	if _game.has_signal("solved"):
		_game.solved.connect(_on_solved)
	if _game.has_signal("restarted"):
		_game.restarted.connect(_on_restarted)


func _on_solved(_poem_id: String) -> void:
	var poem := PoemRepository.get_poem(GameState.current_poem_id)
	hint_label.text = "全胜！金凯把字形怪全干翻，诗句齐了。"
	_show_reveal(poem)


func _on_restarted() -> void:
	reveal_label.visible = false
	hint_label.text = "再战！字形怪又蹦出来了。"


func _show_reveal(poem: Dictionary) -> void:
	var lines: Array = poem.get("lines", [])
	reveal_label.text = "\n".join(PackedStringArray(lines))
	reveal_label.visible = true


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(POEM_LIST)
