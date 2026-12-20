extends Node
## Cooldowns and energy for the player's abilities. Other code asks try_use() and reacts to `used`.

signal used(id: String)
signal refused(id: String, reason: String)
signal energy_changed(energy: float, max_energy: float)

const ABILITIES := {
	"lens": {"cooldown": 5.0, "energy": 0.0},
	"pulse": {"cooldown": 3.5, "energy": 22.0},
	"science": {"cooldown": 0.45, "energy": 4.0},
	"dash": {"cooldown": 1.1, "energy": 0.0},
}
const REGEN := 9.0

var max_energy := 100.0
var energy := 100.0
var _left := {}


func _physics_process(delta: float) -> void:
	for id in _left:
		_left[id] = maxf(0.0, _left[id] - delta)
	if energy < max_energy:
		add_energy(REGEN * delta)


func try_use(id: String) -> bool:
	var a: Dictionary = ABILITIES[id]
	if _left.get(id, 0.0) > 0.0:
		return false
	if energy < a["energy"]:
		refused.emit(id, "energy")
		return false
	_left[id] = a["cooldown"]
	add_energy(-a["energy"])
	used.emit(id)
	return true


## 0 = ready, 1 = just used.
func cooldown_ratio(id: String) -> float:
	return _left.get(id, 0.0) / float(ABILITIES[id]["cooldown"])


func add_energy(amount: float) -> void:
	energy = clampf(energy + amount, 0.0, max_energy)
	energy_changed.emit(energy, max_energy)
