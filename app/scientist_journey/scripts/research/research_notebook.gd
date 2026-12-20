extends Node
## Discoveries the player has recorded.

signal recorded(id: String, entry: Dictionary)

const FILE := "res://scientist_journey/data/discoveries/discoveries.json"
var all := {}
var found: Array = []


func _ready() -> void:
	all = JSON.parse_string(FileAccess.get_file_as_string(FILE))


func record(id: String) -> bool:
	if id in found or not all.has(id):
		return false
	found.append(id)
	recorded.emit(id, all[id])
	return true
