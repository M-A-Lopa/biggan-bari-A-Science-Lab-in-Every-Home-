extends Control

const INK := Color("3B2A1E")
const SKY := Color("CFE9F7")
const GRASS := Color("9BCB5B")
const WATER := Color("3F98BF")
const WATER_LIGHT := Color("5DB9DC")
const WOOD := Color("9A6534")
const WOOD_LIGHT := Color("C48A4E")
const PARCHMENT := Color("F7E7C4")
const LCD_BG := Color("24361F")
const LCD_FG := Color("B8F28A")
const GOLD := Color("FFC93C")
const RED := Color("E2553A")
const ORANGE := Color("E07A3A")
const STEEL := Color("B9C3CB")
const CONCRETE := Color("D6D0C2")

var env_type: String = "bridge"
var scene_id: String = ""
var badge_text: String = ""
var lcd_text: String = ""
var characters: Array = []


func configure(p_env: String, p_scene_id: String, p_badge: String, p_lcd: String, p_chars: Array = []) -> void:
	env_type = p_env
	scene_id = p_scene_id
	badge_text = p_badge
	lcd_text = p_lcd
	characters = p_chars
	queue_redraw()


func _ready() -> void:
	custom_minimum_size = Vector2(0, 185)
	clip_contents = true


func _ink_rect(r: Rect2, fill: Color, sw: float = 2.0) -> void:
	draw_rect(r, fill, true)
	draw_rect(r, INK, false, sw)


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 10.0 or h <= 10.0:
		return

	draw_rect(Rect2(0, 0, w, h * 0.56), SKY, true)
	draw_rect(Rect2(0, h * 0.56, w, h * 0.44), GRASS, true)

	match env_type:
		"bridge":
			_draw_padma_bridge(w, h)
		"boatyard":
			_draw_boatyard_calipers(w, h)
		"shipyard":
			_draw_shipyard_screw_gauge(w, h)
		"school":
			_draw_school_field(w, h)
		"railway_station":
			_draw_metro_station(w, h)
		"metro_rail":
			_draw_metro_rail_car(w, h)
		"village_road":
			_draw_village_road(w, h)
		"railway_bridge":
			_draw_jamuna_railway_bridge(w, h)
		"school_field":
			_draw_school_field_mango(w, h)
		_:
			_draw_generic_bangladesh_scene(w, h)

	var font := BanglaUtils.get_bangla_font()
	if lcd_text != "":
		var lcd_rect := Rect2(w - 154, 10, 144, 30)
		_ink_rect(lcd_rect, LCD_BG, 2.2)
		if font != null:
			draw_string(font, Vector2(lcd_rect.position.x + 6, lcd_rect.position.y + 21), lcd_text, HORIZONTAL_ALIGNMENT_CENTER, lcd_rect.size.x - 12, 12, LCD_FG)

	if badge_text != "":
		var b_rect := Rect2(10, 10, 134, 28)
		_ink_rect(b_rect, PARCHMENT, 2.2)
		if font != null:
			draw_string(font, Vector2(b_rect.position.x + 6, b_rect.position.y + 19), badge_text, HORIZONTAL_ALIGNMENT_CENTER, b_rect.size.x - 12, 11, INK)

	if characters.size() > 0 and font != null:
		var ch_line := "চরিত্র: " + ", ".join(characters)
		var c_rect := Rect2(10, h - 32, w - 20, 24)
		_ink_rect(c_rect, PARCHMENT, 2.0)
		draw_string(font, Vector2(c_rect.position.x + 8, c_rect.position.y + 17), ch_line, HORIZONTAL_ALIGNMENT_LEFT, c_rect.size.x - 16, 11, INK)


