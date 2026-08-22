extends Control
## 程序绘制的小侠客：站姿 + 出剑斩字动画。

signal slash_finished

var facing_right: bool = true
var _slash_t: float = 0.0
var _slashing: bool = false
var _sword_angle: float = -0.6


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(120, 160)
	resized.connect(queue_redraw)
	queue_redraw()


func play_slash() -> void:
	if _slashing:
		return
	_slashing = true
	_slash_t = 0.0
	var tween := create_tween()
	tween.tween_method(_set_slash_progress, 0.0, 1.0, 0.28)
	tween.tween_callback(func() -> void:
		_slashing = false
		_sword_angle = -0.6
		queue_redraw()
		slash_finished.emit()
	)


func _set_slash_progress(t: float) -> void:
	_slash_t = t
	# 从肩后抡到身前
	_sword_angle = lerp(-1.2, 0.9, t)
	queue_redraw()


func _draw() -> void:
	var cx := size.x * 0.42
	var cy := size.y * 0.55
	var dir := 1.0 if facing_right else -1.0

	# 地面影子
	_draw_custom_ellipse(Vector2(cx, size.y * 0.88), Vector2(34, 8), Color(0, 0, 0, 0.12))

	# 腿
	draw_line(Vector2(cx - 10, cy + 10), Vector2(cx - 14, cy + 48), Palette.INK, 5.0)
	draw_line(Vector2(cx + 8, cy + 10), Vector2(cx + 16, cy + 48), Palette.INK, 5.0)

	# 身袍
	var robe := PackedVector2Array([
		Vector2(cx - 22, cy - 8),
		Vector2(cx + 20, cy - 8),
		Vector2(cx + 26, cy + 36),
		Vector2(cx - 26, cy + 36),
	])
	draw_colored_polygon(robe, Palette.ROBE)

	# 头
	draw_circle(Vector2(cx, cy - 28), 14.0, Palette.EARTH_LIGHT)
	draw_circle(Vector2(cx, cy - 28), 14.0, Palette.INK, false, 2.0)
	# 发髻
	draw_circle(Vector2(cx, cy - 42), 7.0, Palette.INK)

	# 手臂 + 剑
	var shoulder := Vector2(cx + 8.0 * dir, cy - 4.0)
	var hand := shoulder + Vector2(cos(_sword_angle) * 34.0 * dir, sin(_sword_angle) * 34.0)
	draw_line(shoulder, hand, Palette.EARTH_LIGHT, 4.0)

	var tip := hand + Vector2(cos(_sword_angle) * 48.0 * dir, sin(_sword_angle) * 48.0)
	draw_line(hand, tip, Palette.SWORD, 4.0)
	draw_line(hand, tip, Palette.SWORD_EDGE, 1.5)
	# 剑格
	var guard := Vector2(-sin(_sword_angle) * 8.0 * dir, cos(_sword_angle) * 8.0)
	draw_line(hand - guard, hand + guard, Palette.WOOD_EDGE, 3.0)

	# 斩击光弧
	if _slashing and _slash_t > 0.15 and _slash_t < 0.85:
		var alpha := 1.0 - absf(_slash_t - 0.5) * 2.0
		var c := Palette.SLASH
		c.a = 0.55 * alpha
		var arc_r := 56.0
		var a0 := _sword_angle - 0.5
		var a1 := _sword_angle + 0.2
		var pts := PackedVector2Array()
		for i in 8:
			var a := lerp(a0, a1, float(i) / 7.0)
			pts.append(shoulder + Vector2(cos(a) * arc_r * dir, sin(a) * arc_r))
		if pts.size() >= 2:
			draw_polyline(pts, c, 6.0, true)


func _draw_custom_ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 16:
		var a := TAU * float(i) / 16.0
		pts.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	draw_colored_polygon(pts, color)
