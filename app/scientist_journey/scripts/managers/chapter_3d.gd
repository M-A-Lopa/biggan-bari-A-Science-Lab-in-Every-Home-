extends Node3D
## Runs one chapter: loads zones, places things and enemies, follows the goals, saves progress.
## All text, places and goals come from the chapter JSON, so later chapters can reuse this script.

const World := preload("res://scientist_journey/scripts/world/world_3d.gd")
const Thing := preload("res://scientist_journey/scripts/gameplay/thing_3d.gd")
const Mistling := preload("res://scientist_journey/scripts/ai/mistling_3d.gd")
const Guardian := preload("res://scientist_journey/scripts/ai/guardian_3d.gd")
const PlayerScene := preload("res://scientist_journey/scenes/player/player_3d.tscn")
const Bondhu := preload("res://scientist_journey/scripts/ai/bondhu_3d.gd")
const CameraRig := preload("res://scientist_journey/scripts/player/camera_rig_3d.gd")
const Hud := preload("res://scientist_journey/scripts/ui/hud_3d.gd")
const Notebook := preload("res://scientist_journey/scripts/research/notebook_3d.gd")
const Experiment := preload("res://scientist_journey/scripts/research/experiment_3d.gd")
const ChapterEnd := preload("res://scientist_journey/scripts/ui/chapter_end.gd")
const FX := preload("res://scientist_journey/scripts/gameplay/fx3d.gd")
const DATA := "res://scientist_journey/data/"
const JOURNEY_PAGE := "res://scientist_journey/scenes/ui/journey_page.tscn"
const USE_REACH := 1.9
const LENS_REACH := 5.0
const XP := {"clue": 20, "plant": 25, "experiment": 60, "mistling": 15, "puzzle": 25, "guardian": 100, "shard": 50}

@export var chapter_file := "chapter_1_3d.json"

@onready var quests: Node = $QuestManager
@onready var xp: Node = $XPSystem
@onready var bag: Node = $InventorySystem
@onready var book: Node = $ResearchNotebook
@onready var saver: Node = $SaveManager

var data := {}
var zone_id := ""
var world: Node3D
var player: CharacterBody3D
var bot: Node3D
var camera: Camera3D
var hud: CanvasLayer
var boss: Node3D
var busy := true
var _taken: Array = []
var _shard := false
var _cleared: Array = []
var _best := {}  # most XP and all discoveries from earlier plays
var _focus: Node3D
var _walked := 0.0
var _armour_hint := 0


func _ready() -> void:
	load("res://scientist_journey/scripts/managers/input_setup.gd").ensure()
	data = JSON.parse_string(FileAccess.get_file_as_string(DATA + "chapters/" + chapter_file))
	hud = Hud.new()
	add_child(hud)
	hud.joystick_moved.connect(func(d: Vector2): player.joystick = d)
	hud.action_pressed.connect(act)
	hud.notebook_pressed.connect(open_notebook)
	hud.leave_pressed.connect(leave)
	xp.xp_changed.connect(func(_x: int, level: int):
		hud.set_bar("xp", xp.into_level(), xp.PER_LEVEL)
		hud.set_level(level))
	xp.levelled_up.connect(func(level: int):
		FX.ring(world, player.position, Color(1.0, 0.85, 0.4), 2.4, 0.8)
		FX.words(world, player.position + Vector3(0, 2.4, 0), "লেভেল " + BanglaUtils.to_bangla_digits(level), Color("FFD24A"), 72)
		player.health.heal(30.0))
	quests.quest_started.connect(_on_goal)
	quests.quest_progress.connect(func(done: int, total: int): hud.set_count(done, total))
	var s: Dictionary = saver.load_game()
	_cleared = saver.cleared()
	_best = s.get("best", {})
	if _best.is_empty() and s.get("finished", false):
		_best = {"xp": s.get("xp", 0), "found": s.get("found", [])}
	if s.get("chapter", "") == data["id"] and not s.get("finished", false):
		_taken = s.get("taken", [])
		book.found = s.get("found", [])
		bag.items = s.get("items", {})
		xp.xp = int(s.get("xp", 0))
		quests.setup(data["quests"], int(s.get("goal", 0)))
		quests.done = int(s.get("done", 0))
	else:
		quests.setup(data["quests"])
	xp.gain(0)
	var start: String = s.get("zone", "") if quests.index > 0 else ""
	await enter_zone(start if data["zones"].has(start) else data["start"])
	if quests.index == 0:
		hud.say(data["intro_bn"], 4.0)
		await get_tree().create_timer(4.2).timeout
	_show_goal()


