extends CharacterBody3D
## Jagadish in the 3D world. Screen-up walks away from the camera. Joystick or WASD to move, Shift to dash.

signal walked(distance: float)

const Model := preload("res://scientist_journey/scripts/models/jagadish_model.gd")
const FX := preload("res://scientist_journey/scripts/gameplay/fx3d.gd")
const WALK := 2.6
const RUN := 5.0
const DASH := 13.0
const LEAN := -0.24  # back towards the high camera, so his face shows

@onready var health: Node = $HealthSystem
@onready var abilities: Node = $AbilitySystem

var joystick := Vector2.ZERO
var facing := Vector3(0, 0, 1)
var controls_on := true
var _lens_left := 0.0
var model: Node3D
var _dash_left := 0.0
var _safe_left := 0.0


func _ready() -> void:
	add_to_group("player")
	health.setup(100.0)
	var lean := Node3D.new()
	lean.name = "Body"
	lean.rotation.x = LEAN
	add_child(lean)
	model = Model.new()
	lean.add_child(model)
	abilities.used.connect(func(id: String):
		if id == "dash":
			_dash_left = 0.18
		elif id == "lens":
			_lens_left = 2.2)


func _physics_process(delta: float) -> void:
	_safe_left = maxf(0.0, _safe_left - delta)
	var stick := Input.get_vector("sj_left", "sj_right", "sj_up", "sj_down")
	if joystick.length() > 0.12:
		stick = joystick
	if not controls_on:
		stick = Vector2.ZERO
	_lens_left = maxf(0.0, _lens_left - delta)
	if controls_on and Input.is_action_just_pressed("sj_dash"):
		abilities.try_use("dash")
	var target := Vector3.ZERO
	if stick.length() > 0.12:
		facing = Vector3(stick.x, 0, stick.y).normalized()
		target = facing * lerpf(WALK, RUN, smoothstep(0.45, 0.95, stick.length())) * minf(1.0, stick.length() + 0.35)
	var flat := Vector3(velocity.x, 0, velocity.z).move_toward(target, 38.0 * delta)
	if _dash_left > 0.0:
		_dash_left -= delta
		flat = facing * DASH
	velocity = Vector3(flat.x, velocity.y - 22.0 * delta if not is_on_floor() else -0.5, flat.z)
	var was := position
	move_and_slide()
	var gone := Vector2(position.x - was.x, position.z - was.z).length()
	walked.emit(gone)
	model.rotation.y = lerp_angle(model.rotation.y, atan2(facing.x, facing.z), minf(1.0, delta * 12.0))
	model.pose = "lens" if _lens_left > 0.0 else "walk"
	model.animate(delta, gone / maxf(delta, 0.0001))


## An enemy touched him. A dash, or the moment after a hit, keeps him safe.
func hurt(amount: float, from: Vector3) -> void:
	if _dash_left > 0.0 or _safe_left > 0.0 or not health.take(amount):
		return
	_safe_left = 0.9
	var away := position - from
	away.y = 0.0
	velocity += away.normalized() * 6.0
	FX.words(get_parent(), position + Vector3(0, 2.0, 0), "-" + BanglaUtils.to_bangla_digits(int(amount)), Color("FFB0A0"))
	model.flash(Color(1.0, 0.35, 0.3))
