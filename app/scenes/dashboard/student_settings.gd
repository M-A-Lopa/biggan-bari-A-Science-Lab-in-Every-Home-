extends "res://scripts/utilities/dash_page.gd"
## আমার সেটিংস: change password (Supabase) and choose the app's font.

const MIN_PASSWORD := 6  # same rule as sign-up

var _fields := {}  # "current" | "new" | "again" -> LineEdit
var _message: Label
var _save_btn: Button
var _forgot_btn: Button
var _font_list: VBoxContainer


func _ready() -> void:
	_build()


func _build() -> void:
	build_page("আমার সেটিংস", "পাসওয়ার্ড ও অ্যাপের লেখা")
	_build_account()
	_build_password()
	_build_fonts()


func _build_account() -> void:
	var profile: Dictionary = LocalDB.get_profile()
	var full_name := str(profile.get("full_name", "")).strip_edges()
	if full_name == "":
		full_name = "শিক্ষার্থী"
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.add_theme_stylebox_override("panel", UI.box(UI.C_CARD, UI.C_CARD_BORDER, 1, 18, 14, 10))
	band.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)
	row.add_child(UI.avatar(full_name.substr(0, 1)))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 0)
	row.add_child(info)
	info.add_child(bold(full_name, 18))
	info.add_child(UI.label(str(profile.get("login_email", "")), 12, UI.C_MUTED, false))


func _section(theme_name: String, icon: String, title: String, subtitle: String) -> VBoxContainer:
	var parts := UI.section_card(theme_name, icon, title, subtitle)
	content.add_child(parts[0])
	for p in (parts[0] as Control).find_children("*", "PanelContainer", true, false) + [parts[0]]:
		(p as Control).mouse_filter = Control.MOUSE_FILTER_PASS
	return parts[1]


# --- Password ---

func _build_password() -> void:
	var body := _section("sand", "🔒", "পাসওয়ার্ড বদলাও", "বর্তমান পাসওয়ার্ড দিয়ে নতুনটা ঠিক করো")
	_add_field(body, "current", "বর্তমান পাসওয়ার্ড")
	_add_field(body, "new", "নতুন পাসওয়ার্ড (কমপক্ষে ৬ অক্ষর)")
	_add_field(body, "again", "নতুন পাসওয়ার্ড আবার লেখো")

	var show_btn := CheckBox.new()
	show_btn.name = "ShowPassword"
	show_btn.text = "পাসওয়ার্ড দেখাও"
	show_btn.custom_minimum_size = Vector2(0, 40)
	show_btn.add_theme_font_size_override("font_size", 14)
	show_btn.toggled.connect(func(on: bool):
		for f in _fields.values():
			(f as LineEdit).secret = not on
	)
	body.add_child(show_btn)

	_message = UI.label("", 13, UI.C_BAD)
	_message.name = "PasswordMessage"
	_message.hide()
	body.add_child(_message)
	_save_btn = action_btn("পাসওয়ার্ড বদলাও", "mint")
	_save_btn.name = "SavePassword"
	_save_btn.pressed.connect(_on_save)
	body.add_child(_save_btn)
	_forgot_btn = UI.small_link("বর্তমান পাসওয়ার্ড ভুলে গেছ? ইমেইলে লিংক নাও")
	_forgot_btn.name = "ForgotPassword"
	_forgot_btn.custom_minimum_size = Vector2(0, 40)
	_forgot_btn.pressed.connect(_on_forgot)
	body.add_child(_forgot_btn)


func _add_field(body: VBoxContainer, id: String, caption: String) -> void:
	body.add_child(UI.label(caption, 13, UI.C_MUTED))
	var f := LineEdit.new()
	f.name = "Field_" + id
	f.secret = true
	f.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_PASSWORD
	f.custom_minimum_size = Vector2(0, 46)
	f.add_theme_font_size_override("font_size", 16)
	f.add_theme_stylebox_override("normal", UI.box(UI.C_CARD, UI.C_CARD_BORDER, 1, 12, 12, 6))
	f.add_theme_stylebox_override("focus", UI.box(UI.C_CARD, UI.C_BAND_DEEP, 2, 12, 12, 6))
	f.text_submitted.connect(func(_t): _on_save())
	body.add_child(f)
	_fields[id] = f


