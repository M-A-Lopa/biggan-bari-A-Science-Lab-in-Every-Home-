extends CharacterBody3D
## Mistling in the 3D world: waddles about near home, follows Jagadish when it notices him, then lunges.
## A Curiosity Pulse thins its mist, so it stops for a moment and takes double damage.

signal defeated(mistling: Node)

enum State { PATROL, CHASE, WINDUP, LUNGE, RECOVER, STUNNED, GONE }

const Model := preload("res://scientist_journey/scripts/models/mistling_model.gd")
const FX := preload("res://scientist_journey/scripts/gameplay/fx3d.gd")
const SIGHT := 6.5
const LEASH := 11.0
const REACH := 2.2
const SPEED := 1.9

@export var damage := 10.0
@export var max_hp := 44.0

var home := Vector3.ZERO
var state := State.PATROL
var hp := 44.0
var _time := 0.0
var _goal := Vector3.ZERO
var _dir := Vector3.ZERO
var _touched := false
var _pic: Node3D
var _look := Vector3.BACK
var _t := randf() * 6.0


func _ready() -> void:
	add_to_group("enemy")
	add_to_group("pulse_target")
	hp = max_hp
	home = position
	_goal = home
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	collision_layer = 0
	var shape := CollisionShape3D.new()
	shape.shape = SphereShape3D.new()
	shape.shape.radius = 0.4
	shape.position.y = 0.8
	add_child(shape)
	_pic = Model.new()
	_pic.scale = Vector3.ONE * 1.15
	var lean := Node3D.new()
	lean.rotation.x = -0.26  # towards the high camera, so its face shows
	add_child(lean)
	lean.add_child(_pic)


func is_alive() -> bool:
	return state != State.GONE


func _enter(next: State, seconds: float) -> void:
	state = next
	_time = seconds


func _physics_process(delta: float) -> void:
	if state == State.GONE:
		return
	_t += delta
	_time -= delta
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	var to := player.position - position
	to.y = 0.0
	var target := Vector3.ZERO
	match state:
		State.PATROL:
			if _time <= 0.0:
				_goal = home + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2))
				_time = 2.8
			target = (_goal - position).limit_length(1.0) * SPEED * 0.45
			if to.length() < SIGHT:
				FX.words(get_parent(), position + Vector3(0, 1.9, 0), "!", Color("FFD24A"), 80)
				_enter(State.CHASE, 0.0)
		State.CHASE:
			target = to.normalized() * SPEED
			_pic.mood = "calm"
			if to.length() > SIGHT * 1.5 or position.distance_to(home) > LEASH:
				_enter(State.PATROL, 0.0)
			elif to.length() < REACH:
				_pic.mood = "attack"
				_enter(State.WINDUP, 0.55)
		State.WINDUP:
			_pic.position.x = sin(_t * 60.0) * 0.05
			if _time <= 0.0:
				_pic.position.x = 0.0
				_dir = to.normalized()
				_touched = false
				_enter(State.LUNGE, 0.34)
		State.LUNGE:
			velocity = _dir * 7.5
			if not _touched and to.length() < 0.85:
				_touched = true
				player.hurt(damage, position)
			if _time <= 0.0:
				_enter(State.RECOVER, 0.9)
		State.RECOVER:
			if _time <= 0.0:
				_enter(State.CHASE, 0.0)
		State.STUNNED:
			if _time <= 0.0:
				_enter(State.CHASE, 0.0)
	if state != State.LUNGE:
		velocity = velocity.move_toward(target, 11.0 * delta)
	velocity.y = 0.0
	move_and_slide()
	position.y = lerpf(position.y, player.position.y, minf(1.0, delta * 3.0))
	# Face where it walks, or the player once it has noticed him.
	if state == State.PATROL:
		if velocity.length() > 0.2:
			_look = velocity
	elif state == State.LUNGE:
		_look = _dir
	elif state != State.STUNNED:
		_look = to
	_pic.rotation.y = lerp_angle(_pic.rotation.y, atan2(_look.x, _look.z), minf(1.0, delta * 8.0))
	_pic.animate(delta, velocity.length())


func on_pulse(from: Vector3) -> void:
	if state == State.GONE:
		return
	_pic.position.x = 0.0
	_pic.mood = "dizzy"
	var away := position - from
	away.y = 0.0
	velocity = away.normalized() * 5.0
	_enter(State.STUNNED, 1.9)
	hurt(10.0)


func hurt(amount: float) -> void:
	if state == State.GONE:
		return
	var dealt := amount * (2.0 if state == State.STUNNED else 1.0)
	hp -= dealt
	_pic.flash()
	FX.words(get_parent(), position + Vector3(0, 1.8, 0), BanglaUtils.to_bangla_digits(int(dealt)), Color("FFF1B8"))
	if state == State.PATROL:
		_enter(State.CHASE, 0.0)
	if hp <= 0.0:
		_fade_away()


func _fade_away() -> void:
	state = State.GONE
	remove_from_group("enemy")
	remove_from_group("pulse_target")
	FX.burst(get_parent(), position + Vector3(0, 0.9, 0), Color("C9A0F0"), 36, 3.6)
	var t := create_tween()
	t.tween_method(func(v: float): _pic.mat.set_shader_parameter("dissolve", v), 0.0, 1.0, 0.7)
	t.tween_callback(queue_free)
	defeated.emit(self)
