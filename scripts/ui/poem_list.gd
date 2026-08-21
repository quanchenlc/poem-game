extends Control
## 诗单：点选一首进入木板拼诗。

@onready var list_box: VBoxContainer = %ListBox
@onready var empty_label: Label = %EmptyLabel
@onready var back_button: Button = %BackButton

const MAIN_MENU := "res://scenes/main_menu.tscn"
const GAME_PLACEHOLDER := "res://scenes/game_placeholder.tscn"


func _ready() -> void:
	_style_wood_button(back_button)
	_rebuild_list()


func _rebuild_list() -> void:
	for child in list_box.get_children():
		child.queue_free()

	var poems := PoemRepository.all_poems()
	empty_label.visible = poems.is_empty()
	for poem in poems:
		var poem_id := String(poem.get("id", ""))
		var done := GameState.is_completed(poem_id)
		var button := Button.new()
		var mark := "✓ " if done else ""
		button.text = "%s%s · %s" % [mark, String(poem.get("title", "")), String(poem.get("author", ""))]
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size = Vector2(0, 60)
		button.add_theme_font_size_override("font_size", 22)
		_style_wood_button(button)
		button.pressed.connect(_on_poem_pressed.bind(poem_id))
		list_box.add_child(button)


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


func _on_poem_pressed(poem_id: String) -> void:
	GameState.select_poem(poem_id)
	get_tree().change_scene_to_file(GAME_PLACEHOLDER)


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(MAIN_MENU)
