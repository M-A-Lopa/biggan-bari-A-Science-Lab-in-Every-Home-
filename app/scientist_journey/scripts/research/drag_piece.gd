extends Control
## One piece of equipment on the experiment table. Drag it; it glides home if it does not belong there.

signal dropped(piece: Control, at: Vector2)

var id := ""
var home := Vector2.ZERO
var placed := false
var _held := false
var _grab := Vector2.ZERO


func setup(piece_id: String, pic: TextureRect, text: Label) -> void:
	id = piece_id
	name = "Piece_" + piece_id
	size = Vector2(84, 92)
	pivot_offset = size * 0.5
	add_child(pic)
	pic.position = Vector2(7, 0)
	pic.size = Vector2(70, 66)
	add_child(text)
	text.position = Vector2(-10, 67)
	text.size = Vector2(104, 22)


func _gui_input(event: InputEvent) -> void:
	if placed:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_held = event.pressed
		z_index = 10 if _held else 0
		scale = Vector2.ONE * (1.12 if _held else 1.0)
		if _held:
			_grab = event.position
		else:
			dropped.emit(self, get_global_rect().get_center())
	elif event is InputEventMouseMotion and _held:
		position += event.position - _grab


func go_home() -> void:
	create_tween().tween_property(self, "position", home, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func settle(centre: Vector2) -> void:
	placed = true
	create_tween().tween_property(self, "global_position", centre - size * 0.5, 0.15)
