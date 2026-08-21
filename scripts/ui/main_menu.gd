extends Control
## 主菜单。

@onready var platform_label: Label = %PlatformLabel
@onready var about_panel: PanelContainer = %AboutPanel
@onready var start_button: Button = %StartButton
@onready var about_button: Button = %AboutButton

const POEM_LIST := "res://scenes/poem_list.tscn"


func _ready() -> void:
	about_panel.visible = false
	platform_label.text = "运行环境：%s" % Platform.display_name()
	_style_wood_button(start_button)
	_style_wood_button(about_button)
	_style_panel(about_panel)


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


func _style_panel(panel: PanelContainer) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Palette.PANEL
	style.border_color = Palette.WOOD_EDGE
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	panel.add_theme_stylebox_override("panel", style)


func _on_start_pressed() -> void:
	get_tree().change_scene_to_file(POEM_LIST)


func _on_about_pressed() -> void:
	about_panel.visible = not about_panel.visible


func _on_about_close_pressed() -> void:
	about_panel.visible = false
