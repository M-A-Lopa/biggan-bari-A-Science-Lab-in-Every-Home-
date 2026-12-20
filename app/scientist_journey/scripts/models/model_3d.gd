extends Node3D
## Base for solid models built from simple shapes. +Z is forward, the origin is at the feet.
## It answers set_shader_parameter() and flash() like a drawn cut-out, so game scripts can use either.

const SHADER := preload("res://scientist_journey/resources/solid3d.gdshader")
const TILES := "res://scientist_journey/assets/environments/tiles/"

var mat: Node3D = self
var _mats := {}


func _material(texture: String) -> ShaderMaterial:
	if not _mats.has(texture):
		var m := ShaderMaterial.new()
		m.shader = SHADER
		if texture != "":
			m.set_shader_parameter("tex", load(texture if texture.begins_with("res://") else TILES + texture))
			m.set_shader_parameter("use_tex", 1.0)
		_mats[texture] = m
	return _mats[texture]


func set_shader_parameter(n: StringName, v: Variant) -> void:
	for m in _mats.values():
		m.set_shader_parameter(n, v)


func flash(color := Color.WHITE) -> void:
	set_shader_parameter("flash_color", color)
	create_tween().tween_method(func(v: float): set_shader_parameter("flash", v), 0.8, 0.0, 0.25)


func joint(parent: Node3D, pos: Vector3) -> Node3D:
	var j := Node3D.new()
	j.position = pos
	parent.add_child(j)
	return j


## look: colour, or [colour, shine, light, texture]; the last ones are optional.
func part(parent: Node3D, mesh: Mesh, pos: Vector3, look: Variant, turn := Vector3.ZERO) -> MeshInstance3D:
	var l: Array = look if look is Array else [look]
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.position = pos
	m.rotation = turn
	m.material_override = _material(l[3] if l.size() > 3 else "")
	m.set_instance_shader_parameter("part_color", (l[0] as Color).srgb_to_linear())
	m.set_instance_shader_parameter("shine", l[1] if l.size() > 1 else 0.15)
	m.set_instance_shader_parameter("light", l[2] if l.size() > 2 else 0.0)
	parent.add_child(m)
	return m


func ball(parent: Node3D, size: Vector3, pos: Vector3, look: Variant, turn := Vector3.ZERO, detail := 16) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = 0.5
	s.height = 1.0
	s.radial_segments = detail
	s.rings = maxi(1, floori(detail * 0.5))
	var m := part(parent, s, pos, look, turn)
	m.scale = size
	return m


func box(parent: Node3D, size: Vector3, pos: Vector3, look: Variant, turn := Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return part(parent, b, pos, look, turn)


## Round bar from a to b, with its own thickness at each end.
func tube(parent: Node3D, a: Vector3, b: Vector3, ra: float, rb: float, look: Variant, sides := 12) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.bottom_radius = ra
	c.top_radius = rb
	c.height = a.distance_to(b)
	c.radial_segments = sides
	c.rings = 1
	var m := part(parent, c, (a + b) * 0.5, look)
	var up := (b - a).normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	m.basis = Basis(side, up, side.cross(up))
	return m


func hoop(parent: Node3D, radius: float, thick: float, pos: Vector3, look: Variant, turn := Vector3.ZERO) -> MeshInstance3D:
	var t := TorusMesh.new()
	t.inner_radius = radius - thick
	t.outer_radius = radius + thick
	t.rings = 20
	t.ring_segments = 8
	return part(parent, t, pos, look, turn)


## A little curved line, used for smiling eyes and mouths.
func curve_line(parent: Node3D, points: Array, thick: float, look: Variant) -> void:
	for i in points.size() - 1:
		tube(parent, points[i], points[i + 1], thick, thick, look, 6)
		ball(parent, Vector3.ONE * thick * 2.0, points[i + 1], look, Vector3.ZERO, 8)
	ball(parent, Vector3.ONE * thick * 2.0, points[0], look, Vector3.ZERO, 8)


## A rounded shape described by rows of [height, half width, half depth, forward shift]. The texture wraps
## once around it, with its middle column facing forward.
func loft(parent: Node3D, rows: Array, look: Variant, pos := Vector3.ZERO) -> MeshInstance3D:
	const SIDES := 28
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top: float = rows[0][0]
	var tall: float = top - rows[-1][0]
	for r in rows:
		for i in SIDES + 1:
			var a := TAU * i / SIDES - PI
			st.set_smooth_group(0)
			st.set_uv(Vector2(float(i) / SIDES, clampf((top - r[0]) / tall, 0.004, 0.99)))
			st.add_vertex(Vector3(sin(a) * r[1], r[0], cos(a) * r[2] + r[3]))
	for k in rows.size() - 1:
		for i in SIDES:
			var p := k * (SIDES + 1) + i
			for v in [p, p + 1, p + SIDES + 1, p + 1, p + SIDES + 2, p + SIDES + 1]:
				st.add_index(v)
	st.generate_normals()
	return part(parent, st.commit(), pos, look)