func save() -> void:
	if _shard and data["id"] not in _cleared:
		_cleared.append(data["id"])
	var known: Array = _best.get("found", []).duplicate()
	for id in book.found:
		if id not in known:
			known.append(id)
	_best = {"xp": maxi(int(_best.get("xp", 0)), xp.xp), "found": known}
	saver.save_game({"cleared": _cleared, "best": _best, "chapter": data["id"], "zone": zone_id, "goal": quests.index, "done": quests.done, "xp": xp.xp,
		"found": book.found, "items": bag.items, "taken": _taken, "finished": _shard})


# --- Zones -------------------------------------------------------------------

func enter_zone(id: String) -> void:
	busy = true
	if world != null:
		player.controls_on = false
		hud.joystick.release()
		await hud.fade(true)
		world.queue_free()
		await get_tree().process_frame
	zone_id = id
	boss = null
	_focus = null
	var z: Dictionary = data["zones"][id]
	world = World.new()
	add_child(world)
	world.build(DATA + "chapters/" + z["plan"])
	player = PlayerScene.instantiate()
	player.position = world.on_ground(_v(_spawn(z))) + Vector3(0, 0.2, 0)
	world.add_child(player)
	player.health.changed.connect(func(hp: float, top: float): hud.set_bar("health", hp, top))
	player.health.died.connect(_on_fallen)
	player.health.setup(100.0)
	player.abilities.energy_changed.connect(func(e: float, top: float): hud.set_bar("energy", e, top))
	player.abilities.used.connect(func(a: String):
		if a == "lens":
			_lens())
	player.abilities.refused.connect(func(_a: String, _why: String): hud.say("শক্তি কম। একটু অপেক্ষা করো, নিজে থেকেই ভরে যাবে।", 2.0))
	player.walked.connect(_on_walked)
	player.get_node("Combat").power = 1.35 if bag.has("toolkit") else 1.0
	for b in hud.buttons:
		hud.buttons[b].cooldown = player.abilities.cooldown_ratio.bind("lens" if b == "explore" else b)
	bot = Bondhu.new()
	bot.player = player
	bot.world = world
	world.add_child(bot)
	bot.warp()
	camera = CameraRig.new()
	camera.target = player
	world.add_child(camera)
	camera.snap()
	for d in z["objects"]:
		_place(d)
	if not quests.is_finished("mistlings"):
		var list: Array = z.get("enemies", [])
		for i in range(quests.done if quests.current().get("id", "") == "mistlings" else 0, list.size()):
			_mistling(_v(list[i]))
	hud.show_boss(false)
	hud.show_title(z["title_bn"])
	await hud.fade(false)
	busy = false
	save()


func _v(p: Array) -> Vector2:
	return Vector2(p[0], p[1])


## Coming back to a saved game starts near the last opened gate, not at the beginning.
func _spawn(z: Dictionary) -> Array:
	var at: Array = z["spawn"]
	for d in z["objects"]:
		if d["kind"] == "barrier" and quests.is_finished(d["until"]):
			at = [d["pos"][0], d["pos"][1] - 1.6]
	return at


func _place(d: Dictionary) -> Node3D:
	if d["id"] in _taken or (d["kind"] == "barrier" and quests.is_finished(d["until"])):
		return null
	var t := Thing.new()
	t.setup(d)
	t.position = world.on_ground(_v(d["pos"]))
	t.open = not d.has("needs") or quests.is_finished(d["needs"])
	world.add_child(t)
	if quests.is_finished("puzzle") and d["kind"] == "portal":
		t.wake_portal()
	return t


func _mistling(p: Vector2) -> void:
	var m := Mistling.new()
	m.position = world.on_ground(p)
	m.add_to_group("t_enemy")
	m.defeated.connect(func(_m: Node):
		xp.gain(XP["mistling"])
		_event("mistling"))
	world.add_child(m)


# --- Goals -------------------------------------------------------------------

func _event(event: String) -> void:
	quests.notify(event)
	save()


func _on_goal(_q: Dictionary) -> void:
	_show_goal()
	for t in get_tree().get_nodes_in_group("thing"):
		if t.data.has("needs"):
			t.open = quests.is_finished(t.data["needs"])
		if t.kind == "barrier" and t.open and quests.is_finished(t.data["until"]):
			t.collect(Color(0.75, 0.6, 1.0))
		if t.kind == "portal" and quests.is_finished("puzzle"):
			t.wake_portal()


func _show_goal() -> void:
	var q: Dictionary = quests.current()
	if q.is_empty():
		return
	hud.set_goal(q["text_bn"])
	hud.set_count(quests.done, int(q["count"]))
	hud.say(q["bot_bn"], 6.5)


func _on_walked(distance: float) -> void:
	_walked += distance
	if _walked > 4.0 and not busy and quests.current().get("event", "") == "walked":
		_event("walked")


