extends Node
## 古诗内容仓库：从 content/poems/index.json 加载清单与正文。

const INDEX_PATH := "res://content/poems/index.json"
const POEMS_DIR := "res://content/poems/"

var _poems: Array[Dictionary] = []
var _by_id: Dictionary = {}
var loaded: bool = false


func _ready() -> void:
	load_all()


func load_all() -> void:
	_poems.clear()
	_by_id.clear()
	loaded = false

	if not FileAccess.file_exists(INDEX_PATH):
		push_error("缺少诗库清单: %s" % INDEX_PATH)
		return

	var index_text := FileAccess.get_file_as_string(INDEX_PATH)
	var index_data: Variant = JSON.parse_string(index_text)
	if typeof(index_data) != TYPE_DICTIONARY:
		push_error("诗库清单格式错误")
		return

	var files: Array = index_data.get("poems", [])
	for entry in files:
		var filename := String(entry)
		var path := POEMS_DIR.path_join(filename)
		var poem := _load_poem_file(path)
		if poem.is_empty():
			continue
		_poems.append(poem)
		_by_id[String(poem.get("id", ""))] = poem

	_poems.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("order", 0)) < int(b.get("order", 0))
	)
	loaded = true
	print("[PoemRepository] loaded %d poems" % _poems.size())


func _load_poem_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_warning("诗文件不存在: %s" % path)
		return {}
	var text := FileAccess.get_file_as_string(path)
	var data: Variant = JSON.parse_string(text)
	if typeof(data) != TYPE_DICTIONARY:
		push_warning("诗文件 JSON 无效: %s" % path)
		return {}
	return data


func all_poems() -> Array[Dictionary]:
	return _poems.duplicate()


func get_poem(poem_id: String) -> Dictionary:
	return _by_id.get(poem_id, {}).duplicate()


func count() -> int:
	return _poems.size()


func has_poem(poem_id: String) -> bool:
	return _by_id.has(poem_id)
