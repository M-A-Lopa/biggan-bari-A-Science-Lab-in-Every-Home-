extends RefCounted

const OPTION_LETTERS := ["ক", "খ", "গ", "ঘ"]

const UNIT_SI := {
	"m": [1.0, "m"],
	"km": [1000.0, "m"],
	"cm": [0.01, "m"],
	"mm": [0.001, "m"],
	"kg": [1.0, "kg"],
	"g": [0.001, "kg"],
	"gm": [0.001, "kg"],
	"s": [1.0, "s"],
	"sec": [1.0, "s"],
	"min": [60.0, "s"],
	"minute": [60.0, "s"],
	"h": [3600.0, "s"],
	"hr": [3600.0, "s"],
	"m/s": [1.0, "m/s"],
	"ms-1": [1.0, "m/s"],
	"ms⁻¹": [1.0, "m/s"],
	"m/s²": [1.0, "m/s²"],
	"m/s2": [1.0, "m/s²"],
	"ms⁻²": [1.0, "m/s²"],
	"km/h": [1000.0 / 3600.0, "m/s"],
	"kmh-1": [1000.0 / 3600.0, "m/s"],
	"kmh⁻¹": [1000.0 / 3600.0, "m/s"],
	"j": [1.0, "J"],
	"kj": [1000.0, "J"],
	"mj": [1000000.0, "J"],
	"w": [1.0, "W"],
	"kw": [1000.0, "W"],
	"mw": [1000000.0, "W"],
	"n": [1.0, "N"],
	"kgm/s": [1.0, "kg m/s"],
	"kg·m/s": [1.0, "kg m/s"],
	"m²": [1.0, "m²"],
	"m2": [1.0, "m²"],
	"cm²": [1e-4, "m²"],
	"cm2": [1e-4, "m²"],
	"m³": [1.0, "m³"],
	"m3": [1.0, "m³"],
	"cm³": [1e-6, "m³"],
	"cm3": [1e-6, "m³"],
	"%": [1.0, "%"],
	"গুণ": [1.0, "গুণ"],
	"টাকা": [1.0, "টাকা"],
}

const UNIT_ALIASES := {
	"মিটার": "m",
	"কিমি": "km",
	"কিলোমিটার": "km",
	"সেমি": "cm",
	"সেন্টিমিটার": "cm",
	"মিমি": "mm",
	"মিলিমিটার": "mm",
	"কেজি": "kg",
	"কিলোগ্রাম": "kg",
	"গ্রাম": "g",
	"সেকেন্ড": "s",
	"মিনিট": "min",
	"ঘণ্টা": "h",
	"ঘন্টা": "h",
	"নিউটন": "N",
	"জুল": "J",
	"কিলোজুল": "kJ",
	"মেগাজুল": "MJ",
	"ওয়াট": "W",
	"কিলোওয়াট": "kW",
	"মেগাওয়াট": "MW",
	"শতাংশ": "%",
	"পার্সেন্ট": "%",
	"ভাগ": "",
}

const SUPERSCRIPT_MAP := {
	"⁰": "0", "¹": "1", "²": "2", "³": "3", "⁴": "4",
	"⁵": "5", "⁶": "6", "⁷": "7", "⁸": "8", "⁹": "9",
	"⁻": "-", "⁺": "+",
}


static func _bangla() -> Node:
	var ml := Engine.get_main_loop()
	if ml is SceneTree and ml.root != null:
		return ml.root.get_node_or_null("BanglaUtils")
	return null


static func normalize_text(raw: String) -> String:
	var bu := _bangla()
	var s: String = str(bu.to_latin_digits(raw) if bu != null else raw).strip_edges().to_lower()
	s = s.replace(" ", "").replace(",", "")
	return s


static func normalize_unit(raw_unit: String) -> String:
	var u := raw_unit.strip_edges()
	if u == "":
		return ""
	if UNIT_ALIASES.has(u):
		u = UNIT_ALIASES[u]
	var key := u.to_lower().replace(" ", "")
	if UNIT_SI.has(key):
		return key
	if UNIT_ALIASES.has(key):
		return UNIT_ALIASES[key].to_lower()
	return key