func _physics_process(delta: float) -> void:
	if busy or world == null:
		return
	_find_focus()
	_pickups()
	_push(delta)
	_compass()
	if boss == null and quests.current().get("id", "") == "guardian" and data["zones"][zone_id].has("boss") and player.position.z < -10.0:
		_wake_boss()


func _find_focus() -> void:
	var best: Node3D = null
	var reach := USE_REACH
	for t in get_tree().get_nodes_in_group("thing"):
		var d := _flat(t)
		if t.can_use() and d < reach:
			reach = d
			best = t
	if best == _focus and is_instance_valid(_focus):
		return
	if is_instance_valid(_focus):
		_focus.show_prompt("")
	_focus = best
	if best != null:
		best.show_prompt({"clue": "পর্যবেক্ষণ নাও", "push": "আগের জায়গায় ফেরাও"}.get(best.kind, best.data.get("prompt", "")))


func _flat(t: Node3D) -> float:
	return Vector2(t.position.x - player.position.x, t.position.z - player.position.z).length()


func _compass() -> void:
	var best: Node3D = null
	var d := INF
	for t in get_tree().get_nodes_in_group("t_" + str(quests.current().get("target", ""))):
		if t is Node3D and _flat(t) < d and not t.get("locked"):
			d = _flat(t)
			best = t
	if best == null or d < 1.2:
		hud.point_compass(INF)
		return
	hud.point_compass(snappedf(Vector2(best.position.x - player.position.x, best.position.z - player.position.z).angle(), 0.05))


# --- Actions -----------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("sj_explore"):
		act("explore")
	elif event.is_action_pressed("ui_cancel"):
		leave()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		leave()


## The four buttons. Explore uses what is near, otherwise it raises the Observation Lens.
func act(id: String) -> void:
	if busy or not player.controls_on:
		return
	if id != "explore":
		player.abilities.try_use(id)
	elif is_instance_valid(_focus) and _focus.can_use():
		_use(_focus)
	else:
		player.abilities.try_use("lens")


func _lens() -> void:
	FX.ring(world, player.position, Color(0.6, 1.0, 1.0), LENS_REACH, 0.8)
	for t in get_tree().get_nodes_in_group("thing") + get_tree().get_nodes_in_group("boss"):
		if t.has_method("reveal") and _flat(t) <= (LENS_REACH if t.is_in_group("thing") else 12.0):
			t.reveal()


func _use(t: Node3D) -> void:
	match t.kind:
		"clue":
			_discover(t.data["id"], XP["clue"])
			_taken.append(t.data["id"])
			t.collect()
			if not t.data.get("extra", false):
				_event("clue")
		"plant":
			t.touches += 1
			t.open = false
			t.droop()
			if t.touches == 1:
				hud.say("দেখলে? ছুঁতেই পাতা নুয়ে গেল, আবার সোজাও হচ্ছে! এবার একটা নমুনা নাও।", 4.0)
				await get_tree().create_timer(2.4).timeout
				if is_instance_valid(t):
					t.data["prompt"] = "নমুনা নাও"
					t.open = true
			else:
				bag.add("sample")
				_discover(t.data["id"], XP["plant"])
				_event("plant")
		"station":
			var e := Experiment.new()
			e.file = DATA + "experiments/touch_response.json"
			e.completed.connect(func(id: String):
				t.open = false
				_discover(id, XP["experiment"])
				_event("experiment"))
			_panel(e)
		"exit":
			_event(t.data["to"])
			enter_zone(t.data["to"])
		"push":
			FX.burst(world, t.position + Vector3(0, 0.6, 0), Color(0.5, 0.95, 1.0), 16, 2.4)
			t.position = t.home


func _discover(id: String, reward: int) -> void:
	if not book.record(id):
		return
	xp.gain(reward)
	var e: Dictionary = book.all[id]
	FX.words(world, player.position + Vector3(0, 2.3, 0), "+%s XP" % BanglaUtils.to_bangla_digits(reward), Color("FFD24A"), 56)
	hud.say("খাতায় লেখা হলো: %s। %s" % [e["title_bn"], e["text_bn"]], 6.0)


func _pickups() -> void:
	for t in get_tree().get_nodes_in_group("thing"):
		if not t.is_pickup() or not t.open or _flat(t) > 0.95:
			continue
		match t.kind:
			"potion":
				if player.health.hp >= player.health.max_hp:
					continue
				player.health.heal(35.0)
			"energy":
				player.abilities.add_energy(50.0)
			"toolkit":
				bag.add("toolkit")
				player.get_node("Combat").power = 1.35
				hud.say("উদ্ভাবকের বাক্স! তোমার বিজ্ঞান-রশ্মি এখন আরও জোরালো।", 4.0)
			"shard":
				t.collect()
				_finish()
				return
		_taken.append(t.data["id"])
		t.collect()
		save()


