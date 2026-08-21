class_name BoardPiece
extends Control
## 土黄木板诗句块：纯程序绘制，无贴图。

signal board_pressed(piece: BoardPiece)

var line_index: int = -1
var line_text: String = ""
var locked: bool = false
var _label: Label
var _pressed_visual: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(0, 64)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ensure_label()
	resized.connect(queue_redraw)
	queue_redraw()


func _ensure_label() -> void:
	if _label != null:
		return
	_label = Label.new()
	_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_label.offset_left = 10
	_label.offset_top = 4
	_label.offset_right = -10
	_label.offset_bottom = -4
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 24)
	_label.add_theme_color_override("font_color", Palette.INK)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)


func setup(index: int, text: String) -> void:
	line_index = index
	line_text = text
	_ensure_label()
	_label.text = text
	queue_redraw()


func set_locked(value: bool) -> void:
	locked = value
	mouse_filter = Control.MOUSE_FILTER_IGNORE if value else Control.MOUSE_FILTER_STOP
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if locked:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_pressed_visual = true
			queue_redraw()
		else:
			_pressed_visual = false
			queue_redraw()
			board_pressed.emit(self)
			accept_event()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var fill := Palette.EARTH_LIGHT if _pressed_visual else Palette.WOOD
	if locked:
		fill = Palette.EARTH
	draw_rect(r, fill)
	draw_rect(r.grow(-3.0), Palette.EARTH_LIGHT, false, 2.0)
	draw_rect(r, Palette.WOOD_EDGE, false, 2.5)

	var y := 14.0
	while y < size.y - 10.0:
		var c := Palette.WOOD_GRAIN
		c.a = 0.35
		draw_line(Vector2(12.0, y), Vector2(size.x - 12.0, y), c, 1.0)
		y += 12.0
