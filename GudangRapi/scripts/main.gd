class_name Main
extends Control
## Pengatur layar: menu, pilih level, permainan, pengaturan, dan editor tata letak. Transisi memudar.

var _screen: Control
var _bg := ColorRect.new()
var _fade := ColorRect.new()
var _current := ""
var _arg: Variant = null
var _dark := false
var _map := ""
var _gfx := -1
var _busy := false


func _ready() -> void:
	get_tree().set_quit_on_go_back(false)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.color = Color(0, 0, 0, 0)
	layer.add_child(_fade)
	Settings.changed.connect(_on_settings_changed)
	_apply_theme()
	go("menu", null, false)


func _apply_theme() -> void:
	_dark = Settings.is_dark()
	_map = Settings.map_id
	Pal.use(_dark, _map)
	theme = UiTheme.build()
	_bg.color = Pal.col("bg")
	RenderingServer.set_default_clear_color(Pal.col("bg"))
	_apply_gfx()


## Grafik: anti-aliasing 2D (MSAA) mengikuti pilihan Rendah / Menengah / Tinggi.
func _apply_gfx() -> void:
	if _gfx == Settings.graphics:
		return
	_gfx = Settings.graphics
	var vp := get_viewport()
	match _gfx:
		Settings.Gfx.HIGH:
			vp.msaa_2d = Viewport.MSAA_4X
		Settings.Gfx.MID:
			vp.msaa_2d = Viewport.MSAA_2X
		_:
			vp.msaa_2d = Viewport.MSAA_DISABLED


func _on_settings_changed() -> void:
	_apply_gfx()
	if Settings.is_dark() != _dark or Settings.map_id != _map:
		_apply_theme()
		if _screen and _screen.has_method("rebuild"):
			_screen.call("rebuild")


func go(screen_name: String, arg: Variant = null, animate := true) -> void:
	if _busy:
		return
	var mul := Settings.anim_mul()
	if animate and mul > 0.0 and _screen != null:
		_busy = true
		_fade.color = Color(Pal.col("bg"), 0.0)
		var t := create_tween()
		t.tween_property(_fade, "color:a", 1.0, 0.14 * mul)
		await t.finished
		_swap(screen_name, arg)
		var t2 := create_tween()
		t2.tween_property(_fade, "color:a", 0.0, 0.18 * mul)
		_busy = false
	else:
		_swap(screen_name, arg)


func _swap(screen_name: String, arg: Variant) -> void:
	if _screen:
		_screen.queue_free()
	_current = screen_name
	_arg = arg
	var s: Control
	match screen_name:
		"levels":
			s = LevelSelectScreen.new()
		"settings":
			s = SettingsScreen.new()
		"shop":
			s = ShopScreen.new()
		"game":
			var g := GameScreen.new()
			if arg is Dictionary:
				g.level = int((arg as Dictionary).get("level", Settings.current_level))
				g.edit_layout = bool((arg as Dictionary).get("edit", false))
			else:
				g.level = Settings.current_level if arg == null else int(arg)
			s = g
		_:
			s = MenuScreen.new()
	s.set("main", self)
	_screen = s
	add_child(s)


## Jarak aman dari poni/notch dan bilah navigasi, dalam satuan kanvas.
func safe_insets() -> Vector4:
	if not OS.has_feature("mobile"):
		return Vector4.ZERO
	var win := DisplayServer.window_get_size()
	var safe := DisplayServer.get_display_safe_area()
	if win.x <= 0 or safe.size.x <= 0:
		return Vector4.ZERO
	var k := get_viewport_rect().size.x / float(win.x)
	return Vector4(
		maxf(0.0, safe.position.x * k), maxf(0.0, safe.position.y * k),
		maxf(0.0, (win.x - safe.end.x) * k), maxf(0.0, (win.y - safe.end.y) * k))


## Wadah dengan margin standar + area aman, dipakai semua layar.
func make_margin(target: Control, extra := 28) -> MarginContainer:
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var ins := safe_insets()
	m.add_theme_constant_override("margin_left", extra + int(ins.x))
	m.add_theme_constant_override("margin_top", extra + int(ins.y))
	m.add_theme_constant_override("margin_right", extra + int(ins.z))
	m.add_theme_constant_override("margin_bottom", extra + int(ins.w))
	target.add_child(m)
	return m


func back() -> void:
	if _screen and _screen.has_method("on_back") and bool(_screen.call("on_back")):
		return
	if _current == "menu":
		Settings.save()
		get_tree().quit()
	else:
		go("menu")


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:
			back()
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST:
			Settings.save()


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and (e as InputEventKey).pressed and (e as InputEventKey).keycode == KEY_ESCAPE:
		back()
		get_viewport().set_input_as_handled()
