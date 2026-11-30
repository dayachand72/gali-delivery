class_name OrderManager
extends RefCounted
## Delivery/order manager: tracks which orders are queued (the route plan),
## which are delivered, and whether each delivery was on time or damaged.

var orders: Array = []                   # order dictionaries from the level JSON
var queue: Array[int] = []               # order ids in the planned delivery sequence
var results: Dictionary = {}             # order id -> {time, late, damaged, coins}

func setup(order_list: Array) -> void:
	orders = order_list
	queue.clear()
	results.clear()

func get_order(id: int) -> Dictionary:
	for o in orders:
		if int(o["id"]) == id:
			return o
	return {}

func is_delivered(id: int) -> bool:
	return results.has(id)

func all_delivered() -> bool:
	return results.size() == orders.size()

func queue_index(id: int) -> int:
	return queue.find(id)

## Tap-to-plan: adds the order to the end of the route, or removes it if queued.
func toggle(id: int) -> void:
	if is_delivered(id):
		return
	var i := queue.find(id)
	if i >= 0:
		queue.remove_at(i)
	else:
		queue.append(id)

func clear_queue() -> void:
	queue.clear()

## Builds one leg (path from the previous stop to the order's door) per queued
## order. Returns [] if ANY leg is blocked, so a bad plan is rejected up front.
func build_legs(grid: RoadGrid, from_tile: Vector2i) -> Array:
	var legs: Array = []
	var cur := from_tile
	for id in queue:
		var o := get_order(id)
		var door := Vector2i(int(o["door"][0]), int(o["door"][1]))
		var path := grid.find_path(cur, door)
		if path.is_empty():
			return []
		legs.append({"order_id": id, "path": path})
		cur = door
	return legs

## Records a completed delivery. `elapsed` is driving time since the first GO.
func complete(id: int, elapsed: float, damaged: bool) -> Dictionary:
	var o := get_order(id)
	var late := elapsed > float(o["deadline"])
	var coins := Scoring.order_coins(int(o["coins"]), not late, damaged)
	var r := {"time": elapsed, "late": late, "damaged": damaged, "coins": coins}
	results[id] = r
	queue.erase(id)
	return r

func all_on_time() -> bool:
	for r in results.values():
		if r["late"]:
			return false
	return true

func any_damaged() -> bool:
	for r in results.values():
		if r["damaged"]:
			return true
	return false

func coin_sum() -> int:
	var s := 0
	for r in results.values():
		s += int(r["coins"])
	return s
