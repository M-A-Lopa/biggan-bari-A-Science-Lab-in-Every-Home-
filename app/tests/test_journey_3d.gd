extends SceneTree
## Scientist Journey, 3D village: walks Jagadish around and checks ground, walls, camera and Bondhu Bot.
## Run: godot --headless --path app -s res://tests/test_journey_3d.gd
## Pictures: add "-- --shots=<folder>" and drop --headless.

var _failures: Array[String] = []
var _shots := ""


func _assert(cond: bool, msg: String) -> void:
	if cond:
		print("PASS: ", msg)
	else:
		_failures.append(msg)
		push_error("ASSERT FAILED: " + msg)


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			_shots = a.trim_prefix("--shots=")
	call_deferred("_run")


func _shot(file: String) -> void:
	if _shots != "":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(_shots + "/" + file + ".png")


func _run() -> void:
	load("res://scientist_journey/scripts/managers/input_setup.gd").ensure()
	var world: Node3D = load("res://scientist_journey/scripts/world/world_3d.gd").new()
	root.add_child(world)
	world.build("res://scientist_journey/data/chapters/village_3d.json")
	var p: CharacterBody3D = load("res://scientist_journey/scenes/player/player_3d.tscn").instantiate()
	var start := Vector2(world.plan["spawn"][0], world.plan["spawn"][1])
	p.position = world.on_ground(start) + Vector3(0, 0.3, 0)
	world.add_child(p)
	var bot: Node3D = load("res://scientist_journey/scripts/ai/bondhu_3d.gd").new()
	bot.player = p
	bot.world = world
	world.add_child(bot)
	bot.warp()
	var cam: Camera3D = load("res://scientist_journey/scripts/player/camera_rig_3d.gd").new()
	cam.target = p
	world.add_child(cam)
	cam.snap()
	for i in 40:
		await physics_frame
	_assert(world.find_children("*", "MeshInstance3D", true, false).filter(func(m): return m.mesh is ArrayMesh and m.mesh.get_surface_count() >= 2).size() > 40, "solid trees and bushes are there")
	_assert(p.is_on_floor(), "Jagadish stands on the 3D ground")
	await _shot("1_start")
	var wet := 0
	var afloat := 0
	var turns := {}
	var fell := 0
	var total := 0.0
	var n := 1
	for leg in [[Vector2(-0.2, -1), 110], [Vector2(0.9, -0.5), 110], [Vector2(0.3, 1), 130], [Vector2(1, 0.1), 130], [Vector2(0.2, 1), 120], [Vector2(-1, 0.3), 150]]:
		p.joystick = leg[0]
		for i in leg[1]:
			var was := p.position
			await physics_frame
			total += was.distance_to(p.position)
			var flat := Vector2(p.position.x, p.position.z)
			if world.pond_ratio(flat) < 0.9:
				wet += 1
			if p.position.y < world.height_at(flat) - 0.5:
				fell += 1
			if absf(bot.position.y - world.height_at(Vector2(bot.position.x, bot.position.z))) > 0.25 or world.pond_ratio(Vector2(bot.position.x, bot.position.z)) < 0.95:
				afloat += 1
			turns[roundi(wrapf(bot.model.rotation.y, 0, TAU) / (PI / 2.0)) % 4] = true
			if i == 55:
				n += 1
				await _shot("%d_walk" % n)
	p.joystick = Vector2.ZERO
	_assert(total > 20.0, "he walks through the village (%.0f m)" % total)
	_assert(wet == 0, "the pond's shore stops him (%d slips)" % wet)
	_assert(fell == 0, "he never falls through the ground")
	_assert(afloat == 0, "Bondhu Bot stays on the ground and out of the pond (%d slips)" % afloat)
	_assert(turns.size() >= 3, "Bondhu Bot turns to face different ways")
	_assert(bot.position.distance_to(p.position) < 4.0, "Bondhu Bot keeps up")
	_assert(cam.is_position_in_frustum(p.position), "the camera keeps him in view")
	print("fps ", Engine.get_frames_per_second(), " draw calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	print("RESULT: ", "ALL PASS" if _failures.is_empty() else "FAILED %s" % str(_failures))
	quit(0 if _failures.is_empty() else 1)
