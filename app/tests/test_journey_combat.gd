extends SceneTree
## Scientist Journey combat in 3D: Mistling notices, lunges, hurts; pulse stuns; rays defeat it.
## Run: godot --headless --path app -s res://tests/test_journey_combat.gd   (pictures: -- --shots=<folder>, no --headless)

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


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _shot(file: String) -> void:
	if _shots != "":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(_shots + "/" + file + ".png")


func _until(check: Callable, limit: int) -> bool:
	for i in limit:
		if check.call():
			return true
		await physics_frame
	return check.call()


func _run() -> void:
	load("res://scientist_journey/scripts/managers/input_setup.gd").ensure()
	var world: Node3D = load("res://scientist_journey/scripts/world/world_3d.gd").new()
	root.add_child(world)
	world.build("res://scientist_journey/data/chapters/village_3d.json")
	var p: CharacterBody3D = load("res://scientist_journey/scenes/player/player_3d.tscn").instantiate()
	p.position = world.on_ground(Vector2(-6, 8)) + Vector3(0, 0.3, 0)
	world.add_child(p)
	var cam: Camera3D = load("res://scientist_journey/scripts/player/camera_rig_3d.gd").new()
	cam.target = p
	world.add_child(cam)
	cam.snap()
	var gone := [0]
	var mists: Array = []
	for at in [Vector2(-7, 3.5), Vector2(-4.5, 4)]:
		var m: CharacterBody3D = load("res://scientist_journey/scripts/ai/mistling_3d.gd").new()
		m.position = world.on_ground(at)
		m.defeated.connect(func(_x): gone[0] += 1)
		world.add_child(m)
		mists.append(m)
	await _frames(30)
	await _shot("c1_notice")
	_assert(mists.any(func(m): return m.state == m.State.CHASE or m.state == m.State.WINDUP), "a Mistling notices him and follows")
	_assert(await _until(func(): return p.health.hp < 100.0, 420), "its lunge hurts him")
	await _shot("c2_hit")
	var hp: float = p.health.hp
	p._safe_left = 0.0
	p._dash_left = 0.5
	p.hurt(10.0, mists[0].position)
	_assert(p.health.hp == hp, "a dash keeps him safe")
	p._dash_left = 0.0
	p._safe_left = 99.0
	_assert(await _until(func(): return mists.any(func(m): return is_instance_valid(m) and m.position.distance_to(p.position) < 4.0), 240), "they come close")
	p.abilities.try_use("pulse")
	await _frames(8)
	await _shot("c3_pulse")
	_assert(mists.any(func(m): return is_instance_valid(m) and m.state == m.State.STUNNED), "the Curiosity Pulse stuns them")
	_assert(not p.abilities.try_use("pulse"), "the pulse needs time before it works again")
	for i in 24:
		if gone[0] == 2:
			break
		p.abilities.try_use("science")
		await _frames(6)
		if i == 1:
			await _shot("c4_ray")
		await _frames(24)
	_assert(gone[0] == 2, "science rays defeat both Mistlings")
	await _frames(70)
	_assert(get_nodes_in_group("enemy").is_empty(), "defeated Mistlings disappear")
	print("RESULT: ", "ALL PASS" if _failures.is_empty() else "FAILED %s" % str(_failures))
	quit(0 if _failures.is_empty() else 1)
