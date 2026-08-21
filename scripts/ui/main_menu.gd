extends Control
## 主菜单。

@onready var platform_label: Label = %PlatformLabel
@onready var about_panel: PanelContainer = %AboutPanel

const POEM_LIST := "res://scenes/poem_list.tscn"


func _ready() -> void:
	about_panel.visible = false
	platform_label.text = "运行环境：%s" % Platform.display_name()


func _on_start_pressed() -> void:
	get_tree().change_scene_to_file(POEM_LIST)


func _on_about_pressed() -> void:
	about_panel.visible = not about_panel.visible


func _on_about_close_pressed() -> void:
	about_panel.visible = false
