class_name Sokoban
extends RefCounted
## Aturan permainan murni (tanpa tampilan): gerak, dorong, mundur tanpa batas, cek menang dan kotak tersangkut.

const DIRS := {"u": Vector2i(0, -1), "d": Vector2i(0, 1), "l": Vector2i(-1, 0), "r": Vector2i(1, 0)}

var width := 0
var height := 0
var walls: Dictionary = {}
var goals: Dictionary = {}
var floor_cells: Dictionary = {}
var boxes: Array[Vector2i] = []
var player := Vector2i.ZERO
var moves := 0
var pushes := 0
var history: Array[Dictionary] = []
var path_letters := ""


func load_map(rows: PackedStringArray) -> void:
	walls.clear()
	goals.clear()
	floor_cells.clear()
	boxes.clear()
	history.clear()
	moves = 0
	pushes = 0
	path_letters = ""
	height = rows.size()
	width = 0
	for y in rows.size():
		var r := rows[y]
		width = maxi(width, r.length())
		for x in r.length():
			var c := r[x]
			var p := Vector2i(x, y)
			if c == "#":
				walls[p] = true
				continue
			if ".*+".contains(c):
				goals[p] = true
			if "$*".contains(c):
				boxes.append(p)
			if "@+".contains(c):
				player = p
	_mark_floor()


## Lantai = petak yang bisa dicapai dari posisi awal pemain (luar tembok tidak digambar).
func _mark_floor() -> void:
	var q: Array[Vector2i] = [player]
	floor_cells[player] = true
	var i := 0
	while i < q.size():
		var c := q[i]
		i += 1
		for d: Vector2i in DIRS.values():
			var n := c + d
			if n.x < 0 or n.y < 0 or n.x >= width or n.y >= height:
				continue
			if walls.has(n) or floor_cells.has(n):
				continue
			floor_cells[n] = true
			q.append(n)
	for b in boxes:
		floor_cells[b] = true
	for g: Vector2i in goals.keys():
		floor_cells[g] = true


## Salinan ringan untuk simulasi (dinding/target/lantai dipakai bersama karena tidak berubah).
func clone() -> Sokoban:
	var c := Sokoban.new()
	c.width = width
	c.height = height
	c.walls = walls
	c.goals = goals
	c.floor_cells = floor_cells
	c.boxes = boxes.duplicate()
	c.player = player
	return c


func box_at(p: Vector2i) -> int:
	return boxes.find(p)


func is_blocked(p: Vector2i) -> bool:
	return walls.has(p) or not floor_cells.has(p)


## Coba bergerak. Hasil: {ok, dir, from, to, box (indeks kotak yang didorong atau -1), box_from, box_to}
func try_move(d: Vector2i) -> Dictionary:
	var res := {"ok": false, "dir": d, "from": player, "to": player, "box": -1}
	var to := player + d
	if is_blocked(to):
		return res
	var bi := box_at(to)
	if bi >= 0:
		var f := to + d
		if is_blocked(f) or box_at(f) >= 0:
			return res
		res["box_from"] = to
		res["box_to"] = f
		res["box"] = bi
	history.append({"player": player, "boxes": boxes.duplicate(), "moves": moves, "pushes": pushes, "path": path_letters})
	if bi >= 0:
		boxes[bi] = to + d
		pushes += 1
	player = to
	moves += 1
	path_letters += _letter(d)
	res["ok"] = true
	res["to"] = to
	return res


func _letter(d: Vector2i) -> String:
	for k: String in DIRS:
		if DIRS[k] == d:
			return k
	return ""


func undo() -> bool:
	if history.is_empty():
		return false
	var h: Dictionary = history.pop_back()
	player = h["player"]
	boxes.assign(h["boxes"] as Array)
	moves = h["moves"]
	pushes = h["pushes"]
	path_letters = h["path"]
	return true


func on_goal_count() -> int:
	var n := 0
	for b in boxes:
		if goals.has(b):
			n += 1
	return n


func is_won() -> bool:
	return on_goal_count() == boxes.size()


## Kotak di sudut tembok yang bukan target tidak bisa digerakkan lagi.
func stuck() -> bool:
	for b in boxes:
		if goals.has(b):
			continue
		var horiz := is_blocked(b + Vector2i.LEFT) or is_blocked(b + Vector2i.RIGHT)
		var vert := is_blocked(b + Vector2i.UP) or is_blocked(b + Vector2i.DOWN)
		if horiz and vert:
			return true
	return false


## Jalur jalan kaki ke petak tujuan tanpa mendorong kotak (BFS). Kosong jika tidak terjangkau.
func walk_path(target: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if target == player or is_blocked(target) or box_at(target) >= 0:
		return out
	var prev: Dictionary = {player: player}
	var q: Array[Vector2i] = [player]
	var i := 0
	while i < q.size():
		var c := q[i]
		i += 1
		if c == target:
			while c != player:
				var p: Vector2i = prev[c]
				out.push_front(c - p)
				c = p
			return out
		for d: Vector2i in DIRS.values():
			var n := c + d
			if prev.has(n) or is_blocked(n) or box_at(n) >= 0:
				continue
			prev[n] = c
			q.append(n)
	return out
