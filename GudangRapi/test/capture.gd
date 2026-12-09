extends SceneTree
## Jalankan alur layar dan simpan screenshot ke screenshots/. Juga memastikan tidak ada SCRIPT ERROR.

var main: Node
var settings: Node


func _initialize() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gudang_rapi.cfg"))
	var s: PackedScene = load("res://scenes/main.tscn")
	main = s.instantiate()
	root.add_child(main)
	_run.call_deferred()


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _shot(n: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png("res://screenshots/%s.png" % n)
	print("shot ", n)


func _screen() -> Node:
	return main.get("_screen")


func _gfx(q: int) -> void:
	settings.set("graphics", q)
	settings.call("set_and_save")


func _map(id: String) -> void:
	var om: Array = settings.get("owned_maps")
	if not om.has(id):
		om.append(id)
	settings.set("map_id", id)
	settings.call("set_and_save")


func _run() -> void:
	settings = root.get_node("Settings")
	settings.set("unlocked", 20)
	settings.set("coins", 640)
	await _wait(2.4)
	for q in 3:
		_gfx(q)
		main.call("go", "menu", null, false)
		await _wait(1.8)
		await _shot("m%d_menu" % q)
	_gfx(1)
	main.call("go", "shop", null, false)
	await _wait(0.6)
	await _shot("shop_top")
	_screen().get("_scroll").set("scroll_vertical", 400)
	await _wait(0.4)
	await _shot("shop_maps")
	main.call("go", "settings", null, false)
	await _wait(0.6)
	_screen().get("_scroll") if false else null
	await _shot("settings")
	# Peta x grafik
	for pair in [["hutan", 2], ["salju", 2], ["gurun", 2], ["kayu", 1], ["hutan", 0]]:
		_map(pair[0])
		_gfx(pair[1])
		main.call("go", "game", 5, false)
		await _wait(1.5)
		await _shot("g_%s_q%d" % [pair[0], pair[1]])
	_map("gudang")
	_gfx(2)
	main.call("go", "game", 3, false)
	await _wait(1.2)
	var g := _screen()
	g.call("_do_move", Vector2i.LEFT)
	await _wait(0.3)
	g.call("_request_hint")
	await _wait(1.0)
	await _shot("hint_applied")
	g.call("_undo")
	await _wait(0.3)
	for ch in (load("res://scripts/levels.gd") as GDScript).call("get_solution", 3):
		g.call("_do_move", {"u": Vector2i.UP, "d": Vector2i.DOWN, "l": Vector2i.LEFT, "r": Vector2i.RIGHT}[ch])
		await _wait(0.13)
	await _wait(1.4)
	await _shot("win")
	# token habis
	settings.set("hint_tokens", 0)
	main.call("go", "game", 6, false)
	await _wait(1.0)
	_screen().call("_request_hint")
	await _wait(0.6)
	await _shot("no_tokens")
	main.call("go", "game", {"level": 3, "edit": true}, false)
	await _wait(1.0)
	await _shot("layout_editor")
	settings.set("theme_mode", 2)
	_map("salju")
	main.call("go", "game", 4, false)
	await _wait(1.2)
	await _shot("dark_snow")
	quit()
