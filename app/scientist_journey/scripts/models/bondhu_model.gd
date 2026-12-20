extends "res://scientist_journey/scripts/models/model_3d.gd"
## Bondhu Bot as a solid figure, modelled on the supplied drawing. Walks with legs and arms, waves, looks about.

const CREAM := [Color("F4E8D2"), 0.45]
const TEAL := [Color("4DB5B3"), 0.45]
const DARK := [Color("2B211A"), 0.5]
const GOLD := [Color("D9962F"), 0.6]
const LIGHT := [Color("FFC84A"), 0.2, 0.75]
const LEAF := [Color("9BCB4E"), 0.25]

var _body: Node3D
var _head: Node3D
var _legs: Array = []
var _knees: Array = []
var _arms: Array = []
var _step := 0.0
var _t := 0.0
var _wave := 1.6


func _ready() -> void:
	_body = joint(self, Vector3(0, 0.36, 0))
	# Torso, chest badge and side panels.
	ball(_body, Vector3(0.36, 0.4, 0.31), Vector3(0, 0.13, 0), CREAM, Vector3.ZERO, 24)
	for s in [-1.0, 1.0]:
		ball(_body, Vector3(0.12, 0.31, 0.27), Vector3(s * 0.135, 0.13, -0.01), TEAL, Vector3(0, 0, s * 0.1))
		ball(_body, Vector3(0.05, 0.13, 0.1), Vector3(s * 0.165, 0.04, 0.09), LEAF, Vector3(0, 0, s * 0.3), 10)
	var badge := CylinderMesh.new()
	badge.top_radius = 0.075
	badge.bottom_radius = 0.075
	badge.height = 0.02
	part(_body, badge, Vector3(0, 0.17, 0.15), DARK, Vector3(PI / 2, 0, 0))
	hoop(_body, 0.078, 0.011, Vector3(0, 0.17, 0.156), GOLD, Vector3(PI / 2, 0, 0))
	var atom := QuadMesh.new()
	atom.size = Vector2(0.105, 0.105)
	part(_body, atom, Vector3(0, 0.17, 0.162), [Color.WHITE, 0.1, 0.8, "atom.png"])
	ball(_body, Vector3.ONE * 0.035, Vector3(0, 0.04, 0.148), [Color("8CFF5A"), 0.2, 1.2], Vector3.ZERO, 8)
	tube(_body, Vector3(0, 0.3, 0), Vector3(0, 0.39, 0), 0.07, 0.07, DARK)
	# Head: helmet, dark screen, smile, ears and aerial.
	_head = joint(_body, Vector3(0, 0.36, 0))
	ball(_head, Vector3(0.56, 0.44, 0.46), Vector3(0, 0.19, 0), CREAM, Vector3.ZERO, 28)
	ball(_head, Vector3(0.47, 0.31, 0.34), Vector3(0, 0.18, 0.075), DARK, Vector3.ZERO, 28)
	ball(_head, Vector3(0.17, 0.07, 0.3), Vector3(0, 0.395, 0), TEAL)
	for s in [-1.0, 1.0]:
		var eye := []
		for i in 7:
			var a := PI * i / 6.0
			eye.append(_screen(s * 0.1 + cos(a) * 0.04, 0.18 + sin(a) * 0.045))
		curve_line(_head, eye, 0.0095, LIGHT)
		curve_line(_head, [_screen(s * 0.1 - 0.02, 0.262), _screen(s * 0.1 + 0.02, 0.262)], 0.006, LIGHT)
		tube(_head, Vector3(s * 0.25, 0.18, 0), Vector3(s * 0.31, 0.18, 0), 0.1, 0.085, TEAL, 18)
		tube(_head, Vector3(s * 0.3, 0.18, 0), Vector3(s * 0.32, 0.18, 0), 0.055, 0.05, GOLD, 14)
		ball(_head, Vector3(0.04, 0.19, 0.1), Vector3(s * 0.335, 0.26, -0.05), LEAF, Vector3(-0.25, 0, s * -0.35), 12)
	var mouth := []
	for i in 6:
		var a := PI + PI * i / 5.0
		mouth.append(_screen(cos(a) * 0.032, 0.12 + sin(a) * 0.02))
	curve_line(_head, mouth, 0.0075, LIGHT)
	tube(_head, Vector3(0, 0.4, 0), Vector3(0, 0.5, 0), 0.016, 0.012, TEAL, 8)
	ball(_head, Vector3.ONE * 0.075, Vector3(0, 0.53, 0), LIGHT, Vector3.ZERO, 12)
	for s in [-1.0, 1.0]:
		var hip := joint(self, Vector3(s * 0.1, 0.33, 0))
		ball(hip, Vector3(0.115, 0.17, 0.12), Vector3(0, -0.05, 0), CREAM)
		var knee := joint(hip, Vector3(0, -0.125, 0))
		ball(knee, Vector3(0.1, 0.09, 0.11), Vector3.ZERO, TEAL, Vector3.ZERO, 12)
		tube(knee, Vector3(0, -0.02, 0), Vector3(0, -0.15, 0), 0.05, 0.072, CREAM)
		ball(knee, Vector3(0.15, 0.1, 0.22), Vector3(0, -0.165, 0.035), CREAM)
		ball(knee, Vector3(0.162, 0.05, 0.235), Vector3(0, -0.185, 0.035), TEAL)
		ball(knee, Vector3(0.06, 0.025, 0.05), Vector3(0, -0.125, 0.105), LIGHT, Vector3(0.4, 0, 0), 8)
		_legs.append(hip)
		_knees.append(knee)
		var arm := joint(_body, Vector3(s * 0.185, 0.24, 0))
		ball(arm, Vector3(0.12, 0.12, 0.13), Vector3.ZERO, TEAL)
		tube(arm, Vector3(s * 0.01, -0.03, 0), Vector3(s * 0.03, -0.12, 0), 0.034, 0.034, CREAM)
		ball(arm, Vector3.ONE * 0.07, Vector3(s * 0.03, -0.125, 0), DARK, Vector3.ZERO, 10)
		tube(arm, Vector3(s * 0.03, -0.13, 0), Vector3(s * 0.035, -0.235, 0.01), 0.042, 0.06, CREAM)
		hoop(arm, 0.055, 0.009, Vector3(s * 0.035, -0.237, 0.01), GOLD)
		ball(arm, Vector3(0.085, 0.08, 0.075), Vector3(s * 0.035, -0.27, 0.012), TEAL, Vector3.ZERO, 10)
		for f in 3:
			ball(arm, Vector3(0.025, 0.06, 0.027), Vector3(s * 0.035 + (f - 1) * 0.027, -0.31, 0.02), TEAL, Vector3.ZERO, 8)
		_arms.append(arm)


