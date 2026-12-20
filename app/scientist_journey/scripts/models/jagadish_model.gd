extends "res://scientist_journey/scripts/models/model_3d.gd"
## Jagadish as a solid figure. His head is sculpted after the supplied drawings (nose, lids, lips, cheeks,
## ears and combed hair are real shapes) and his eyes are separate, so he can look about and blink.
## The kurta, pyjama, sandals, satchel and lens follow the same drawings.
## pose: walk or lens.

const ART := "res://scientist_journey/assets/characters/jagadish/"
const FULL := Color(0.836, 0.836, 0.836)  # cancels the shader's brightening, so drawings keep their colours
const LINEN := [Color(0.86, 0.84, 0.81), 0.03, 0.0, "linen.webp"]
const TROUSERS := [Color(0.8, 0.78, 0.75), 0.03, 0.0, "linen.webp"]
const SKIN := [Color("EBCBAB"), 0.06]
const LEATHER := [Color("94694C"), 0.2]
const LEATHER_DARK := [Color("745039"), 0.18]
const BRASS := [Color("A98445"), 0.6]
## Kurta outline from collar to hem: height, half width, half depth, forward shift.
const KURTA := [[0.69, 0.055, 0.055, 0.0], [0.675, 0.085, 0.075, 0.0], [0.645, 0.15, 0.095, 0.0], [0.6, 0.185, 0.11, 0.0], [0.5, 0.18, 0.125, 0.005],
		[0.35, 0.175, 0.13, 0.01], [0.2, 0.185, 0.14, 0.01], [0.05, 0.2, 0.15, 0.005], [-0.12, 0.218, 0.165, 0.0], [-0.125, 0.19, 0.14, 0.0], [-0.1, 0.02, 0.02, 0.0]]

var pose := "walk"
var _chest: Node3D
var _head: Node3D
var _eyes: Array = []
var _lids: Array = []
var _blink := 2.0
var _hips: Array = []
var _knees: Array = []
var _arms: Array = []
var _elbows: Array = []
var _bag: Node3D
var _lens: Node3D
var _step := 0.0
var _t := 0.0


