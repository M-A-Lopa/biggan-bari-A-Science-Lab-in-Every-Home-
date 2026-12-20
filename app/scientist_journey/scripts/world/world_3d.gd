extends Node3D
## Builds an outdoor zone in real 3D from a small JSON plan: uneven ground with worn paths, a sunken pond,
## mud houses with tiled roofs, drawn plants that cast shadows, sun, haze and drifting leaves.

const Cutout := preload("res://scientist_journey/scripts/world/cutout.gd")
const Trees := preload("res://scientist_journey/scripts/models/tree_kit.gd")
const SOLID := ["bigtree", "palm", "banana", "bush", "hibiscus"]
const TILES := "res://scientist_journey/assets/environments/tiles/"
const PROPS := "res://scientist_journey/assets/props/"
const WATER_Y := -0.42

var plan := {}
var size := Vector2(56, 48)
var _paths: Array = []
var _bumps := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()
var _noise_tex: NoiseTexture2D


func build(file: String) -> void:
	plan = JSON.parse_string(FileAccess.get_file_as_string(file))
	size = Vector2(plan["size"][0], plan["size"][1])
	for p in plan["paths"]:
		var line := PackedVector2Array()
		for q in p:
			line.append(Vector2(q[0], q[1]))
		_paths.append(line)
	_rng.seed = 7
	_bumps.frequency = 0.06
	var n := FastNoiseLite.new()
	n.frequency = 0.018
	_noise_tex = NoiseTexture2D.new()
	_noise_tex.noise = n
	_noise_tex.seamless = true
	_noise_tex.width = 256
	_noise_tex.height = 256
	_sun_and_air()
	_ground()
	_pond()
	for h in plan["houses"]:
		_house(h)
	for t in plan["trees"]:
		_plant(t[0], Vector2(t[1], t[2]), t[3], true)
	_border()
	_undergrowth()
	_rocks()
	for f in plan["fences"]:
		_fence(Vector2(f[0], f[1]), Vector2(f[2], f[3]))
	for h in plan.get("hedges", []):
		_hedge(Vector2(h[0], h[1]), Vector2(h[2], h[3]))
	if plan.get("air", "leaves") == "fireflies":
		_fireflies()
	else:
		_leaves()


func path_distance(p: Vector2) -> float:
	var best := INF
	for line in _paths:
		for i in line.size() - 1:
			best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1])))
	return best


## 0 at the pond's middle, 1 on its shore.
func pond_ratio(p: Vector2) -> float:
	var c := Vector2(plan["pond"]["pos"][0], plan["pond"]["pos"][1])
	var r := Vector2(plan["pond"]["r"][0], plan["pond"]["r"][1])
	return ((p - c) / r).length() + 0.06 * sin((p - c).angle() * 5.0)


func height_at(p: Vector2) -> float:
	var h := _bumps.get_noise_2dv(p) * 0.55 * smoothstep(1.0, 4.0, path_distance(p))
	var edge := maxf(absf(p.x) / (size.x * 0.5), absf(p.y) / (size.y * 0.5))
	h += smoothstep(0.78, 1.05, edge) * 2.4  # the land rises around the village
	for b in plan["houses"]:
		h *= smoothstep(2.0, 5.5, p.distance_to(Vector2(b["pos"][0], b["pos"][1])))
	var r := pond_ratio(p)
	return lerpf(-1.3, h, smoothstep(0.72, 1.12, r)) + 0.12 * smoothstep(0.95, 1.1, r) * (1.0 - smoothstep(1.1, 1.35, r))


func on_ground(p: Vector2) -> Vector3:
	return Vector3(p.x, height_at(p), p.y)


func _sun_and_air() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-46, -52, 0)
	var mood: Dictionary = plan.get("mood", {})
	sun.light_color = Color(mood.get("sun", "FFE3B8"))
	sun.light_energy = mood.get("sun_energy", 1.15)
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.78
	sun.shadow_blur = 1.4
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 42.0
	add_child(sun)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("CFE6E4")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(mood.get("ambient", "BFD3E6"))
	e.ambient_light_energy = 0.42
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.fog_enabled = true
	e.fog_light_color = Color(mood.get("fog", "F3E3C4"))
	e.fog_density = mood.get("fog_density", 0.003)
	e.glow_enabled = true
	e.glow_intensity = 0.2
	e.glow_hdr_threshold = 1.05
	var w := WorldEnvironment.new()
	w.environment = e
	add_child(w)


func _tile(n: String) -> Texture2D:
	return load(TILES + n + ".webp")


