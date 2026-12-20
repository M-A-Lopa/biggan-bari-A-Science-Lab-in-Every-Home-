extends Control
## The slide calipers drawing. Drag the sliding jaw to open or close it.
## All lengths are whole hundredths of a cm, so readings never suffer float rounding.

signal jaw_dragged(hundredths: int)

const BOLD := preload("res://assets/fonts/HindSiliguri-Bold.ttf")
const EDGE := Color("4C5863")
const TICK := Color("3F4B56")
const VERNIER := Color("1F5C8C")
const BEAM := [[0.0, Color("E7ECF0")], [0.28, Color("CFD7DE")], [0.72, Color("B9C4CD")], [1.0, Color("9CA8B3")]]
const JAW := [[0.0, Color("DCE2E7")], [0.55, Color("BDC7D0")], [1.0, Color("94A1AC")]]
const FRAME := [[0.0, Color("C8D2DA")], [0.5, Color("AAB6C0")], [1.0, Color("8B98A3")]]
const STEEL := [[0.0, Color("F0F3F5")], [0.3, Color("C2CBD2")], [0.75, Color("8F9AA3")], [1.0, Color("6B767F")]]

## Drawing units: 1 cm is 68 units and the fixed jaw's face is at x = 92.
const ORIGIN := 92.0
const CM := 68.0
const VIEW := Rect2(42, 24, 622, 202)

var jaw := 460
var object_size := 424
var zero_error := 0
var measuring_diameter := false

var _dragging := false
var _drag_from_x := 0.0
var _drag_from_jaw := 0
var _scale := 1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	mouse_default_cursor_shape = Control.CURSOR_HSIZE
	resized.connect(_fit)
	_fit()


func _fit() -> void:
	_scale = size.x / VIEW.size.x
	custom_minimum_size.y = VIEW.size.y * _scale
	queue_redraw()


func show_state(new_jaw: int, new_size: int, new_zero: int, diameter: bool) -> void:
	jaw = new_jaw
	object_size = new_size
	zero_error = new_zero
	measuring_diameter = diameter
	queue_redraw()


## Where the sliding jaw can be grabbed, with some room for a finger.
func grab_rect() -> Rect2:
	var x := jaw / 100.0 * CM
	return Rect2((Vector2(78 + x, 30) - VIEW.position) * _scale, Vector2(156, 190) * _scale)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and grab_rect().has_point(event.position):
			_dragging = true
			_drag_from_x = event.position.x
			_drag_from_jaw = jaw
			accept_event()
		elif not event.pressed and _dragging:
			_dragging = false
			accept_event()
	elif event is InputEventMouseMotion and _dragging:
		jaw_dragged.emit(_drag_from_jaw + roundi((event.position.x - _drag_from_x) / _scale / CM * 100.0))
		accept_event()
	elif event is InputEventScreenTouch:
		# Keep the page from scrolling while a finger is on the jaw.
		if event.pressed and grab_rect().has_point(event.position):
			accept_event()
	elif event is InputEventScreenDrag and _dragging:
		accept_event()


func _draw() -> void:
	var move := jaw / 100.0 * CM
	var rod_end := 590.0 + jaw / 100.0 * 11.0
	_shape([Vector2(560, 92), Vector2(rod_end, 92), Vector2(rod_end, 102), Vector2(560, 102)], [[0.0, Color("8C99A4")], [1.0, Color("8C99A4")]], true)

	_shape([Vector2(50, 118), Vector2(92, 118), Vector2(92, 202), Vector2(82, 216), Vector2(50, 174)], JAW, false)
	_shape([Vector2(62, 74), Vector2(92, 74), Vector2(92, 32), Vector2(78, 42), Vector2(62, 64)], JAW, false)
	_box(Rect2(50, 74, 540, 44), BEAM, true)
	_main_ticks(0.0, 72.0, 118.0, 99.0)
	_draw_object()

	# Sliding part.
	_shape([Vector2(92 + move, 118), Vector2(128 + move, 118), Vector2(128 + move, 174), Vector2(98 + move, 216), Vector2(92 + move, 202)], JAW, false)
	_shape([Vector2(92 + move, 74), Vector2(118 + move, 74), Vector2(104 + move, 42), Vector2(92 + move, 32)], JAW, false)
	_box(Rect2(148 + move, 53, 10, 15), FRAME, true)
	_box(Rect2(143 + move, 49, 20, 6), BEAM, true)
	_wheel(Vector2(182 + move, 130))
	_box(Rect2(86 + move, 68, 134, 58), FRAME, true)
	# The window shows the main scale right above the vernier lines.
	_box(Rect2(90 + move, 74, 122, 24), BEAM, true)
	_main_ticks(ceilf((move - 1.0) / CM * 10.0), floorf((move + 118.0) / CM * 10.0), 98.0, 85.0)
	var zero_x := ORIGIN + move + zero_error / 100.0 * CM
	for v in 11:
		var x := zero_x + v * 0.9 * CM / 10.0
		_line(Vector2(x, 99), Vector2(x, 111 if v % 5 == 0 else 107), VERNIER, 1.6 if v % 5 == 0 else 1.1)
		if v % 5 == 0:
			_text(str(v), Vector2(x, 124), 13, VERNIER)


