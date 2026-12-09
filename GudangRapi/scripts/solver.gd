class_name Solver
## Pencari solusi untuk fitur Petunjuk. BFS per langkah (hasil terpendek) dengan pemangkasan "petak mati"
## (petak yang tidak mungkin membawa kotak ke target). Dijalankan di Thread supaya layar tidak macet.
## Hasil: huruf langkah "udlr...", "" jika posisi sudah buntu, "?" jika terlalu besar untuk dihitung.

const LETTERS := "udlr"
const DX := [0, 0, -1, 1]
const DY := [-1, 1, 0, 0]


## Diset true dari layar game saat pemain keluar, supaya pencarian di thread berhenti segera.
static var cancel := false


static func solve(w: int, h: int, blocked: PackedByteArray, goals: PackedByteArray, boxes: PackedInt32Array, player: int, cap: int) -> String:
	var n := w * h
	var bits := 1
	while (1 << bits) < n:
		bits += 1
	if (boxes.size() + 1) * bits > 62:
		return "?"
	var mask := (1 << bits) - 1
	var offs := PackedInt32Array([-w, w, -1, 1])
	var live := _live_cells(w, h, blocked, goals)
	var sorted := boxes.duplicate()
	sorted.sort()
	var start := _encode(player, sorted, bits)
	var prev: Dictionary = {start: -1}
	var via: Dictionary = {}
	var q := PackedInt64Array([start])
	var head := 0
	var nb := boxes.size()
	var bx := PackedInt32Array()
	bx.resize(nb)
	while head < q.size():
		if cancel or prev.size() > cap:
			return "?"
		var key := q[head]
		head += 1
		var k := key
		var won := true
		for i in nb:
			var b := k & mask
			bx[nb - 1 - i] = b
			if goals[b] == 0:
				won = false
			k >>= bits
		var p := k
		if won:
			return _path(prev, via, key)
		for d in 4:
			var to := p + offs[d]
			if blocked[to] != 0:
				continue
			var hit := bx.find(to)
			var nk := 0
			if hit >= 0:
				var f := to + offs[d]
				if blocked[f] != 0 or live[f] == 0 or bx.has(f):
					continue
				var nbx := bx.duplicate()
				nbx[hit] = f
				nbx.sort()
				nk = _encode(to, nbx, bits)
			else:
				nk = _encode(to, bx, bits)
			if prev.has(nk):
				continue
			prev[nk] = key
			via[nk] = d
			q.append(nk)
	return ""


static func _encode(p: int, bx: PackedInt32Array, bits: int) -> int:
	var k := p
	for b in bx:
		k = (k << bits) | b
	return k


static func _path(prev: Dictionary, via: Dictionary, key: int) -> String:
	var s := ""
	var k := key
	while int(prev[k]) != -1:
		s = LETTERS[int(via[k])] + s
		k = prev[k]
	return s


## Petak tempat kotak masih bisa sampai ke target (ditelusuri mundur dengan "menarik" kotak dari target).
static func _live_cells(w: int, h: int, blocked: PackedByteArray, goals: PackedByteArray) -> PackedByteArray:
	var live := PackedByteArray()
	live.resize(w * h)
	var q := PackedInt32Array()
	for i in w * h:
		if goals[i] != 0:
			live[i] = 1
			q.append(i)
	var offs := [-w, w, -1, 1]
	var head := 0
	while head < q.size():
		var c := q[head]
		head += 1
		for o: int in offs:
			var a := c + o
			var b := c + 2 * o
			if a < 0 or b < 0 or a >= w * h or b >= w * h:
				continue
			if blocked[a] == 0 and blocked[b] == 0 and live[a] == 0:
				live[a] = 1
				q.append(a)
	return live


## Siapkan data dari objek Sokoban (dipanggil di thread utama sebelum Thread dijalankan).
static func pack(g: Sokoban) -> Dictionary:
	var w := g.width + 2
	var h := g.height + 2
	var blocked := PackedByteArray()
	blocked.resize(w * h)
	var goals := PackedByteArray()
	goals.resize(w * h)
	for y in h:
		for x in w:
			var p := Vector2i(x - 1, y - 1)
			blocked[y * w + x] = 1 if g.is_blocked(p) else 0
			goals[y * w + x] = 1 if g.goals.has(p) else 0
	var boxes := PackedInt32Array()
	for b in g.boxes:
		boxes.append((b.y + 1) * w + b.x + 1)
	return {"w": w, "h": h, "blocked": blocked, "goals": goals, "boxes": boxes, "player": (g.player.y + 1) * w + g.player.x + 1}
