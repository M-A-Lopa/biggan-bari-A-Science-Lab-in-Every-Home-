extends CharacterBody3D
## The Forest Guardian. Stone covers his heart crystal, so rays barely scratch him. When he slams or
## charges beside a crystal that a Curiosity Pulse has charged, its resonance cracks the stone and stuns
## him; then rays do full damage. The Observation Lens lights up the weak point.

signal calmed
signal half_way
signal exposed(on: bool)
signal armour_hit
signal health_changed(hp: float, top: float)

enum State { WAKE, STALK, SLAM_UP, CHARGE_UP, CHARGE, CAST_UP, RECOVER, STUNNED, CALM }

const Model := preload("res://scientist_journey/scripts/models/guardian_model.gd")
const FX := preload("res://scientist_journey/scripts/gameplay/fx3d.gd")
const SLAM := 3.1
const ARMOUR := 0.1

var max_hp := 260.0
var hp := 260.0
var state := State.WAKE
var arena := Rect2(-10, -23, 20, 13)
var _time := 2.0
var _turn := 0
var _dir := Vector3.ZERO
var _touched := false
var _angry := false
var _body: Node3D = Model.new()
var _heading := Vector3.BACK
var _heart := OmniLight3D.new()
var _t := 0.0


func _ready() -> void:
	add_to_group("enemy")
	add_to_group("boss")
	add_to_group("t_boss")
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	collision_layer = 0
	var c := CollisionShape3D.new()
	c.shape = SphereShape3D.new()
	c.shape.radius = 0.8
	c.position.y = 0.9
	add_child(c)
	var lean := Node3D.new()
	lean.rotation.x = -0.2  # towards the high camera, so his face shows
	add_child(lean)
	lean.add_child(_body)
	_heart.light_color = Color("FFC04A")
	_heart.light_energy = 0.0
	_heart.omni_range = 4.0
	_heart.position = Vector3(0, 2.2, 1.2)
	_body.add_child(_heart)
	_dissolve(1.0)
	create_tween().tween_method(_dissolve, 1.0, 0.0, 1.6)


func _dissolve(v: float) -> void:
	_body.set_shader_parameter("dissolve", v)


func is_alive() -> bool:
	return state != State.CALM and state != State.WAKE


func _look(to: Vector3) -> void:
	_heading = to
	_body.pose = "walk"


func _enter(next: State, seconds: float) -> void:
	state = next
	_time = seconds


func reveal() -> void:
	_heart.light_energy = maxf(_heart.light_energy, 5.0)


func _physics_process(delta: float) -> void:
	_t += delta
	_time -= delta
	_heart.light_energy = move_toward(_heart.light_energy, 5.0 if state == State.STUNNED else 0.0, delta * 3.0)
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if state == State.CALM or player == null:
		return
	var to := player.position - position
	to.y = 0.0
	var pace := 0.75 if _angry else 1.0
	var target := Vector3.ZERO
	match state:
		State.WAKE:
			if _time <= 0.0:
				_enter(State.STALK, 1.2)
		State.STALK:
			target = to.normalized() * (2.2 if _angry else 1.6) if to.length() > 1.4 else Vector3.ZERO
			_look(to)
			if _time <= 0.0:
				_choose(to, pace)
		State.SLAM_UP:
			_body.position.y = 0.7 * (1.0 - maxf(0.0, _time) / (0.9 * pace))
			if _time <= 0.0:
				_slam(player)
		State.CHARGE_UP:
			_body.position.x = sin(_t * 55.0) * 0.06
			if _time <= 0.0:
				_body.position.x = 0.0
				_touched = false
				_enter(State.CHARGE, 1.0)
		State.CHARGE:
			velocity = _dir * 8.0
			if not _touched and to.length() < 1.4:
				_touched = true
				player.hurt(16.0, position)
			var edge := not arena.has_point(Vector2(position.x, position.z) + Vector2(_dir.x, _dir.z) * 0.4)
			if _charged_crystal(2.0) != null or edge or _time <= 0.0:
				velocity = Vector3.ZERO
				if not _resonate(2.6):
					_enter(State.RECOVER, 0.9)
		State.CAST_UP:
			if _time <= 0.0:
				_cast(to)
		State.RECOVER:
			if _time <= 0.0:
				_enter(State.STALK, 1.3 * pace)
		State.STUNNED:
			_body.rotation.z = sin(_t * 9.0) * 0.05
			if _time <= 0.0:
				_body.show_heart(false)
				exposed.emit(false)
				_enter(State.STALK, 0.8)
	if state != State.CHARGE:
		velocity = velocity.move_toward(target, 14.0 * delta)
	velocity.y = 0.0
	move_and_slide()
	position.x = clampf(position.x, arena.position.x, arena.end.x)
	position.z = clampf(position.z, arena.position.y, arena.end.y)
	position.y = lerpf(position.y, player.position.y, minf(1.0, delta * 2.0))
	_body.rotation.y = lerp_angle(_body.rotation.y, atan2(_heading.x, _heading.z), minf(1.0, delta * 5.0))
	_body.animate(delta, velocity.length())


