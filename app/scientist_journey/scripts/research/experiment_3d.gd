extends "res://scientist_journey/scripts/ui/panel_base.gd"
## The experiment table: drag the right equipment into each slot, run it, watch the plant fold and
## recover while the recorder draws, then write the finding in the notebook.

signal completed(experiment_id: String)

const Piece := preload("res://scientist_journey/scripts/research/drag_piece.gd")
const SWAY := preload("res://scientist_journey/resources/sway.gdshader")

var file := ""
var data := {}
var pieces := {}
var slots := {}
var _hint: Label
var _run: Button
var _later: Button
var _plant := ShaderMaterial.new()
var _graph := Line2D.new()
var _stage: Control


func _ready() -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string(file))
	open("paper_results.webp", 0.3)
	put(bold(data["title_bn"], 21), Rect2(20, 44, 350, 34))
	_hint = put(bold(data["hint_bn"], 14, UI.C_MUTED), Rect2(24, 80, 342, 44))
	_stage = put(picture("props/plant_setup.png"), Rect2(45, 126, 300, 212))
	var plant := put(picture("props/bush.png"), Rect2(133, 160, 84, 84))
	_plant.shader = SWAY
	_plant.set_shader_parameter("strength", 2.0)
	plant.material = _plant
	for i in data["slots"].size():
		var s: Dictionary = data["slots"][i]
		var box := Panel.new()
		box.name = "Slot_" + str(s["id"])
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.6), UI.C_BAND_DEEP, 2, 16, 4, 4))
		put(box, Rect2(21 + i * 119, 352, 110, 112))
		put(bold(s["label_bn"], 12, UI.C_AVATAR_TEXT), Rect2(18 + i * 119, 466, 116, 36))
		slots[s["accepts"]] = box
	for i in data["components"].size():
		var c: Dictionary = data["components"][i]
		var piece := Piece.new()
		piece.setup(c["id"], picture("props/%s.png" % c["id"]), bold(c["label_bn"], 12))
		piece.home = Vector2(28 + (i % 3) * 124 + (62 if i > 2 else 0), 512 + floori(i / 3.0) * 104)
		piece.position = piece.home
		piece.set_meta("wrong", c["wrong_bn"])
		piece.dropped.connect(_on_dropped)
		page.add_child(piece)
		pieces[c["id"]] = piece
	_run = button("RunButton", "পরীক্ষা চালাও", "mint")
	_run.disabled = true
	_run.pressed.connect(run)
	put(_run, Rect2(30, 732, 214, 52))
	_later = button("LaterButton", "পরে", "peach")
	_later.pressed.connect(close)
	put(_later, Rect2(254, 732, 106, 52))


func _say(text: String, color: Color) -> void:
	_hint.text = text
	_hint.add_theme_color_override("font_color", color)


func _on_dropped(piece: Control, at: Vector2) -> void:
	for wanted in slots:
		var box: Panel = slots[wanted]
		if not box.get_global_rect().grow(12).has_point(at):
			continue
		if wanted != piece.id:
			_say(piece.get_meta("wrong"), UI.C_WARN)
			break
		piece.settle(box.get_global_rect().get_center())
		box.add_theme_stylebox_override("panel", UI.box(UI.C_GOOD_BG, UI.C_FILL, 2, 16, 4, 4))
		var ready := slots.keys().all(func(k): return pieces[k].placed)
		_run.disabled = not ready
		_say("সব তৈরি। এবার পরীক্ষা চালাও।" if ready else "ঠিক আছে!", UI.C_GOOD)
		return
	piece.go_home()


func run() -> void:
	_run.disabled = true
	_later.visible = false
	for p in pieces.values():
		p.visible = p.placed
	var card := Panel.new()
	card.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.85), UI.C_CARD_BORDER, 1, 14, 6, 6))
	put(card, Rect2(30, 512, 330, 140))
	put(bold(data["graph_note_bn"], 11, UI.C_MUTED), Rect2(30, 654, 330, 20))
	for t in [["পাতার ভঙ্গি", Vector2(10, 4)], ["সময় →", Vector2(272, 116)]]:
		var l := UI.fit_label(t[0], 11, UI.C_MUTED)
		l.position = t[1]
		card.add_child(l)
	_graph.width = 3.5
	_graph.default_color = Color("E2705A")
	_graph.joint_mode = Line2D.LINE_JOINT_ROUND
	card.add_child(_graph)
	var leaf: Control = pieces["leaf"]
	leaf.z_index = 12
	var t := create_tween()
	t.tween_property(leaf, "global_position", _stage.global_position + Vector2(120, 4), 0.6)
	t.tween_property(leaf, "modulate:a", 0.0, 0.35)
	t.tween_method(_draw_step, 0.0, 1.0, 3.2)
	await t.finished
	_say(data["result_bn"], UI.C_GOOD)
	_run.visible = false
	var save := button("SaveButton", "খাতায় লিখে রাখো", "butter")
	save.pressed.connect(func():
		completed.emit(data["id"])
		close())
	put(save, Rect2(30, 732, 330, 52))


## The leaf folds fast and recovers slowly. A sketch of the idea, not measured data (the screen says so).
func _draw_step(t: float) -> void:
	var fold := smoothstep(0.08, 0.2, t) * (1.0 - smoothstep(0.4, 1.0, t))
	_plant.set_shader_parameter("droop", fold)
	_graph.add_point(Vector2(14 + t * 300.0, 34 + fold * 70.0))
