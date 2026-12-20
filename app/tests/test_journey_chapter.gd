extends SceneTree
## Plays all of Chapter 1 like a student would: buttons, joystick, dragging, fighting. Own save and database.
## Run: godot --headless --path app -s res://tests/test_journey_chapter.gd   (pictures: -- --shots=<folder>, no --headless)

const SAVE := "user://test_scientist_journey.json"
const DB := "user://test_journey.db"
var _failures: Array[String] = []
var _shots := ""
var g: Node3D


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
	Engine.time_scale = 3.0 if _shots == "" else 2.0
	Engine.physics_ticks_per_second = int(60 * Engine.time_scale)
	Engine.max_physics_steps_per_frame = 32
	call_deferred("_run")


func _shot(file: String) -> void:
	if _shots != "":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(_shots + "/" + file + ".png")


func _wait(s: float) -> void:
	await create_timer(s).timeout


func _until(check: Callable, seconds: float) -> bool:
	var left := seconds
	while left > 0.0 and not check.call():
		await physics_frame
		left -= 1.0 / 60.0
	return check.call()


func _goal() -> String:
	return g.quests.current().get("id", "end")


func _walk(to: Vector2, near := 0.7, seconds := 25.0) -> bool:
	var ok := await _until(func():
		var d := to - Vector2(g.player.position.x, g.player.position.z)
		g.player.joystick = d.normalized()
		return d.length() < near, seconds)
	g.player.joystick = Vector2.ZERO
	await physics_frame
	return ok


func _route(points: Array) -> bool:
	for p in points:
		if not await _walk(p):
			print("   stuck on the way to ", p, " at ", g.player.position)
			return false
	return true


func _thing(id: String) -> Node3D:
	return g.world.get_node_or_null(id)


func _start() -> void:
	g = load("res://scientist_journey/scenes/chapters/chapter_1.tscn").instantiate()
	g.get_node("SaveManager").path = SAVE
	root.add_child(g)
	await _until(func(): return not g.busy, 6.0)


