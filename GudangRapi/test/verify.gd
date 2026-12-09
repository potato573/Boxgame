extends SceneTree
## Uji logika: semua solusi bawaan menyelesaikan levelnya, dan Solver menemukan solusi sepanjang par.

func _initialize() -> void:
	var bad := 0
	for i in Levels.count():
		var g := Sokoban.new()
		g.load_map(Levels.get_map(i))
		for ch in Levels.get_solution(i):
			if not bool(g.try_move(Sokoban.DIRS[ch])["ok"]):
				bad += 1
				break
		if not g.is_won():
			print("GAGAL level ", i + 1)
			bad += 1
	print("solusi bawaan dicek: ", Levels.count(), " level, gagal: ", bad)
	for i in [0, 2, 3, 4, 10, 40, 100, 154]:
		var g := Sokoban.new()
		g.load_map(Levels.get_map(i))
		var d := Solver.pack(g)
		var t0 := Time.get_ticks_msec()
		var r := Solver.solve(d["w"], d["h"], d["blocked"], d["goals"], d["boxes"], d["player"], 250000)
		print("level %d: solver %s langkah (par %d) dalam %d ms" % [i + 1, r.length() if r != "?" else -1, Levels.get_par(i), Time.get_ticks_msec() - t0])
	# posisi buntu: dorong kotak level 1 ke sudut
	var g2 := Sokoban.new()
	g2.load_map(PackedStringArray(["#####", "#@$ #", "#  .#", "#####"]))
	g2.try_move(Vector2i.RIGHT)
	var d2 := Solver.pack(g2)
	print("buntu=", g2.stuck(), " solver='", Solver.solve(d2["w"], d2["h"], d2["blocked"], d2["goals"], d2["boxes"], d2["player"], 1000), "'")
	quit()
