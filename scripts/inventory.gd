class_name Inventory
extends RefCounted

signal changed

var items: Dictionary = {}

func count(id: String) -> int:
	return int(items.get(id, 0))

func add(id: String, n: int = 1) -> void:
	items[id] = count(id) + n
	changed.emit()

func remove(id: String, n: int = 1) -> bool:
	if count(id) < n:
		return false
	items[id] = count(id) - n
	if count(id) == 0:
		items.erase(id)
	changed.emit()
	return true

func can_pay(cost: Dictionary) -> bool:
	for id: String in cost:
		if count(id) < int(cost[id]):
			return false
	return true

func pay(cost: Dictionary) -> bool:
	if not can_pay(cost):
		return false
	for id: String in cost:
		remove(id, int(cost[id]))
	return true
