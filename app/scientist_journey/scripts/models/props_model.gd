extends "res://scientist_journey/scripts/models/model_3d.gd"
## Solid props: the experiment table, the hypothesis board and the blue crystals.

const WOOD := [Color("FFE6C8"), 0.15, 0.0, "wood.webp"]
const WOOD_DARK := [Color("D9B48E"), 0.12, 0.0, "wood.webp"]
const BRASS := [Color("C9983F"), 0.7]
const PAPER := [Color("F5E6C4"), 0.02]
const GLASS := [Color("CFE9EE"), 0.85, 0.12]


func build(kind: String, height: float) -> Node3D:
	match kind:
		"station":
			_table()
		"board":
			_board()
		_:
			_crystal(height)
	return self


func _table() -> void:
	box(self, Vector3(2.3, 0.1, 1.05), Vector3(0, 0.95, 0), WOOD)
	for s in [-1.0, 1.0]:
		box(self, Vector3(0.62, 0.82, 0.9), Vector3(s * 0.78, 0.5, 0), WOOD_DARK)
		for z in [-0.42, 0.42]:
			box(self, Vector3(0.12, 0.95, 0.12), Vector3(s * 1.07, 0.47, z), WOOD)
			box(self, Vector3(0.17, 0.14, 0.17), Vector3(s * 1.1, 0.95, z * 1.14), BRASS)
		box(self, Vector3(0.44, 0.2, 0.05), Vector3(s * 0.26, 0.8, 0.45), WOOD)
		ball(self, Vector3.ONE * 0.06, Vector3(s * 0.26, 0.8, 0.5), BRASS, Vector3.ZERO, 8)
	for i in 4:  # books on the left shelf
		box(self, Vector3(0.09, 0.42, 0.28), Vector3(-0.97 + i * 0.11, 0.42, 0.36), [[Color("5B6D7A"), Color("7C8A4A"), Color("9C3F33"), Color("C08A3A")][i], 0.1], Vector3(0, 0, 0.1 if i == 3 else 0.0))
	box(self, Vector3(0.46, 0.22, 0.05), Vector3(0.78, 0.3, 0.46), WOOD)
	ball(self, Vector3.ONE * 0.06, Vector3(0.78, 0.3, 0.5), BRASS, Vector3.ZERO, 8)
	_flask(Vector3(-0.72, 1.0, -0.12), 0.17, 0.44, Color("7CC4DC"))
	_flask(Vector3(-0.5, 1.0, 0.24), 0.11, 0.28, Color("F0A030"))
	for i in 3:
		_flask(Vector3(-0.34 + i * 0.12, 1.06, -0.3), 0.035, 0.34, [Color("7CC4DC"), Color("F0A030"), Color("8FD07A")][i])
	box(self, Vector3(0.46, 0.04, 0.12), Vector3(-0.22, 1.2, -0.3), BRASS)
	# The plant under test, in its pot.
	tube(self, Vector3(0.12, 1.0, 0.05), Vector3(0.12, 1.2, 0.05), 0.1, 0.14, [Color("B4623C"), 0.1])
	for i in 9:
		var a := i * 2.4
		ball(self, Vector3(0.11, 0.03, 0.24), Vector3(0.12 + cos(a) * 0.11, 1.28 + i * 0.025, 0.05 + sin(a) * 0.11), [Color("5FAE3F"), 0.15], Vector3(-0.5, PI * 0.5 - a, 0), 8)
	# Magnifying glass on its stand.
	tube(self, Vector3(0.62, 1.0, -0.1), Vector3(0.62, 1.05, -0.1), 0.15, 0.12, BRASS, 16)
	tube(self, Vector3(0.62, 1.05, -0.1), Vector3(0.6, 1.4, -0.1), 0.025, 0.02, BRASS, 8)
	tube(self, Vector3(0.6, 1.4, -0.1), Vector3(0.5, 1.5, 0), 0.02, 0.02, BRASS, 8)
	hoop(self, 0.16, 0.022, Vector3(0.4, 1.6, 0.06), BRASS, Vector3(1.15, 0, 0.3))
	ball(self, Vector3(0.3, 0.03, 0.3), Vector3(0.4, 1.6, 0.06), GLASS, Vector3(1.15, 0, 0.3))
	for i in 3:
		hoop(self, 0.1, 0.014, Vector3(0.8, 1.015 + i * 0.026, 0.28), [Color("C8703C"), 0.6])
	ball(self, Vector3(0.13, 0.2, 0.13), Vector3(-1.0, 1.11, 0.28), [Color("FFC860"), 0.4, 0.9], Vector3.ZERO, 12)
	tube(self, Vector3(-1.0, 1.0, 0.28), Vector3(-1.0, 1.05, 0.28), 0.09, 0.06, BRASS)


