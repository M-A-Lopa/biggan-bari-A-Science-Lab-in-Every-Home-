extends Control
## Small hands-on drawings beside a mission question. They show the situation and let the
## student explore it, but never state the answer.

const UI := preload("res://scripts/utilities/dash_ui.gd")
const BOLD := preload("res://assets/fonts/HindSiliguri-Bold.ttf")
const INK := Color("4C5863")
const STEEL := Color("D5DDE3")
const STEEL_DARK := Color("AAB6C0")
const BLUE := Color("1F5C8C")
const WOOD := Color("C48A4E")
const HILITE := Color("E07A2F")

## Chapter 1: spans, vernier_count, vernier_read, dial, screw_read, field, field_area
## Chapter 2: km_steps, speed_up, school_path, school_return, bridge_race, mango, ball_up
var kind := ""
var count := 1
## Opening of the instrument in mm.
var gap := 0.0
var _last_x := 0.0
var _dragging := false


func setup(aid_kind: String) -> void:
	kind = aid_kind
	custom_minimum_size = Vector2(0, 96)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	count = 1 if kind in ["spans", "km_steps"] else 0
	gap = {"vernier_read": 29.0, "screw_read": 4.1, "dial": 0.0}.get(kind, 0.0)


func caption() -> String:
	var bn := func(v) -> String: return BanglaUtils.to_bangla_digits(v)
	match kind:
		"spans":
			return "%sটি স্প্যান: %d × 150 m = %d m  (ট্যাপ করে স্প্যান যোগ করো)" % [bn.call(count), count, count * 150]
		"vernier_count":
			return "ট্যাপ করে ভার্নিয়ারের ভাগ গোনো: %s" % bn.call(count)
		"vernier_read":
			return "তক্তা চোয়ালে আটকেছে! দাগগুলো মিলিয়ে দেখো।" if gap <= 24.7 else "চোয়াল বাঁ দিকে টেনে তক্তাটা আটকাও"
		"dial":
			return "ঘোরাও: %s ঘর ঘুরেছে (পুরো এক পাক = ১০০ ঘর)" % bn.call(roundi(gap * 100.0))
		"screw_read":
			return "পাত আটকেছে! দুটি স্কেলের পাঠ দেখো।" if gap <= 3.42 else "বাঁ দিকে টেনে স্ক্রু ঘুরিয়ে পাতটা আটকাও"
		"field":
			return "বাহু মাপা হলো 20 m; আসল মান 19.5 m থেকে 20.5 m-এর মধ্যে"
		"field_area":
			return ["মাপা মাঠ: বাহু 20 m", "সবচেয়ে বড় হলে: বাহু 20.5 m", "সবচেয়ে ছোট হলে: বাহু 19.5 m"][count % 3] + "  (ট্যাপ করো)"
		"km_steps":
			return "%d km = %d × 1000 m = %d m  (ট্যাপ করে পথ বাড়াও)" % [count, count, count * 1000]
		"speed_up":
			return "%s সেকেন্ড পর বেগ: %.1f km/h  (ট্যাপ করো)" % [bn.call(count), count * 3.5]
		"school_path":
			return ["আঁকাবাঁকা পথে হাঁটা: 1.2 km", "বাড়ি থেকে স্কুল, সোজা পূর্বে: 0.6 km"][count % 2] + "  (ট্যাপ করো)"
		"school_return":
			return ["সকাল: শাপলা বাড়িতে", "স্কুলে পৌঁছেছে", "বিকেল: আবার বাড়িতে। শুরু আর শেষ কোথায়?"][count % 3] + ("  (ট্যাপ করো)" if count < 2 else "")
		"bridge_race":
			return "ট্যাপ করে এক মিনিট করে এগোও" if count == 0 else "%s মিনিট পর: নতুন %.1f km, পুরোনো %.1f km" % [bn.call(count), _bridge_km(100.0), _bridge_km(20.0)]
		"mango":
			return "ট্যাপ করে আমটা ফেলো" if count == 0 else "সমান সময় পরপর আম: প্রতিবার আগের চেয়ে বেশি পথ"
		"ball_up":
			return ["ছাড়ার মুহূর্তে বেগ 14 m/s  (ট্যাপ করো)", "উপরে উঠছে, বেগ কমছে", "আরও উপরে, বেগ আরও কম", "প্রায় থেমে এসেছে", "সর্বোচ্চ বিন্দু: এক মুহূর্তের জন্য থামল"][count]
	return ""


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
		_last_x = event.position.x
		if event.pressed:
			match kind:
				"spans": count = count % 5 + 1
				"vernier_count": count = (count + 1) % 11
				"field_area": count += 1
				"km_steps": count = count % 5 + 1
				"speed_up": count = (count + 1) % 5
				"school_path": count = (count + 1) % 2
				"school_return": count = (count + 1) % 3
				"bridge_race": count = (count + 1) % 16
				"mango", "ball_up": count = (count + 1) % 5
		accept_event()
		queue_redraw()
	elif event is InputEventMouseMotion and _dragging:
		pull(event.position.x - _last_x)
		_last_x = event.position.x
		accept_event()


