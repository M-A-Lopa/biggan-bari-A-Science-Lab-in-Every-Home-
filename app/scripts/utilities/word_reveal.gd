extends RefCounted
## Shows a label's text one word at a time, as if Bondhu Bot were saying it.

const WORDS_PER_SECOND := 4.5


## Character counts at which 1, 2, 3... words are visible.
static func word_ends(text: String) -> PackedInt32Array:
	var ends := PackedInt32Array()
	for i in range(1, text.length() + 1):
		var at_end := i == text.length()
		if text[i - 1] not in " \n" and (at_end or text[i] in " \n"):
			ends.append(i)
	return ends


## Adds the reveal to tween and returns how long it takes.
static func play(tween: Tween, label: Label, text: String, speed: float = WORDS_PER_SECOND) -> float:
	var ends := word_ends(text)
	label.text = text
	label.visible_characters = 0
	if ends.is_empty():
		return 0.0
	var seconds := ends.size() / speed
	tween.tween_method(func(n: float): label.visible_characters = ends[mini(int(n), ends.size() - 1)], 0.0, float(ends.size()), seconds)
	return seconds


static func show_all(label: Label) -> void:
	label.visible_characters = -1
