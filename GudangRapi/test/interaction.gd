extends SceneTree
## Uji interaksi: ketuk-untuk-jalan, geser, seret tata letak, iklan contoh berhadiah, iklan selingan.

var main: Node

func _initialize() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gudang_rapi.cfg"))
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	_run.call_deferred()

func _wait(s: float) -> void:
	await create_timer(s).timeout

func _find_button(n: Node, txt: String) -> Button:
	if n is Button and (n as Button).text == txt and (n as Button).visible:
		return n
	for c in n.get_children():
		var r := _find_button(c, txt)
		if r: return r
	return null

func _run() -> void:
	main.call("go", "game", 2, false)
	await _wait(1.0)
	var g: Node = main.get("_screen")
	var game: Object = g.get("game")
	var board: Node2D = g.get("board")
	# ketuk petak jauh: (6,4) di level 3
	var target := Vector2i(6, 4)
	var start: Vector2i = game.get("player")
	g.call("_tap", target)
	await _wait(1.5)
	print("tap-jalan: dari ", start, " ke ", game.get("player"), " target ", target, " -> ", "BERHASIL" if game.get("player") == target else "GAGAL")
	# geser ke kiri lewat event mouse pada area papan
	var area: Control = g.get("_area")
	var p0: Vector2 = board.to_global(board.call("cell_center", game.get("player")))
	var before: int = game.get("moves")
	var down := InputEventMouseButton.new(); down.button_index = MOUSE_BUTTON_LEFT; down.pressed = true; down.position = p0; down.global_position = p0
	area.gui_input.emit(down)
	var up := InputEventMouseButton.new(); up.button_index = MOUSE_BUTTON_LEFT; up.pressed = false; up.position = p0 + Vector2(-40, 3); up.global_position = up.position
	area.gui_input.emit(up)
	await _wait(0.3)
	print("geser: langkah ", before, " -> ", game.get("moves"), " ", "BERHASIL" if int(game.get("moves")) == before + 1 else "GAGAL")
	# tombol panah bulat: tekan tombol "kiri" dan cek langkah bertambah
	var ctl0: Node = g.get("controls")
	var before2: int = game.get("moves")
	var pb: Button = (ctl0.get("_buttons") as Dictionary)["left"]
	print("hit-test bulat: tengah=", pb.call("_has_point", pb.size / 2.0), " sudut=", pb.call("_has_point", Vector2(2, 2)))
	pb.button_down.emit(); pb.button_up.emit()
	await _wait(0.3)
	print("tombol kiri: langkah ", before2, " -> ", game.get("moves"))
	# seret tata letak
	var settings: Node = root.get_node("Settings")
	var ctl: Node = g.get("controls")
	var old: Vector2 = (settings.get("layout") as Dictionary)["pad"]
	ctl.call("move_item", "pad", Vector2(-100, -50))
	var nw: Vector2 = (settings.get("layout") as Dictionary)["pad"]
	print("seret pad: ", old, " -> ", nw, " ", "BERHASIL" if nw != old else "GAGAL")
	# geser panjang tanpa angkat jari: tetap hanya satu langkah
	g.call("load_level", 2, false)
	await _wait(0.6)
	game = g.get("game")
	board = g.get("board")
	area = g.get("_area")
	var cs: float = board.get("cs")
	var q0: Vector2 = board.to_global(board.call("cell_center", game.get("player")))
	var dn := InputEventMouseButton.new(); dn.button_index = MOUSE_BUTTON_LEFT; dn.pressed = true; dn.position = q0; dn.global_position = q0
	area.gui_input.emit(dn)
	var m1 := q0
	for i in 8:
		m1 += Vector2(-cs * 0.5, 0)
		var mm := InputEventMouseMotion.new(); mm.position = m1; mm.global_position = m1
		area.gui_input.emit(mm)
		await _wait(0.05)
	var up2 := InputEventMouseButton.new(); up2.button_index = MOUSE_BUTTON_LEFT; up2.pressed = false; up2.position = m1; up2.global_position = m1
	area.gui_input.emit(up2)
	await _wait(0.5)
	print("geser panjang: ", game.get("moves"), " langkah ", "BERHASIL" if int(game.get("moves")) == 1 else "GAGAL")
	# petunjuk berhenti setelah satu dorongan
	g.call("load_level", 3, false)
	await _wait(0.6)
	game = g.get("game")
	var sol: String = (load("res://scripts/levels.gd") as GDScript).call("get_solution", 3)
	var cut: String = g.call("_until_first_push", sol)
	var sim: Object = game.call("clone")
	var pushes := 0
	for ch in cut:
		var r: Dictionary = sim.call("try_move", {"u": Vector2i.UP, "d": Vector2i.DOWN, "l": Vector2i.LEFT, "r": Vector2i.RIGHT}[ch])
		if int(r["box"]) >= 0: pushes += 1
	print("petunjuk: ", cut.length(), " langkah dari ", sol.length(), ", dorongan=", pushes, " ", "BERHASIL" if pushes == 1 and cut.length() <= sol.length() else "GAGAL")
	# ekonomi toko
	var st: Node = root.get_node("Settings")
	st.set("coins", 130)
	st.set("hint_tokens", 5)
	print("beli koin kurang: ", st.call("spend_coins", 500), "; cukup: ", st.call("spend_coins", 120), " sisa ", st.get("coins"))
	var a1: bool = st.call("ad_tick", "tokens", 2)
	var a2: bool = st.call("ad_tick", "tokens", 2)
	print("iklan 2x: pertama=", a1, " kedua=", a2, " ", "BERHASIL" if (not a1 and a2) else "GAGAL")
	var rw: Dictionary = st.call("record_win", 50, 30, 20)
	var rw2: Dictionary = st.call("record_win", 50, 30, 20)
	print("koin menang: ", rw, " ulang: ", rw2)
	# toko membuka dan memasang peta
	main.call("go", "shop", null, false)
	await _wait(0.5)
	st.set("coins", 1000)
	(main.get("_screen") as Node).call("_buy_map", "hutan", 300)
	await _wait(0.2)
	var sc: ScrollContainer = (main.get("_screen") as Node).get("_scroll")
	var y0 := sc.scroll_vertical
	var btn: Control = _find_button(main.get("_screen"), "Pakai")
	var pt: Vector2 = sc.global_position + Vector2(300, 300)
	var d1 := InputEventMouseButton.new(); d1.button_index = MOUSE_BUTTON_LEFT; d1.pressed = true; d1.position = pt; d1.global_position = pt
	Input.parse_input_event(d1)
	await _wait(0.05)
	for i in 6:
		pt += Vector2(0, -40)
		var mv := InputEventMouseMotion.new(); mv.position = pt; mv.global_position = pt; mv.relative = Vector2(0, -40)
		Input.parse_input_event(mv)
		await _wait(0.05)
	var u1 := InputEventMouseButton.new(); u1.button_index = MOUSE_BUTTON_LEFT; u1.pressed = false; u1.position = pt; u1.global_position = pt
	Input.parse_input_event(u1)
	await _wait(0.2)
	print("gulir toko: ", y0, " -> ", sc.scroll_vertical, " ", "BERHASIL" if sc.scroll_vertical > y0 + 100 else "GAGAL", "; peta tetap ", st.get("map_id"))
	print("peta hutan dimiliki: ", st.call("owns_map", "hutan"), " koin ", st.get("coins"))
	# iklan contoh berhadiah
	var ads: Node = root.get_node("Ads")
	print("mode iklan: ", ads.call("mode"))
	var got := [null]
	ads.connect("rewarded_done", func(e: bool) -> void: got[0] = e, CONNECT_ONE_SHOT)
	ads.call("show_rewarded")
	await _wait(5.4)
	var close := _find_button(ads, "Tutup")
	if close: close.pressed.emit()
	await _wait(0.2)
	print("iklan berhadiah: hadiah=", got[0], " ", "BERHASIL" if got[0] == true else "GAGAL")
	# frekuensi iklan selingan
	for i in [0, 1, 2, 3, 4, 5]:
		ads.call("level_completed", i)
	print("iklan selingan perlu tampil setelah 3 level (mulai level 4): ", ads.call("should_show_interstitial"))
	quit()
