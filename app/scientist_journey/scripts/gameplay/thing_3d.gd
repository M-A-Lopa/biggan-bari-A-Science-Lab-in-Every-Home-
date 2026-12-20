extends Node3D
## Anything in the world the player can find, use, push or charge. The chapter script decides what
## happens when it is used; this script handles how it looks and behaves.
## Kinds: clue, plant, station, exit, potion, energy, toolkit, shard, push, spot, resonance, barrier, portal, prop.

const Cutout := preload("res://scientist_journey/scripts/world/cutout.gd")
const FX := preload("res://scientist_journey/scripts/gameplay/fx3d.gd")
const BOLD := preload("res://assets/fonts/HindSiliguri-Bold.ttf")
const Solid := preload("res://scientist_journey/scripts/models/props_model.gd")
const SOLID := ["station", "board", "energy"]
const PICKUPS := ["potion", "energy", "toolkit", "shard"]
const CHARGE_TIME := 9.0

var data := {}
var kind := ""
var open := true        # the goals allow it to be used
var revealed := true    # hidden until the lens finds it
var locked := false     # a pushed crystal that sits on its mark
var filled := false     # a mark that holds a crystal
var charged := false
var touches := 0
var home := Vector3.ZERO
var pic: Node3D
var _ring: MeshInstance3D
var _light: OmniLight3D
var _label: Label3D
var _left := 0.0
var _t := randf() * 6.0


func setup(d: Dictionary) -> void:
	data = d
	kind = d["kind"]
	name = str(d["id"])


func _ready() -> void:
	home = position
	add_to_group("thing")
	add_to_group("t_" + kind)
	if data.has("tex"):
		if data["tex"] in SOLID:
			pic = Solid.new().build(data["tex"], data["h"])
		else:
			pic = Cutout.new()
			pic.setup(load("res://scientist_journey/assets/props/%s.png" % data["tex"]), data["h"], 0.05 if kind == "plant" else 0.0)
		add_child(pic)
	match kind:
		"clue":
			revealed = false
			pic.visible = false
		"spot":
			revealed = false
			_add_ring(0.75, Color(0.45, 1.0, 1.0))
			_ring.visible = false
		"exit":
			_add_ring(1.1, Color(1.0, 0.82, 0.35))
			_add_light(Color("FFD27A"), 1.5)
		"push", "resonance":
			_add_light(Color("6FE9FF"), 0.5)
			if kind == "resonance":
				add_to_group("pulse_target")
				pic.mat.set_shader_parameter("tint", Color(0.55, 0.62, 0.7))
		"barrier":
			_add_barrier()
		"portal":
			_add_light(Color("FFC76A"), 0.0)
			_light.position = Vector3(-0.4, 3.6, 1.6)
			_light.omni_range = 11.0
			_solid(Vector3(9, 6, 1.6))
		"shard":
			_add_light(Color("FFD98A"), 2.5)
			_add_ring(0.9, Color(1.0, 0.85, 0.4))
		"potion", "energy", "toolkit":
			pic.mat.set_shader_parameter("glow", 0.25)
	if data.has("solid"):
		_solid(Vector3(data["solid"] * 2.0, 3, 0.9))


func _add_ring(radius: float, color: Color) -> void:
	var t := TorusMesh.new()
	t.inner_radius = radius * 0.86
	t.outer_radius = radius
	t.ring_segments = 6
	_ring = MeshInstance3D.new()
	_ring.mesh = t
	_ring.material_override = FX.glow_material(color)
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.position.y = 0.12
	add_child(_ring)


func _add_light(color: Color, energy: float) -> void:
	_light = OmniLight3D.new()
	_light.light_color = color
	_light.light_energy = energy
	_light.omni_range = 4.0
	_light.position = Vector3(0, 1.0, 0.5)
	add_child(_light)


func _solid(size: Vector3) -> void:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	c.shape.size = size
	c.position.y = size.y * 0.5
	b.add_child(c)
	add_child(b)


## A curtain of light across the path.
func _add_barrier() -> void:
	for i in 13:
		var m := MeshInstance3D.new()
		var b := CapsuleMesh.new()
		b.radius = 0.1
		b.height = data["h"]
		m.mesh = b
		m.material_override = FX.glow_material(Color(0.62, 0.45, 0.95, 0.75))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.position = Vector3((i - 6) * 0.31, data["h"] * 0.5, 0)
		m.add_to_group("strand")
		add_child(m)
	_add_light(Color("B08AF0"), 1.6)
	_solid(Vector3(4.2, 5, 0.5))


