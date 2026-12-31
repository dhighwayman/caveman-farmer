class_name Route
extends RefCounted

## The way to where a click points: cells first, then the few straight lines he
## walks along them.
##
## Eight-way steps, so the way across an open meadow is a diagonal and not a
## staircase, but never across a corner: his body is wider than a point, and a
## diagonal between two trees is a gap he would stick in. The search stays inside
## `REACH` cells of where he stands - the square the `Streamer` keeps props for,
## near enough - so it is bounded like everything else that iterates cells: a click
## on the far side of the river finds the nearest bank, not a loop over the world.

const REACH := 24
## How far apart the points on a straight line are tested, in pixels, and how far
## either side of it: half his width, so a line that grazes a trunk is not straight.
const PROBE := 8.0
const WIDTH := 6.0


## The cells from `from` to `to`, without `from`; if `to` cannot be reached,
## to whichever reachable cell is nearest it. Empty when he is already there.
static func find(from: Vector2i, to: Vector2i, can_stand: Callable) -> Array[Vector2i]:
	var box := Rect2i(from - Vector2i.ONE * REACH, Vector2i.ONE * (REACH * 2 + 1))
	var came := {from: from}
	var queue: Array[Vector2i] = [from]
	var best := from
	var nearest := _apart(from, to)
	while not queue.is_empty():
		var at: Vector2i = queue.pop_front()
		if at == to:
			best = at
			break
		var apart := _apart(at, to)
		if apart < nearest:
			nearest = apart
			best = at
		for step: Vector2i in World.RING:
			var next: Vector2i = at + step
			if came.has(next) or not box.has_point(next) or not can_stand.call(next):
				continue
			if step.x != 0 and step.y != 0 and not (can_stand.call(at + Vector2i(step.x, 0))
					and can_stand.call(at + Vector2i(0, step.y))):
				continue
			came[next] = at
			queue.append(next)
	var found: Array[Vector2i] = []
	while best != from:
		found.push_front(best)
		best = came[best]
	return found


## The whole way from `from` to `to`, however far, for somebody leading him
## there (`Village.lead`): an A* search, eight ways like `find`, kept inside
## the box round the two grown by `MARGIN` - bounded, like every loop over
## cells, by the errand and not by the world - so a ford or a bridge off to
## the side is found. To the reachable cell nearest `to` if it cannot be
## reached; empty if he is there.
const MARGIN := 40
static func far(from: Vector2i, to: Vector2i, can_stand: Callable) -> Array[Vector2i]:
	var box := Rect2i(from, Vector2i.ZERO).expand(to).grow(MARGIN)
	box.size += Vector2i.ONE
	var came := {from: from}
	var cost := {from: 0.0}
	# A binary heap of [estimate, cell].
	var open: Array = [[_apart(from, to), from]]
	var best := from
	var nearest := _apart(from, to)
	while not open.is_empty():
		var at: Vector2i = _pop(open)[1]
		if at == to:
			best = at
			break
		var apart := _apart(at, to)
		if apart < nearest:
			nearest = apart
			best = at
		for step: Vector2i in World.RING:
			var next: Vector2i = at + step
			if not box.has_point(next):
				continue
			var spent: float = cost[at] + (1.4 if step.x != 0 and step.y != 0 else 1.0)
			if cost.has(next) and cost[next] <= spent:
				continue
			if not came.has(next) and not can_stand.call(next) and next != to:
				cost[next] = -INF
				continue
			if step.x != 0 and step.y != 0 and not (can_stand.call(at + Vector2i(step.x, 0))
					and can_stand.call(at + Vector2i(0, step.y))):
				continue
			came[next] = at
			cost[next] = spent
			_push(open, [spent + _apart(next, to), next])
	var found: Array[Vector2i] = []
	while best != from:
		found.push_front(best)
		best = came[best]
	return found


static func _push(heap: Array, item: Array) -> void:
	heap.append(item)
	var i := heap.size() - 1
	while i > 0:
		var up := (i - 1) / 2
		if heap[up][0] <= heap[i][0]:
			break
		var swap: Array = heap[up]
		heap[up] = heap[i]
		heap[i] = swap
		i = up


static func _pop(heap: Array) -> Array:
	var top: Array = heap[0]
	var last: Array = heap.pop_back()
	if heap.is_empty():
		return top
	heap[0] = last
	var i := 0
	while true:
		var low := i
		for child in [2 * i + 1, 2 * i + 2]:
			if child < heap.size() and heap[child][0] < heap[low][0]:
				low = child
		if low == i:
			break
		var swap: Array = heap[low]
		heap[low] = heap[i]
		heap[i] = swap
		i = low
	return top


## The points to walk through: the cells' centres, with every one dropped that a
## straight line from the point before can skip, and `end` instead of the last
## centre when he could reach the cell it is in.
static func points(from: Vector2, cells: Array[Vector2i], end: Vector2,
		can_stand: Callable) -> Array[Vector2]:
	var way: Array[Vector2] = []
	for cell in cells:
		way.append(Grid.cell_to_world(cell))
	if not cells.is_empty() and Grid.world_to_cell(end) == cells[-1]:
		way[-1] = end
	var pulled: Array[Vector2] = []
	var at := from
	var i := 0
	while i < way.size():
		var far := i
		while far + 1 < way.size() and _clear(at, way[far + 1], can_stand):
			far += 1
		pulled.append(way[far])
		at = way[far]
		i = far + 1
	return pulled


static func _clear(a: Vector2, b: Vector2, can_stand: Callable) -> bool:
	var side := (b - a).orthogonal().normalized() * WIDTH
	var steps := ceili(a.distance_to(b) / PROBE)
	for n in steps + 1:
		var point := a.lerp(b, float(n) / maxf(steps, 1))
		for edge: Vector2 in [point + side, point - side]:
			if not can_stand.call(Grid.world_to_cell(edge)):
				return false
	return true


static func _apart(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))
