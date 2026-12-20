extends "res://scientist_journey/scripts/models/model_3d.gd"
## The Forest Guardian as a solid giant: bark body, stone plates, leaf mane, antlers and a heart crystal
## that stays behind stone until the armour cracks. pose: walk, slam, cast or dizzy.

const BARK := [Color("F2D6B4"), 0.05, 0.0, "bark.webp"]
const DEEP := [Color("C9A684"), 0.05, 0.0, "bark.webp"]
const STONE := [Color("B4B6AA"), 0.12]
const MOSS := [Color("8A9E4C"), 0.05]
const LEAF := [Color("6E9A48"), 0.12]
const LEAF2 := [Color("93B85A"), 0.12]
const CLAW := [Color("3A241B"), 0.4]
const GREEN := [Color("5DF5A0"), 0.2, 1.8]
const AMBER := [Color("FFB42E"), 0.5, 1.3]

var pose := "walk"
var _chest: Node3D
var _head: Node3D
var _legs: Array = []
var _knees: Array = []
var _arms: Array = []
var _elbows: Array = []
var _plates: Array = []
var _open := 0.0
var _step := 0.0
var _t := 0.0


func _ready() -> void:
	_chest = joint(self, Vector3(0, 1.5, 0))
	ball(_chest, Vector3(1.15, 1.0, 0.85), Vector3(0, 0.12, 0), DEEP)
	ball(_chest, Vector3(1.75, 1.25, 1.1), Vector3(0, 0.75, 0), BARK, Vector3.ZERO, 22)
	for s in [-1.0, 1.0]:
		ball(_chest, Vector3(0.72, 0.55, 0.42), Vector3(s * 0.36, 0.84, 0.42), BARK, Vector3(0, s * 0.3, 0))
		ball(_chest, Vector3(0.5, 0.2, 0.6), Vector3(s * 0.62, 1.28, 0), MOSS)
		tube(_chest, Vector3(s * 0.55, 1.2, 0.35), Vector3(s * 0.14, 0.2, 0.5), 0.06, 0.04, DEEP, 8)
		ball(_chest, Vector3(0.07, 0.24, 0.05), Vector3(s * 0.52, 0.62, 0.53), GREEN, Vector3(0, 0, s * 0.4), 8)
	ball(_chest, Vector3(0.46, 0.58, 0.28), Vector3(0, 0.72, 0.52), AMBER, Vector3.ZERO, 6)
	for s in [-1.0, 1.0]:
		var plate := joint(_chest, Vector3(s * 0.3, 0.74, 0.5))
		ball(plate, Vector3(0.42, 0.78, 0.3), Vector3(s * -0.14, 0, 0.12), STONE, Vector3(0, 0, s * 0.12), 7)
		_plates.append(plate)
	# Leaf skirt and back mane.
	for i in 12:
		var a := TAU * i / 12.0
		ball(_chest, Vector3(0.34, 0.85, 0.07), Vector3(sin(a) * 0.52, -0.42, cos(a) * 0.4), LEAF if i % 2 else LEAF2, Vector3(-0.22 * cos(a), a, 0), 8)
	for i in 14:
		var a := PI * 0.55 + PI * 0.9 * (i % 7) / 6.0
		ball(_chest, Vector3(0.36, 0.75, 0.08), Vector3(sin(a) * 0.72, 1.3 - floorf(i / 7.0) * 0.45, cos(a) * 0.55), LEAF2 if i % 2 else LEAF, Vector3(-0.35, a, 0), 8)
	_head = joint(_chest, Vector3(0, 1.48, 0.3))
	ball(_head, Vector3(0.66, 0.66, 0.6), Vector3(0, 0.1, 0.05), BARK)
	ball(_head, Vector3(0.4, 0.3, 0.36), Vector3(0, -0.04, 0.32), BARK)
	ball(_head, Vector3(0.19, 0.11, 0.12), Vector3(0, 0.07, 0.49), CLAW, Vector3.ZERO, 8)
	box(_head, Vector3(0.25, 0.025, 0.03), Vector3(0, -0.1, 0.485), CLAW)
	ball(_head, Vector3(0.12, 0.22, 0.06), Vector3(0, 0.36, 0.3), GREEN, Vector3(-0.4, 0, 0), 6)
	for s in [-1.0, 1.0]:
		ball(_head, Vector3(0.15, 0.075, 0.07), Vector3(s * 0.16, 0.16, 0.325), GREEN, Vector3(0, s * 0.3, s * 0.3), 10)
		ball(_head, Vector3(0.27, 0.09, 0.12), Vector3(s * 0.17, 0.235, 0.32), DEEP, Vector3(0, s * 0.3, s * 0.36), 10)
		var root := Vector3(s * 0.17, 0.36, 0)
		var mid := Vector3(s * 0.42, 0.72, -0.05)
		var tip := Vector3(s * 0.36, 1.12, 0.02)
		tube(_head, root, mid, 0.07, 0.052, DEEP, 8)
		tube(_head, mid, tip, 0.052, 0.018, DEEP, 8)
		tube(_head, mid, Vector3(s * 0.75, 0.92, 0), 0.04, 0.014, DEEP, 8)
		tube(_head, Vector3(s * 0.3, 0.55, -0.02), Vector3(s * 0.17, 0.82, 0.08), 0.035, 0.012, DEEP, 8)
		for p in [tip, Vector3(s * 0.75, 0.92, 0), Vector3(s * 0.17, 0.82, 0.08)]:
			ball(_head, Vector3(0.12, 0.22, 0.05), p + Vector3(0, 0.07, 0), LEAF2, Vector3(0.2, s * 0.5, s * -0.4), 8)
	for i in 15:
		var a := PI * 0.18 + TAU * 0.82 * i / 14.0 - PI * 0.5
		var d := Vector3(cos(a), sin(a), 0)
		ball(_head, Vector3(0.22, 0.46, 0.07), d * 0.4 + Vector3(0, 0.1, 0.1 - 0.12 * (i % 2)), LEAF if i % 2 else LEAF2, Vector3(0, 0, a - PI * 0.5), 8)
	for i in 3:
		ball(_head, Vector3(0.14, 0.4, 0.06), Vector3((i - 1) * 0.09, -0.3, 0.33), LEAF2, Vector3(0.15, 0, (i - 1) * 0.25), 8)
	for s in [-1.0, 1.0]:
		var hip := joint(self, Vector3(s * 0.42, 1.38, 0))
		ball(hip, Vector3(0.62, 0.85, 0.66), Vector3(s * 0.04, -0.28, 0), BARK)
		var knee := joint(hip, Vector3(s * 0.04, -0.62, 0.02))
		ball(knee, Vector3(0.42, 0.36, 0.3), Vector3(0, 0, 0.14), STONE, Vector3.ZERO, 7)
		tube(knee, Vector3(0, 0.05, 0), Vector3(0, -0.6, 0), 0.22, 0.28, BARK)
		ball(knee, Vector3(0.64, 0.34, 0.86), Vector3(0, -0.62, 0.14), MOSS)
		for c in 3:
			ball(knee, Vector3(0.14, 0.14, 0.28), Vector3((c - 1) * 0.18, -0.68, 0.55), CLAW, Vector3(0.2, 0, 0), 8)
		_legs.append(hip)
		_knees.append(knee)
		var arm := joint(_chest, Vector3(s * 0.95, 1.08, 0))
		ball(arm, Vector3(0.68, 0.6, 0.64), Vector3(s * 0.05, 0.02, 0), STONE, Vector3(0, 0, s * 0.3), 8)
		tube(arm, Vector3(s * 0.05, -0.08, 0), Vector3(s * 0.14, -0.72, 0), 0.23, 0.2, BARK)
		var elbow := joint(arm, Vector3(s * 0.14, -0.74, 0))
		tube(elbow, Vector3.ZERO, Vector3(s * 0.04, -0.72, 0.06), 0.21, 0.3, BARK)
		ball(elbow, Vector3(0.3, 0.6, 0.4), Vector3(s * 0.22, -0.42, 0), STONE, Vector3(0, 0, s * 0.1), 7)
		ball(elbow, Vector3(0.5, 0.42, 0.5), Vector3(s * 0.04, -0.84, 0.08), MOSS)
		for c in 4:
			ball(elbow, Vector3(0.12, 0.34, 0.14), Vector3(s * 0.04 + (c - 1.5) * 0.14, -1.06, 0.14), CLAW, Vector3(0.25, 0, 0), 8)
		_arms.append(arm)
		_elbows.append(elbow)
	set_shader_parameter("rim_color", Color("FFE9A8"))
	set_shader_parameter("rim", 0.28)


