extends Node3D
## Bondhu Bot walks on the ground beside Jagadish and turns to face where he is going. When the way
## beside him is blocked by water or a wall, he follows in Jagadish's footsteps instead.

const Model := preload("res://scientist_journey/scripts/models/bondhu_model.gd")
const SPEED := 6.2
const LEAN := -0.26  # back towards the high camera, as the drawings do, so his face shows

var player: Node3D
var world: Node3D  # knows the ground height and the pond
var model: Node3D
var lean := Node3D.new()
var speed := 0.0
var _trail: Array[Vector3] = []
var _side := -1.0


func _ready() -> void:
	model = Model.new()
	lean.rotation.x = LEAN
	add_child(lean)
	lean.add_child(model)


func warp() -> void:
	position = player.position + Vector3(-1.1, 0, 0.3)
	if not _free(position):
		position = player.position + Vector3(0, 0, 0.4)
	_trail = [player.position]


func _free(to: Vector3) -> bool:
	if world != null and world.pond_ratio(Vector2(to.x, to.z)) < 1.12:
		return false
	var lift := Vector3(0, 0.7, 0)
	var q := PhysicsRayQueryParameters3D.create(player.global_position + lift, to + lift, 1, [player.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _physics_process(delta: float) -> void:
	if _trail.is_empty() or _trail[-1].distance_to(player.position) > 0.25:
		_trail.append(player.position)
		if _trail.size() > 6:
			_trail.pop_front()
	var right := Vector3(player.facing.z, 0, -player.facing.x)
	# Stay on the side he is already on, so he does not cut across Jagadish's path.
	var off := (position - player.position).dot(right)
	if absf(off) > 0.5:
		_side = signf(off)
	var want: Vector3 = player.position + right * _side * 1.1 - player.facing * 0.15
	if not _free(want):
		want = player.position - right * _side * 1.1
		if not _free(want):
			want = _trail[0]
	var to := want - position
	to.y = 0.0
	var pace := clampf(to.length() * 3.4, 0.0, SPEED) if to.length() > (0.35 if speed < 0.1 else 0.1) else 0.0
	speed = move_toward(speed, pace, delta * 22.0)
	var step := to.normalized() * minf(speed * delta, to.length())
	position += step
	var ground: float = world.height_at(Vector2(position.x, position.z)) if world != null else player.position.y
	position.y = lerpf(position.y, ground, minf(1.0, delta * 14.0))
	var look := to if speed > 0.5 else player.position - position + Vector3(0, 0, 1.6)
	model.rotation.y = lerp_angle(model.rotation.y, atan2(look.x, look.z), minf(1.0, delta * 9.0))
	model.animate(delta, speed)


func wave() -> void:
	model.wave()
