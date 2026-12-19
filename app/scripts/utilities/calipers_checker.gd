extends RefCounted
## Checks a student's slide-calipers work (Experiment 1) step by step, so a slip in one
## step is named there and is not counted again in the steps that follow from it.

## True sizes in hundredths of a cm. Never shown to the student.
const OBJECTS := {
	"A": {"name": "সিলিন্ডার A (ছোট)", "length": 424, "diameter": 216},
	"B": {"name": "সিলিন্ডার B (বড়)", "length": 512, "diameter": 284},
}
const FIELDS := ["LM", "LV", "LL", "DM", "DV", "DD", "R", "V"]
const NAMES := {"L": "দৈর্ঘ্য (L)", "D": "ব্যাস (d)"}
const QUIZ := {"q1": "sub", "q2": "0.01"}


## entries: field -> number, all FIELDS present. zero_error in hundredths of a cm.
## Returns field -> what to fix, with only the wrong fields in it.
static func check(entries: Dictionary, object_id: String, zero_error: int) -> Dictionary:
	var wrong := {}
	var obj: Dictionary = OBJECTS[object_id]
	_check_reading(entries, "LM", "LV", "LL", "L", int(obj["length"]), zero_error, wrong)
	_check_reading(entries, "DM", "DV", "DD", "D", int(obj["diameter"]), zero_error, wrong)
	var d: float = entries["DD"]
	var r: float = entries["R"]
	if absf(r - d / 2.0) > 0.0051:
		wrong["R"] = "ব্যাসার্ধ (r): তোমার ব্যাস d-কে 2 দিয়ে ভাগ করো।"
	var volume := PI * r * r * float(entries["LL"])
	if absf(float(entries["V"]) - volume) > maxf(0.05, volume * 0.005):
		wrong["V"] = "আয়তন (V): তোমার r ও L বসিয়ে π × r² × L আবার হিসাব করো।"
	return wrong


static func _check_reading(e: Dictionary, m_key: String, v_key: String, total_key: String, what: String, true_size: int, zero_error: int, wrong: Dictionary) -> void:
	var shown := true_size + zero_error
	var label: String = NAMES[what]
	if absf(float(e[m_key]) - floorf(shown / 10.0) / 10.0) > 0.001:
		wrong[m_key] = "%s, M: ভার্নিয়ারের 0 দাগ প্রধান স্কেলের কোন দাগ পার হয়েছে দেখো।" % label
	# Neighbouring lines look almost aligned, so one line off is accepted.
	if absf(float(e[v_key]) - shown % 10) > 1.001:
		wrong[v_key] = "%s, V: ভার্নিয়ারের কোন দাগটি প্রধান স্কেলের দাগের সাথে মিলেছে দেখো।" % label
	var total: float = e[total_key]
	if absf(total - true_size / 100.0) <= 0.0101:
		return
	if zero_error != 0 and absf(total - shown / 100.0) <= 0.0101:
		wrong[total_key] = "%s: শূন্য ত্রুটি সংশোধন করা হয়নি। প্রকৃত পাঠ = পরিমাপ − (ত্রুটি)।" % label
	else:
		wrong[total_key] = "%s: M + V × VC আবার হিসাব করো। চোয়াল বস্তুর সাথে লেগেছে তো?" % label
