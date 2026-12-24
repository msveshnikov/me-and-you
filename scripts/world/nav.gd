class_name Nav
extends RefCounted
## Grid path finding with smoothed paths. A character occupies a small rectangle at its feet.

const CELL := 4
const HALF := Vector2(5, 3)

var _grid := AStarGrid2D.new()
var _rects: Array[Rect2] = []


func _init(size: Vector2i, solids: Array[Rect2]) -> void:
	_grid.region = Rect2i(0, 0, size.x / CELL, size.y / CELL)
	_grid.cell_size = Vector2(CELL, CELL)
	_grid.offset = Vector2(CELL, CELL) / 2.0
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.update()
	for r in solids:   # feet rectangle is (-5,-6)..(5,0) around the feet point
		_rects.append(Rect2(r.position - Vector2(HALF.x, 0), r.size + Vector2(HALF.x * 2, HALF.y * 2)))
	for r in _rects:
		for x in range(maxi(0, floori(r.position.x / CELL)), mini(_grid.region.size.x, ceili(r.end.x / CELL))):
			for y in range(maxi(0, floori(r.position.y / CELL)), mini(_grid.region.size.y, ceili(r.end.y / CELL))):
				var c := _grid.get_point_position(Vector2i(x, y))
				if c.x > r.position.x and c.x < r.end.x and c.y > r.position.y and c.y < r.end.y:
					_grid.set_point_solid(Vector2i(x, y))


func is_free(p: Vector2) -> bool:
	var c := Vector2i(p / CELL)
	return _grid.is_in_boundsv(c) and not _grid.is_point_solid(c)


func nearest(p: Vector2) -> Vector2i:
	var c := Vector2i(p / CELL)
	var best := Vector2i(-1, -1)
	var best_d := INF
	for r in range(0, 12):
		for x in range(c.x - r, c.x + r + 1):
			for y in range(c.y - r, c.y + r + 1):
				if maxi(absi(x - c.x), absi(y - c.y)) != r:
					continue
				var q := Vector2i(x, y)
				if _grid.is_in_boundsv(q) and not _grid.is_point_solid(q):
					var d := _grid.get_point_position(q).distance_squared_to(p)
					if d < best_d:
						best_d = d
						best = q
		if best.x >= 0:
			return best
	return best


func free_point(p: Vector2) -> Vector2:
	if is_free(p):
		return p
	var c := nearest(p)
	return _grid.get_point_position(c) if c.x >= 0 else p


func path(from: Vector2, to: Vector2) -> PackedVector2Array:
	var a := nearest(from)
	var b := nearest(to)
	if a.x < 0 or b.x < 0:
		return PackedVector2Array()
	var raw := _grid.get_point_path(a, b)
	if raw.is_empty():
		return raw
	var pts := PackedVector2Array([from])
	pts.append_array(raw)
	if to.distance_to(raw[-1]) < CELL * 2.5:
		pts.append(to)
	# string pulling: skip points that can be reached in a straight line
	var out := PackedVector2Array()
	var i := 0
	while i < pts.size() - 1:
		var j := mini(pts.size() - 1, i + 40)
		while j > i + 1 and not _clear(pts[i], pts[j]):
			j -= 1
		out.append(pts[j])
		i = j
	return out


func _clear(a: Vector2, b: Vector2) -> bool:
	var n := ceili(a.distance_to(b) / 2.0)
	for k in range(1, n):
		if not is_free(a.lerp(b, float(k) / n)):
			return false
	return true


func random_point(near: Vector2, radius: float) -> Vector2:
	for i in 30:
		var p := near + Vector2.from_angle(randf() * TAU) * randf_range(radius * 0.3, radius)
		if is_free(p) and not path(near, p).is_empty():
			return p
	return near