func _finger(pos: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = root.get_final_transform() * pos
	e.pressed = pressed
	Input.parse_input_event(e)
	await process_frame
	await process_frame


func _run() -> void:
	for f in [SAVE, DB, DB + ".json"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	root.get_node("LocalDB").open_database(DB)
	await _start()
	_assert(_goal() == "walk" and g.player != null, "the chapter opens and Jagadish can be moved at once")

	# The on-screen joystick and a button, with real touches.
	var stick: Control = g.hud.joystick
	var c: Vector2 = stick.global_position + Vector2(84, stick.size.y - 92)
	var before: Vector3 = g.player.position
	await _finger(c, true)
	var drag := InputEventScreenDrag.new()
	drag.position = root.get_final_transform() * (c + Vector2(0, 50))
	Input.parse_input_event(drag)
	await _wait(1.6)
	await _shot("1_joystick")
	await _finger(c + Vector2(0, 50), false)
	_assert(g.player.position.z > before.z + 1.0 and g.player.joystick == Vector2.ZERO, "the joystick moves him and lets go")
	var b: Control = g.hud.buttons["pulse"]
	await _finger(b.get_global_rect().get_center(), true)
	_assert(g.player.abilities.cooldown_ratio("pulse") > 0.0, "the pulse button works by touch")
	await _finger(b.get_global_rect().get_center(), false)
	await _walk(Vector2(-6, 8))
	_assert(await _until(func(): return _goal() == "clues", 3.0), "walking finishes the first goal")

	var clue := _thing("OBS_LOTUS")
	await _walk(Vector2(-7.2, 2.0))
	_assert(not clue.can_use() and not clue.pic.visible, "a clue stays hidden without the lens")
	g.act("explore")
	await _wait(0.5)
	await _shot("2_lens")
	_assert(clue.revealed, "the Observation Lens reveals it")
	await _walk(Vector2(-5.9, 1.6), 1.3)
	g.act("explore")
	_assert("OBS_LOTUS" in g.book.found, "the clue is written in the notebook")
	for spot in [["OBS_ROOT", [Vector2(-6.8, -4.8), Vector2(-3.6, -7.2)]], ["OBS_SUN", [Vector2(0, -7.6), Vector2(7, -7), Vector2(10.2, -1.4)]]]:
		_assert(await _route(spot[1]), "path to %s is open" % spot[0])
		await _until(func(): return g.player.abilities.cooldown_ratio("lens") == 0.0, 8.0)
		g.act("explore")
		await _wait(0.2)
		var t: Node3D = _thing(spot[0])
		await _walk(Vector2(t.position.x, t.position.z), 1.2)
		g.act("explore")
		await _wait(0.2)
	_assert(_goal() == "plant", "three clues finish the goal")

	# Leave and come back: progress must survive.
	var xp_before: int = g.xp.xp
	g.save()
	g.free()
	await _start()
	_assert(_goal() == "plant" and g.xp.xp == xp_before and g.book.found.size() == 3, "progress is still there after leaving")

	await _route([Vector2(-5.5, 7.6), Vector2(2.6, 6.6)])
	await _wait(0.2)
	g.act("explore")
	await _wait(0.7)
	await _shot("3_plant")
	await _wait(2.6)
	g.act("explore")
	_assert(_goal() == "experiment", "the plant is touched and a sample taken")
	_assert(await _route([Vector2(9.2, 4.6), Vector2(10.4, -2), Vector2(7, -7), Vector2(1.6, -7.4)]), "the way to the school table is open")
	await _wait(0.2)
	g.act("explore")
	await _wait(0.5)
	var e: CanvasLayer = null
	for n in g.get_children():
		if n.has_signal("completed"):
			e = n
	_assert(e != null and paused, "the experiment opens and the world waits")
	var drop := func(piece: String, slot: String) -> void:
		var p: Control = e.pieces[piece]
		p.global_position = e.page.get_node("Slot_" + slot).get_global_rect().get_center() - p.size * 0.5
		e._on_dropped(p, p.get_global_rect().get_center())
	drop.call("balance", "sample")
	_assert(not e.pieces["balance"].placed, "the wrong equipment is sent back with a reason")
	await _wait(0.5)
	await _shot("4_experiment")
	drop.call("specimen", "sample")
	drop.call("leaf", "stimulus")
	_assert(e._run.disabled, "it cannot run half ready")
	drop.call("stopwatch", "measure")
	e._run.pressed.emit()
	_assert(await _until(func(): return e.page.has_node("SaveButton"), 9.0), "the experiment runs to its result")
	await _shot("5_result")
	e.page.get_node("SaveButton").pressed.emit()
	await _wait(0.2)
	_assert(not paused and "EXP_TOUCH" in g.book.found and _goal() == "to_forest", "the discovery is saved")
	g.open_notebook()
	await _wait(0.5)
	await _shot("6_notebook")
	for n in g.get_children():
		if "entries" in n:
			n.close()
	_assert(await _route([Vector2(7, -7), Vector2(10.5, -2.4), Vector2(15, -4), Vector2(16.8, -4.4)]), "the road to the forest is open")
	g.act("explore")
	await _until(func(): return g.zone_id == "forest" and not g.busy, 6.0)
	_assert(_goal() == "mistlings", "he enters the Whispering Forest")
	await _wait(0.6)
	await _shot("7_forest")

	await _walk(Vector2(0, 3.2), 0.7, 6.0)
	_assert(g.player.position.z > 2.0, "the light barrier blocks the path until the mist is cleared")
	var n := 0
	while _goal() == "mistlings" and n < 90:
		n += 1
		var m: Node3D = g.player.get_node("Combat").nearest(60.0)
		if m == null:
			break
		if m.position.distance_to(g.player.position) > 6.0:
			await _walk(Vector2(m.position.x, m.position.z), 5.5, 6.0)
		g.act("pulse" if m.position.distance_to(g.player.position) < 3.0 else "science")
		g.act("science")
		g.player.health.heal(4.0)
		await _wait(0.5)
	_assert(_goal() == "puzzle", "four Mistlings are cleared")

	await _wait(0.8)
	_assert(await _route([Vector2(0, 3.5), Vector2(0, -1.2)]), "the first barrier is gone")
	for pair in [["p1", "s1"], ["p2", "s2"]]:
		var mark: Node3D = _thing(pair[1])
		var cry: Node3D = _thing(pair[0])
		var dir := Vector2(mark.position.x - cry.position.x, mark.position.z - cry.position.z).normalized()
		var behind := Vector2(cry.position.x, cry.position.z) - dir * 1.5
		var side := Vector2(g.player.position.x, g.player.position.z)
		if (side - Vector2(cry.position.x, cry.position.z)).dot(dir) > 0.0:
			await _walk(Vector2(cry.position.x, cry.position.z) + dir.orthogonal() * 2.2 * signf(dir.orthogonal().dot(side - Vector2(cry.position.x, cry.position.z)) + 0.01), 0.5, 5.0)
		await _walk(behind, 0.3, 5.0)
		mark.reveal()
		await _until(func():
			var at := Vector2(cry.position.x, cry.position.z)
			var want := at - Vector2(mark.position.x - at.x, mark.position.z - at.y).normalized() * 0.95
			var here := Vector2(g.player.position.x, g.player.position.z)
			g.player.joystick = (at - here).normalized() if here.distance_to(want) < 0.35 else (want - here).normalized()
			return cry.locked, 14.0)
		g.player.joystick = Vector2.ZERO
		_assert(cry.locked, "crystal %s is pushed onto its mark" % pair[0])
	await _shot("8_puzzle")
	_assert(_goal() == "guardian", "the crystal puzzle opens the way")
	await _wait(0.8)
	_assert(await _route([Vector2(0, -6.2), Vector2(0, -11)]), "the second barrier is gone")
	_assert(await _until(func(): return g.boss != null and g.boss.is_alive(), 6.0), "the Forest Guardian appears")
	await _shot("9_guardian")
	var boss: Node3D = g.boss
	var hp: float = boss.hp
	g.act("science")
	await _wait(1.0)
	_assert(hp - boss.hp < 3.0, "stone armour stops the rays")
	var stuns := [0]
	boss.exposed.connect(func(on: bool): stuns[0] += int(on))
	var taken_shot := false
	n = 0
	while is_instance_valid(boss) and boss.is_alive() and n < 900:
		n += 1
		if boss.state == boss.State.STUNNED:
			g.player.joystick = Vector2.ZERO
			g.act("science")
			if not taken_shot:
				taken_shot = true
				await _wait(0.15)
				await _shot("10_stunned")
		else:
			var near: Node3D = null
			for r in get_nodes_in_group("t_resonance"):
				if near == null or r.position.distance_to(boss.position) < near.position.distance_to(boss.position):
					near = r
			var away: Vector3 = near.position - boss.position
			away.y = 0.0
			var want: Vector3 = near.position + away.normalized() * 1.2
			g.player.joystick = Vector2(want.x - g.player.position.x, want.z - g.player.position.z).limit_length(1.0)
			if not near.charged and near.position.distance_to(g.player.position) < 4.0:
				g.act("pulse")
			if g.player.health.hp < 40.0:
				g.player.health.heal(40.0)
		await _wait(0.1)
	_assert(stuns[0] >= 1, "a charged crystal cracks the stone (%d times)" % stuns[0])
	_assert(await _until(func(): return _goal() == "shard" and _thing("shard") != null, 8.0), "the Guardian is calmed and the shard appears")
	await _wait(0.4)
	await _shot("11_shard")
	await _walk(Vector2(0, -19.5), 0.6, 20.0)
	_assert(await _until(func(): return g._shard, 3.0), "the Observation Shard is collected")
	await _wait(2.2)
	await _shot("12_end")
	_assert("SJ_M1" in root.get_node("LocalDB").get_journey_completed(), "আমার অগ্রগতি shows the first part as done")
	print("XP ", g.xp.xp, " level ", g.xp.level)
	paused = false
	g.free()
	await _start()
	_assert(_goal() == "walk" and "SJ_C1" in g._cleared, "replaying starts again but Chapter 1 stays cleared")
	g.save()
	g.free()
	_assert("SJ_C1" in JSON.parse_string(FileAccess.get_file_as_string(SAVE))["cleared"], "the save still lists Chapter 1 as cleared")
	print("RESULT: ", "ALL PASS" if _failures.is_empty() else "FAILED %s" % str(_failures))
	quit(0 if _failures.is_empty() else 1)
