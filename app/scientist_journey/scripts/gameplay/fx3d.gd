extends RefCounted
## Shared 3D effects: light bursts, rings on the ground and floating words.

const BOLD := preload("res://assets/fonts/HindSiliguri-Bold.ttf")


static func glow_material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = color
	m.vertex_color_use_as_albedo = true
	return m


static func burst(parent: Node, pos: Vector3, color: Color, amount := 24, speed := 3.0) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = amount
	p.lifetime = 0.7
	p.direction = Vector3.UP
	p.spread = 180.0
	p.gravity = Vector3(0, -2.5, 0)
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.scale_amount_min = 0.4
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 1))
	shrink.add_point(Vector2(1, 0))
	p.scale_amount_curve = shrink
	var s := SphereMesh.new()
	s.radius = 0.07
	s.height = 0.14
	s.radial_segments = 8
	s.rings = 4
	s.material = glow_material(color)
	p.mesh = s
	p.position = pos
	parent.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


static func ring(parent: Node, pos: Vector3, color: Color, radius: float, time := 0.5) -> void:
	var t := TorusMesh.new()
	t.inner_radius = radius * 0.93
	t.outer_radius = radius
	t.rings = 48
	t.ring_segments = 6
	var m := MeshInstance3D.new()
	m.mesh = t
	var mat := glow_material(color)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = pos + Vector3(0, 0.15, 0)
	m.scale = Vector3(0.05, 1, 0.05)
	parent.add_child(m)
	var tw := m.create_tween().set_parallel()
	tw.tween_property(m, "scale", Vector3.ONE, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, time)
	tw.chain().tween_callback(m.queue_free)


static func words(parent: Node, pos: Vector3, text: String, color: Color, size := 56) -> void:
	var l := Label3D.new()
	l.text = text
	l.font = BOLD
	l.font_size = size
	l.outline_size = 16
	l.outline_modulate = Color("3B2A1E")
	l.modulate = color
	l.pixel_size = 0.007
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = pos
	parent.add_child(l)
	var t := l.create_tween().set_parallel()
	t.tween_property(l, "position:y", pos.y + 0.9, 0.9).set_ease(Tween.EASE_OUT)
	t.tween_property(l, "modulate:a", 0.0, 0.4).set_delay(0.5)
	t.tween_property(l, "outline_modulate:a", 0.0, 0.4).set_delay(0.5)
	t.chain().tween_callback(l.queue_free)