func _flask(pos: Vector3, r: float, h: float, liquid: Color) -> void:
	tube(self, pos, pos + Vector3(0, h * 0.6, 0), r, r, [liquid, 0.7, 0.15], 16)
	tube(self, pos + Vector3(0, h * 0.6, 0), pos + Vector3(0, h, 0), r * 1.02, r * 1.02, GLASS, 16)
	hoop(self, r, r * 0.1, pos + Vector3(0, h, 0), GLASS)


func _board() -> void:
	var b := joint(self, Vector3(0, 1.12, 0))
	b.rotation.x = -0.2
	box(b, Vector3(1.75, 1.2, 0.09), Vector3.ZERO, WOOD_DARK)
	var face := QuadMesh.new()
	face.size = Vector2(1.62, 1.08)
	part(b, face, Vector3(0, 0, 0.05), [Color("DADADA"), 0.05, 0.0, "board_face.webp"])
	for s in [-1.0, 1.0]:
		box(b, Vector3(0.09, 1.26, 0.14), Vector3(s * 0.87, 0, 0.01), WOOD)
		box(b, Vector3(1.83, 0.09, 0.14), Vector3(0, s * 0.6, 0.01), WOOD)
		tube(self, Vector3(s * 0.72, 0, 0.22), Vector3(s * 0.5, 1.6, -0.14), 0.045, 0.04, WOOD, 8)
	hoop(b, 0.15, 0.035, Vector3(0, 0.66, 0), WOOD, Vector3(PI / 2, 0, 0))
	tube(self, Vector3(0, 0, -0.75), Vector3(0, 1.5, -0.14), 0.045, 0.04, WOOD, 8)


func _crystal(h: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 9:
		var a := i * 2.4
		var far := 0.0 if i == 0 else 0.17 + 0.05 * (i % 3)
		var tall := 1.0 if i == 0 else rng.randf_range(0.36, 0.68)
		var base := Vector3(cos(a) * far, -0.04, sin(a) * far) * h
		var lean := Vector3(cos(a), 0, sin(a)) * (0.0 if i == 0 else 0.3) * tall * h
		var top := base + Vector3(0, tall * h * 0.78, 0) + lean * 0.78
		var r := h * (0.125 if i == 0 else 0.075)
		var look := [Color("3FC4DE").lerp(Color("A5F2F5"), rng.randf() * 0.6), 0.8, 0.22]
		tube(self, base, top, r * 0.85, r, look, 6)
		tube(self, top, base + Vector3(0, tall * h, 0) + lean, r, 0.002, look, 6)
	for i in 8:
		var a := TAU * i / 8.0
		ball(self, Vector3(0.2, 0.14, 0.2) * h, Vector3(cos(a) * 0.26, 0.02, sin(a) * 0.26) * h, [Color("3D5C73"), 0.2], Vector3(0.3, a, 0), 6)
	set_shader_parameter("rim_color", Color("D8FFFF"))
	set_shader_parameter("rim", 0.6)
