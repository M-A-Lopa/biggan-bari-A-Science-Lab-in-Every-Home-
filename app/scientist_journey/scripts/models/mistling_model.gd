extends "res://scientist_journey/scripts/models/model_3d.gd"
## Mistling as a solid little cloud creature: puffs of mist, glowing eyes, stubby arms and feet.
## mood: calm, attack or dizzy.

const MIST := [Color("CDB4EA"), 0.05, 0.12]
const PALE := [Color("D9C6F1"), 0.05, 0.14]
const EYE := [Color("A636F5"), 0.2, 1.7]
const DARK := [Color("43205F"), 0.1]

var mood := "calm"
var _body: Node3D
var _arms: Array = []
var _feet: Array = []
var _tail: Array = []
var _mouth: MeshInstance3D
var _step := 0.0
var _t := randf() * 6.0


func _ready() -> void:
	_body = joint(self, Vector3(0, 0.52, 0))
	ball(_body, Vector3(0.76, 0.7, 0.68), Vector3.ZERO, MIST, Vector3.ZERO, 22)
	for i in 15:
		var y := 0.85 - 1.5 * i / 14.0
		var a := i * 2.4 + 0.6
		var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
		if d.z > 0.45 and absf(d.y) < 0.6:
			continue  # keep the face clear
		ball(_body, Vector3.ONE * (0.46 + 0.07 * sin(i * 3.1)), d * Vector3(0.23, 0.2, 0.18), PALE if d.y > 0.25 else MIST, Vector3.ZERO, 14)
	for s in [-1.0, 1.0]:
		ball(_body, Vector3(0.17, 0.11, 0.07), Vector3(s * 0.15, 0.05, 0.345), EYE, Vector3(0, s * 0.35, s * 0.35), 12)
		ball(_body, Vector3(0.22, 0.06, 0.09), Vector3(s * 0.16, 0.125, 0.335), MIST, Vector3(0, s * 0.3, s * 0.42), 12)
		var arm := joint(_body, Vector3(s * 0.36, -0.02, 0.08))
		ball(arm, Vector3(0.2, 0.17, 0.18), Vector3(s * 0.06, 0, 0), MIST, Vector3.ZERO, 12)
		ball(arm, Vector3(0.18, 0.16, 0.17), Vector3(s * 0.17, -0.02, 0.04), PALE, Vector3.ZERO, 12)
		_arms.append(arm)
		var foot := joint(self, Vector3(s * 0.17, 0.1, 0.03))
		ball(foot, Vector3(0.24, 0.2, 0.3), Vector3.ZERO, MIST, Vector3.ZERO, 12)
		_feet.append(foot)
	_mouth = ball(_body, Vector3(0.14, 0.024, 0.05), Vector3(0, -0.07, 0.35), DARK, Vector3.ZERO, 12)
	var wisp := _body
	for i in 4:
		wisp = joint(wisp, Vector3(0, 0.33, -0.03) if i == 0 else Vector3(0.045, 0.1, -0.02))
		ball(wisp, Vector3.ONE * (0.25 - i * 0.055), Vector3.ZERO, PALE, Vector3.ZERO, 12)
		_tail.append(wisp)
	set_shader_parameter("puff", 0.035)
	set_shader_parameter("rim_color", Color("F3E6FF"))
	set_shader_parameter("rim", 0.5)


func animate(delta: float, speed: float) -> void:
	_t += delta
	_step += delta * (2.5 + speed * 4.0)
	var go := clampf(speed / 1.5, 0.0, 1.0)
	var s := sin(_step)
	for i in 2:
		var d := s if i == 0 else -s
		_feet[i].position.z = 0.03 + d * 0.15 * go
		_feet[i].position.y = 0.1 + maxf(0.0, cos(_step) * (1.0 if i == 0 else -1.0)) * 0.1 * go
	_body.position.y = 0.52 + absf(s) * 0.05 * go + sin(_t * 2.2) * 0.015
	_body.rotation.z = (sin(_t * 14.0) * 0.2) if mood == "dizzy" else s * 0.09 * go
	_body.rotation.x = -0.3 if mood == "attack" else 0.12 * go
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var up := 1.15 if mood == "attack" else 0.12 * sin(_t * 3.0 + i)
		_arms[i].rotation.z = lerp_angle(_arms[i].rotation.z, side * up, minf(1.0, delta * 12.0))
	_mouth.scale.y = move_toward(_mouth.scale.y, 0.13 if mood == "attack" else 0.022, delta)
	for i in _tail.size():
		_tail[i].rotation.z = sin(_t * 2.4 - i * 0.7) * 0.24
