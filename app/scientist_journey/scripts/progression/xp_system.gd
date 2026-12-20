extends Node
## XP and level. Each level needs 100 XP.

signal xp_changed(xp: int, level: int)
signal levelled_up(level: int)

const PER_LEVEL := 100
var xp := 0
var level: int:
	get:
		return 1 + int(xp / float(PER_LEVEL))


func gain(amount: int) -> void:
	var before := level
	xp += amount
	xp_changed.emit(xp, level)
	if level > before:
		levelled_up.emit(level)


func into_level() -> int:
	return xp % PER_LEVEL