func _choose(to: Vector3, pace: float) -> void:
	_turn += 1
	_body.rotation.z = 0.0
	_body.position.y = 0.0
	if _turn % 3 == 0:
		_heading = to
		_body.pose = "cast"
		_enter(State.CAST_UP, 0.8 * pace)
	elif to.length() < SLAM * 1.1:
		_body.pose = "slam"
		FX.ring(get_parent(), position, Color(1.0, 0.35, 0.2), SLAM, 0.9 * pace)
		_enter(State.SLAM_UP, 0.9 * pace)
	else:
		_dir = to.normalized()
		_look(to)
		_warn()
		_enter(State.CHARGE_UP, 0.85 * pace)


## A red strip shows where he is about to charge.
func _warn() -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(1.5, 0.04, 7.0)
	m.mesh = b
	var mat := FX.glow_material(Color(1.0, 0.3, 0.15, 0.55))
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = position + _dir * 3.8 + Vector3(0, 0.15, 0)
	m.rotation.y = atan2(_dir.x, _dir.z)
	get_parent().add_child(m)
	var t := m.create_tween()
	t.tween_property(mat, "albedo_color:a", 0.0, 1.0)
	t.tween_callback(m.queue_free)


func _slam(player: Node3D) -> void:
	_body.position.y = 0.0
	_body.pose = "walk"
	FX.ring(get_parent(), position, Color(0.75, 1.0, 0.4), SLAM, 0.3)
	FX.burst(get_parent(), position + Vector3(0, 0.3, 0), Color("B8D878"), 34, 4.0)
	get_viewport().get_camera_3d().shake(0.22)
	if player.position.distance_to(position) < SLAM:
		player.hurt(14.0, position)
	if not _resonate(SLAM + 0.5):
		_enter(State.RECOVER, 0.9)


## Glowing seeds fan out towards the player. A pulse breaks them.
func _cast(to: Vector3) -> void:
	var n := 5 if _angry else 3
	for i in n:
		_seed(to.normalized().rotated(Vector3.UP, deg_to_rad((i - (n - 1) / 2.0) * 17.0)))
	_enter(State.RECOVER, 0.8)


func _seed(dir: Vector3) -> void:
	var s := preload("res://scientist_journey/scripts/ai/seed_3d.gd").new()
	s.direction = dir
	s.position = position + Vector3(0, 0.9, 0) + dir
	get_parent().add_child(s)


func _charged_crystal(reach: float) -> Node3D:
	for c in get_tree().get_nodes_in_group("t_resonance"):
		var gap: Vector3 = c.position - position
		if c.charged and Vector2(gap.x, gap.z).length() < reach:
			return c
	return null


func _resonate(reach: float) -> bool:
	var c := _charged_crystal(reach)
	if c == null:
		return false
	c.discharge()
	FX.ring(get_parent(), c.position, Color(0.5, 1.0, 1.0), reach, 0.4)
	FX.burst(get_parent(), position + Vector3(0, 2.0, 0.6), Color(0.7, 1.0, 1.0), 44, 5.0)
	_body.pose = "dizzy"
	_body.show_heart(true)
	_body.position = Vector3.ZERO
	_body.flash(Color(0.6, 1.0, 1.0))
	_enter(State.STUNNED, 5.5)
	exposed.emit(true)
	return true


func hurt(amount: float) -> void:
	if not is_alive():
		return
	var open := state == State.STUNNED
	var dealt := amount * (1.0 if open else ARMOUR)
	hp = maxf(0.0, hp - dealt)
	health_changed.emit(hp, max_hp)
	_body.flash(Color.WHITE if open else Color(0.6, 0.6, 0.6))
	if open:
		FX.words(get_parent(), position + Vector3(0, 3.8, 0), BanglaUtils.to_bangla_digits(int(dealt)), Color("FFD24A"), 72)
	else:
		FX.words(get_parent(), position + Vector3(0, 3.8, 0), "পাথরে ঢাকা", Color("D8D2C4"), 40)
		armour_hit.emit()
	if not _angry and hp <= max_hp * 0.5:
		_angry = true
		half_way.emit()
	if hp <= 0.0:
		_calm()


func _calm() -> void:
	state = State.CALM
	for g in ["enemy", "boss", "t_boss"]:
		remove_from_group(g)
	_body.rotation.z = 0.0
	_body.pose = "walk"
	FX.ring(get_parent(), position, Color(1.0, 0.88, 0.45), 6.0, 1.0)
	FX.burst(get_parent(), position + Vector3(0, 1.8, 0), Color(1.0, 0.88, 0.5), 60, 5.0)
	var t := create_tween()
	t.tween_interval(0.9)
	t.tween_method(_dissolve, 0.0, 1.0, 1.3)
	t.tween_callback(func():
		calmed.emit()
		queue_free())