func _draw_padma_bridge(w: float, h: float) -> void:
	draw_rect(Rect2(0, h * 0.54, w, h * 0.46), WATER, true)
	draw_rect(Rect2(0, h * 0.60, w, h * 0.24), WATER_LIGHT, true)
	draw_rect(Rect2(0, h * 0.54, 48, h * 0.46), GRASS, true)
	draw_rect(Rect2(w - 48, h * 0.54, 48, h * 0.46), GRASS, true)

	var deck_y := h * 0.47
	for px in [56.0, 116.0, 176.0, 236.0, 296.0]:
		if px < w - 35.0:
			_ink_rect(Rect2(px, deck_y + 12, 12, h * 0.36), CONCRETE, 2.0)

	_ink_rect(Rect2(16, deck_y, w - 32, 13), STEEL, 2.2)
	var span_count := 6
	var span_w := (w - 40.0) / float(span_count)
	for i in range(span_count):
		var x0 := 20.0 + i * span_w
		var x1 := x0 + span_w
		var xm := (x0 + x1) * 0.5
		draw_line(Vector2(x0, deck_y), Vector2(xm, deck_y - 26), ORANGE, 3.0)
		draw_line(Vector2(xm, deck_y - 26), Vector2(x1, deck_y), ORANGE, 3.0)
		draw_line(Vector2(x0, deck_y - 26), Vector2(x1, deck_y - 26), ORANGE, 3.0)
		draw_line(Vector2(x0, deck_y), Vector2(x0, deck_y - 26), INK, 1.8)
	draw_line(Vector2(20, deck_y - 26), Vector2(w - 20, deck_y - 26), INK, 2.0)


func _draw_boatyard_calipers(w: float, h: float) -> void:
	draw_rect(Rect2(0, h * 0.68, w, h * 0.32), WATER, true)
	draw_rect(Rect2(0, h * 0.50, w, h * 0.22), Color("E9C887"), true)

	var bx := 26.0
	var by := h * 0.48
	var hull := PackedVector2Array([
		Vector2(bx, by), Vector2(bx + 110, by), Vector2(bx + 92, by + 26), Vector2(bx + 16, by + 26)
	])
	draw_colored_polygon(hull, WOOD)
	draw_polyline(hull + PackedVector2Array([hull[0]]), INK, 2.2)
	_ink_rect(Rect2(bx + 24, by + 30, 68, 12), WOOD_LIGHT, 2.0)

	var cx := w * 0.45
	var cy := h * 0.34
	_ink_rect(Rect2(cx, cy, w * 0.48, 22), STEEL, 2.2)
	_ink_rect(Rect2(cx, cy, 12, 54), STEEL, 2.2)
	_ink_rect(Rect2(cx + 42, cy - 4, 58, 30), GOLD, 2.2)
	_ink_rect(Rect2(cx + 42, cy + 22, 12, 32), GOLD, 2.2)
	for t in range(0, 11):
		var tx := cx + 16 + t * 12
		if tx < w - 24:
			draw_line(Vector2(tx, cy), Vector2(tx, cy + (10 if t % 5 == 0 else 6)), INK, 1.5)
	for v in range(0, 6):
		var vx := cx + 46 + v * 9
		draw_line(Vector2(vx, cy + 20), Vector2(vx, cy + 26), INK, 1.5)


func _draw_shipyard_screw_gauge(w: float, h: float) -> void:
	draw_rect(Rect2(0, h * 0.72, w, h * 0.28), WATER, true)
	_ink_rect(Rect2(16, h * 0.36, 110, 58), Color("6F7E88"), 2.2)
	draw_line(Vector2(30, h * 0.36), Vector2(60, h * 0.16), RED, 4.0)
	draw_line(Vector2(60, h * 0.16), Vector2(105, h * 0.22), RED, 3.0)

	var gx := w * 0.44
	var gy := h * 0.38
	draw_arc(Vector2(gx + 26, gy + 16), 28.0, PI * 0.3, PI * 1.7, 20, STEEL, 10.0)
	_ink_rect(Rect2(gx + 22, gy + 4, 24, 14), RED, 2.0)
	_ink_rect(Rect2(gx + 46, gy + 2, 54, 18), PARCHMENT, 2.2)
	_ink_rect(Rect2(gx + 100, gy - 4, 48, 30), GOLD, 2.2)
	for i in range(6):
		draw_line(Vector2(gx + 52 + i * 7, gy + 11), Vector2(gx + 52 + i * 7, gy + 19), INK, 1.4)
	for j in range(5):
		draw_line(Vector2(gx + 104, gy + 2 + j * 6), Vector2(gx + 118, gy + 2 + j * 6), INK, 1.4)