func _draw_object() -> void:
	var w := object_size / 100.0 * CM
	if measuring_diameter:
		# Standing cylinder, gripped across its width.
		_box(Rect2(ORIGIN, 140, w, 62), STEEL, false)
		_ellipse(Vector2(ORIGIN + w * 0.5, 140), Vector2(w * 0.5, 7), Color("DDE3E8"))
	else:
		# Lying cylinder, gripped end to end.
		_box(Rect2(ORIGIN, 140, w, 44), STEEL, true)
		_ellipse(Vector2(ORIGIN + 6, 162), Vector2(6, 22), Color("DDE3E8"))


func _main_ticks(from_mm: float, to_mm: float, base_y: float, text_y: float) -> void:
	for mm in range(maxi(0, int(from_mm)), mini(72, int(to_mm)) + 1):
		var x := ORIGIN + mm / 10.0 * CM
		var h := 15.0 if mm % 10 == 0 else (10.0 if mm % 5 == 0 else 6.0)
		if base_y < 118.0:
			h *= 0.7
		_line(Vector2(x, base_y), Vector2(x, base_y - h), TICK, 1.5 if mm % 10 == 0 else 1.0)
		if mm % 10 == 0:
			_text(str(mm / 10), Vector2(x, text_y), 15 if base_y >= 118.0 else 11, TICK)


func _wheel(c: Vector2) -> void:
	_ellipse(c, Vector2(14, 7), Color("909DA8"))
	for i in 4:
		var x := c.x - 9 + i * 6
		_line(Vector2(x, c.y - 4), Vector2(x, c.y + 4), EDGE, 1.1)


func _at(p: Vector2) -> Vector2:
	return (p - VIEW.position) * _scale


func _line(a: Vector2, b: Vector2, color: Color, width: float) -> void:
	draw_line(_at(a), _at(b), color, maxf(width * _scale, 0.8), true)


func _text(text: String, center_baseline: Vector2, font_size: float, color: Color) -> void:
	var px := roundi(font_size * _scale)
	var w := BOLD.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	draw_string(BOLD, _at(center_baseline) - Vector2(w * 0.5, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)


func _box(r: Rect2, stops: Array, vertical: bool) -> void:
	# One quad per pair of stops, so the whole steel gradient shows.
	for i in stops.size() - 1:
		var a: float = stops[i][0]
		var b: float = stops[i + 1][0]
		var ca: Color = stops[i][1]
		var cb: Color = stops[i + 1][1]
		var part := Rect2(r.position.x, r.position.y + r.size.y * a, r.size.x, r.size.y * (b - a)) if vertical \
			else Rect2(r.position.x + r.size.x * a, r.position.y, r.size.x * (b - a), r.size.y)
		var pts := PackedVector2Array([_at(part.position), _at(Vector2(part.end.x, part.position.y)), _at(part.end), _at(Vector2(part.position.x, part.end.y))])
		draw_polygon(pts, PackedColorArray([ca, ca, cb, cb] if vertical else [ca, cb, cb, ca]))
	_outline([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])


func _shape(points: Array, stops: Array, vertical: bool) -> void:
	var lo := INF
	var hi := -INF
	for p in points:
		var v: float = p.y if vertical else p.x
		lo = minf(lo, v)
		hi = maxf(hi, v)
	var pts := PackedVector2Array()
	var colors := PackedColorArray()
	for p in points:
		pts.append(_at(p))
		var t: float = ((p.y if vertical else p.x) - lo) / maxf(hi - lo, 0.001)
		colors.append((stops[0][1] as Color).lerp(stops[-1][1], t))
	draw_polygon(pts, colors)
	_outline(points)


func _ellipse(c: Vector2, r: Vector2, fill: Color) -> void:
	var points := []
	for i in 28:
		points.append(c + Vector2(cos(i * TAU / 28.0) * r.x, sin(i * TAU / 28.0) * r.y))
	var pts := PackedVector2Array()
	for p in points:
		pts.append(_at(p))
	draw_colored_polygon(pts, fill)
	_outline(points)


func _outline(points: Array) -> void:
	var pts := PackedVector2Array()
	for p in points:
		pts.append(_at(p))
	pts.append(pts[0])
	draw_polyline(pts, EDGE, maxf(1.5 * _scale, 0.8), true)
