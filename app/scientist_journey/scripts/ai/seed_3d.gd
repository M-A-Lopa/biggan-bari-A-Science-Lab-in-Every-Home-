extends Node3D
## A glowing seed thrown by the Forest Guardian.

const FX := preload("res://scientist_journey/scripts/gameplay/fx3d.gd")
var direction := Vector3.FORWARD
var _left := 2.4


func _ready() -> void:
	add_to_group("pulse_target")
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.2
	s.height = 0.4
	m.mesh = s
	m.material_override = FX.glow_material(Color(0.55, 1.0, 0.35))
	add_child(m)


func _physics_process(delta: float) -> void:
	position += direction * 4.2 * delta
	_left -= delta
	var p := get_tree().get_first_node_in_group("player") as Node3D
	if p != null and Vector2(p.position.x - position.x, p.position.z - position.z).length() < 0.55:
		p.hurt(8.0, position)
		on_pulse(position)
	elif _left <= 0.0:
		queue_free()


func on_pulse(_from: Vector3) -> void:
	FX.burst(get_parent(), position, Color(0.6, 1.0, 0.4), 12, 2.0)
	queue_free()
