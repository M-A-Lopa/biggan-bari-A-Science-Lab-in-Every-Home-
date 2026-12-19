extends Node
## Bangla typography, digit conversion (৩৪০০ <-> 3400), and Latin formula helpers.
## Follows Roadmap Section 8.3 & Schema Rule 2:
## - Student-facing quantities use Bangla digits (৩,৪০০ মিটার)
## - Formulas, variable names, and SI symbols stay in Latin (v = s/t, m/s²)
## - Stored values and calculations use standard Latin digits (3400)

const EN_TO_BN := {
	"0": "০", "1": "১", "2": "২", "3": "৩", "4": "৪",
	"5": "৫", "6": "৬", "7": "৭", "8": "৮", "9": "৯"
}

const BN_TO_EN := {
	"০": "0", "১": "1", "২": "2", "৩": "3", "৪": "4",
	"৫": "5", "৬": "6", "৭": "7", "৮": "8", "৯": "9"
}

const PRIMARY_FONT_PATH := "res://assets/fonts/BalooDa2-Variable.ttf"
const FALLBACK_FONT_PATH := "res://assets/fonts/HindSiliguri-Regular.ttf"
const FALLBACK_BOLD_FONT_PATH := "res://assets/fonts/HindSiliguri-Bold.ttf"

var _cached_font: FontFile = null


func get_bangla_font() -> Font:
	if _cached_font != null:
		return _cached_font
	var primary: FontFile = load(PRIMARY_FONT_PATH) as FontFile
	var fallback: FontFile = load(FALLBACK_FONT_PATH) as FontFile
	if primary != null:
		if fallback != null:
			primary.fallbacks = [fallback]
		_cached_font = primary
		return _cached_font
	return fallback


func to_bangla_digits(value: Variant) -> String:
	var s := str(value)
	var out := ""
	for i in range(s.length()):
		var ch := s.substr(i, 1)
		if EN_TO_BN.has(ch):
			out += EN_TO_BN[ch]
		else:
			out += ch
	return out


func to_latin_digits(text: String) -> String:
	var out := ""
	for i in range(text.length()):
		var ch := text.substr(i, 1)
		if BN_TO_EN.has(ch):
			out += BN_TO_EN[ch]
		elif ch == "−":
			out += "-"
		else:
			out += ch
	return out


func format_bangla_number(value: float, decimals: int = -1, use_commas: bool = false) -> String:
	var raw: String
	if decimals >= 0:
		raw = ("%." + str(decimals) + "f") % value
	else:
		if is_equal_approx(value, round(value)) and abs(value) < 1e12:
			raw = str(int(round(value)))
		else:
			raw = str(value)
	if use_commas:
		raw = _insert_commas(raw)
	return to_bangla_digits(raw)


func _insert_commas(num_str: String) -> String:
	var sign_prefix := ""
	var body := num_str
	if body.begins_with("-"):
		sign_prefix = "-"
		body = body.substr(1)
	var parts := body.split(".", false, 2)
	var int_part := parts[0]
	var frac_part := ("." + parts[1]) if parts.size() > 1 else ""
	if int_part.length() <= 3:
		return sign_prefix + int_part + frac_part
	var grouped := ""
	var count := 0
	for i in range(int_part.length() - 1, -1, -1):
		grouped = int_part.substr(i, 1) + grouped
		count += 1
		if count % 3 == 0 and i > 0:
			grouped = "," + grouped
	return sign_prefix + grouped + frac_part


func format_quantity_bn(value: float, unit_text: String = "", decimals: int = -1, use_commas: bool = false) -> String:
	var num_bn := format_bangla_number(value, decimals, use_commas)
	if unit_text.strip_edges() == "":
		return num_bn
	return num_bn + " " + unit_text.strip_edges()


func parse_student_number_and_unit(raw_input: String) -> Dictionary:
	## Converts Bangla digits first (৩৪০০ -> 3400), strips commas, extracts leading number + trailing unit.
	var latin := to_latin_digits(raw_input).strip_edges()
	latin = latin.replace(",", "")
	if latin == "":
		return {"ok": false, "value": 0.0, "unit": "", "raw_latin": ""}

	var regex := RegEx.new()
	regex.compile("^([+-]?(?:\\d+\\.?\\d*|\\.\\d+)(?:[eE][+-]?\\d+)?)\\s*(.*)$")
	var m := regex.search(latin)
	if m == null:
		return {"ok": false, "value": 0.0, "unit": latin, "raw_latin": latin}

	var num_str := m.get_string(1)
	var unit_str := m.get_string(2).strip_edges()
	if not num_str.is_valid_float():
		return {"ok": false, "value": 0.0, "unit": unit_str, "raw_latin": latin}

	return {
		"ok": true,
		"value": float(num_str),
		"unit": unit_str,
		"raw_latin": latin,
	}


func format_formula_latin(expression: String) -> String:
	## Keeps formulas/symbols in Latin with clean Unicode math operators.
	var s := expression.strip_edges()
	s = s.replace("**2", "²").replace("^2", "²")
	s = s.replace("**3", "³").replace("^3", "³")
	s = s.replace("^-1", "⁻¹").replace("^-2", "⁻²")
	return s
