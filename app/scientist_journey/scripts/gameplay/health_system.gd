extends Node
## Health for anything that can be hurt: player, Mistling or boss.

signal changed(hp: float, max_hp: float)
signal damaged(amount: float)
signal died

@export var max_hp := 100.0
var hp := 100.0
var invulnerable := false


func setup(value: float) -> void:
	max_hp = value
	hp = value
	changed.emit(hp, max_hp)


func take(amount: float) -> bool:
	if invulnerable or hp <= 0.0 or amount <= 0.0:
		return false
	hp = maxf(0.0, hp - amount)
	changed.emit(hp, max_hp)
	damaged.emit(amount)
	if hp <= 0.0:
		died.emit()
	return true


func heal(amount: float) -> void:
	hp = minf(max_hp, hp + amount)
	changed.emit(hp, max_hp)
