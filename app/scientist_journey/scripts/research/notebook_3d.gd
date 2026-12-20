extends "res://scientist_journey/scripts/ui/panel_base.gd"
## The Research Notebook: every discovery recorded so far.

var entries := {}
var found: Array = []


func _ready() -> void:
	open("paper_notebook.webp", 0.4)
	put(bold("জগদীশের গবেষণার খাতা", 22), Rect2(20, 46, 350, 36))
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	put(sc, Rect2(18, 92, 354, 660))
	sc.anchor_bottom = 1.0
	sc.offset_bottom = -92
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	sc.add_child(list)
	if found.is_empty():
		list.add_child(bold("এখনো কিছু লেখা হয়নি। লেন্স দিয়ে চারপাশ দেখো।", 15, UI.C_MUTED))
	for id in found:
		var e: Dictionary = entries[id]
		var card := UI.card(Color(1, 0.99, 0.95, 0.95))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.get_child(0).add_child(row)
		var pic := picture("props/%s.png" % e["icon"])
		pic.custom_minimum_size = Vector2(62, 62)
		row.add_child(pic)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(v)
		var t := bold(e["title_bn"], 16, UI.C_GOOD)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		v.add_child(t)
		v.add_child(UI.label(e["text_bn"], 14, UI.C_INK))
		list.add_child(card)
	var b := button("CloseButton", "খাতা বন্ধ করো", "peach")
	b.pressed.connect(close)
	put(b, Rect2(18, 770, 354, 52))
	b.anchor_top = 1.0
	b.anchor_bottom = 1.0
	b.offset_top = -78
	b.offset_bottom = -26