## Walking into a crystal slides it along the ground. It locks when it reaches a mark the lens has found.
func _push(delta: float) -> void:
	for c in get_tree().get_nodes_in_group("t_push"):
		var to: Vector3 = c.position - player.position
		to.y = 0.0
		if to.length() > 1.05 or to.length() < 0.01:
			continue
		var dir := to.normalized()
		if player.facing.dot(dir) > 0.3 and Vector2(player.velocity.x, player.velocity.z).length() > 0.4:
			c.position += player.facing * 2.2 * delta
			c.position.x = clampf(c.position.x, -8.0, 8.0)
			c.position.z = clampf(c.position.z, -6.8, 0.4)
			c.position.y = world.height_at(Vector2(c.position.x, c.position.z))
		var gap: Vector3 = c.position - player.position
		gap.y = 0.0
		if gap.length() < 0.9:
			player.position -= gap.normalized() * (0.9 - gap.length())
		for s in get_tree().get_nodes_in_group("t_spot"):
			if s.revealed and not s.filled and s.position.distance_to(c.position) < 0.7:
				c.lock_on(s)
				_taken.append_array([c.data["id"], s.data["id"]])
				xp.gain(XP["puzzle"])
				camera.shake(0.1)
				_event("puzzle")
				break


# --- The Forest Guardian -----------------------------------------------------

func _wake_boss() -> void:
	var z: Dictionary = data["zones"][zone_id]
	boss = Guardian.new()
	boss.position = world.on_ground(_v(z["boss"]))
	var a: Array = z["arena"]
	boss.arena = Rect2(a[0], a[1], a[2] - a[0], a[3] - a[1])
	world.add_child(boss)
	camera.rival = boss
	hud.set_bar("boss", 1, 1)
	hud.show_boss(true)
	hud.show_title("বনরক্ষক")
	camera.shake(0.25)
	boss.health_changed.connect(func(hp: float, top: float): hud.set_bar("boss", hp, top))
	boss.exposed.connect(func(on: bool):
		if on:
			hud.say("পাথর ফেটেছে! এখনই রশ্মি ছোড়ো!", 3.0))
	boss.half_way.connect(func(): hud.say("ও রেগে গেছে, এখন আরও তাড়াতাড়ি আসবে। সাবধান!", 3.5))
	boss.armour_hit.connect(func():
		_armour_hint += 1
		if _armour_hint % 6 == 1:
			hud.say("রশ্মিতে কাজ হচ্ছে না। স্ফটিকের পাশে ‘তরঙ্গ’ দাও, তারপর ওকে সেখানে টেনে আনো।", 4.0))
	boss.calmed.connect(func():
		hud.show_boss(false)
		xp.gain(XP["guardian"])
		_event("guardian")
		_drop_shard())


func _drop_shard() -> void:
	_place({"kind": "shard", "id": "shard", "tex": "shard", "pos": [0, -19.5], "h": 1.3})


func _on_fallen() -> void:
	if busy:
		return
	busy = true
	player.controls_on = false
	hud.say("পড়ে গেলে? কোনো ব্যাপার না, বিজ্ঞানীরাও বারবার চেষ্টা করেন।", 3.5)
	await get_tree().create_timer(1.2).timeout
	await enter_zone(zone_id)
	_show_goal()


func _finish() -> void:
	busy = true
	_shard = true
	player.controls_on = false
	hud.set_shard(true)
	xp.gain(XP["shard"])
	bag.add("observation_shard")
	_event("shard")
	LocalDB.mark_journey_milestone(data["milestone"])
	FX.ring(world, player.position, Color(1.0, 0.88, 0.45), 4.0, 1.0)
	await get_tree().create_timer(1.4).timeout
	var e := ChapterEnd.new()
	e.lines = ["অধ্যায় ১ শেষ: " + str(data["title_bn"]), "মোট XP %s  ·  লেভেল %s  ·  আবিষ্কার %s" % [BanglaUtils.to_bangla_digits(xp.xp), BanglaUtils.to_bangla_digits(xp.level), BanglaUtils.to_bangla_digits(book.found.size())]]
	e.chosen.connect(func(id: String):
		if id == "replay":
			get_tree().reload_current_scene()
		else:
			get_tree().change_scene_to_file(JOURNEY_PAGE))
	add_child(e)


# --- Panels and leaving ------------------------------------------------------

func _panel(p: CanvasLayer) -> void:
	player.joystick = Vector2.ZERO
	hud.joystick.release()
	add_child(p)


func open_notebook() -> void:
	if busy:
		return
	var n := Notebook.new()
	n.entries = book.all
	n.found = book.found
	_panel(n)


func leave() -> void:
	if not _shard and world != null:
		save()
	get_tree().paused = false
	get_tree().change_scene_to_file(JOURNEY_PAGE)
