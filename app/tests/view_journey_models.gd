extends SceneTree
## Pictures of the solid models close up, at the game's camera angle.
## Run: godot --path app -s res://tests/view_journey_models.gd -- --shots=<folder>

const M := "res://scientist_journey/scripts/models/"


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out = a.trim_prefix("--shots=")
	root.size = Vector2i(1500, 1000)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var w := Node3D.new()
	root.add_child(w)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-46, -52, 0)
	sun.light_color = Color("FFE3B8")
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	w.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("7C9A5A")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("BFD3E6")
	env.environment.ambient_light_energy = 0.42
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	w.add_child(env)
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.mesh = PlaneMesh.new()
	floor_mesh.mesh.size = Vector2(60, 60)
	w.add_child(floor_mesh)
	var cam := Camera3D.new()
	cam.fov = 30
	cam.rotation_degrees.x = -37
	w.add_child(cam)
	var sets := {"f0_face": [["jagadish_model", 0.0], ["jagadish_model", 0.6], ["jagadish_model", 1.5], ["jagadish_model", 2.6]], "m0_jagadish": [["jagadish_model", 0.0], ["jagadish_model", 0.8], ["jagadish_model", 1.57], ["jagadish_model", PI], ["jagadish_model", -0.6]], "m1_bondhu": [["bondhu_model", 0.0], ["bondhu_model", 0.9], ["bondhu_model", PI], ["mistling_model", 0.0], ["mistling_model", 0.9]],
		"m2_guardian": [["guardian_model", 0.0], ["guardian_model", 0.8], ["guardian_model", PI]],
		"m3_props": ["station", "board", "energy"], "m4_trees": ["bigtree", "palm", "banana", "bush", "hibiscus"]}
	for s in sets:
		var holder := Node3D.new()
		w.add_child(holder)
		var n: int = sets[s].size()
		var gap: float = {"f0_face": 0.5, "m0_jagadish": 1.25, "m1_bondhu": 1.3, "m2_guardian": 3.6, "m3_props": 2.6, "m4_trees": 4.6}[s]
		for i in n:
			var d: Variant = sets[s][i]
			var lean := Node3D.new()
			lean.position.x = (i - (n - 1) / 2.0) * gap
			holder.add_child(lean)
			var m: Node3D
			if d is Array:
				m = load(M + d[0] + ".gd").new()
				lean.rotation.x = 0.0 if s == "f0_face" else -0.24
				m.rotation.y = d[1]
			elif s == "m4_trees":
				m = load(M + "tree_kit.gd").make(d, {"bigtree": 7.0, "palm": 6.0, "banana": 3.4, "bush": 1.6, "hibiscus": 1.5}[d], i)
			else:
				m = load(M + "props_model.gd").new().build(d, 1.7)
			lean.add_child(m)
			if m.has_method("show_heart") and i == 1:
				m.show_heart(true)
			if s == "m0_jagadish" and i == 4:
				m.pose = "lens"
			if m.has_method("animate"):
				for k in 30:
					m.animate(0.03, 2.0 if i % 2 else 0.0)
		var far: float = {"f0_face": 2.6, "m0_jagadish": 7.6, "m1_bondhu": 8.6, "m2_guardian": 15.5, "m3_props": 10.5, "m4_trees": 31.0}[s]
		var mid: float = {"f0_face": 1.5, "m0_jagadish": 0.85, "m1_bondhu": 0.5, "m2_guardian": 1.6, "m3_props": 0.7, "m4_trees": 2.8}[s]
		cam.rotation_degrees.x = -12 if s == "f0_face" else -37
		cam.position = Vector3(0, mid, 0) + cam.basis.z * far
		for i in 5:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out + "/" + s + ".png")
		holder.free()
	quit()