func _draw_school_field(w: float, h: float) -> void:
	_ink_rect(Rect2(24, h * 0.30, 86, 44), PARCHMENT, 2.2)
	var roof := PackedVector2Array([Vector2(18, h * 0.30), Vector2(67, h * 0.16), Vector2(116, h * 0.30)])
	draw_colored_polygon(roof, RED)
	draw_polyline(roof + PackedVector2Array([roof[0]]), INK, 2.2)

	var field := Rect2(w * 0.28, h * 0.56, w * 0.46, h * 0.26)
	_ink_rect(field, Color("77B843"), 2.4)
	draw_line(field.position, Vector2(field.end.x, field.position.y), GOLD, 3.0)
	for k in range(5):
		var kx := field.position.x + k * (field.size.x / 4.0)
		draw_circle(Vector2(kx, field.position.y), 4.0, RED)

	draw_circle(Vector2(w * 0.86, h * 0.68), 26.0, WATER)
	draw_arc(Vector2(w * 0.86, h * 0.68), 26.0, 0, TAU, 20, INK, 2.0)


func _draw_generic_bangladesh_scene(w: float, h: float) -> void:
	_ink_rect(Rect2(28, h * 0.36, 94, 48), PARCHMENT, 2.2)
	_ink_rect(Rect2(146, h * 0.42, w - 174, 38), STEEL, 2.2)
	draw_rect(Rect2(0, h * 0.72, w, h * 0.28), WATER_LIGHT, true)


func _draw_metro_station(w: float, h: float) -> void:
	draw_rect(Rect2(0, h * 0.60, w, h * 0.40), CONCRETE, true)
	_ink_rect(Rect2(0, h * 0.58, w, 8), WOOD, 2.0)
	var canopy_y := h * 0.18
	_ink_rect(Rect2(10, canopy_y, w - 20, 16), STEEL, 2.2)
	for cx in [40.0, w * 0.5 - 6.0, w - 48.0]:
		_ink_rect(Rect2(cx, canopy_y + 16, 10, h * 0.42), STEEL, 2.0)
	_ink_rect(Rect2(w * 0.5 - 70, canopy_y + 24, 140, 48), PARCHMENT, 2.4)
	draw_line(Vector2(w * 0.5 - 60, canopy_y + 44), Vector2(w * 0.5 + 60, canopy_y + 44), Color("2E5FA8"), 3.0)
	for i in range(5):
		draw_circle(Vector2(w * 0.5 - 60 + i * 30, canopy_y + 44), 3.0, RED)
	var font := BanglaUtils.get_bangla_font()
	if font != null:
		draw_string(font, Vector2(w * 0.5 - 56, canopy_y + 34), "এমআরটি লাইন-৬", HORIZONTAL_ALIGNMENT_LEFT, 120, 10, INK)
	_ink_rect(Rect2(14, h * 0.60 - 4, w - 28, 4), GOLD, 1.8)
	draw_rect(Rect2(0, h * 0.78, w, 10), Color("5F9A36"), true)


