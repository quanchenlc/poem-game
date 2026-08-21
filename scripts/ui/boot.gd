extends Control
## 启动页：等待诗库就绪后进入主菜单。

@onready var status_label: Label = %StatusLabel

const MAIN_MENU := "res://scenes/main_menu.tscn"


func _ready() -> void:
	status_label.text = "正在加载古诗…"
	await get_tree().process_frame
	if not PoemRepository.loaded:
		PoemRepository.load_all()
	status_label.text = "已加载 %d 首诗" % PoemRepository.count()
	await get_tree().create_timer(0.35).timeout
	get_tree().change_scene_to_file(MAIN_MENU)
