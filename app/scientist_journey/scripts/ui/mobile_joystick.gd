extends "res://scientist_journey/scripts/ui/touch_control.gd"
## Virtual joystick. Touch anywhere in the lower-left area; the stick appears under the thumb.

signal moved(direction: Vector2)

const RADIUS := 52.0
var _centre := Vector2.ZERO
var _knob := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_centre = _rest()
	resized.connect(func():
		if _finger == -1:
			_centre = _rest()
			queue_redraw())


func _rest() -> Vector2:
	return Vector2(84, size.y - 92)


func _down(pos: Vector2) -> void:
	_centre = (pos - global_position).clamp(Vector2(RADIUS, RADIUS), size - Vector2(RADIUS, RADIUS))
	_moved(pos)


func _moved(pos: Vector2) -> void:
	_knob = (pos - global_position - _centre).limit_length(RADIUS)
	moved.emit(_knob / RADIUS)
	queue_redraw()


func _up() -> void:
	_knob = Vector2.ZERO
	_centre = _rest()
	moved.emit(Vector2.ZERO)
	queue_redraw()


func _draw() -> void:
	var on := _finger != -1
	draw_circle(_centre, RADIUS + 10, Color(0.23, 0.16, 0.12, 0.28 if on else 0.2))
	draw_circle(_centre, RADIUS + 4, Color(1.0, 0.95, 0.82, 0.3))
	draw_arc(_centre, RADIUS + 8, 0, TAU, 48, Color(0.77, 0.54, 0.31, 0.9), 4.0, true)
	for i in 4:
		var d := Vector2.from_angle(i * PI / 2.0)
		var tip := _centre + d * (RADIUS - 4)
		var side := d.orthogonal() * 6.0
		draw_colored_polygon(PackedVector2Array([tip, tip - d * 9 + side, tip - d * 9 - side]), Color(1, 0.97, 0.88, 0.75))
	draw_circle(_centre + _knob + Vector2(0, 3), 27, Color(0.23, 0.16, 0.12, 0.5))
	draw_circle(_centre + _knob, 26, Color("F8C67C"))
	draw_arc(_centre + _knob, 25, 0, TAU, 40, Color("9A6534"), 3.0, true)
	draw_circle(_centre + _knob - Vector2(6, 8), 8, Color(1, 1, 1, 0.35))
