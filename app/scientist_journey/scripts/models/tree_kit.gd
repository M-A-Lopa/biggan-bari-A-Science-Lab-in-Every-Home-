extends RefCounted
## Builds solid trees as meshes: real trunks and branches, and crowns made of many leaf clusters turned
## every way. Meshes are one unit tall, shared between all trees of a kind, and scaled when placed.

const TILES := "res://scientist_journey/assets/environments/tiles/"
const VARIANTS := 3
static var _meshes := {}
static var _materials := {}


static func make(kind: String, height: float, variant: int) -> MeshInstance3D:
	var key := "%s%d" % [kind, variant % VARIANTS]
	if not _meshes.has(key):
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(key)
		_meshes[key] = _build(kind, rng)
	var m := MeshInstance3D.new()
	m.mesh = _meshes[key]
	m.scale = Vector3.ONE * height
	return m


static func _material(file: String, wind := 0.035) -> ShaderMaterial:
	if not _materials.has(file):
		var m := ShaderMaterial.new()
		m.shader = preload("res://scientist_journey/resources/foliage3d.gdshader")
		m.set_shader_parameter("tex", load(TILES + file))
		m.set_shader_parameter("wind", wind)
		_materials[file] = m
	return _materials[file]


static func _build(kind: String, rng: RandomNumberGenerator) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var wood := _start()
	var leaves := _start()
	var file := "clump.png"
	match kind:
		"palm":
			file = "palm_leaf.png"
			_palm(wood, leaves, rng)
		"banana":
			file = "banana_leaf.png"
			_banana(wood, leaves, rng)
		"bush", "hibiscus":
			_bush(wood, leaves, rng)
		_:
			_big_tree(wood, leaves, rng)
	wood.commit(mesh)
	mesh.surface_set_material(0, _material("bark.webp"))
	leaves.commit(mesh)
	mesh.surface_set_material(1, _material(file))
	if kind == "hibiscus":
		var flowers := _start()
		for i in 11:
			var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.25, 1), rng.randf_range(-0.3, 1)).normalized()
			_card(flowers, Vector3(0, 0.42, 0) + d * Vector3(0.5, 0.5, 0.46), d, 0.3, rng.randf() * TAU, d, Color.WHITE)
		flowers.commit(mesh)
		mesh.surface_set_material(2, _material("hibiscus_flower.png"))
	return mesh


static func _start() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func _vertex(st: SurfaceTool, p: Vector3, n: Vector3, uv: Vector2, c: Color) -> void:
	st.set_color(c)
	st.set_normal(n)
	st.set_uv(uv)
	st.add_vertex(p)


