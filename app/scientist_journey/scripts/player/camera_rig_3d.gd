extends Camera3D
## Tilted chase camera, like a mobile arena game: high, behind, perspective, and gently late.

const TILT := 37.0
const DISTANCE := 11.5
var target: Node3D
var rival: Node3D  # in a boss fight the camera pulls back and keeps both in view
var _far := 0.0
var _shake := 0.0


func _ready() -> void:
	fov = 42.0
	far = 90.0
	rotation_degrees.x = -TILT
	current = true


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func snap() -> void:
	position = _goal()


func _goal() -> Vector3:
	var a := deg_to_rad(TILT)
	var ahead: Vector3 = target.velocity * 0.18
	var middle := target.position
	if is_instance_valid(rival):
		middle += (rival.position - target.position).limit_length(7.0) * 0.45
	# Look past him, so the way ahead is not under the goal card.
	return middle + Vector3(ahead.x, 0.9, ahead.z - 1.7) + Vector3(0, sin(a), cos(a)) * (DISTANCE + _far)


func _physics_process(delta: float) -> void:
	if target == null:
		return
	_far = move_toward(_far, 6.0 if is_instance_valid(rival) else 0.0, delta * 4.0)
	position = position.lerp(_goal(), 1.0 - exp(-5.0 * delta))
	_shake = move_toward(_shake, 0.0, delta * 1.5)
	h_offset = randf_range(-_shake, _shake)
	v_offset = randf_range(-_shake, _shake)
