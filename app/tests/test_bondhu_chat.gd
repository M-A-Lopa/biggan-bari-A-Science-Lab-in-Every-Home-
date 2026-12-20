extends SceneTree
## Bondhu Bot on the Virtual Lab screen and his chat: opening, greeting, sending, answers.
## Uses an isolated database. Pass "-- --shots=<dir>" (without --headless) to save screenshots.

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


func _texts(chat: Node) -> Array:
	return chat.get_node("%Messages").find_children("Text", "Label", true, false).map(func(l): return l.text)


func _click(at: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		root.push_input(e, true)
		await process_frame


func _run() -> void:
	var db := root.get_node("LocalDB")
	var path := "user://test_bondhu_chat_isolated.db"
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
	var bot: Control = lab.find_child("BondhuBotFloat", true, false)
	_assert(bot != null, "Bondhu Bot floats on the lab screen")
	await create_timer(0.5).timeout
	var y1: float = bot.get_node("%Bot").position.y
	await create_timer(0.4).timeout
	_assert(not is_equal_approx(y1, bot.get_node("%Bot").position.y), "He moves up and down")
	_assert(root.get_visible_rect().encloses(bot.get_node("%Bot").get_global_rect()), "He is fully on screen without scrolling")

	await _click(bot.get_node("%Bot").get_global_rect().get_center())
	await create_timer(0.5).timeout
	var chat: Node = lab.get_node_or_null("BondhuChat")
	_assert(chat != null, "Tapping him opens the chat")
	if chat == null:
		quit(1)
		return
	_assert(_texts(chat).size() == 1 and "হ্যালো বন্ধু! 👋" in _texts(chat)[0], "Chat starts with only the greeting")
	await _shot("chat_open.png")

	var input: LineEdit = chat.get_node("%Input")
	input.text = "স্যার, বস্তুগুলো মাটির দিকে কেন পড়ে?"
	await _click(chat.get_node("%SendBtn").get_global_rect().get_center())
	_assert(input.text == "", "Sending clears the box")
	_assert(chat.get_node("%Messages").has_node("Typing"), "Typing indicator shows")
	await _shot("chat_typing.png")
	input.text = "দ্বিতীয়"
	input.text_submitted.emit(input.text)
	_assert(_texts(chat).size() == 2 and input.text == "দ্বিতীয়", "A question typed while he thinks is kept, not lost")
	input.clear()
	await create_timer(2.2).timeout
	_assert("মাধ্যাকর্ষণ" in _texts(chat)[-1], "He explains gravity")
	_assert(not chat.get_node("%Messages").has_node("Typing"), "Typing indicator goes away")
	chat.get_node("%Chips").get_child(0).pressed.emit()
	await create_timer(2.2).timeout
	_assert("ক্রিকেট" in _texts(chat)[-1], "Example follow-up stays on the topic")
	input.text_submitted.emit("তাহলে কি সব জিনিসই পৃথিবীর দিকে টানে?")
	await create_timer(2.3).timeout
	var bar: VScrollBar = chat.get_node("%Scroller").get_v_scroll_bar()
	_assert(bar.value + bar.page >= bar.max_value - 1.0, "Newest message is in view")
	for b in chat.get_node("%Messages").find_children("Bubble", "PanelContainer", true, false):
		if not root.get_visible_rect().grow_individual(0, 99999, 0, 99999).encloses(b.get_global_rect()):
			_assert(false, "Bubble runs off the side")
	await _shot("chat_conversation.png")

	chat.get_node("%BackBtn").pressed.emit()
	await process_frame
	await process_frame
	_assert(not lab.has_node("BondhuChat") and lab.get_node("%LabPicker").visible, "Back returns to the lab")
	lab.get_node("%LabPicker").bot_requested.emit()
	await process_frame
	_assert(_texts(lab.get_node("BondhuChat")).size() == 1, "Opening again starts fresh")
	lab.get_node("BondhuChat").closed.emit()
	await process_frame

	change_scene_to_file("res://scenes/dashboard/student_dashboard.tscn")
	await process_frame
	await process_frame
	var dash := current_scene
	var card: Button = dash.get_node("%BondhuItem")
	dash.get_node("ScrollContainer").ensure_control_visible(card)
	await process_frame
	await _click(card.get_global_rect().get_center())
	await create_timer(0.3).timeout
	_assert(dash.has_node("BondhuChat"), "বিজ্ঞানী টং on the dashboard opens the chat")
	if dash.has_node("BondhuChat"):
		_assert(_texts(dash.get_node("BondhuChat")).size() == 1, "It starts with only the greeting")
		await _shot("chat_from_dashboard.png")
		await _click(dash.get_node("BondhuChat/%BackBtn").get_global_rect().get_center())
		await process_frame
		_assert(not dash.has_node("BondhuChat") and current_scene == dash, "Back returns to the dashboard")

	_check_answers()
	print("FAILURES: ", _failures)
	quit(1 if _failures > 0 else 0)


func _check_answers() -> void:
	var tutor_script: GDScript = load("res://scripts/bondhu_bot/bondhu_tutor.gd")
	for c in [
		["গতিশক্তি কাকে বলে?", "গতির জন্য বস্তুর যে শক্তি"],
		["কাজ কাকে বলে?", "কাজ নিয়ে"],
		["সরণ বলতে কী বোঝায়?", "সরণ নিয়ে"],
		["বল কী?", "বল নিয়ে"],
		["বল কীভাবে কাজ করে?", "ধাক্কা বা টান"],
		["মাধ্যাকর্ষণ কী?", "মাধ্যাকর্ষণ। 🌍"],
		["মাধ্যাকর্ষণ কাকে বলে?", "মাধ্যাকর্ষণ। 🌍"],
		["মাধ্যাকর্ষণজনিত ত্বরণ কী?", "9.8"],
		["ভর ও ওজন কী?", "ভর ও ওজন নিয়ে"],
		["ঘর্ষণ বল কী?", "ঘর্ষণ বল নিয়ে"],
		["ভারী বস্তু আগে মাটিতে পড়ে কেন?", "দলা পাকিয়ে"],
		["চাঁদ কেন পৃথিবীতে পড়ে যায় না?", "পাশের দিকে"],
		["মহাকাশে মানুষ ভাসে কেন? ওখানে কি মাধ্যাকর্ষণ নাই?", "হিসাব করি"],
		["jorota ki?", "বাস হঠাৎ"],
		["এই প্রশ্নের উত্তর বলে দাও", "উত্তর বলে দিতে পারব না"],
		["ধন্যবাদ", "তোমাকেও ধন্যবাদ"],
		["hi", "হ্যালো বন্ধু"],
		["asdf qwer", "জানি না"],
	]:
		var out: Dictionary = tutor_script.new().reply(c[0])
		_assert(c[1] in out["text"], "%s -> %s" % [c[0], str(out["text"]).left(70).replace("\n", " ")])
		_assert(not out["chips"].is_empty(), "   has next questions: %s" % [out["chips"]])

	var t: Variant = tutor_script.new()
	var first: Dictionary = t.reply("জড়তা আসলে কী জিনিস?")
	_assert("ইঙ্গিত" in str(first["chips"]), "A thinking question offers a hint")
	_assert("💡" in t.reply("একটা ইঙ্গিত দাও")["text"], "Hint arrives")
	_assert("মিলিয়ে দেখো" in t.reply("সামনের দিকে ঝুঁকে পড়ি")["text"], "A student's own answer gets the explanation to compare")
	var composed := "পড়ে".replace("\u09A1\u09BC", "\u09DC")
	_assert("টানে" in tutor_script.new().reply("জিনিস নিচে %s কেন" % composed)["text"], "Both ways of typing ড় work")