func _ground() -> void:
	var full := size + Vector2(24, 24)
	var mask := Image.create(256, 256, false, Image.FORMAT_RGB8)
	for y in 256:
		for x in 256:
			var p := (Vector2(x, y) / 255.0 - Vector2(0.5, 0.5)) * full
			var r := pond_ratio(p)
			mask.set_pixel(x, y, Color(1.0 - smoothstep(0.6, 2.1, path_distance(p)), smoothstep(0.8, 0.98, r) * (1.0 - smoothstep(1.02, 1.28, r)), 0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 110
	var nz := 96
	for z in nz + 1:
		for x in nx + 1:
			var uv := Vector2(float(x) / nx, float(z) / nz)
			st.set_uv(uv)
			st.add_vertex(on_ground((uv - Vector2(0.5, 0.5)) * full))
	for z in nz:
		for x in nx:
			var i := z * (nx + 1) + x
			for k in [i, i + 1, i + nx + 1, i + 1, i + nx + 2, i + nx + 1]:
				st.add_index(k)
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.name = "Ground"
	m.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scientist_journey/resources/ground3d.gdshader")
	for n in ["grass", "dirt", "stone"]:
		mat.set_shader_parameter(n, _tile(n))
	mat.set_shader_parameter("mask", ImageTexture.create_from_image(mask))
	mat.set_shader_parameter("noise", _noise_tex)
	mat.set_shader_parameter("tint", Color(plan.get("mood", {}).get("ground", "FFFFFF")))
	m.material_override = mat
	add_child(m)
	m.create_trimesh_collision()
	# Invisible walls: the pond's shore and the edge of the village.
	var ring: Array = []
	var c := Vector2(plan["pond"]["pos"][0], plan["pond"]["pos"][1])
	for i in 28:
		var d := Vector2.from_angle(TAU * i / 28.0)
		ring.append(c + d * Vector2(plan["pond"]["r"][0], plan["pond"]["r"][1]) * (1.0 - 0.06 * sin(d.angle() * 5.0)))
	_wall(ring)
	var s := size * 0.43
	_wall([Vector2(-s.x, -s.y), Vector2(s.x, -s.y), Vector2(s.x, s.y), Vector2(-s.x, s.y)])


func _wall(points: Array) -> void:
	var body := StaticBody3D.new()
	add_child(body)
	for i in points.size():
		var a: Vector2 = points[i]
		var b: Vector2 = points[(i + 1) % points.size()]
		var c := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(a.distance_to(b) + 0.2, 6, 0.3)
		c.shape = box
		c.position = Vector3((a.x + b.x) / 2.0, 1.5, (a.y + b.y) / 2.0)
		c.rotation.y = -(b - a).angle()
		body.add_child(c)


func _pond() -> void:
	var p := PlaneMesh.new()
	p.size = Vector2(plan["pond"]["r"][0], plan["pond"]["r"][1]) * 2.5
	p.subdivide_width = 24
	p.subdivide_depth = 16
	var m := MeshInstance3D.new()
	m.name = "Pond"
	m.mesh = p
	m.position = Vector3(plan["pond"]["pos"][0], WATER_Y, plan["pond"]["pos"][1])
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scientist_journey/resources/water3d.gdshader")
	mat.set_shader_parameter("water", _tile("water"))
	mat.set_shader_parameter("noise", _noise_tex)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


func _material(tile: String, repeat: float, tint := Color.WHITE) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = _tile(tile)
	m.albedo_color = tint
	m.uv1_triplanar = true
	m.uv1_world_triplanar = false
	m.uv1_scale = Vector3.ONE * repeat
	m.roughness = 1.0
	return m


func _box(parent: Node3D, s: Vector3, pos: Vector3, mat: Material, turn := Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = s
	var m := MeshInstance3D.new()
	m.mesh = b
	m.position = pos
	m.rotation = turn
	m.material_override = mat
	parent.add_child(m)
	return m


## Mud walls on a plinth, wooden door, windows and posts, and an overhanging tiled roof.
func _house(h: Dictionary) -> void:
	var n := Node3D.new()
	n.position = on_ground(Vector2(h["pos"][0], h["pos"][1]))
	n.rotation_degrees.y = h["turn"]
	add_child(n)
	var w: float = h["size"][0]
	var d: float = h["size"][1]
	var wall := _material("wall", 0.35, Color("FFEFD6"))
	var wood := _material("wood", 0.7)
	var dark := _material("wood", 0.7, Color("7A5A40"))
	_box(n, Vector3(w + 1.1, 0.5, d + 1.6), Vector3(0, 0.1, 0.3), _material("stone", 0.3, Color("E0D2B8")))
	_box(n, Vector3(w, 2.5, d), Vector3(0, 1.5, 0), wall)
	_box(n, Vector3(1.05, 1.8, 0.12), Vector3(-w * 0.18, 1.25, d * 0.5 + 0.03), dark)
	_box(n, Vector3(1.3, 0.14, 0.2), Vector3(-w * 0.18, 2.22, d * 0.5 + 0.05), wood)
	_box(n, Vector3(0.85, 0.8, 0.12), Vector3(w * 0.26, 1.65, d * 0.5 + 0.03), dark)
	_box(n, Vector3(0.12, 0.8, 0.85), Vector3(w * 0.5 + 0.03, 1.65, 0), dark)
	for x in [-w * 0.5 - 0.3, w * 0.5 + 0.3]:
		_box(n, Vector3(0.17, 2.4, 0.17), Vector3(x, 1.5, d * 0.5 + 0.85), wood)
	var roof := MeshInstance3D.new()
	roof.mesh = _roof(w + 1.5, d + 2.3, 1.75)
	roof.position = Vector3(0, 2.6, 0.15)
	var rm := StandardMaterial3D.new()
	rm.albedo_texture = _tile("roof")
	rm.roughness = 1.0
	rm.cull_mode = BaseMaterial3D.CULL_DISABLED
	roof.material_override = rm
	n.add_child(roof)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(-w * 0.18 + 0.9, 1.9, d * 0.5 + 0.6)
	lamp.light_color = Color("FFB45E")
	lamp.light_energy = 1.1
	lamp.omni_range = 4.0
	n.add_child(lamp)
	var body := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(w + 1.1, 5, d + 1.6)
	c.shape = s
	c.position = Vector3(0, 1.5, 0.3)
	body.add_child(c)
	n.add_child(body)


## Hipped roof with tiles running down every slope.
func _roof(w: float, d: float, h: float) -> ArrayMesh:
	var x := w * 0.5
	var z := d * 0.5
	var ridge := maxf(0.4, x - z * 0.75)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a := Vector3(-x, 0, z)
	var b := Vector3(x, 0, z)
	var c := Vector3(x, 0, -z)
	var e := Vector3(-x, 0, -z)
	var l := Vector3(-ridge, h, 0)
	var r := Vector3(ridge, h, 0)
	for f in [[a, l, r, b], [c, r, l, e], [b, r, c], [e, l, a]]:
		var along: Vector3 = (f[-1] - f[0]).normalized()
		for i in range(1, f.size() - 1):
			for v in [f[0], f[i], f[i + 1]]:
				st.set_uv(Vector2((v - f[0]).dot(along), Vector2(v.y, (v - f[0] - along * (v - f[0]).dot(along)).length()).length()) * 0.36)
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()


func _plant(kind: String, p: Vector2, h: float, solid := false) -> Node3D:
	var c: Node3D
	if kind in SOLID:
		c = Trees.make(kind, h * _rng.randf_range(0.94, 1.06), _rng.randi() % 3)
		c.rotation.y = _rng.randf() * TAU
		c.position = on_ground(p)
	else:
		c = Cutout.new()
		c.setup(load(PROPS + kind + ".png"), h * _rng.randf_range(0.94, 1.06), 0.06)
		c.mat.set_shader_parameter("see_through", 1.0)
		c.position = on_ground(p) - Vector3(0, 0.05 * h * 0.5, 0)
		if _rng.randf() < 0.5:
			c.scale.x = -1.0
	add_child(c)
	if solid:
		var body := StaticBody3D.new()
		var s := CollisionShape3D.new()
		s.shape = CylinderShape3D.new()
		s.shape.radius = clampf(h * 0.085, 0.3, 0.8)
		s.shape.height = 4.0
		body.position = on_ground(p)
		body.add_child(s)
		add_child(body)
	return c


## A thick belt of trees closes off the view.
func _border() -> void:
	var kinds := ["bigtree", "banana", "palm", "bigtree", "bush"]
	for i in 92:
		var a := TAU * i / 92.0
		var d := Vector2.from_angle(a)
		var edge := size * 0.5
		var p := d * minf(edge.x / maxf(absf(d.x), 0.01), edge.y / maxf(absf(d.y), 0.01)) * _rng.randf_range(0.94, 1.13)
		if p.y > size.y * 0.4 and i % 3 != 0:
			_plant("bush", p, 1.6)  # keep the side nearest the camera low
			continue
		var k: String = kinds[i % kinds.size()]
		_plant(k, p, {"bigtree": 7.5, "banana": 4.0, "palm": 7.0, "bush": 2.2}[k])


func _undergrowth() -> void:
	var placed := 0
	while placed < 520:
		var p := Vector2(_rng.randf_range(-0.47, 0.47) * size.x, _rng.randf_range(-0.47, 0.47) * size.y)
		var shore := pond_ratio(p)
		var by_water := shore > 1.0 and shore < 1.25
		if path_distance(p) < 1.5 + _rng.randf() * 0.7 or shore < 1.0 or (not by_water and _rng.randf() < 0.35):
			continue
		if plan["houses"].any(func(h): return p.distance_to(Vector2(h["pos"][0], h["pos"][1])) < 4.6):
			continue
		_plant("grass" if by_water or _rng.randf() < 0.7 else ["flowers", "bush"][_rng.randi() % 2], p, _rng.randf_range(0.45, 0.95))
		placed += 1


## Mossy stones round the pond and beside the paths. Real meshes, so light and shadow wrap round them.
func _rocks() -> void:
	var mat := _material("stone", 0.6, Color("B9B4A0"))
	var c := Vector2(plan["pond"]["pos"][0], plan["pond"]["pos"][1])
	var r := Vector2(plan["pond"]["r"][0], plan["pond"]["r"][1])
	for i in 74:
		var p: Vector2
		if i < 44:
			p = c + Vector2.from_angle(_rng.randf() * TAU) * r * _rng.randf_range(0.93, 1.06)
		else:
			p = Vector2(_rng.randf_range(-0.42, 0.42) * size.x, _rng.randf_range(-0.42, 0.42) * size.y)
			if path_distance(p) < 1.7 or pond_ratio(p) < 1.1:
				continue
		var s := SphereMesh.new()
		s.radial_segments = 7
		s.rings = 4
		var k := _rng.randf_range(0.18, 0.5)
		s.radius = k
		s.height = k * 1.5
		var m := MeshInstance3D.new()
		m.mesh = s
		m.material_override = mat
		m.position = on_ground(p) + Vector3(0, k * 0.2, 0)
		m.rotation = Vector3(_rng.randf() * 0.6, _rng.randf() * TAU, _rng.randf() * 0.6)
		m.scale = Vector3(_rng.randf_range(0.9, 1.5), _rng.randf_range(0.6, 1.0), 1.0)
		add_child(m)


func _fence(a: Vector2, b: Vector2) -> void:
	var wood := _material("wood", 1.2)
	var n := int(a.distance_to(b) / 0.42)
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		_box(self, Vector3(0.1, _rng.randf_range(0.95, 1.2), 0.1), on_ground(p) + Vector3(0, 0.5, 0), wood, Vector3(_rng.randf_range(-0.06, 0.06), 0, _rng.randf_range(-0.07, 0.07)))
	var mid := (a + b) * 0.5
	for y in [0.45, 0.85]:
		_box(self, Vector3(a.distance_to(b) + 0.2, 0.07, 0.07), on_ground(mid) + Vector3(0, y, 0.06), wood, Vector3(0, -(b - a).angle(), 0))
	var body := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(a.distance_to(b), 4, 0.3)
	c.shape = s
	body.position = on_ground(mid)
	body.rotation.y = -(b - a).angle()
	body.add_child(c)
	add_child(body)


## A thick row of bushes that cannot be crossed.
func _hedge(a: Vector2, b: Vector2) -> void:
	var n := int(a.distance_to(b) / 0.8)
	for i in n + 1:
		var p := a.lerp(b, float(i) / n) + Vector2(0, _rng.randf_range(-0.25, 0.25))
		_plant("banana" if i % 5 == 2 else "bush", p, 3.2 if i % 5 == 2 else 1.9)
	_wall([a, b])


func _fireflies() -> void:
	var p := CPUParticles3D.new()
	p.amount = 90
	p.lifetime = 6.0
	p.preprocess = 6.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(size.x * 0.45, 1.2, size.y * 0.45)
	p.position.y = 1.6
	p.spread = 180.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.4
	var blink := Curve.new()
	for k in [[0.0, 0.0], [0.3, 1.0], [0.5, 0.3], [0.75, 1.0], [1.0, 0.0]]:
		blink.add_point(Vector2(k[0], k[1]))
	p.scale_amount_curve = blink
	var s := SphereMesh.new()
	s.radius = 0.045
	s.height = 0.09
	s.radial_segments = 6
	s.rings = 3
	s.material = preload("res://scientist_journey/scripts/gameplay/fx3d.gd").glow_material(Color(1.0, 0.9, 0.45))
	p.mesh = s
	add_child(p)


func _leaves() -> void:
	var p := CPUParticles3D.new()
	p.amount = 40
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(size.x * 0.45, 0.5, size.y * 0.45)
	p.position.y = 6.0
	p.direction = Vector3(-1, -0.5, 0.2)
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 1.2
	p.gravity = Vector3(0, -0.12, 0)
	p.angular_velocity_min = -90
	p.angular_velocity_max = 90
	var q := QuadMesh.new()
	q.size = Vector2(0.16, 0.16)
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(PROPS + "leaf.png")
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = m
	p.mesh = q
	add_child(p)
