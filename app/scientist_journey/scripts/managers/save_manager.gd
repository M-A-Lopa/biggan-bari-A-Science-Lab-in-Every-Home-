extends Node
## Saves the player's progress on the phone. Writes a temporary file first, so a crash cannot spoil the save.

## Each student on a shared phone has a save of their own.
var path: String = LocalDB.journey_save_path()


func load_game() -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return v if v is Dictionary else {}


## Chapters cleared so far. Kept apart from the running game, so replaying never locks anything again.
func cleared() -> Array:
	var s := load_game()
	var list: Array = s.get("cleared", [])
	if s.get("finished", false) and s.get("chapter", "") not in list:
		list.append(s["chapter"])
	return list


func save_game(data: Dictionary) -> bool:
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null:
		push_warning("Scientist Journey: could not save")
		return false
	f.store_string(JSON.stringify(data))
	f.close()
	return DirAccess.rename_absolute(path + ".tmp", path) == OK