static func to_si(value: float, unit_str: String) -> Dictionary:
	var norm_u := normalize_unit(unit_str)
	if norm_u == "":
		return {"ok": true, "value": value, "si_unit": ""}
	if UNIT_SI.has(norm_u):
		var entry: Array = UNIT_SI[norm_u]
		return {"ok": true, "value": value * float(entry[0]), "si_unit": str(entry[1])}
	return {"ok": true, "value": value, "si_unit": norm_u}


static func parse_number_and_unit_ext(raw_input: String) -> Dictionary:
	var bu := _bangla()
	var s: String = str(bu.to_latin_digits(raw_input) if bu != null else raw_input).strip_edges().replace(",", "")
	if s == "":
		return {"ok": false, "value": 0.0, "unit": ""}

	for k in SUPERSCRIPT_MAP:
		s = s.replace(k, SUPERSCRIPT_MAP[k])

	var sci_re := RegEx.new()
	sci_re.compile("^([+-]?(?:\\d+\\.?\\d*|\\.\\d+))\\s*[×x*]\\s*10\\^?([+-]?\\d+)\\s*(.*)$")
	var sm := sci_re.search(s)
	if sm != null:
		var mant := float(sm.get_string(1))
		var expo := int(sm.get_string(2))
		var unit_part := sm.get_string(3).strip_edges()
		return {"ok": true, "value": mant * pow(10.0, expo), "unit": unit_part}

	if bu != null:
		return bu.parse_student_number_and_unit(raw_input)
	return {"ok": false, "value": 0.0, "unit": ""}


static func check_challenge_answer(
	challenge: Dictionary,
	verification: Dictionary,
	raw_input: String,
	selected_option_idx: int = -1,
	override_unit: String = ""
) -> Dictionary:
	var ctype := str(challenge.get("challenge_type", "numerical"))
	var atype := str(verification.get("answer_type", ctype))
	var ch_id := str(challenge.get("challenge_id", ""))
	var mis_ids: Array = challenge.get("misconception_ids", [])
	var default_mis := str(mis_ids[0]) if mis_ids.size() > 0 else ""

	if atype == "mcq" or ctype in ["mcq", "decision", "prediction"]:
		return _check_mcq(challenge, verification, raw_input, selected_option_idx, default_mis)

	if atype == "text_exact" or ctype == "conceptual":
		var options: Array = challenge.get("options_bn", [])
		if options.size() > 0:
			return _check_mcq(challenge, verification, raw_input, selected_option_idx, default_mis)
		return _check_text_exact(verification, raw_input, default_mis)

	return _check_numerical(challenge, verification, raw_input, override_unit, default_mis, ch_id)


static func _check_mcq(
	challenge: Dictionary,
	verification: Dictionary,
	raw_input: String,
	selected_idx: int,
	default_mis: String
) -> Dictionary:
	var chosen_letter := ""
	var options: Array = challenge.get("options_bn", [])
	if selected_idx >= 0 and selected_idx < OPTION_LETTERS.size():
		chosen_letter = OPTION_LETTERS[selected_idx]
	else:
		var trimmed := raw_input.strip_edges()
		if trimmed in OPTION_LETTERS:
			chosen_letter = trimmed
		else:
			for i in range(options.size()):
				if normalize_text(str(options[i])) == normalize_text(trimmed):
					chosen_letter = OPTION_LETTERS[i]
					break

	var correct_letter := str(verification.get("correct_option", ""))
	var correct_idx := OPTION_LETTERS.find(correct_letter)
	var accepted_display := correct_letter
	if correct_idx >= 0 and correct_idx < options.size():
		accepted_display = "%s) %s" % [correct_letter, str(options[correct_idx])]

	var submitted_display := chosen_letter
	if selected_idx >= 0 and selected_idx < options.size():
		submitted_display = "%s) %s" % [chosen_letter, str(options[selected_idx])]

	if chosen_letter != "" and chosen_letter == correct_letter:
		return {
			"is_correct": true,
			"submitted_answer": submitted_display,
			"normalized_value": chosen_letter,
			"submitted_unit": "",
			"accepted_answer": accepted_display,
			"error_category": "",
			"misconception_id": "",
			"feedback_bn": str(verification.get("feedback_correct_bn", "সঠিক হয়েছে!")),
		}

	var cw_match := _find_common_wrong(verification, chosen_letter, false, 0.0)
	var err_cat := str(cw_match.get("error_category", "conceptual_misunderstanding"))
	var mis_id := str(cw_match.get("misconception_id", ""))
	if mis_id == "":
		mis_id = default_mis
	var why_bn := str(cw_match.get("why_bn", ""))
	if why_bn == "":
		why_bn = "উত্তরটি সঠিক নয়। ধাপে ধাপে ইঙ্গিত দেখে আবার চেষ্টা করো।"

	return {
		"is_correct": false,
		"submitted_answer": submitted_display if submitted_display != "" else raw_input,
		"normalized_value": chosen_letter,
		"submitted_unit": "",
		"accepted_answer": accepted_display,
		"error_category": err_cat,
		"misconception_id": mis_id,
		"common_wrong": str(cw_match.get("value", "")),
		"feedback_bn": why_bn,
	}