## Moves the jaw or turns the screw by a drag of dx pixels.
func pull(dx: float) -> void:
	match kind:
		"vernier_read": gap = clampf(snappedf(gap + dx / 13.0, 0.1), 24.7, 31.0)
		"dial": gap = clampf(snappedf(gap + dx / 250.0, 0.01), 0.0, 1.0)
		"screw_read": gap = clampf(snappedf(gap + dx / 160.0, 0.01), 3.42, 4.6)
	queue_redraw()


func _draw() -> void:
	draw_style_box(UI.box(Color("F4F8FA"), Color("C9D8E2"), 1, 12, 0, 0), Rect2(Vector2.ZERO, size))
	match kind:
		"spans": _draw_spans()
		"vernier_count": _draw_vernier(12.0, 0.0, size.x / 14.0)
		"vernier_read": _draw_vernier(gap, 22.0, 13.0)
		"dial", "screw_read": _draw_screw()
		"field", "field_area": _draw_field()
		"km_steps": _draw_km_steps()
		"speed_up": _draw_speed_up()
		"school_path", "school_return": _draw_school_path()
		"bridge_race": _draw_bridge_race()
		"mango", "ball_up": _draw_heights()
	_text(caption(), Vector2(size.x * 0.5, size.y - 8.0), 12, Color("594B3D"))


func _draw_spans() -> void:
	var w := (size.x - 36.0) / 5.0
	draw_rect(Rect2(8, 56, size.x - 16, 14), Color("BFE0EC"))
	for i in 6:
		var x := 18.0 + i * w
		if i <= count:
			draw_rect(Rect2(x - 4, 32, 8, 32), Color("B9A98F"))
		if i < count:
			draw_rect(Rect2(x, 22, w, 11), STEEL_DARK)
			draw_rect(Rect2(x, 22, w, 11), INK, false, 1.2)
			_text("150 m", Vector2(x + w * 0.5, 17), 11, BLUE)


## Zoomed scales: main scale above, vernier below with its zero at `zero` mm.
func _draw_vernier(zero: float, from_mm: float, px: float) -> void:
	if kind == "vernier_count":
		zero = 1.0
	var left := 10.0
	var at := func(mm: float) -> float: return left + (mm - from_mm) * px
	var last := from_mm + (size.x - 20.0) / px
	draw_rect(Rect2(6, 8, size.x - 12, 30), STEEL)
	if kind == "vernier_read":
		draw_rect(Rect2(6, 38, maxf(0, at.call(24.7) - 6), 34), WOOD)
		_text("তক্তা", Vector2((6 + at.call(24.7)) * 0.5, 60), 12, Color.WHITE)
	var vx: float = at.call(zero)
	draw_rect(Rect2(vx - 4, 38, px * 9.0 + 14, 34), Color("DCEEFF"))
	draw_rect(Rect2(vx - 4, 38, px * 9.0 + 14, 34), BLUE, false, 1.2)
	for mm in range(ceili(from_mm), floori(last) + 1):
		var x: float = at.call(mm)
		draw_line(Vector2(x, 38), Vector2(x, 24 if mm % 5 == 0 else 29), INK, 1.4, true)
		if mm % 5 == 0 and kind == "vernier_read":
			_text(str(mm), Vector2(x, 21), 11, INK)
	for v in 11:
		var x := vx + v * px * 0.9
		var counted := kind == "vernier_count" and v > 0 and v <= count
		draw_line(Vector2(x, 38), Vector2(x, 54 if v % 5 == 0 else 48), HILITE if counted else BLUE, 2.4 if counted else 1.4, true)
		if v % 5 == 0 or counted:
			_text(str(v), Vector2(x, 66), 11, HILITE if counted else BLUE)


