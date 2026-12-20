extends Control
## Magnified main scale (top) and vernier scale (bottom) around the current reading.

const BOLD := preload("res://assets/fonts/HindSiliguri-Bold.ttf")
const INK := Color("594B3D")
const VERNIER := Color("2E6F9E")
const SHOWN_MM := 23.0
const MIDDLE := 36.0

## What the instrument reads, zero error included, in hundredths of a cm.
var reading := 0


func _ready() -> void:
	custom_minimum_size.y = 72
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_PASS
	resized.connect(queue_redraw)


func show_reading(hundredths: int) -> void:
	reading = hundredths
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("F6F8FA"))
	var px := size.x / SHOWN_MM
	var start := floorf(reading / 10.0) - 6.0
	for mm in range(maxi(0, int(start)), int(start + SHOWN_MM) + 1):
		var x := (mm - start) * px
		var h := 19.0 if mm % 10 == 0 else (14.0 if mm % 5 == 0 else 9.0)
		draw_line(Vector2(x, MIDDLE - h), Vector2(x, MIDDLE), INK, 1.4, true)
		if mm % 10 == 0:
			_number(str(mm / 10), Vector2(x, 14), INK)
	draw_line(Vector2(0, MIDDLE), Vector2(size.x, MIDDLE), INK, 1.5)
	var zero_x := (reading / 10.0 - start) * px
	for v in 11:
		var x := zero_x + v * 0.9 * px
		draw_line(Vector2(x, MIDDLE), Vector2(x, MIDDLE + (16.0 if v % 5 == 0 else 11.0)), VERNIER, 1.4, true)
		if v % 5 == 0:
			_number(str(v), Vector2(x, 67), VERNIER)
	draw_rect(Rect2(Vector2.ZERO, size), Color(INK, 0.25), false, 1.0)


func _number(text: String, center_baseline: Vector2, color: Color) -> void:
	var w := BOLD.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	draw_string(BOLD, center_baseline - Vector2(w * 0.5, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, color)
