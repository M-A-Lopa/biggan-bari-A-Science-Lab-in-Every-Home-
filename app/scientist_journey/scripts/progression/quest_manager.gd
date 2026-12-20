extends Node
## Runs the chapter's goals in order. The world calls notify(event); a goal finishes at its count.

signal quest_started(quest: Dictionary)
signal quest_progress(done: int, total: int)
signal quest_done(quest: Dictionary)
signal all_done

var quests: Array = []
var index := 0
var done := 0


func setup(list: Array, start_index := 0) -> void:
	quests = list
	index = clampi(start_index, 0, list.size())
	done = 0


func begin() -> void:
	if current().is_empty():
		all_done.emit()
	else:
		quest_started.emit(current())
		quest_progress.emit(0, int(current()["count"]))


func current() -> Dictionary:
	return quests[index] if index < quests.size() else {}


## Has this goal been finished already? Used to open paths and objects.
func is_finished(id: String) -> bool:
	for i in mini(index, quests.size()):
		if quests[i]["id"] == id:
			return true
	return false


func notify(event: String, amount := 1) -> void:
	var q := current()
	if q.is_empty() or q["event"] != event:
		return
	done += amount
	quest_progress.emit(mini(done, int(q["count"])), int(q["count"]))
	if done >= int(q["count"]):
		index += 1
		done = 0
		quest_done.emit(q)
		begin()