func _draw_screw() -> void:
	var px := 26.0
	var axis := 38.0
	var zero := 96.0
	var edge := zero + gap * px
	if kind == "screw_read":
		draw_rect(Rect2(22, 14, 14, 48), Color("8F9AA3"))
		_text("পাত", Vector2(29, 11), 10, INK)
	draw_rect(Rect2(8, 24, 14, 28), STEEL_DARK)
	draw_rect(Rect2(36 if kind == "screw_read" else 22, 31, zero - 46, 14), STEEL_DARK)
	draw_rect(Rect2(zero - 10, 22, 190, 32), STEEL)
	draw_rect(Rect2(zero - 10, 22, 190, 32), INK, false, 1.0)
	draw_line(Vector2(zero, axis), Vector2(zero + 170, axis), INK, 1.2, true)
	for mm in 7:
		var x := zero + mm * px
		if x < edge + 0.5:
			draw_line(Vector2(x, axis), Vector2(x, axis - 9), INK, 1.4, true)
			_text(str(mm), Vector2(x, axis - 10), 10, INK)
	# Thimble: the circular scale turns as the screw moves.
	draw_rect(Rect2(edge, 10, size.x - edge - 12, 58), Color("C3D3DF"))
	draw_rect(Rect2(edge, 10, size.x - edge - 12, 58), INK, false, 1.2)
	var reading := roundi(fposmod(gap, 1.0) * 100.0)
	for d in range(-6, 7):
		var y := axis - d * 4.4
		var mark := posmod(reading + d, 100)
		draw_line(Vector2(edge, y), Vector2(edge + (14 if mark % 5 == 0 else 8), y), HILITE if d == 0 else BLUE, 1.8 if d == 0 else 1.0, true)
		if mark % 5 == 0 and absi(d) > 1 or d == 0:
			_text(str(mark), Vector2(edge + 26, y + 4), 11 if d == 0 else 9, HILITE if d == 0 else BLUE)


func _draw_field() -> void:
	var c := Vector2(size.x * 0.5, 38)
	var side := 54.0
	var shown: float = side + [0.0, 8.0, -8.0][count % 3] if kind == "field_area" else side
	if kind == "field":
		draw_rect(Rect2(c - Vector2.ONE * 31.0, Vector2.ONE * 62.0), Color("DDEBC4"))
	draw_rect(Rect2(c - Vector2.ONE * shown * 0.5, Vector2.ONE * shown), Color("A9CF74"))
	draw_rect(Rect2(c - Vector2.ONE * side * 0.5, Vector2.ONE * side), Color("8A5A2B"), false, 1.6)
	for i in 6:
		draw_circle(c + Vector2(-side * 0.5 + i * side / 5.0, side * 0.5), 2.2, Color("8A5A2B"), true, -1.0, true)
	_text("20 m" if kind == "field" else ["20 m", "20.5 m", "19.5 m"][count % 3], c + Vector2(62, 4), 13, BLUE)


func _draw_km_steps() -> void:
	var w := (size.x - 40.0) / 5.0
	draw_line(Vector2(20, 46), Vector2(size.x - 20, 46), STEEL_DARK, 3.0, true)
	draw_line(Vector2(20, 46), Vector2(20 + count * w, 46), BLUE, 4.0, true)
	for i in 6:
		var x := 20.0 + i * w
		draw_line(Vector2(x, 40), Vector2(x, 52), INK, 1.4, true)
		_text("%d km" % i, Vector2(x, 66), 11, BLUE if i <= count else INK)
	_draw_train(20.0 + count * w, 40.0, Color("F4F7F9"))


func _draw_train(front: float, floor_y: float, color: Color) -> void:
	draw_style_box(UI.box(color, INK, 1, 4, 0, 0), Rect2(front - 34, floor_y - 16, 34, 14))
	draw_rect(Rect2(front - 33, floor_y - 7, 32, 3), Color("3E9A34"))
	for i in 3:
		draw_rect(Rect2(front - 30 + i * 10, floor_y - 13, 7, 5), BLUE)


func _draw_speed_up() -> void:
	var w := (size.x - 60.0) / 5.0
	draw_line(Vector2(24, 60), Vector2(size.x - 24, 60), INK, 1.2, true)
	for i in 5:
		var x := 30.0 + i * w
		var tall := i * 9.0 + 2.0
		var on := i <= count
		draw_rect(Rect2(x + 6, 60 - tall, w - 18, tall), Color("8CC4EC") if on else STEEL)
		if on:
			_text("%.1f" % (i * 3.5), Vector2(x + w * 0.5 - 3, 56 - tall), 11, BLUE)
		_text("%d s" % i, Vector2(x + w * 0.5 - 3, 72), 10, INK)


