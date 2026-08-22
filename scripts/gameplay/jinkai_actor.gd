extends Control
## 金凯：徒手抓字、狂揍字形敌人（程序绘制，无贴图）。

signal attack_finished

var facing_right: bool = true
var _phase: float = 0.0  # 0 idle … 1 done
var _attacking: bool = false
var _arm_l: float = 0.0
var _arm_r: float = 0.0
var _body_x: float = 0.0
var _crazy_flash: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(140, 180)
	resized.connect(queue_redraw)
	set_process(true)
	var name_lab := Label.new()
	name_lab.text = "金凯"
	name_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lab.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	name_lab.offset_top = -22
	name_lab.add_theme_font_size_override("font_size", 16)
	name_lab.add_theme_color_override("font_color", Palette.INK)
	name_lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(name_lab)
	queue_redraw()


func _process(delta: float) -> void:
	if not _attacking:
		_arm_l = sin(Time.get_ticks_msec() * 0.006) * 0.08
		_arm_r = cos(Time.get_ticks_msec() * 0.006) * 0.08
		queue_redraw()


func play_grab_punch() -> void:
	if _attacking:
		return
	_attacking = true
	_phase = 0.0
	_crazy_flash = 1.0
	var tween := create_tween()
	# 冲刺抓取
	tween.tween_method(_set_lunge, 0.0, 1.0, 0.16)
	# 双手狂揍两下
	tween.tween_method(_set_punch, 0.0, 1.0, 0.12)
	tween.tween_method(_set_punch, 1.0, 0.0, 0.08)
	tween.tween_method(_set_punch, 0.0, 1.0, 0.12)
	tween.tween_method(_set_lunge, 1.0, 0.0, 0.14)
	tween.tween_callback(func() -> void:
		_attacking = false
		_body_x = 0.0
		_arm_l = 0.0
		_arm_r = 0.0
		_crazy_flash = 0.0
		queue_redraw()
		attack_finished.emit()
	)


func _set_lunge(t: float) -> void:
	_body_x = t * 36.0
	_arm_r = lerp(0.0, 1.2, t)
	_arm_l = lerp(0.0, 0.9, t)
	_crazy_flash = t
	queue_redraw()


func _set_punch(t: float) -> void:
	_arm_r = 1.2 + t * 0.5
	_arm_l = 0.9 + (1.0 - t) * 0.4
	_crazy_flash = 0.6 + t * 0.4
	queue_redraw()


func _draw() -> void:
	var cx := size.x * 0.38 + _body_x
	var cy := size.y * 0.52
	var dir := 1.0 if facing_right else -1.0

	_draw_custom_ellipse(Vector2(cx, size.y * 0.9), Vector2(38, 9), Color(0, 0, 0, 0.14))

	# 腿（弓步）
	draw_line(Vector2(cx - 12, cy + 12), Vector2(cx - 22, cy + 52), Palette.INK, 6.0)
	draw_line(Vector2(cx + 10, cy + 12), Vector2(cx + 28, cy + 50), Palette.INK, 6.0)

	# 衣袍
	var robe := PackedVector2Array([
		Vector2(cx - 24, cy - 10),
		Vector2(cx + 22, cy - 10),
		Vector2(cx + 30, cy + 40),
		Vector2(cx - 28, cy + 40),
	])
	draw_colored_polygon(robe, Palette.ROBE)
	# 金凯腰封
	draw_rect(Rect2(cx - 26, cy + 8, 52, 8), Palette.EARTH)

	# 头
	draw_circle(Vector2(cx, cy - 30), 15.0, Palette.EARTH_LIGHT)
	draw_circle(Vector2(cx, cy - 30), 15.0, Palette.INK, false, 2.0)
	draw_circle(Vector2(cx, cy - 46), 8.0, Palette.INK)
	# 怒目
	draw_circle(Vector2(cx - 5, cy - 32), 2.2, Palette.INK)
	draw_circle(Vector2(cx + 5, cy - 32), 2.2, Palette.INK)
	draw_line(Vector2(cx - 9, cy - 38), Vector2(cx - 2, cy - 35), Palette.WARN, 2.0)
	draw_line(Vector2(cx + 9, cy - 38), Vector2(cx + 2, cy - 35), Palette.WARN, 2.0)

	# 双手（抓打）
	var shoulder_r := Vector2(cx + 10.0 * dir, cy - 2.0)
	var shoulder_l := Vector2(cx - 8.0 * dir, cy)
	var hand_r := shoulder_r + Vector2(cos(-0.2 + _arm_r) * (28.0 + _arm_r * 18.0) * dir, sin(-0.2 + _arm_r) * 20.0)
	var hand_l := shoulder_l + Vector2(cos(0.3 + _arm_l) * (24.0 + _arm_l * 14.0) * dir, sin(0.3 + _arm_l) * 16.0)
	draw_line(shoulder_r, hand_r, Palette.EARTH_LIGHT, 5.0)
	draw_line(shoulder_l, hand_l, Palette.EARTH_LIGHT, 5.0)
	# 拳头
	draw_circle(hand_r, 7.0, Palette.EARTH)
	draw_circle(hand_l, 6.5, Palette.EARTH)
	draw_circle(hand_r, 7.0, Palette.WOOD_EDGE, false, 1.5)
	draw_circle(hand_l, 6.5, Palette.WOOD_EDGE, false, 1.5)

	# 狂气冲击线
	if _crazy_flash > 0.2:
		var a := _crazy_flash
		var c := Palette.SLASH
		c.a = 0.45 * a
		for i in 5:
			var oy := -30.0 + i * 16.0
			draw_line(Vector2(cx + 20 * dir, cy + oy), Vector2(cx + (40 + a * 30) * dir, cy + oy - 4), c, 2.0)

	# 名牌
	var tag := Rect2(cx - 28, size.y * 0.92, 56, 18)
	draw_rect(tag, Palette.PANEL)
	draw_rect(tag, Palette.WOOD_EDGE, false, 1.5)


func _draw_custom_ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 16:
		var a := TAU * float(i) / 16.0
		pts.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	draw_colored_polygon(pts, color)
