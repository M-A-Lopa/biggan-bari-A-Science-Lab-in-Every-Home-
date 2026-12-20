extends Control

const INK := Color("3B2A1E")
const SKY := Color("CFE9F7")
const GRASS := Color("9BCB5B")
const GRASS_DARK := Color("7AAE47")
const WOOD := Color("9A6534")
const WOOD_LIGHT := Color("C48A4E")
const WOOD_DARK := Color("7A5230")
const PARCHMENT := Color("F7E7C4")
const ROOF := Color("4F8FD0")
const ROOF_DARK := Color("3B72AE")
const SKIN := Color("C98B5B")
const HAIR := Color("2B1A12")
const RED := Color("E2553A")
const GOLD := Color("FFC93C")
const GREEN := Color("5DBB46")
const TEAL := Color("2FA7A0")


func _ready() -> void:
	custom_minimum_size = Vector2(0, 215)
	clip_contents = true


func _draw_ink_rect(rect: Rect2, fill: Color, stroke_w: float = 2.2) -> void:
	draw_rect(rect, fill, true)
	draw_rect(rect, INK, false, stroke_w)


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 10.0 or h <= 10.0:
		return

	draw_rect(Rect2(0, 0, w, h * 0.68), SKY, true)
	draw_rect(Rect2(0, h * 0.68, w, h * 0.32), GRASS, true)
	draw_line(Vector2(0, h * 0.68), Vector2(w, h * 0.68), GRASS_DARK, 3.0)

	var cx := w * 0.5
	var stall_w := minf(w * 0.86, 310.0)
	var sx := cx - stall_w * 0.5
	var roof_y := 18.0
	var roof_h := 34.0
	var counter_y := h * 0.62

	_draw_ink_rect(Rect2(sx + 18, roof_y + roof_h, stall_w - 36, counter_y - (roof_y + roof_h)), Color("5B3C22"), 2.0)

	for px in [sx + 14.0, sx + stall_w - 24.0]:
		_draw_ink_rect(Rect2(px, roof_y + roof_h - 4, 10, h * 0.78 - (roof_y + roof_h)), WOOD_DARK, 2.2)

	var kaka_x := cx - 6.0
	var kaka_y := counter_y - 2.0

	_draw_ink_rect(Rect2(kaka_x - 22, kaka_y - 42, 44, 44), Color("FFFFFF"), 2.2)
	draw_arc(Vector2(kaka_x, kaka_y - 42), 11.0, 0.0, PI, 14, INK, 2.0)
	draw_line(Vector2(kaka_x - 16, kaka_y - 42), Vector2(kaka_x - 16, kaka_y - 30), Color("E5E5E5"), 3.0)
	draw_line(Vector2(kaka_x + 16, kaka_y - 42), Vector2(kaka_x + 16, kaka_y - 30), Color("E5E5E5"), 3.0)

	_draw_ink_rect(Rect2(kaka_x - 24, kaka_y, 48, 22), TEAL, 2.0)
	draw_line(Vector2(kaka_x - 22, kaka_y + 8), Vector2(kaka_x + 22, kaka_y + 8), Color("FFFFFF"), 2.0)
	draw_line(Vector2(kaka_x - 22, kaka_y + 15), Vector2(kaka_x + 22, kaka_y + 15), Color("1E706B"), 2.0)

	_draw_ink_rect(Rect2(kaka_x - 23, kaka_y - 43, 12, 30), RED, 2.0)
	draw_line(Vector2(kaka_x - 21, kaka_y - 35), Vector2(kaka_x - 13, kaka_y - 35), Color.WHITE, 2.2)
	draw_line(Vector2(kaka_x - 21, kaka_y - 26), Vector2(kaka_x - 13, kaka_y - 26), Color.WHITE, 2.2)
	draw_line(Vector2(kaka_x - 21, kaka_y - 18), Vector2(kaka_x - 13, kaka_y - 18), Color.WHITE, 2.2)

	draw_circle(Vector2(kaka_x, kaka_y - 59), 15.0, SKIN)
	draw_arc(Vector2(kaka_x, kaka_y - 59), 15.0, 0.0, TAU, 24, INK, 2.2)
	draw_arc(Vector2(kaka_x, kaka_y - 61), 15.0, PI, TAU, 18, HAIR, 7.0)
	draw_circle(Vector2(kaka_x - 5, kaka_y - 60), 2.0, INK)
	draw_circle(Vector2(kaka_x + 5, kaka_y - 60), 2.0, INK)
	draw_line(Vector2(kaka_x - 9, kaka_y - 65), Vector2(kaka_x - 2, kaka_y - 63), INK, 2.2)
	draw_line(Vector2(kaka_x + 2, kaka_y - 64), Vector2(kaka_x + 9, kaka_y - 66), INK, 2.2)
	draw_arc(Vector2(kaka_x, kaka_y - 55), 6.0, 0.15, PI - 0.15, 10, INK, 2.0)

	_draw_ink_rect(Rect2(sx + 10, counter_y, stall_w - 20, 14), WOOD_LIGHT, 2.2)
	_draw_ink_rect(Rect2(sx + 14, counter_y + 14, stall_w - 28, h * 0.2), WOOD, 2.2)

	_draw_ink_rect(Rect2(sx + 26, counter_y - 20, 26, 20), Color("B9C3CB"), 2.0)
	draw_arc(Vector2(sx + 52, counter_y - 11), 6.0, -PI * 0.5, PI * 0.5, 10, INK, 2.2)
	draw_line(Vector2(sx + 26, counter_y - 14), Vector2(sx + 18, counter_y - 19), INK, 3.0)
	for st in range(3):
		draw_arc(Vector2(sx + 37 + st * 4, counter_y - 27 - st * 4), 4.0, PI * 0.2, PI * 1.1, 8, Color.WHITE, 2.0)

	for c_idx in range(3):
		var cup_x := sx + stall_w - 72 + c_idx * 16
		_draw_ink_rect(Rect2(cup_x, counter_y - 11, 10, 11), PARCHMENT, 1.8)
		draw_line(Vector2(cup_x + 1, counter_y - 9), Vector2(cup_x + 9, counter_y - 9), Color("B06A2E"), 2.0)

	var roof_pts := PackedVector2Array([
		Vector2(sx - 6, roof_y + roof_h),
		Vector2(sx + 18, roof_y),
		Vector2(sx + stall_w - 18, roof_y),
		Vector2(sx + stall_w + 6, roof_y + roof_h),
	])
	draw_colored_polygon(roof_pts, ROOF)
	draw_polyline(roof_pts + PackedVector2Array([roof_pts[0]]), INK, 2.6)
	for rx in range(int(sx + 12), int(sx + stall_w - 10), 18):
		draw_line(Vector2(rx, roof_y + 4), Vector2(rx - 4, roof_y + roof_h - 2), ROOF_DARK, 2.0)

	var hang_y := roof_y + roof_h
	var packet_cols := [RED, GOLD, GREEN, Color("FF8FB1"), RED, GOLD]
	for p_i in range(6):
		var side_x := sx + 22 + p_i * 15 if p_i < 3 else sx + stall_w - 72 + (p_i - 3) * 15
		draw_line(Vector2(side_x + 6, hang_y), Vector2(side_x + 6, hang_y + 10), INK, 1.6)
		_draw_ink_rect(Rect2(side_x, hang_y + 10, 13, 17), packet_cols[p_i], 1.8)
		draw_line(Vector2(side_x + 3, hang_y + 18), Vector2(side_x + 10, hang_y + 18), Color.WHITE, 2.0)

	var sign_w := 132.0
	var sign_h := 28.0
	var sign_rect := Rect2(cx - sign_w * 0.5, roof_y + 4, sign_w, sign_h)
	_draw_ink_rect(sign_rect, PARCHMENT, 2.5)
	var font := BanglaUtils.get_bangla_font()
	if font != null:
		draw_string(
			font,
			Vector2(sign_rect.position.x + 6, sign_rect.position.y + 21),
			"বিজ্ঞানী টং",
			HORIZONTAL_ALIGNMENT_CENTER,
			sign_w - 12,
			16,
			INK
		)