func _draw_school_path() -> void:
	var home := Vector2(54, 44)
	var school := Vector2(size.x - 54, 44)
	draw_rect(Rect2(size.x * 0.5 - 9, 6, 18, 46), Color("BFE0EC"))
	_text("খাল", Vector2(size.x * 0.5, 18), 10, BLUE)
	var path := PackedVector2Array()
	for i in 41:
		var t := i / 40.0
		path.append(home.lerp(school, t) + Vector2(0, sin(t * PI) * 22.0 + sin(t * TAU * 2.0) * 7.0))
	var straight := kind == "school_path" and count % 2 == 1
	draw_polyline(path, WOOD if not straight else Color(WOOD, 0.35), 3.0, true)
	if straight:
		draw_line(home, school, HILITE, 2.6, true)
		draw_polyline(PackedVector2Array([school + Vector2(-18, -6), school + Vector2(-8, 0), school + Vector2(-18, 6)]), HILITE, 2.6, true)
	for spot in [[home, "বাড়ি", Color("D98B5F")], [school, "স্কুল", Color("7FB56A")]]:
		draw_rect(Rect2(spot[0] - Vector2(9, 9), Vector2(18, 16)), spot[2])
		draw_colored_polygon(PackedVector2Array([spot[0] + Vector2(-12, -9), spot[0] + Vector2(0, -19), spot[0] + Vector2(12, -9)]), INK)
		_text(spot[1], spot[0] + Vector2(0, 22), 11, INK)
	if kind == "school_return":
		var at := school if count % 3 == 1 else home
		draw_circle(at + Vector2(0, -27), 5.0, HILITE, true, -1.0, true)


func _bridge_km(speed: float) -> float:
	return minf(4.8, speed * count / 60.0)


func _draw_bridge_race() -> void:
	var left := 60.0
	var w := size.x - left - 22.0
	for lane in [[26.0, 100.0, "নতুন", Color("CFEBD2")], [60.0, 20.0, "পুরোনো", Color("F6E3C8")]]:
		var y: float = lane[0]
		draw_line(Vector2(left, y), Vector2(left + w, y), INK, 2.0, true)
		for i in 9:
			draw_line(Vector2(left + i * w / 8.0, y), Vector2(left + i * w / 8.0, y + 6), STEEL_DARK, 2.0, true)
		_text(lane[2], Vector2(30, y - 2), 11, INK)
		_text("%d km/h" % int(lane[1]), Vector2(30, y + 10), 9, BLUE)
		_draw_train(left + w * _bridge_km(lane[1]) / 4.8, y, lane[3])


func _draw_heights() -> void:
	var ground := 70.0
	var top := 12.0
	draw_line(Vector2(20, ground), Vector2(size.x - 20, ground), Color("7AAE47"), 3.0, true)
	var x0 := size.x * 0.5 - 70.0
	if kind == "mango":
		draw_line(Vector2(x0 - 34, top - 4), Vector2(x0 + 190, top - 4), WOOD, 4.0, true)
		draw_line(Vector2(x0 - 24, top), Vector2(x0 - 24, ground), INK, 1.0, true)
		_text("5 m", Vector2(x0 - 42, 48), 11, BLUE)
	for i in count + 1:
		var t := i / 4.0
		var part := t * t if kind == "mango" else 1.0 - (1.0 - t) * (1.0 - t)
		var y := lerpf(top + 4, ground - 6, part) if kind == "mango" else lerpf(ground - 6, top + 2, part)
		var at := Vector2(x0 + i * 38.0, y)
		var now := i == count
		draw_circle(at, 6.0, Color("F2B33D") if kind == "mango" else Color("C0392B"), true, -1.0, true)
		if not now:
			draw_circle(at, 6.0, Color(1, 1, 1, 0.55), true, -1.0, true)
		if kind == "ball_up" and i < 4:
			var tip := at + Vector2(13, -22.0 * (1.0 - t) - 4.0)
			draw_line(at + Vector2(13, 4), tip, BLUE, 2.0, true)
			draw_polyline(PackedVector2Array([tip + Vector2(-4, 5), tip, tip + Vector2(4, 5)]), BLUE, 2.0, true)


func _text(text: String, center: Vector2, font_size: int, color: Color) -> void:
	var w := BOLD.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(BOLD, center - Vector2(w * 0.5, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