## The stone over the heart swings open when the armour cracks.
func show_heart(on: bool) -> void:
	_open = 1.0 if on else 0.0


func animate(delta: float, speed: float) -> void:
	_t += delta
	_step += delta * (1.6 + speed * 1.5)
	var go := clampf(speed / 1.5, 0.0, 1.0)
	var s := sin(_step)
	var ease_in := minf(1.0, delta * 9.0)
	for i in 2:
		var d := s if i == 0 else -s
		var side := -1.0 if i == 0 else 1.0
		_legs[i].rotation.x = -d * 0.5 * go
		_knees[i].rotation.x = maxf(0.0, sin(_step + (0.0 if i == 0 else PI) + 1.9)) * 0.6 * go
		var arm := Vector3(d * 0.45 * go, 0, side * 0.16)
		var bend := -0.25
		match pose:
			"slam":
				arm = Vector3(-2.7, 0, side * 0.2)
				bend = -0.4
			"cast":
				arm = Vector3(-1.1, 0, side * 1.0)
				bend = -0.9
			"dizzy":
				arm = Vector3(0.15, 0, side * 0.35)
				bend = -0.1
		_arms[i].rotation = _arms[i].rotation.lerp(arm, ease_in)
		_elbows[i].rotation.x = lerpf(_elbows[i].rotation.x, bend, ease_in)
		_plates[i].rotation.y = lerpf(_plates[i].rotation.y, side * 1.5 * _open, ease_in)
		_plates[i].position.x = lerpf(_plates[i].position.x, side * (0.3 + 0.28 * _open), ease_in)
	_chest.position.y = 1.5 + absf(cos(_step)) * 0.07 * go + sin(_t * 1.8) * 0.02
	_chest.rotation.x = lerpf(_chest.rotation.x, 0.4 if pose == "dizzy" else 0.1 * go, ease_in)
	_chest.rotation.y = -s * 0.1 * go
	_head.rotation.x = 0.35 if pose == "dizzy" else 0.0