func _draw_metro_rail_car(w: float, h: float) -> void:
	draw_rect(Rect2(0, 0, w, h), Color("DCE8F2"), true)
	_ink_rect(Rect2(0, h * 0.86, w, h * 0.14), Color("6F7E88"), 2.2)
	for s in range(12):
		var sx := s * (w / 12.0)
		draw_line(Vector2(sx, h * 0.92), Vector2(sx + 20, h * 0.92), INK, 1.4)
	var win_y := h * 0.30
	_ink_rect(Rect2(14, win_y, 110, 70), Color("CFE9F7"), 2.4)
	_ink_rect(Rect2(140, win_y, 110, 70), Color("CFE9F7"), 2.4)
	_ink_rect(Rect2(w - 124, win_y, 110, 70), Color("CFE9F7"), 2.4)
	for wx in [14.0, 140.0, w - 124.0]:
		draw_rect(Rect2(wx + 8, win_y + 42, 20, 28), CONCRETE, true)
		draw_rect(Rect2(wx + 40, win_y + 30, 16, 40), PARCHMENT, true)
		draw_rect(Rect2(wx + 70, win_y + 36, 26, 34), Color("C48A4E"), true)
	_ink_rect(Rect2(w * 0.5 - 70, 8, 140, 24), LCD_BG, 2.0)
	var font := BanglaUtils.get_bangla_font()
	if font != null:
		draw_string(font, Vector2(w * 0.5 - 62, 25), "পরবর্তী: মতিঝিল", HORIZONTAL_ALIGNMENT_LEFT, 128, 11, LCD_FG)


func _draw_village_road(w: float, h: float) -> void:
	draw_rect(Rect2(0, h * 0.56, w, h * 0.44), Color("77B843"), true)
	draw_rect(Rect2(0, h * 0.72, w, 14), Color("8A5A30"), true)
	_ink_rect(Rect2(0, h * 0.72, w, 14), Color("8A5A30"), 1.8)
	var pts := PackedVector2Array([
		Vector2(8, h * 0.90), Vector2(w * 0.25, h * 0.80),
		Vector2(w * 0.40, h * 0.86), Vector2(w * 0.60, h * 0.76),
		Vector2(w * 0.78, h * 0.82), Vector2(w - 8, h * 0.72),
	])
	draw_polyline(pts, Color("C48A4E"), 10.0)
	draw_polyline(pts, INK, 2.0)
	draw_rect(Rect2(0, h * 0.60, w, 10), WATER, true)
	for kx in [w * 0.30, w * 0.70]:
		_ink_rect(Rect2(kx - 6, h * 0.58, 12, 14), WATER_LIGHT, 1.6)
	_ink_rect(Rect2(w - 90, h * 0.42, 70, 34), PARCHMENT, 2.2)
	var roof := PackedVector2Array([
		Vector2(w - 92, h * 0.42), Vector2(w - 55, h * 0.34), Vector2(w - 18, h * 0.42)
	])
	draw_colored_polygon(roof, Color("6F7E88"))
	draw_polyline(roof + PackedVector2Array([roof[0]]), INK, 2.0)
	var font := BanglaUtils.get_bangla_font()
	if font != null:
		draw_string(font, Vector2(w - 86, h * 0.56), "স্কুল", HORIZONTAL_ALIGNMENT_LEFT, 64, 11, INK)
	draw_line(pts[0], pts[2], Color("E2553A"), 2.0)
	for i in range(1, pts.size()):
		var mid := (pts[i - 1] + pts[i]) * 0.5
		draw_line(mid, mid + Vector2(6, -6), INK, 1.6)
		draw_line(mid + Vector2(6, -6), mid + Vector2(2, -10), INK, 1.6)
		draw_line(mid + Vector2(6, -6), mid + Vector2(10, -2), INK, 1.6)


