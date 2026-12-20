extends Control
## Three bouncing dots, shown while Bondhu Bot is thinking.

const DOT := 3.5
const GAP := 12.0

@export var color := Color("2FA7A0")

var _time := 0.0


func _init() -> void:
	custom_minimum_size = Vector2(GAP * 2.0 + DOT * 2.0, 18)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	for i in 3:
		var lift := maxf(0.0, sin(_time * 5.0 - i * 0.8))
		draw_circle(Vector2(DOT + i * GAP, 12.0 - lift * 6.0), DOT, Color(color, 0.5 + lift * 0.5), true, -1.0, true)
