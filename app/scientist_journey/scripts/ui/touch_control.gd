extends Control
## Base for on-screen controls. Tracks one finger each, so moving and attacking work together.

var _finger := -1


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		_touch(event.index, event.position, event.pressed)
	elif event is InputEventScreenDrag and event.index == _finger:
		_moved(event.position)
	elif event is InputEventMouse and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			_touch(99, event.position, event.pressed)
		elif event is InputEventMouseMotion and _finger == 99:
			_moved(event.position)


func _touch(index: int, pos: Vector2, pressed: bool) -> void:
	if pressed and _finger == -1 and _hit(pos):
		_finger = index
		_down(pos)
		get_viewport().set_input_as_handled()
	elif not pressed and index == _finger:
		_finger = -1
		_up()


func _hit(pos: Vector2) -> bool:
	return get_global_rect().has_point(pos)


func _down(_pos: Vector2) -> void:
	pass


func _moved(_pos: Vector2) -> void:
	pass


func _up() -> void:
	pass


func release() -> void:
	if _finger != -1:
		_finger = -1
		_up()