func _ready() -> void:
	_chest = joint(self, Vector3(0, 0.62, 0))
	# Kurta: shoulders, waist and a flared hem.
	loft(_chest, KURTA, [FULL, 0.03, 0.0, ART + "kurta_wrap.webp"])
	tube(_chest, Vector3(0, 0.62, 0), Vector3(0, 0.78, 0.01), 0.062, 0.058, SKIN)
	hoop(_chest, 0.07, 0.016, Vector3(0, 0.69, 0.004), LINEN)

	_head = joint(_chest, Vector3(0, 0.735, 0.012))
	var sculpt: Node = load(ART + "head.glb").instantiate()
	var skin := ShaderMaterial.new()
	skin.shader = preload("res://scientist_journey/resources/head3d.gdshader")
	_mats["head"] = skin  # so hit flashes reach his face too
	for m in sculpt.find_children("*", "MeshInstance3D", true, false):
		var face := MeshInstance3D.new()
		face.mesh = m.mesh
		face.material_override = skin
		_head.add_child(face)
	sculpt.free()
	for s in [-1.0, 1.0]:
		var eye := joint(_head, Vector3(s * 0.06, 0.15, 0.1105))
		ball(eye, Vector3.ONE * 0.079, Vector3.ZERO, [Color("F6F1EA"), 0.75, 0.1], Vector3.ZERO, 24)
		ball(eye, Vector3(0.048, 0.048, 0.013), Vector3(0, 0, 0.034), [Color("5A3620"), 0.5, 0.1], Vector3.ZERO, 20)
		ball(eye, Vector3(0.037, 0.037, 0.011), Vector3(0, -0.002, 0.0362), [Color("A06A3C"), 0.5, 0.25], Vector3.ZERO, 20)
		ball(eye, Vector3(0.024, 0.024, 0.008), Vector3(0, 0, 0.0387), [Color("0E0A08"), 0.9], Vector3.ZERO, 16)
		_eyes.append(eye)
		for g in [[Vector3(-0.0075, 0.0085, 0.0412), 0.0095], [Vector3(0.006, -0.0065, 0.0415), 0.0045]]:
			ball(eye, Vector3(g[1], g[1], 0.004), g[0], [Color.WHITE, 0.9, 1.0], Vector3.ZERO, 10)
		var lid := ball(_head, Vector3.ONE * 0.0845, Vector3(s * 0.06, 0.15, 0.1105), [Color("E6BE98"), 0.06], Vector3.ZERO, 20)
		lid.visible = false
		_lids.append(lid)

	for s in [-1.0, 1.0]:
		var hip := joint(self, Vector3(s * 0.088, 0.56, 0))
		loft(hip, [[0.04, 0.095, 0.1, 0.0], [-0.1, 0.1, 0.105, 0.0], [-0.25, 0.083, 0.088, 0.0]], TROUSERS)
		var knee := joint(hip, Vector3(0, -0.24, 0))
		loft(knee, [[0.03, 0.082, 0.087, 0.0], [-0.08, 0.072, 0.076, 0.0], [-0.17, 0.06, 0.064, 0.0], [-0.2, 0.062, 0.066, 0.0], [-0.2, 0.03, 0.03, 0.0]], TROUSERS)
		tube(knee, Vector3(0, -0.18, 0), Vector3(0, -0.275, 0), 0.034, 0.034, SKIN, 10)
		ball(knee, Vector3(0.086, 0.06, 0.17), Vector3(0, -0.28, 0.032), SKIN)
		box(knee, Vector3(0.092, 0.022, 0.19), Vector3(0, -0.308, 0.032), LEATHER_DARK)
		for z in [0.015, 0.065]:
			box(knee, Vector3(0.093, 0.016, 0.024), Vector3(0, -0.252 - z * 0.12, z), LEATHER, Vector3(0.1, 0.25 if z > 0.03 else -0.25, 0))
		_hips.append(hip)
		_knees.append(knee)
		var arm := joint(_chest, Vector3(s * 0.175, 0.595, 0))
		ball(arm, Vector3(0.125, 0.12, 0.125), Vector3.ZERO, LINEN)
		loft(arm, [[0.0, 0.06, 0.062, 0.0], [-0.12, 0.054, 0.057, 0.0], [-0.24, 0.052, 0.054, 0.0]], LINEN)
		var elbow := joint(arm, Vector3(0, -0.23, 0))
		ball(elbow, Vector3(0.104, 0.1, 0.106), Vector3.ZERO, LINEN, Vector3.ZERO, 12)
		loft(elbow, [[0.0, 0.052, 0.054, 0.0], [-0.14, 0.056, 0.058, 0.0], [-0.185, 0.062, 0.064, 0.0], [-0.185, 0.03, 0.03, 0.0]], LINEN)
		tube(elbow, Vector3(0, -0.16, 0), Vector3(0, -0.225, 0), 0.028, 0.03, SKIN, 10)
		ball(elbow, Vector3(0.062, 0.085, 0.068), Vector3(0, -0.255, 0.004), SKIN, Vector3.ZERO, 12)
		ball(elbow, Vector3(0.024, 0.055, 0.026), Vector3(s * -0.03, -0.24, 0.026), SKIN, Vector3(0.3, 0, 0), 8)
		_arms.append(arm)
		_elbows.append(elbow)

	# Satchel on his right hip, its strap across the chest and back, with notebook and pencil.
	var strap := []
	for i in 23:
		# From the bag up over his left shoulder in front, and down again behind, lying on the cloth.
		var t := i / 22.0
		var up := 0.5 - 0.5 * cos(t * TAU)
		var y := lerpf(0.0, 0.672, up)
		var x := lerpf(-0.2, 0.095, up)
		var r := _cloth_at(y)
		var z := r.y * sqrt(maxf(0.0, 1.0 - pow(x / r.x, 2.0))) + 0.012
		strap.append(Vector3(x, y, z if t < 0.5 else -z))
	strap[11] = Vector3(0.095, 0.69, 0.0)
	for i in strap.size() - 1:
		tube(_chest, strap[i], strap[i + 1], 0.017, 0.017, LEATHER, 6)
	_bag = joint(_chest, Vector3(-0.235, 0.02, 0.02))
	box(_bag, Vector3(0.085, 0.2, 0.22), Vector3(0, -0.07, 0), LEATHER)
	box(_bag, Vector3(0.095, 0.11, 0.23), Vector3(-0.003, -0.02, 0), LEATHER_DARK)
	box(_bag, Vector3(0.012, 0.09, 0.03), Vector3(-0.052, -0.07, 0), LEATHER)
	ball(_bag, Vector3.ONE * 0.025, Vector3(-0.056, -0.095, 0), BRASS, Vector3.ZERO, 8)
	box(_bag, Vector3(0.03, 0.11, 0.13), Vector3(0.01, 0.07, -0.02), [Color("55645C"), 0.1], Vector3(0.08, 0, 0))
	tube(_bag, Vector3(0, 0.02, 0.07), Vector3(0, 0.13, 0.085), 0.008, 0.008, [Color("E0A030"), 0.2], 6)

	_lens = joint(_elbows[1], Vector3(0, -0.26, 0.03))
	tube(_lens, Vector3(0, 0, -0.02), Vector3(0, 0, 0.11), 0.012, 0.014, LEATHER_DARK, 8)
	hoop(_lens, 0.062, 0.009, Vector3(0, 0, 0.18), BRASS, Vector3(0, 0, PI / 2))
	ball(_lens, Vector3(0.012, 0.112, 0.112), Vector3(0, 0, 0.18), [Color("CDEFF5"), 0.9, 0.35], Vector3.ZERO, 16)
	_lens.visible = false
	set_shader_parameter("rim", 0.06)


