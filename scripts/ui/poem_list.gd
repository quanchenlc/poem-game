extends Control
## 诗单：点选一首进入玩法占位页。

@onready var list_box: VBoxContainer = %ListBox
@onready var empty_label: Label = %EmptyLabel

const MAIN_MENU := "res://scenes/main_menu.tscn"
const GAME_PLACEHOLDER := "res://scenes/game_placeholder.tscn"


func _ready() -> void:
	_rebuild_list()


func _rebuild_list() -> void:
	for child in list_box.get_children():
		child.queue_free()

	var poems := PoemRepository.all_poems()
	empty_label.visible = poems.is_empty()
	for poem in poems:
		var button := Button.new()
		button.text = "%s · %s" % [String(poem.get("title", "")), String(poem.get("author", ""))]
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size = Vector2(0, 56)
		var poem_id := String(poem.get("id", ""))
		button.pressed.connect(_on_poem_pressed.bind(poem_id))
		list_box.add_child(button)


func _on_poem_pressed(poem_id: String) -> void:
	GameState.select_poem(poem_id)
	get_tree().change_scene_to_file(GAME_PLACEHOLDER)


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(MAIN_MENU)