## Round limb through a list of points.
static func _limb(st: SurfaceTool, points: Array, radii: Array, color := Color(1.45, 1.22, 0.98)) -> void:
	const SIDES := 9
	var run := 0.0
	for i in points.size() - 1:
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		var next := run + a.distance_to(b)
		var up := (b - a).normalized()
		var x := up.cross(Vector3.BACK if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
		var z := x.cross(up)
		for s in SIDES:
			var q := []
			for k in [s, s + 1]:
				var ang: float = TAU * k / SIDES
				q.append(x * cos(ang) + z * sin(ang))
			var u := [s * 2.0 / SIDES, (s + 1) * 2.0 / SIDES]
			for v in [[0, 0], [0, 1], [1, 1], [0, 0], [1, 1], [1, 0]]:
				var d: Vector3 = q[v[0]]
				var top: bool = v[1] == 1
				_vertex(st, (b if top else a) + d * (radii[i + 1] if top else radii[i]), d, Vector2(u[v[0]], (next if top else run) * 3.0), color)
		run = next


static func _card(st: SurfaceTool, p: Vector3, face: Vector3, size: float, roll: float, normal: Vector3, color: Color) -> void:
	var x := face.cross(Vector3.UP if absf(face.y) < 0.95 else Vector3.RIGHT).normalized()
	var y := x.cross(face).normalized()
	var r := (x * cos(roll) + y * sin(roll)) * size * 0.5
	var u := (y * cos(roll) - x * sin(roll)) * size * 0.5
	var q := [p - r - u, p + r - u, p + r + u, p - r + u]
	var uv := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
	for i in [0, 1, 2, 0, 2, 3]:
		_vertex(st, q[i], normal, uv[i], color)


## A rounded mass of leaf clusters. Clusters on top catch the light, those below are darker.
static func _crown(st: SurfaceTool, centre: Vector3, r: Vector3, count: int, size: float, rng: RandomNumberGenerator, tint := Color.WHITE) -> void:
	for i in count:
		var y := 1.0 - 2.0 * (i + 0.5) / count
		var a := i * 2.39996 + rng.randf_range(-0.3, 0.3)
		var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
		var depth := rng.randf_range(0.72, 1.0)
		var shade := lerpf(0.62, 1.2, clampf(d.y * 0.5 + 0.5, 0, 1)) * lerpf(0.8, 1.0, depth) * rng.randf_range(0.92, 1.08)
		var face := (d + Vector3(rng.randf_range(-0.45, 0.45), rng.randf_range(-0.1, 0.5), rng.randf_range(-0.45, 0.45))).normalized()
		_card(st, centre + d * r * depth, face, size * rng.randf_range(0.85, 1.2), rng.randf() * TAU, d, Color(tint.r * shade, tint.g * shade, tint.b * shade))


static func _big_tree(wood: SurfaceTool, leaves: SurfaceTool, rng: RandomNumberGenerator) -> void:
	var bend := rng.randf_range(-0.04, 0.04)
	_limb(wood, [Vector3(0, -0.03, 0), Vector3(0, 0.05, 0), Vector3(bend, 0.2, 0.01), Vector3(bend * 1.6, 0.42, 0)], [0.085, 0.058, 0.044, 0.034])
	for i in 6:
		var a := TAU * i / 6.0 + rng.randf() * 0.4
		var d := Vector3(cos(a), 0, sin(a))
		_limb(wood, [Vector3(0, 0.07, 0) + d * 0.03, d * 0.09 + Vector3(0, 0.015, 0), d * 0.16 - Vector3(0, 0.025, 0)], [0.03, 0.022, 0.008])
	var fork := Vector3(bend * 1.4, 0.36, 0)
	for i in 6:
		var a := TAU * i / 6.0 + rng.randf_range(-0.3, 0.3)
		var tip := Vector3(cos(a) * 0.29, rng.randf_range(0.6, 0.72), sin(a) * 0.25)
		_limb(wood, [fork, fork.lerp(tip, 0.5) + Vector3(0, -0.03, 0), tip], [0.026, 0.018, 0.008])
		_crown(leaves, tip + Vector3(0, 0.04, 0), Vector3(0.19, 0.13, 0.18), 26, 0.2, rng, Color(0.76, 0.88, 0.68))
	_crown(leaves, Vector3(0, 0.8, 0), Vector3(0.27, 0.17, 0.25), 46, 0.22, rng, Color(0.82, 0.92, 0.72))
	_crown(leaves, Vector3(0, 0.66, 0), Vector3(0.2, 0.1, 0.18), 20, 0.24, rng, Color(0.6, 0.65, 0.6))


static func _palm(wood: SurfaceTool, leaves: SurfaceTool, rng: RandomNumberGenerator) -> void:
	var lean := Vector3(rng.randf_range(-0.14, 0.14), 0, rng.randf_range(-0.05, 0.05))
	var pts := []
	var rad := []
	for i in 9:
		var t := i / 8.0
		pts.append(lean * t * t + Vector3(0, t * 0.76 - 0.02, 0))
		rad.append(lerpf(0.034, 0.017, t) * (1.1 if i % 2 else 0.95) + (0.018 if i == 0 else 0.0))
	_limb(wood, pts, rad, Color(1.3, 1.2, 1.05))
	var top: Vector3 = pts[-1]
	for i in 4:
		var a := TAU * i / 4.0
		var p := top + Vector3(cos(a) * 0.03, -0.02, sin(a) * 0.03)
		_limb(wood, [p + Vector3(0, 0.02, 0), p, p - Vector3(0, 0.022, 0)], [0.006, 0.021, 0.004], Color(0.9, 0.95, 0.5))
	for i in 14:
		var a := TAU * i / 14.0 * 2.0 + rng.randf_range(-0.2, 0.2)
		_blade(leaves, top, a, 0.36 * rng.randf_range(0.9, 1.1), 0.12, rng.randf_range(0.5, 1.05) if i < 7 else rng.randf_range(-0.05, 0.4), 1.9, rng.randf_range(0.9, 1.15))


static func _banana(wood: SurfaceTool, leaves: SurfaceTool, rng: RandomNumberGenerator) -> void:
	for s in 2:
		var base := Vector3(s * 0.13 - 0.04, 0, s * -0.07)
		var h := 0.46 - s * 0.14
		_limb(wood, [base - Vector3(0, 0.03, 0), base + Vector3(0.01, h * 0.5, 0), base + Vector3(0, h, 0)], [0.055, 0.042, 0.028], Color(1.1, 1.5, 0.75))
		for i in 8 - s * 2:
			_blade(leaves, base + Vector3(0, h, 0), TAU * i / (8.0 - s * 2) + rng.randf_range(-0.25, 0.25), (0.5 - s * 0.1) * rng.randf_range(0.85, 1.1), 0.17, rng.randf_range(0.75, 1.2), 1.7, rng.randf_range(0.9, 1.2))


## A long leaf that rises, arches over and hangs; the two halves fold along the middle.
static func _blade(st: SurfaceTool, from: Vector3, turn: float, length: float, width: float, rise: float, bow: float, shade: float) -> void:
	const N := 7
	var out := Vector3(cos(turn), 0, sin(turn))
	var side := Vector3(-out.z, 0, out.x)
	var mid := [from]
	for i in N:
		var ang := rise - bow * (i + 0.5) / N
		mid.append(mid[-1] + (out * cos(ang) + Vector3.UP * sin(ang)) * length / N)
	for i in N:
		for s in [-1.0, 1.0]:
			var q := []
			for k in [i, i + 1]:
				var w: Vector3 = side * s * width * 0.5 - Vector3(0, width * 0.16, 0)
				q.append([mid[k], Vector2(0.5, 1.0 - float(k) / N)])
				q.append([mid[k] + w, Vector2(0.5 + s * 0.5, 1.0 - float(k) / N)])
			var n: Vector3 = (Vector3.UP + out * 0.25 + side * s * 0.35).normalized()
			var c := Color.WHITE * shade * lerpf(0.75, 1.15, float(i) / N)
			for v in [0, 1, 3, 0, 3, 2]:
				_vertex(st, q[v][0], n, q[v][1], c)


static func _bush(wood: SurfaceTool, leaves: SurfaceTool, rng: RandomNumberGenerator) -> void:
	_limb(wood, [Vector3(0, -0.05, 0), Vector3(0, 0.3, 0)], [0.05, 0.02])
	for i in 4:  # several uneven mounds, not one ball
		var a := TAU * i / 4.0 + rng.randf()
		var k := rng.randf_range(0.7, 1.1)
		_crown(leaves, Vector3(cos(a) * 0.3, 0.34 * k, sin(a) * 0.24), Vector3(0.32, 0.34, 0.3) * k, 16, 0.42, rng, Color(0.78, 0.92, 0.68))
	_crown(leaves, Vector3(0, 0.55, 0), Vector3(0.28, 0.32, 0.26), 16, 0.42, rng, Color(0.84, 0.96, 0.72))
	_crown(leaves, Vector3(0, 0.3, 0), Vector3(0.3, 0.28, 0.28), 14, 0.5, rng, Color(0.55, 0.62, 0.55))