## Half width and half depth of the kurta at a height.
func _cloth_at(y: float) -> Vector2:
	for k in KURTA.size() - 1:
		if y <= KURTA[k][0] and y >= KURTA[k + 1][0]:
			var t := inverse_lerp(KURTA[k][0], KURTA[k + 1][0], y)
			return Vector2(lerpf(KURTA[k][1], KURTA[k + 1][1], t), lerpf(KURTA[k][2], KURTA[k + 1][2], t))
	return Vector2(0.2, 0.15)


func animate(delta: float, speed: float) -> void:
	_t += delta
	var go := clampf(speed / 2.2, 0.0, 1.0)
	var run := smoothstep(3.0, 5.0, speed)
	_step += delta * (2.0 if speed < 0.2 else 4.2 + speed * 1.75)
	var s := sin(_step)
	var quick := minf(1.0, delta * 11.0)
	var looking := pose == "lens"
	_lens.visible = looking
	for i in 2:
		var d := s if i == 0 else -s
		var side := -1.0 if i == 0 else 1.0
		_hips[i].rotation.x = -d * (0.52 + 0.22 * run) * go
		_knees[i].rotation.x = maxf(0.0, sin(_step + (0.0 if i == 0 else PI) + 1.9)) * (0.75 + 0.55 * run) * go + 0.03
		var arm := Vector3(d * (0.5 + 0.35 * run) * go, 0, side * 0.1)
		var bend := -0.12 - (0.3 + 0.9 * run) * go
		if looking and i == 1:
			arm = Vector3(-0.95, -0.35, 0.12)
			bend = -1.15
		_arms[i].rotation = _arms[i].rotation.lerp(arm, quick)
		_elbows[i].rotation.x = lerpf(_elbows[i].rotation.x, bend, quick)
	_chest.position.y = 0.62 + absf(cos(_step)) * 0.032 * go + sin(_t * 1.9) * 0.003
	_chest.rotation = Vector3(0.05 * go + 0.1 * run, -s * 0.1 * go, s * 0.02 * go)
	_head.rotation = Vector3(0.12 if looking else -0.04 * go, s * 0.06 * go + sin(_t * 0.6) * 0.14 * (1.0 - go), 0)
	_bag.rotation.x = s * 0.14 * go
	# Eyes wander a little when he stands, and blink every few seconds.
	var look := Vector3(0.1 if looking else 0.02 + 0.05 * sin(_t * 0.37), 0.28 * sin(_t * 0.53) * (1.0 - go), 0)
	for e in _eyes:
		e.rotation = e.rotation.lerp(look, minf(1.0, delta * 6.0))
	_blink -= delta
	if _blink < -0.11:
		_blink = randf_range(2.2, 4.6)
	for l in _lids:
		l.visible = _blink < 0.0
