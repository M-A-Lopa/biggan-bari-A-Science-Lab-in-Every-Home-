extends MeshInstance3D
## A drawn picture standing in the 3D world. Origin is at its feet; it leans back a little towards the
## tilted camera so it keeps its proportions, and it casts a real shadow.

const SHADER := preload("res://scientist_journey/resources/cutout3d.gdshader")
const LEAN := -0.3

var mat := ShaderMaterial.new()


func setup(texture: Texture2D, height: float, sway := 0.0) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(height * texture.get_width() / texture.get_height(), height)
	q.center_offset = Vector3(0, height * 0.5, 0)
	if sway > 0.0 or height > 2.0:
		q.subdivide_depth = 6
	mesh = q
	mat.shader = SHADER
	mat.set_shader_parameter("tex", texture)
	mat.set_shader_parameter("sway", sway)
	mat.set_shader_parameter("phase", randf() * TAU)
	material_override = mat
	rotation.x = LEAN
	return self


func flash(color := Color.WHITE) -> void:
	mat.set_shader_parameter("flash_color", color)
	create_tween().tween_method(func(v: float): mat.set_shader_parameter("flash", v), 0.85, 0.0, 0.25)