func can_use() -> bool:
	if not open or not revealed:
		return false
	return kind in ["clue", "plant", "station", "exit"] or (kind == "push" and not locked and position.distance_to(home) > 0.6)


func is_pickup() -> bool:
	return kind in PICKUPS


func show_prompt(text: String) -> void:
	if _label == null:
		_label = Label3D.new()
		_label.font = BOLD
		_label.font_size = 40
		_label.outline_size = 14
		_label.modulate = Color("FFF2CC")
		_label.outline_modulate = Color("3B2A1E")
		_label.pixel_size = 0.007
		_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_label.no_depth_test = true
		_label.position = Vector3(0, float(data.get("h", 0.8)) + 0.45, 0)
		add_child(_label)
	_label.text = text
	_label.visible = text != ""


func reveal() -> void:
	if revealed:
		return
	revealed = true
	FX.ring(get_parent(), position, Color(0.5, 1.0, 1.0), 1.3, 0.6)
	FX.burst(get_parent(), position + Vector3(0, 0.4, 0), Color(0.5, 1.0, 1.0), 20, 2.2)
	if pic != null:
		pic.visible = true
		pic.mat.set_shader_parameter("glow", 0.35)
	if _ring != null:
		_ring.visible = true


## The plant folds its leaves and opens them again.
func droop() -> void:
	var f := func(v: float): pic.mat.set_shader_parameter("droop", v)
	var t := create_tween()
	t.tween_method(f, 0.0, 1.0, 0.35).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.9)
	t.tween_method(f, 1.0, 0.0, 1.3).set_trans(Tween.TRANS_SINE)


func collect(color := Color(1.0, 0.85, 0.45)) -> void:
	open = false
	remove_from_group("thing")
	remove_from_group("t_" + kind)
	FX.burst(get_parent(), position + Vector3(0, 0.5, 0), color, 22, 2.6)
	var t := create_tween()
	t.tween_property(self, "scale", Vector3.ONE * 0.05, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.tween_callback(queue_free)


func lock_on(mark: Node3D) -> void:
	locked = true
	remove_from_group("t_push")
	mark.filled = true
	mark._ring.material_override = FX.glow_material(Color(1.0, 0.82, 0.35))
	create_tween().tween_property(self, "position", mark.position, 0.25)
	_light.light_color = Color("FFD27A")
	_light.light_energy = 2.2
	pic.mat.set_shader_parameter("glow", 0.5)
	FX.burst(get_parent(), mark.position + Vector3(0, 0.8, 0), Color(1.0, 0.85, 0.45), 30, 3.2)


func on_pulse(_from: Vector3) -> void:
	if kind != "resonance":
		return
	charged = true
	_left = CHARGE_TIME
	pic.mat.set_shader_parameter("tint", Color.WHITE)
	pic.mat.set_shader_parameter("glow", 0.7)
	_light.light_energy = 2.6
	FX.ring(get_parent(), position, Color(0.5, 1.0, 1.0), 1.8)


func discharge() -> void:
	charged = false
	pic.mat.set_shader_parameter("tint", Color(0.55, 0.62, 0.7))
	pic.mat.set_shader_parameter("glow", 0.0)
	_light.light_energy = 0.5


func wake_portal() -> void:
	create_tween().tween_property(_light, "light_energy", 5.0, 1.2)
	create_tween().tween_method(func(v: float): pic.mat.set_shader_parameter("glow", v), 0.0, 0.35, 1.2)


func _process(delta: float) -> void:
	_t += delta
	if is_pickup() or kind == "clue":
		pic.position.y = 0.2 + sin(_t * 2.6) * 0.08
	elif kind == "barrier":
		var i := 0
		for c in get_children():
			if c is MeshInstance3D:
				c.position.z = sin(_t * 2.0 + i * 0.7) * 0.14
				c.scale.y = 0.92 + 0.08 * sin(_t * 3.0 + i)
				i += 1
	elif kind == "exit":
		_ring.scale = Vector3.ONE * (1.0 + 0.08 * sin(_t * 2.6))
		_ring.visible = open
		_light.visible = open
	if charged:
		_left -= delta
		_light.light_energy = 2.2 + sin(_t * (5.0 if _left > 2.5 else 16.0)) * 0.8
		if _left <= 0.0:
			discharge()