static func _check_text_exact(verification: Dictionary, raw_input: String, default_mis: String) -> Dictionary:
	var norm_in := normalize_text(raw_input)
	var expected_bn := str(verification.get("expected_text_bn", ""))
	var accepted: Array = [expected_bn]
	accepted.append_array(verification.get("accepted_alternatives", []))

	for alt in accepted:
		if norm_in != "" and norm_in == normalize_text(str(alt)):
			return {
				"is_correct": true,
				"submitted_answer": raw_input.strip_edges(),
				"normalized_value": norm_in,
				"submitted_unit": "",
				"accepted_answer": expected_bn,
				"error_category": "",
				"misconception_id": "",
				"feedback_bn": str(verification.get("feedback_correct_bn", "সঠিক হয়েছে!")),
			}

	return {
		"is_correct": false,
		"submitted_answer": raw_input.strip_edges(),
		"normalized_value": norm_in,
		"submitted_unit": "",
		"accepted_answer": expected_bn,
		"error_category": "conceptual_misunderstanding",
		"misconception_id": default_mis,
		"feedback_bn": "উত্তরটি মেলেনি। ইঙ্গিতগুলো দেখে আবার চেষ্টা করো।",
	}


static func _check_numerical(
	_challenge: Dictionary,
	verification: Dictionary,
	raw_input: String,
	override_unit: String,
	default_mis: String,
	_ch_id: String
) -> Dictionary:
	var exp_val: float = float(verification.get("expected_value", 0.0))
	var exp_unit := str(verification.get("expected_unit", ""))
	var si_expected: float = float(verification.get("answer_value_si", exp_val))
	var si_unit := str(verification.get("si_unit", normalize_unit(exp_unit)))
	var bu := _bangla()
	var fmt_val: String = str(bu.format_bangla_number(exp_val) if bu != null else str(exp_val))
	var accepted_display: String = (fmt_val + " " + exp_unit).strip_edges()

	var norm_raw := normalize_text(raw_input)
	for alt in verification.get("accepted_alternatives", []):
		if norm_raw != "" and norm_raw == normalize_text(str(alt)):
			return {
				"is_correct": true,
				"submitted_answer": raw_input.strip_edges(),
				"normalized_value": str(exp_val),
				"submitted_unit": exp_unit,
				"accepted_answer": accepted_display,
				"error_category": "",
				"misconception_id": "",
				"feedback_bn": str(verification.get("feedback_correct_bn", "সঠিক হয়েছে!")),
			}

	var parsed := parse_number_and_unit_ext(raw_input)
	if not parsed["ok"]:
		return {
			"is_correct": false,
			"submitted_answer": raw_input.strip_edges(),
			"normalized_value": "",
			"submitted_unit": "",
			"accepted_answer": accepted_display,
			"error_category": "incorrect_question_interpretation",
			"misconception_id": default_mis,
			"feedback_bn": "সংখ্যাটি ঠিকভাবে বোঝা যায়নি। সংখ্যা ও একক লিখে আবার চেষ্টা করো।",
		}

	var val: float = float(parsed["value"])
	var raw_unit := str(parsed["unit"]).strip_edges()
	var effective_unit := raw_unit if raw_unit != "" else override_unit.strip_edges()
	if effective_unit == "":
		effective_unit = exp_unit

	var exp_si_norm := normalize_unit(si_unit)
	var stu_si := to_si(val, effective_unit)
	var stu_si_unit := str(stu_si["si_unit"])
	var stu_si_val := float(stu_si["value"])

	var unit_compatible := (
		exp_si_norm == ""
		or stu_si_unit == ""
		or stu_si_unit == exp_si_norm
	)

	var tol_raw: Variant = verification.get("tolerance", null)
	var tol_type := str(verification.get("tolerance_type", "absolute"))
	var tol: float = 0.02 if tol_raw == null else float(tol_raw)
	if tol_raw == null:
		tol_type = "relative"

	var matched := false
	if unit_compatible:
		var target_val := si_expected if (exp_si_norm != "" and stu_si_unit == exp_si_norm) else exp_val
		var actual_val := stu_si_val if (exp_si_norm != "" and stu_si_unit == exp_si_norm) else val
		var scale_factor := absf(target_val / exp_val) if absf(exp_val) > 1e-12 else 1.0
		var allowed := 0.0
		if tol <= 0.0:
			allowed = maxf(1e-9, absf(target_val) * 1e-5)
		elif tol_type == "relative":
			allowed = absf(target_val) * tol + 1e-9
		else:
			allowed = tol * scale_factor + 1e-9

		if absf(actual_val - target_val) <= allowed:
			matched = true

	if matched:
		return {
			"is_correct": true,
			"submitted_answer": (raw_input.strip_edges() + (" " + effective_unit if raw_unit == "" and effective_unit != "" else "")).strip_edges(),
			"normalized_value": str(stu_si_val),
			"submitted_unit": effective_unit,
			"accepted_answer": accepted_display,
			"error_category": "",
			"misconception_id": "",
			"feedback_bn": str(verification.get("feedback_correct_bn", "সঠিক হয়েছে!")),
		}

	var cw_match := _find_common_wrong(verification, str(val), true, val)
	var err_cat := str(cw_match.get("error_category", ""))
	var mis_id := str(cw_match.get("misconception_id", ""))
	if mis_id == "":
		mis_id = default_mis
	var why_bn := str(cw_match.get("why_bn", ""))

	if err_cat == "":
		if not unit_compatible:
			err_cat = "incorrect_unit_conversion"
		elif _is_power_of_ten_off(val, exp_val) or _is_power_of_ten_off(stu_si_val, si_expected):
			err_cat = "incorrect_unit_conversion"
		else:
			err_cat = "calculation_error"

	if why_bn == "":
		if not unit_compatible:
			why_bn = "এককটি (%s) এই রাশির সাথে মিলছে না। সঠিক একক (%s) ব্যবহার করো।" % [effective_unit, exp_unit]
		elif err_cat == "incorrect_unit_conversion":
			why_bn = "একক রূপান্তরে (১০, ১০০ বা ১০০০-এর গুণিতক) ভুল হয়েছে বলে মনে হচ্ছে।"
		else:
			why_bn = "মানটি সঠিক হয়নি। সূত্র ও হিসাব আরেকবার মিলিয়ে দেখো।"

	return {
		"is_correct": false,
		"submitted_answer": (raw_input.strip_edges() + (" " + effective_unit if raw_unit == "" and effective_unit != "" else "")).strip_edges(),
		"normalized_value": str(stu_si_val),
		"submitted_unit": effective_unit,
		"accepted_answer": accepted_display,
		"error_category": err_cat,
		"misconception_id": mis_id,
		"common_wrong": str(cw_match.get("value", "")),
		"feedback_bn": why_bn,
	}


static func _is_power_of_ten_off(actual: float, expected: float) -> bool:
	if absf(expected) <= 1e-12 or absf(actual) <= 1e-12:
		return false
	var ratio := actual / expected
	for factor in [10.0, 100.0, 1000.0, 0.1, 0.01, 0.001]:
		if absf(ratio - factor) <= factor * 0.02:
			return true
	return false


static func _find_common_wrong(verification: Dictionary, raw_key: String, is_num: bool, num_val: float) -> Dictionary:
	var norm_key := normalize_text(raw_key)
	for cw in verification.get("common_wrong", []):
		var cw_str := str(cw.get("value", ""))
		if normalize_text(cw_str) == norm_key:
			return cw
		if is_num:
			var bu := _bangla()
			var cw_latin: String = str(bu.to_latin_digits(cw_str) if bu != null else cw_str).strip_edges()
			if cw_latin.is_valid_float():
				var cw_num := float(cw_latin)
				if absf(num_val - cw_num) <= maxf(1e-6, absf(cw_num) * 1e-4):
					return cw
	return {}
