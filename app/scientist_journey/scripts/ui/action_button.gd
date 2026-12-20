extends "res://scientist_journey/scripts/ui/touch_control.gd"
## Round ability button with a picture from the supplied art and a cooldown sweep.

signal pressed

var icon: Texture2D
var caption := ""
var tint := Color("F8C67C")
var cooldown := Callable()  # returns 0 (ready) to 1 (just used)
var _cool := 0.0
var _label: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label = Label.new()
	_label.text = caption
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 12)
	_label.add_theme_color_override("font_color", Color("FFF9EE"))
	_label.add_theme_color_override("font_outline_color", Color("3B2A1E"))
	_label.add_theme_constant_override("outline_size", 5)
	_label.position = Vector2(-20, size.y - 9)
	_label.size = Vector2(size.x + 40, 18)
	add_child(_label)
	pivot_offset = size * 0.5


func _process(_delta: float) -> void:
	var c: float = cooldown.call() if cooldown.is_valid() else 0.0
	if c != _cool:
		if c <= 0.0 and _cool > 0.0:
			_bounce(1.12)
		_cool = c
		queue_redraw()


func _hit(pos: Vector2) -> bool:
	return pos.distance_to(global_position + size * 0.5) <= size.x * 0.5 + 6.0


func _down(_pos: Vector2) -> void:
	_bounce(0.9)
	pressed.emit()


func _bounce(to: float) -> void:
	var t := create_tween()
	t.tween_property(self, "scale", Vector2.ONE * to, 0.06)
	t.tween_property(self, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _draw() -> void:
	var c := size * 0.5
	var r := size.x * 0.5
	draw_circle(c + Vector2(0, 4), r, Color(0.23, 0.16, 0.12, 0.55))
	draw_circle(c, r, Color("9A6534"))
	draw_circle(c, r - 4, tint)
	draw_circle(c - Vector2(0, r * 0.28), r * 0.62, Color(1, 1, 1, 0.22))
	if icon != null:
		var k := r * 1.3 / maxf(icon.get_width(), icon.get_height())
		var s := icon.get_size() * k
		draw_texture_rect(icon, Rect2(c - s * 0.5, s), false, Color(1, 1, 1, 0.45 if _cool > 0.0 else 1.0))
	if _cool > 0.0:
		var pts := PackedVector2Array([c])
		for i in 33:
			pts.append(c + Vector2.from_angle(-PI / 2.0 - TAU * _cool * i / 32.0) * (r - 4))
		if _cool > 0.02:
			draw_colored_polygon(pts, Color(0.2, 0.14, 0.1, 0.55))
