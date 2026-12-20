extends Control
## Stage 1 verification screen:
## - Bangla typography check (conjuncts, কার/ফলা, Bangla digits, Latin formulas, wrapping)
## - Live ৩৪০০ <-> 3400 converter
## - ContentLoader dataset summary
## - LocalDB SQLite status

@onready var _summary_label: Label = %SummaryLabel
@onready var _db_label: Label = %DbStatusLabel
@onready var _input_box: LineEdit = %ConvertInput
@onready var _convert_result: Label = %ConvertResultLabel
@onready var _formula_label: Label = %FormulaSampleLabel


func _ready() -> void:
	var font := BanglaUtils.get_bangla_font()
	if font != null:
		theme = Theme.new()
		theme.default_font = font

	var counts := ContentLoader.get_summary_counts()
	_summary_label.text = (
		"দৃশ্য: %s | চ্যালেঞ্জ: %s | প্রশ্ন (ফলাফল যাচাই): %s | সূত্র: %s | ধারণা: %s" % [
			BanglaUtils.to_bangla_digits(counts.get("scenes", 0)),
			BanglaUtils.to_bangla_digits(counts.get("challenges", 0)),
			BanglaUtils.to_bangla_digits(counts.get("questions", 0)),
			BanglaUtils.to_bangla_digits(counts.get("formulas", 0)),
			BanglaUtils.to_bangla_digits(counts.get("concepts", 0)),
		]
	)

	var chapters := LocalDB.get_all_chapter_progress()
	var sync_counts := LocalDB.get_sync_queue_counts()
	_db_label.text = "ডেটাবেস (%s) সচল · অধ্যায় রেকর্ড: %s · অপেক্ষমাণ সিঙ্ক: %s" % [
		LocalDB.storage_backend,
		BanglaUtils.to_bangla_digits(chapters.size()),
		BanglaUtils.to_bangla_digits(sync_counts.get("pending", 0)),
	]

	if ContentLoader.formulas.size() > 0:
		var f0: Dictionary = ContentLoader.formulas[0]
		_formula_label.text = "উদাহরণ সূত্র (Latin): %s  |  একক: %s" % [
			BanglaUtils.format_formula_latin(str(f0.get("expression", "v = s/t"))),
			str(f0.get("result_unit", "")),
		]

	_input_box.text = "৩৪০০ মিটার"
	_on_convert_input_changed(_input_box.text)
	_input_box.text_changed.connect(_on_convert_input_changed)


func _on_convert_input_changed(new_text: String) -> void:
	var parsed := BanglaUtils.parse_student_number_and_unit(new_text)
	if parsed["ok"]:
		var bn := BanglaUtils.format_quantity_bn(parsed["value"], parsed["unit"], -1, true)
		_convert_result.text = "সংরক্ষিত মান (Latin): %s %s  |  প্রদর্শন: %s" % [
			str(parsed["value"]),
			str(parsed["unit"]),
			bn,
		]
	else:
		_convert_result.text = "বাংলা ↔ ইংরেজি রূপান্তর: " + BanglaUtils.to_latin_digits(new_text)
