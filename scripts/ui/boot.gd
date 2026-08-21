extends Control
## 启动页：等待诗库就绪后进入主菜单。

@onready var status_label: Label = %StatusLabel
@onready var panel: PanelContainer = $Center/Panel

const MAIN_MENU := "res://scenes/main_menu.tscn"


func _ready() -> void:
	_style_panel()
	status_label.text = "正在装载诗句木板…"
	await get_tree().process_frame
	if not PoemRepository.loaded:
		PoemRepository.load_all()
	status_label.text = "已备好 %d 首诗" % PoemRepository.count()
	await get_tree().create_timer(0.35).timeout
	get_tree().change_scene_to_file(MAIN_MENU)


func _style_panel() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Palette.PANEL
	style.border_color = Palette.WOOD_EDGE
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	panel.add_theme_stylebox_override("panel", style)
