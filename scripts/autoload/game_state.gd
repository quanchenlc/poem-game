extends Node
## 运行时状态：当前选中的诗、简单进度占位。

signal poem_selected(poem_id: String)
signal progress_changed(poem_id: String, completed: bool)

var current_poem_id: String = ""
## poem_id -> 是否完成（玩法接入后写入）
var progress: Dictionary = {}


func select_poem(poem_id: String) -> void:
	current_poem_id = poem_id
	poem_selected.emit(poem_id)


func clear_selection() -> void:
	current_poem_id = ""


func mark_completed(poem_id: String, completed: bool = true) -> void:
	progress[poem_id] = completed
	progress_changed.emit(poem_id, completed)
	_save_progress()


func is_completed(poem_id: String) -> bool:
	return bool(progress.get(poem_id, false))


func _ready() -> void:
	_load_progress()


func _load_progress() -> void:
	var path := Platform.user_data_path("progress.json")
	if not FileAccess.file_exists(path):
		return
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return
	var data: Variant = JSON.parse_string(file.get_as_text())
	if typeof(data) == TYPE_DICTIONARY:
		progress = data


func _save_progress() -> void:
	var path := Platform.user_data_path("progress.json")
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_warning("无法写入进度: %s" % path)
		return
	file.store_string(JSON.stringify(progress))
