extends Control
## 程序绘制的浅蓝天空 + 松树 + 土黄地面，无需外部贴图。

@export var pine_count: int = 5
@export var seed_value: int = 42


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	queue_redraw()


func _draw() -> void:
	var size := get_size()
	if size.x <= 0.0 or size.y <= 0.0:
		return

	# 天空渐变
	for i in 24:
		var t := float(i) / 23.0
		var y0 := size.y * t
		var y1 := size.y * (float(i + 1) / 23.0)
		var c := Palette.SKY_TOP.lerp(Palette.SKY_BOTTOM, t)
		draw_rect(Rect2(0.0, y0, size.x, y1 - y0 + 1.0), c)

	# 地面
	var ground_y := size.y * 0.78
	draw_rect(Rect2(0.0, ground_y, size.x, size.y - ground_y), Palette.EARTH)
	draw_rect(Rect2(0.0, ground_y, size.x, 10.0), Palette.EARTH_DARK)

	# 松树排
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in pine_count:
		var x := size.x * (0.08 + 0.84 * float(i) / max(pine_count - 1, 1))
		x += rng.randf_range(-18.0, 18.0)
		var scale := rng.randf_range(0.75, 1.15)
		_draw_pine(Vector2(x, ground_y + 8.0), scale)


func _draw_pine(base: Vector2, scale: float) -> void:
	var trunk_w := 10.0 * scale
	var trunk_h := 28.0 * scale
	draw_rect(
		Rect2(base.x - trunk_w * 0.5, base.y - trunk_h, trunk_w, trunk_h),
		Palette.PINE_TRUNK
	)

	var layers := [
		{"w": 78.0, "h": 46.0, "y": 86.0},
		{"w": 62.0, "h": 40.0, "y": 58.0},
		{"w": 44.0, "h": 34.0, "y": 34.0},
	]
	for layer in layers:
		var w: float = layer["w"] * scale
		var h: float = layer["h"] * scale
		var top := base.y - layer["y"] * scale
		var points := PackedVector2Array([
			Vector2(base.x, top),
			Vector2(base.x + w * 0.5, top + h),
			Vector2(base.x - w * 0.5, top + h),
		])
		draw_colored_polygon(points, Palette.PINE)
		# 暗边增加层次
		draw_polyline(points + PackedVector2Array([points[0]]), Palette.PINE_DARK, 2.0, true)