func _on_save() -> void:
	if _save_btn.disabled:
		return
	var current: String = _fields["current"].text
	var new_pw: String = _fields["new"].text
	if current == "":
		_fail("বর্তমান পাসওয়ার্ড লেখো।", "current")
		return
	if new_pw.length() < MIN_PASSWORD:
		_fail("নতুন পাসওয়ার্ড কমপক্ষে ৬ অক্ষরের হতে হবে।", "new")
		return
	if new_pw == current:
		_fail("নতুন পাসওয়ার্ড আগেরটার মতোই। অন্য একটা দাও।", "new")
		return
	if new_pw != _fields["again"].text:
		_fail("দুই ঘরের নতুন পাসওয়ার্ড মেলেনি।", "again")
		return

	_save_btn.disabled = true
	_save_btn.text = "বদলানো হচ্ছে…"
	_message.hide()
	var res: Dictionary = await SupabaseClient.change_password(current, new_pw)
	if not is_inside_tree():
		return
	_save_btn.disabled = false
	_save_btn.text = "পাসওয়ার্ড বদলাও"
	if not res["ok"]:
		_fail(str(res["message_bn"]), str(res["field"]))
		return
	for f in _fields.values():
		(f as LineEdit).clear()
	_say(str(res["message_bn"]), true)
	toast("পাসওয়ার্ড বদলে গেছে ✓")


func _fail(msg: String, field: String) -> void:
	_say(msg, false)
	if _fields.has(field):
		(_fields[field] as LineEdit).grab_focus()


func _say(msg: String, good: bool) -> void:
	_message.text = msg
	_message.add_theme_color_override("font_color", UI.C_GOOD if good else UI.C_BAD)
	_message.show()


func _on_forgot() -> void:
	var email := str(LocalDB.get_profile().get("login_email", ""))
	if email == "":
		_say("আগে লগইন করো।", false)
		return
	_forgot_btn.disabled = true
	var res: Dictionary = await SupabaseClient.send_password_reset(email)
	if not is_inside_tree():
		return
	_forgot_btn.disabled = false
	_say(str(res["message_bn"]), bool(res["ok"]))


# --- Font ---

func _build_fonts() -> void:
	var body := _section("teal", "অ", "লেখার ধরন", "বেছে নিলে পুরো অ্যাপের লেখা বদলে যাবে")
	_font_list = VBoxContainer.new()
	_font_list.add_theme_constant_override("separation", 8)
	body.add_child(_font_list)
	_render_fonts()


func _render_fonts() -> void:
	UI.clear(_font_list)
	var th: Dictionary = BBTheme.menu_theme("teal")
	for c in AppFont.CHOICES:
		var on: bool = c[0] == AppFont.current
		var b := Button.new()
		b.name = "Font_" + c[0]
		b.text = "%s%s  ·  %s" % ["✓ " if on else "", c[1], c[2]]
		b.custom_minimum_size = Vector2(0, 54)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		b.add_theme_font_override("font", AppFont.sample_font(c[0]))
		b.add_theme_font_size_override("font_size", 16)
		BBTheme.apply_dashboard_menu_item(b, "teal")
		if not on:
			for st in ["normal", "hover", "focus"]:
				b.add_theme_stylebox_override(st, BBTheme.style_box(UI.C_CARD, th["border"], 1, 2, 16, 14, 11))
		b.pressed.connect(_choose_font.bind(c[0]))
		_font_list.add_child(b)


func _choose_font(id: String) -> void:
	if id != AppFont.current:
		_swap_font.call_deferred(id)


## Labels on screen hold on to letters of the old font, so the page is taken down before the
## swap and built again after it. Other screens are built fresh when opened.
func _swap_font(id: String) -> void:
	var at := scroll.scroll_vertical
	if _toast_tween != null:
		_toast_tween.kill()
	for c in get_children():
		c.free()
	_fields.clear()
	AppFont.choose(id)
	_build()
	toast("লেখার ধরন বদলে গেছে ✓")
	for i in 2:  # the page needs its height back before it can scroll
		await get_tree().process_frame
		if not is_inside_tree():
			return
	scroll.scroll_vertical = at
