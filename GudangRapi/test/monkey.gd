extends SceneTree
## Uji acak: semua kombinasi peta x grafik x tema, lompat antar layar, aksi acak; lalu selesaikan 155 level lewat layar game.

var main: Node
var st: Node
var ads: Node
var rng := RandomNumberGenerator.new()


func _initialize() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gudang_rapi.cfg"))
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	rng.seed = 7
	_run.call_deferred()


func _wait(s: float) -> void:
	await create_timer(s).timeout


func _scr() -> Node:
	return main.get("_screen")


func _mouse(area: Control, pos: Vector2, pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	e.position = pos
	e.global_position = pos
	area.gui_input.emit(e)


func _run() -> void:
	st = root.get_node("Settings")
	ads = root.get_node("Ads")
	ads.set("_last_ad_msec", Time.get_ticks_msec() + 100000000)
	st.set("unlocked", 154)
	st.set("coins", 5000)
	st.set("hint_tokens", 50)
	await _wait(1.5)
	var combos := 0
	for m in ["gudang", "kayu", "pastel", "hutan", "salju", "gurun"]:
		var om: Array = st.get("owned_maps")
		if not om.has(m):
			om.append(m)
		for q in 3:
			for th in [1, 2]:
				st.set("map_id", m)
				st.set("graphics", q)
				st.set("theme_mode", th)
				st.set("anim_speed", 1)
				st.call("set_and_save")
				for scr in ["menu", "shop", "settings", "levels"]:
					main.call("go", scr, null, false)
					await _wait(0.15)
				var lvl := rng.randi_range(0, 154)
				main.call("go", "game", lvl, false)
				await _wait(0.5)
				var g := _scr()
				for i in 25:
					await _action(g)
					await _wait(0.04)
				main.call("go", "game", {"level": lvl, "edit": true}, false)
				await _wait(0.3)
				combos += 1
	print("KOMBINASI SELESAI: ", combos)
	# selesaikan semua level lewat layar game, animasi mati
	st.set("anim_speed", 0)
	st.set("graphics", 1)
	st.set("theme_mode", 1)
	st.set("map_id", "gudang")
	st.call("set_and_save")
	var bad := 0
	for i in 155:
		main.call("go", "game", i, false)
		await _wait(0.12)
		var g := _scr()
		for ch in (load("res://scripts/levels.gd") as GDScript).call("get_solution", i):
			g.call("_do_move", {"u": Vector2i.UP, "d": Vector2i.DOWN, "l": Vector2i.LEFT, "r": Vector2i.RIGHT}[ch])
		await _wait(0.05)
		if not bool(g.get("_won")):
			bad += 1
			print("LEVEL TIDAK MENANG: ", i + 1)
		g.call("_close_overlay")
	print("SEMUA LEVEL: gagal=", bad, " bintang=", st.call("total_stars"), " koin=", st.get("coins"))
	quit()


func _action(g: Node) -> void:
	if g == null or not g.has_method("_do_move"):
		return
	var game: Object = g.get("game")
	var board: Node2D = g.get("board")
	var area: Control = g.get("_area")
	match rng.randi_range(0, 9):
		0, 1, 2, 3:
			g.call("_do_move", [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT][rng.randi_range(0, 3)])
		4:
			g.call("_undo")
		5:
			var c := Vector2i(rng.randi_range(0, int(game.get("width"))), rng.randi_range(0, int(game.get("height"))))
			g.call("_tap", c)
		6:
			var p: Vector2 = board.to_global(board.call("cell_center", game.get("player")))
			_mouse(area, p, true)
			_mouse(area, p + Vector2(rng.randf_range(-90, 90), rng.randf_range(-90, 90)), false)
		7:
			g.call("_request_hint")
			await _wait(0.4)
			g.call("_close_overlay")
		8:
			if rng.randf() < 0.3:
				g.call("_reset")
		9:
			g.call("_close_overlay")
