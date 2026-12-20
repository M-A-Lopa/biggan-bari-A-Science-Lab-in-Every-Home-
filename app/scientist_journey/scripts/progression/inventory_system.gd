extends Node
## What Jagadish carries: item id -> count.

signal changed(items: Dictionary)
var items := {}


func add(id: String, count := 1) -> void:
	items[id] = int(items.get(id, 0)) + count
	changed.emit(items)


func has(id: String) -> bool:
	return int(items.get(id, 0)) > 0
