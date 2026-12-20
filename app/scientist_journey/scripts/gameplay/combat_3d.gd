extends Node
## Jagadish's science abilities in 3D: the light ray (J) and the Curiosity Pulse (Space).
## Sits under the player; buttons call the same AbilitySystem the keys do.

const FX := preload("res://scientist_journey/scripts/gameplay/fx3d.gd")
const RAY_SPEED := 14.0
const RAY_RANGE := 8.0
const PULSE_RANGE := 4.6
const RAY_DAMAGE := 12.0

var power := 1.0
@onready var player: CharacterBody3D = get_parent()


func _ready() -> void:
	player.get_node("AbilitySystem").used.connect(func(id: String):
		if id == "science":
			_ray()
		elif id == "pulse":
			_pulse())


func _physics_process(_delta: float) -> void:
	for pair in [["sj_science", "science"], ["sj_pulse", "pulse"]]:
		if player.controls_on and Input.is_action_just_pressed(pair[0]):
			player.abilities.try_use(pair[1])


func nearest(reach: float) -> Node3D:
	var best: Node3D = null
	for e in get_tree().get_nodes_in_group("enemy"):
		var d: float = e.global_position.distance_to(player.global_position)
		if e.is_alive() and d < reach:
			reach = d
			best = e
	return best


func _ray() -> void:
	var enemy := nearest(RAY_RANGE)
	var dir: Vector3 = player.facing
	if enemy != null:
		dir = enemy.global_position - player.global_position
		dir.y = 0.0
		dir = dir.normalized()
	var bolt := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.15
	s.height = 0.3
	bolt.mesh = s
	bolt.material_override = FX.glow_material(Color(0.55, 0.95, 1.0))
	bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var light := OmniLight3D.new()
	light.light_color = Color("8FF0FF")
	light.light_energy = 2.0
	light.omni_range = 3.0
	bolt.add_child(light)
	player.get_parent().add_child(bolt)
	bolt.position = player.position + Vector3(0, 0.9, 0) + dir * 0.4
	var left := RAY_RANGE
	while left > 0.0 and is_inside_tree():
		await get_tree().physics_frame
		var step := RAY_SPEED / Engine.physics_ticks_per_second
		bolt.position += dir * step
		left -= step
		for e in get_tree().get_nodes_in_group("enemy"):
			var gap: Vector3 = e.position - bolt.position
			if e.is_alive() and Vector2(gap.x, gap.z).length() < 0.65:
				e.hurt(RAY_DAMAGE * power)
				FX.burst(player.get_parent(), bolt.position, Color(0.5, 0.95, 1.0), 14, 2.4)
				left = 0.0
				break
	if is_instance_valid(bolt):
		bolt.queue_free()


func _pulse() -> void:
	var here := player.position
	FX.ring(player.get_parent(), here, Color(0.4, 0.95, 0.95), PULSE_RANGE, 0.5)
	FX.ring(player.get_parent(), here, Color(1.0, 0.85, 0.4), PULSE_RANGE * 0.7, 0.65)
	for n in get_tree().get_nodes_in_group("pulse_target"):
		if n.position.distance_to(here) <= PULSE_RANGE:
			n.on_pulse(here)