func _draw_jamuna_railway_bridge(w: float, h: float) -> void:
	draw_rect(Rect2(0, h * 0.52, w, h * 0.48), WATER, true)
	draw_rect(Rect2(0, h * 0.60, w, h * 0.18), WATER_LIGHT, true)
	draw_rect(Rect2(0, h * 0.52, 36, h * 0.48), GRASS, true)
	draw_rect(Rect2(w - 36, h * 0.52, 36, h * 0.48), GRASS, true)
	var deck_y_new := h * 0.42
	_ink_rect(Rect2(12, deck_y_new, w - 24, 10), STEEL, 2.2)
	var segs := 7
	var seg_w := (w - 28.0) / float(segs)
	for i in range(segs):
		var x0 := 14.0 + i * seg_w
		var x1 := x0 + seg_w
		var xm := (x0 + x1) * 0.5
		draw_line(Vector2(x0, deck_y_new), Vector2(xm, deck_y_new - 22), STEEL, 2.4)
		draw_line(Vector2(xm, deck_y_new - 22), Vector2(x1, deck_y_new), STEEL, 2.4)
		draw_line(Vector2(x0, deck_y_new - 22), Vector2(x1, deck_y_new - 22), STEEL, 2.4)
		draw_line(Vector2(x0, deck_y_new), Vector2(x0, deck_y_new - 22), INK, 1.4)
	draw_line(Vector2(14, deck_y_new - 22), Vector2(w - 14, deck_y_new - 22), INK, 1.8)
	for px in [52.0, 118.0, 184.0, 250.0, 316.0]:
		if px < w - 40.0:
			_ink_rect(Rect2(px, deck_y_new + 10, 10, h * 0.20), CONCRETE, 1.8)
	var deck_y_old := h * 0.70
	_ink_rect(Rect2(10, deck_y_old, w - 20, 7), Color("6F7E88"), 1.8)
	for px in [40.0, 110.0, 180.0, 250.0, 320.0]:
		if px < w - 24.0:
			_ink_rect(Rect2(px, deck_y_old + 7, 6, h * 0.08), Color("6F7E88"), 1.4)
	_ink_rect(Rect2(28, deck_y_new - 10, 46, 10), GOLD, 1.8)
	draw_rect(Rect2(32, deck_y_new - 8, 4, 6), Color("24361F"), true)
	draw_rect(Rect2(40, deck_y_new - 8, 4, 6), Color("24361F"), true)


func _draw_school_field_mango(w: float, h: float) -> void:
	draw_rect(Rect2(0, h * 0.54, w, h * 0.46), Color("77B843"), true)
	_ink_rect(Rect2(18, h * 0.32, 90, 46), PARCHMENT, 2.2)
	var roof := PackedVector2Array([
		Vector2(14, h * 0.32), Vector2(63, h * 0.18), Vector2(112, h * 0.32)
	])
	draw_colored_polygon(roof, RED)
	draw_polyline(roof + PackedVector2Array([roof[0]]), INK, 2.2)
	_ink_rect(Rect2(34, h * 0.48, 24, 30), WOOD, 2.0)
	_ink_rect(Rect2(68, h * 0.48, 24, 30), WOOD, 2.0)
	var tree_x := w * 0.72
	var trunk_y := h * 0.46
	_ink_rect(Rect2(tree_x, trunk_y, 14, 40), Color("7A5230"), 2.0)
	draw_circle(Vector2(tree_x + 7, trunk_y - 10), 34.0, Color("5F9A36"))
	draw_arc(Vector2(tree_x + 7, trunk_y - 10), 34.0, 0, TAU, 20, INK, 2.0)
	for mango_pos in [Vector2(tree_x - 6, trunk_y + 2), Vector2(tree_x + 18, trunk_y + 6), Vector2(tree_x + 4, trunk_y + 22)]:
		draw_circle(mango_pos, 5.0, GOLD)
		draw_arc(mango_pos, 5.0, 0, TAU, 12, INK, 1.4)
	var arc_x := w * 0.42
	var arc_top := h * 0.30
	var arc_base := h * 0.78
	for i in range(0, 12):
		var t := i / 11.0
		var y := arc_base - (arc_base - arc_top) * sin(PI * t)
		var x := arc_x + t * 60.0
		draw_circle(Vector2(x, y), 2.4, GOLD)
	draw_circle(Vector2(arc_x, arc_base), 6.0, GOLD)
	draw_arc(Vector2(arc_x, arc_base), 6.0, 0, TAU, 12, INK, 1.4)
