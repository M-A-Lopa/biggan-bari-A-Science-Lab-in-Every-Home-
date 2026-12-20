extends SceneTree
## Experiment 1: the checker, dragging the jaw, checking work, and handing in.
## Uses an isolated database. Pass "-- --shots=<dir>" (without --headless) to save screenshots.

const Checker := preload("res://scripts/utilities/calipers_checker.gd")

var _failures := 0


func _assert(cond: bool, msg: String) -> void:
	if cond:
		print("PASS: ", msg)
	else:
		_failures += 1
		push_error("ASSERT FAILED: " + msg)


func _init() -> void:
	call_deferred("_run")


func _shot(shot_name: String) -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			await create_timer(0.4).timeout
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(arg.trim_prefix("--shots=").path_join(shot_name))


func _mouse(pos: Vector2, pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	e.position = pos
	e.global_position = pos
	root.push_input(e, true)


func _right_answers(id: String, zero: int) -> Dictionary:
	var l: int = Checker.OBJECTS[id]["length"]
	var d: int = Checker.OBJECTS[id]["diameter"]
	return {
		"LM": floorf((l + zero) / 10.0) / 10.0, "LV": float((l + zero) % 10), "LL": l / 100.0,
		"DM": floorf((d + zero) / 10.0) / 10.0, "DV": float((d + zero) % 10), "DD": d / 100.0,
		"R": d / 200.0, "V": snappedf(PI * pow(d / 200.0, 2) * l / 100.0, 0.01),
	}


func _type(screen: Node, values: Dictionary) -> void:
	for key in values:
		var f: LineEdit = screen._fields[key]
		f.text = str(values[key])
		f.text_changed.emit(f.text)


func _named(screen: Node, node_name: String) -> Node:
	return screen.find_child(node_name, true, false)


func _test_checker() -> void:
	for id in ["A", "B"]:
		for zero in [0, 2, -2]:
			_assert(Checker.check(_right_answers(id, zero), id, zero).is_empty(), "Right work passes: %s, zero error %d" % [id, zero])
	var e := _right_answers("A", 2)
	e["LL"] = 4.26
	e["V"] = PI * 1.08 * 1.08 * 4.26
	var wrong := Checker.check(e, "A", 2)
	_assert(wrong.keys() == ["LL"] and "শূন্য ত্রুটি" in wrong["LL"], "Forgotten zero error is named, and not counted again in V")
	e = _right_answers("A", 0)
	e["R"] = 2.16
	e["V"] = PI * 2.16 * 2.16 * 4.24
	_assert(Checker.check(e, "A", 0).keys() == ["R"], "Using d as r is caught at r only")
	e = _right_answers("A", 0)
	e["V"] = 12.0
	_assert(Checker.check(e, "A", 0).keys() == ["V"], "Wrong volume is caught")
	e["V"] = 3.14 * 1.08 * 1.08 * 4.24
	_assert(Checker.check(e, "A", 0).is_empty(), "Using 3.14 for pi is accepted")
	e["LM"] = 4.3
	_assert(Checker.check(e, "A", 0).keys() == ["LM"], "Nearest mark instead of the passed mark is caught")


func _run() -> void:
	_test_checker()
	var db := root.get_node("LocalDB")
	var path := "user://test_exp1_isolated.db"
	for suffix in ["", ".json"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	if not db.open_database(path):
		push_error("Could not open the isolated database")
		quit(1)
		return
	change_scene_to_file("res://scenes/virtual_lab/lab_screen.tscn")
	await process_frame
	await process_frame
	var lab := current_scene
	lab.get_node("%LabPicker").find_child("Open_PHY_CH01_L01", true, false).pressed.emit()
	for i in 4:
		await process_frame
	var s: Control = lab.get_node_or_null("Exp1Calipers")
	_assert(s != null and not lab.get_node("%LabPicker").visible and not lab.get_node("Root").visible, "Experiment 1 opens its own screen")
	var all_text := ""
	for l in s.find_children("*", "Label", true, false):
		all_text += l.text
	_assert(not "Offline" in all_text, "No Offline badge")
	var scroller: ScrollContainer = s.get_node("%Scroller")
	_assert(s.get_node("%Content").get_global_rect().end.x <= root.get_visible_rect().size.x, "Page fits the screen width")
	await _shot("exp1_0.png")

	scroller.scroll_vertical = int(s._caliper.global_position.y - scroller.global_position.y) - 160
	await process_frame
	await process_frame
	var scrolled := scroller.scroll_vertical
	var grab: Vector2 = s._caliper.get_global_transform() * s._caliper.grab_rect().get_center()
	_mouse(grab, true)
	await process_frame
	var m := InputEventMouseMotion.new()
	m.button_mask = MOUSE_BUTTON_MASK_LEFT
	m.relative = Vector2(30, 0)
	m.position = grab + Vector2(30, 0)
	m.global_position = m.position
	root.push_input(m, true)
	await process_frame
	_assert(s._jaw > 500, "Dragging right opens the jaws (%d)" % s._jaw)
	await _shot("exp1_drag.png")
	m.position = grab + Vector2(-150, 0)
	m.global_position = m.position
	root.push_input(m, true)
	_mouse(m.position, false)
	await process_frame
	_assert(s._jaw == 424 and "লেগেছে" in s._touch_hint.text, "The jaws stop at the object")
	_assert(scroller.scroll_vertical == scrolled, "Dragging the jaw does not scroll the page")
	_assert(s._lens.reading == 424, "Magnifier shows the reading")
	await _shot("exp1_touch.png")
	s._set_diameter(true)
	s._set_jaw(0)
	await _shot("exp1_diameter.png")

	var check: Button = _named(s, "CheckBtn")
	check.pressed.emit()
	_assert(s._feedback.visible and "সবগুলো ঘর" in s._feedback.get_child(0).text, "Empty work is not accepted")
	var answers := _right_answers("A", 0)
	answers["R"] = "২.১৬"
	_type(s, answers)
	check.pressed.emit()
	_assert("ব্যাসার্ধ" in s._feedback.get_child(0).text, "Wrong radius is named")
	await process_frame
	scroller.ensure_control_visible(s._feedback)
	await _shot("exp1_wrong.png")
	_type(s, {"R": "১.০৮"})
	check.pressed.emit()
	_assert("দারুণ" in s._feedback.get_child(0).text, "Right work passes, Bangla digits included")

	var zero: OptionButton = _named(s, "ZeroPick")
	zero.select(1)
	zero.item_selected.emit(1)
	_assert(s._lens.reading == 218 and s._fields["LL"].text == "", "A zero error shifts the reading and starts a new table")
	zero.select(0)
	zero.item_selected.emit(0)
	_assert(s._fields["LL"].text == "4.24", "Earlier answers come back")

	s._submit()
	_assert(not s._sent, "Can't hand in without the quiz")
	for radio_name in ["q1_sub", "q2_0_1"]:
		var radio: CheckBox = _named(s, radio_name)
		radio.button_pressed = true
		radio.pressed.emit()
	s._submit()
	_assert(s._sent and bool(db.get_experiment_progress("PHY_CH01_L01").get("completed", false)), "Handing in completes the lab")
	var sent: Dictionary = lab._submitted_payload
	_assert(sent["student_calculations"]["কুইজ"] == "1/2" and "✓" in sent["student_calculations"]["আয়তন V"], "Teacher gets the checked results")
	_assert(sent["post_lab_answers"] == {"q1": "sub", "q2": "0.1"}, "Quiz answers go with the report")
	await process_frame
	await process_frame
	for i in 5:
		scroller.scroll_vertical = (i + 1) * 660
		await _shot("exp1_%d.png" % (i + 1))

	scroller.scroll_vertical = 99999
	await process_frame
	await process_frame
	_assert(s._step_tags[5].get_child(0).get_theme_font("font") == s.BOLD, "Step strip follows the scroll to the quiz")

	_named(s, "BondhuBotFloat").tapped.emit()
	await process_frame
	_assert(lab.get_node_or_null("BondhuChat") != null, "Bondhu Bot opens his chat")
	lab.get_node("BondhuChat").queue_free()
	s.get_node("%BackBtn").pressed.emit()
	await process_frame
	await process_frame
	_assert(lab.get_node_or_null("Exp1Calipers") == null and lab.get_node("%LabPicker").visible, "Back returns to the lab list")
	print("FAILURES: ", _failures)
	quit(1 if _failures > 0 else 0)
