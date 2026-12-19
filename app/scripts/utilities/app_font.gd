extends Node
## Autoload. Lets the student pick the app's font without any screen knowing about it.
##
## Every screen shares the same three font resources, so this swaps the letters inside those
## resources. "default" leaves them exactly as shipped. The choice is kept on the phone.

const PREFS_PATH := "user://app_settings.cfg"
const BALOO := preload("res://assets/fonts/BalooDa2-Variable.ttf")
const HIND := preload("res://assets/fonts/HindSiliguri-Regular.ttf")
const HIND_BOLD := preload("res://assets/fonts/HindSiliguri-Bold.ttf")

## id, name, description
const CHOICES := [
	["default", "মিশ্র", "এখন যেমন আছে"],
	["hind", "ছিমছাম", "সোজা ও পরিষ্কার অক্ষর"],
	["baloo", "গোলগাল", "নরম ও গোল অক্ষর"],
]

var current := "default"
var prefs_path := PREFS_PATH
var _shipped := {}


func _ready() -> void:
	for f: FontFile in [BALOO, HIND, HIND_BOLD]:
		_shipped[f] = f.data
	var cfg := ConfigFile.new()
	if cfg.load(prefs_path) == OK:
		_apply(str(cfg.get_value("look", "font", "default")))


func choose(id: String) -> void:
	_apply(id)
	var cfg := ConfigFile.new()
	cfg.load(prefs_path)
	cfg.set_value("look", "font", current)
	cfg.save(prefs_path)


func _apply(id: String) -> void:
	if id == current or not CHOICES.any(func(c): return c[0] == id):
		return
	current = id
	# Screens redraw as soon as a font reports a change, so swap all three quietly first.
	var all: Array[FontFile] = [HIND, HIND_BOLD, BALOO]
	for f in all:
		f.set_block_signals(true)
	_set_letters(BALOO, HIND if id == "hind" else BALOO, 400)
	_set_letters(HIND, BALOO if id == "baloo" else HIND, 400)
	_set_letters(HIND_BOLD, BALOO if id == "baloo" else HIND_BOLD, 700)
	for f in all:
		f.set_block_signals(false)
	for f in all:
		_forget_measurements(f)


func _set_letters(target: FontFile, source: FontFile, weight: int) -> void:
	target.clear_cache()  # drops the drawn letters of the previous font
	target.data = _shipped[source]
	if source == BALOO:
		target.set_variation_coordinates(0, {TextServerManager.get_primary_interface().name_to_tag("wght"): weight})
	_forget_measurements(target)


## Setting the fallbacks is what makes a font drop text it measured earlier and tell labels to redraw.
func _forget_measurements(f: FontFile) -> void:
	f.fallbacks = f.fallbacks


## A separate copy for the settings page, unaffected by the current choice.
func sample_font(id: String) -> FontFile:
	var f := FontFile.new()
	f.data = _shipped[HIND if id == "hind" else BALOO]
	return f