## A point on the curved face screen.
func _screen(x: float, y: float) -> Vector3:
	var u := x / 0.235
	var v := (y - 0.18) / 0.155
	return Vector3(x, y, 0.075 + 0.172 * sqrt(maxf(0.05, 1.0 - u * u - v * v)))


func animate(delta: float, speed: float) -> void:
	_t += delta
	var go := clampf(speed / 2.0, 0.0, 1.0)
	_step += delta * (3.0 + speed * 2.6)
	var s := sin(_step)
	for i in 2:
		var d := s if i == 0 else -s
		_legs[i].rotation.x = -d * 0.62 * go
		_knees[i].rotation.x = maxf(0.0, sin(_step + (0.0 if i == 0 else PI) + 1.9)) * 0.8 * go
		_arms[i].rotation.x = d * 0.6 * go
		_arms[i].rotation.z = (0.12 if i == 1 else -0.12)
	_body.position.y = 0.36 + absf(cos(_step)) * 0.028 * go + sin(_t * 2.0) * 0.004
	_body.rotation.z = s * 0.05 * go
	_body.rotation.x = 0.1 * go
	_head.rotation = Vector3(-0.08 * go, sin(_t * 0.7) * 0.22 * (1.0 - go), -s * 0.03 * go)
	_wave = maxf(0.0, _wave - delta) if go < 0.2 else 0.0
	if _wave > 0.0:
		_arms[1].rotation.z = 2.5 + sin(_t * 11.0) * 0.3


func wave() -> void:
	_wave = 1.8
