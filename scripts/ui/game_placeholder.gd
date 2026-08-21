extends Control
## 玩法占位：展示诗文，预留 GameplayRoot 挂接点。

@onready var title_label: Label = %TitleLabel
@onready var meta_label: Label = %MetaLabel
@onready var body_label: Label = %BodyLabel
@onready var hint_label: Label = %HintLabel
@onready var gameplay_root: Control = %GameplayRoot

const POEM_LIST := "res://scenes/poem_list.tscn"


func _ready() -> void:
	_show_current_poem()


func _show_current_poem() -> void:
	var poem_id := GameState.current_poem_id
	var poem := PoemRepository.get_poem(poem_id)
	if poem.is_empty():
		title_label.text = "未选择古诗"
		meta_label.text = ""
		body_label.text = "请返回诗单重新选择。"
		return

	title_label.text = String(poem.get("title", ""))
	meta_label.text = "%s · %s" % [String(poem.get("dynasty", "")), String(poem.get("author", ""))]
	var lines: Array = poem.get("lines", [])
	body_label.text = "\n".join(PackedStringArray(lines))
	hint_label.text = "玩法待接入：在 GameplayRoot 下挂接关卡 / 填空 / 排序等玩法节点。"


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(POEM_LIST)
