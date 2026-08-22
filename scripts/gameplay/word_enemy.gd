extends Control
## 字形敌人：字本身就是怪——带怒眼、乱跳，被金凯徒手打倒。

signal defeated

var glyph: String = "？"
var crazy: bool = true
var _hit: float = 0.0
var _defeated: bool = false
var _bob: float = 0.0
var _shake: float = 0.0
var _scale_punch: float = 1.0
var _label: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(110, 120)
	_ensure_label()
	set_process(true)
	resized.connect(queue_redraw)
	queue_redraw()


func _ensure_label() -> void:
	if _label != null:
		return
	_label = Label.new()
	_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_label.offset_top = 18
	_label.offset_bottom = -22
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 44)
	_label.add_theme_color_override("font_color", Palette.INK)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)


func set_glyph(ch: String) -> void:
	glyph = ch
	_defeated = false
	_hit = 0.0
	_shake = 0.0
	_scale_punch = 1.0
	modulation = Color.WHITE
	rotation = 0.0
	_ensure_label()
	_label.text = ch if not ch.is_empty() else "？"
	_label.visible = true
	queue_redraw()


func play_taunt() -> void:
	# 猜错：字形怪嚣张乱颤
	var tween := create_tween()
	tween.tween_property(self, "_shake", 8.0, 0.05)
	tween.tween_property(self, "_shake", -8.0, 0.05)
	tween.tween_property(self, "_shake", 0.0, 0.05)
	tween.tween_property(self, "_scale_punch", 1.15, 0.06)
	tween.tween_property(self, "_scale_punch", 1.0, 0.08)


func play_hit_then_defeat() -> void:
	if _defeated:
		defeated.emit()
		return
	_defeated = true
	var tween := create_tween()
	tween.tween_property(self, "_hit", 1.0, 0.08)
	tween.tween_property(self, "_scale_punch", 1.35, 0.06)
	tween.parallel().tween_property(self, "rotation", 0.35, 0.18)
	tween.tween_property(self, "_scale_punch", 0.2, 0.18)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.18)
	tween.tween_callback(func() -> void:
		_label.visible = false
		defeated.emit()
	)


func _process(delta: float) -> void:
	if _defeated:
		return
	_bob += delta * (7.0 if crazy else 3.5)
	queue_redraw()


func _draw() -> void:
	var cx := size.x * 0.5 + _shake
	var cy := size.y * 0.48 + sin(_bob) * (6.0 if crazy else 3.0)
	var s := _scale_punch

	# 狂气光圈
	if crazy:
		var aura := Color(Palette.WARN.r, Palette.WARN.g, Palette.WARN.b, 0.22 + 0.1 * sin(_bob * 2.0))
		draw_circle(Vector2(cx, cy), 48.0 * s, aura)

	# 怪身体（木牌壳）
	var body := Rect2(cx - 40 * s, cy - 42 * s, 80 * s, 78 * s)
	var fill := Palette.WOOD.lerp(Palette.WARN, _hit * 0.5)
	draw_rect(body, fill)
	draw_rect(body.grow(-4.0), Palette.EARTH_LIGHT, false, 2.0)
	draw_rect(body, Palette.WOOD_EDGE, false, 2.5)

	# 怒眼（贴在字上方）
	var eye_y := cy - 36.0 * s
	draw_circle(Vector2(cx - 14 * s, eye_y), 5.0 * s, Color.WHITE)
	draw_circle(Vector2(cx + 14 * s, eye_y), 5.0 * s, Color.WHITE)
	draw_circle(Vector2(cx - 14 * s, eye_y), 2.2 * s, Palette.INK)
	draw_circle(Vector2(cx + 14 * s, eye_y), 2.2 * s, Palette.INK)
	# 怒眉
	draw_line(Vector2(cx - 22 * s, eye_y - 8 * s), Vector2(cx - 8 * s, eye_y - 4 * s), Palette.WARN, 2.5)
	draw_line(Vector2(cx + 22 * s, eye_y - 8 * s), Vector2(cx + 8 * s, eye_y - 4 * s), Palette.WARN, 2.5)

	# 小手脚
	draw_line(Vector2(cx - 40 * s, cy), Vector2(cx - 54 * s, cy + 10 * s), Palette.INK, 3.0)
	draw_line(Vector2(cx + 40 * s, cy), Vector2(cx + 54 * s, cy + 10 * s), Palette.INK, 3.0)
	draw_line(Vector2(cx - 12 * s, cy + 38 * s), Vector2(cx - 18 * s, cy + 52 * s), Palette.INK, 3.0)
	draw_line(Vector2(cx + 12 * s, cy + 38 * s), Vector2(cx + 18 * s, cy + 52 * s), Palette.INK, 3.0)

	# 受击星芒
	if _hit > 0.05:
		var c := Palette.SLASH
		c.a = _hit
		for i in 6:
			var ang := float(i) * TAU / 6.0 + _hit
			var p0 := Vector2(cx, cy) + Vector2(cos(ang), sin(ang)) * 20.0
			var p1 := Vector2(cx, cy) + Vector2(cos(ang), sin(ang)) * (36.0 + _hit * 20.0)
			draw_line(p0, p1, c, 2.0)

	# 同步字号位置
	if _label:
		_label.position = Vector2(_shake, sin(_bob) * (6.0 if crazy else 3.0))
		_label.scale = Vector2(s, s)
		_label.pivot_offset = _label.size * 0.5
