extends "res://scientist_journey/scripts/ui/panel_base.gd"
## Chapter finished: the shard, what was earned, and one question to think about.

signal chosen(id: String)
var lines: Array = []


func _ready() -> void:
	open("discovery.webp", 0.0)
	var card := UI.card(Color(1, 0.99, 0.95, 0.96))
	page.add_child(card)
	card.anchor_right = 1.0
	card.anchor_top = 1.0
	card.anchor_bottom = 1.0
	card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	card.offset_left = 18
	card.offset_right = -18
	card.offset_bottom = -28
	var v: VBoxContainer = card.get_child(0)
	v.add_child(bold("পর্যবেক্ষণ শার্ড পেয়েছ!", 23, UI.C_WARN))
	for l in lines:
		v.add_child(bold(l, 14, UI.C_GOOD))
	v.add_child(bold("অধ্যায় ২ খুলে গেছে!", 16, UI.C_INFO))
	v.add_child(UI.divider())
	v.add_child(bold("ভেবে দেখো: বাড়ির কোন গাছটা কীসে সাড়া দেয়, তা তুমি কীভাবে পরীক্ষা করবে?", 14, UI.C_MUTED))
	for b in [["leave", "অভিযানের পথে ফিরে যাও", "peach"], ["replay", "আবার খেলো", "blue"]]:
		var btn := button("Choice_" + str(b[0]), b[1], b[2])
		btn.pressed.connect(func():
			close()
			chosen.emit(b[0]))
		v.add_child(btn)
