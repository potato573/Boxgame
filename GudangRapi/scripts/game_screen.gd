class_name GameScreen
extends Control
## Layar permainan: papan, info langkah, tombol yang bisa diatur, ketuk-untuk-jalan, geser, petunjuk, layar menang.
## Dengan edit_layout = true layar ini menjadi editor tata letak tombol.

const HELP := "Dorong kotak ke lingkaran merah. Ketuk petak, geser, atau pakai tombol."
const FREE_HINT_LEVELS := 3
const HINT_MAX_STEPS := 60
const SOLVER_CAP := 250_000

var main: Main
var level := 0
var edit_layout := false

var game := Sokoban.new()
var board: Board
var controls: TouchControls
var _root: Control
var _area: Control
var _header: Control
var _level_lbl: Label
var _moves_lbl: Label
var _count_lbl: Label
var _par_lbl: Label
var _msg: Label
var _prev: Button
var _undo_btn: Button
var _hint_btn: Button
var _next: Button
var _overlay: Control
var _status := ""
var _status_until := 0

var _walk: Array[Vector2i] = []
var _walk_timer := Timer.new()
var _press_pos := Vector2.ZERO
var _pressing := false
var _last_pushed := false

var _hint := ""
var _thread: Thread
var _solve_path := ""
var _won := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_walk_timer.timeout.connect(_walk_step)
	add_child(_walk_timer)
	rebuild()
	resized.connect(_relayout_deferred)


func _exit_tree() -> void:
	if _thread and _thread.is_started():
		Solver.cancel = true
		_thread.wait_to_finish()
		Solver.cancel = false
	Settings.save()


func rebuild() -> void:
	if _root:
		_root.queue_free()
	_overlay = null
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_area = Control.new()
	_area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_area.mouse_filter = Control.MOUSE_FILTER_STOP
	_area.gui_input.connect(_on_area_input)
	_root.add_child(_area)
	board = Board.new()
	_area.add_child(board)

	var m := main.make_margin(_root, 20)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("margin_bottom", 0)
	m.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	m.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_header = _build_edit_panel() if edit_layout else _build_header()
	m.add_child(_header)
	_header.resized.connect(_relayout_deferred)

	_msg = Label.new()
	_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_msg.theme_type_variation = "MutedLabel"
	_msg.add_theme_font_size_override("font_size", 25)
	_msg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_msg)

	controls = TouchControls.new()
	controls.edit_mode = edit_layout
	controls.direction.connect(_on_dir)
	controls.layout_changed.connect(_relayout_deferred)
	_root.add_child(controls)
	load_level(level, true)


# ---------------- Susunan layar ----------------

func _build_header() -> Control:
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 12)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 10)
	v.add_child(top)
	var menu := IconButton.make("menu", "", Vector2(80, 80))
	menu.focus_mode = Control.FOCUS_NONE
	menu.pressed.connect(func() -> void: main.go("menu"))
	top.add_child(menu)
	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_theme_constant_override("separation", -6)
	tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(tv)
	var name_lbl := Label.new()
	name_lbl.text = "Push Box Puzzle"
	name_lbl.theme_type_variation = "MutedLabel"
	name_lbl.add_theme_font_size_override("font_size", 24)
	tv.add_child(name_lbl)
	_level_lbl = Label.new()
	_level_lbl.add_theme_font_size_override("font_size", 44)
	tv.add_child(_level_lbl)
	_prev = IconButton.make("back", "", Vector2(80, 80))
	_prev.focus_mode = Control.FOCUS_NONE
	_prev.pressed.connect(func() -> void: load_level(level - 1))
	top.add_child(_prev)
	_next = IconButton.make("next", "", Vector2(80, 80))
	_next.focus_mode = Control.FOCUS_NONE
	_next.pressed.connect(func() -> void: load_level(level + 1))
	top.add_child(_next)
	var gear := IconButton.make("gear", "", Vector2(80, 80))
	gear.focus_mode = Control.FOCUS_NONE
	gear.pressed.connect(func() -> void: main.go("settings"))
	top.add_child(gear)

	var stats := HBoxContainer.new()
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats.add_theme_constant_override("separation", 10)
	v.add_child(stats)
	_moves_lbl = _stat(stats, "Langkah")
	_count_lbl = _stat(stats, "Beres")
	_par_lbl = _stat(stats, "Target")

	# Tombol aksi di atas, jauh dari jempol yang sedang menjalankan karakter, supaya tidak tertekan tanpa sengaja.
	var acts := HBoxContainer.new()
	acts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	acts.add_theme_constant_override("separation", 10)
	v.add_child(acts)
	_undo_btn = _action(acts, "undo", "Mundur", _undo)
	_action(acts, "reset", "Ulangi", _reset)
	_hint_btn = _action(acts, "hint", "Petunjuk", _request_hint)
	return v


func _action(parent: Control, icon: String, label: String, cb: Callable) -> IconButton:
	var b := IconButton.make(icon, label, Vector2(0, 76), false)
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 24)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _stat(parent: Control, title: String) -> Label:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := UiTheme.card(16, 16)
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	p.add_theme_stylebox_override("panel", sb)
	parent.add_child(p)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(h)
	var t := Label.new()
	t.text = title
	t.theme_type_variation = "MutedLabel"
	t.add_theme_font_size_override("font_size", 22)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(t)
	var val := Label.new()
	val.add_theme_font_size_override("font_size", 34)
	h.add_child(val)
	return val


func _build_edit_panel() -> Control:
	var p := PanelContainer.new()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	var t := Label.new()
	t.text = "Atur Tata Letak"
	t.add_theme_font_size_override("font_size", 40)
	v.add_child(t)
	var info := Label.new()
	info.text = "Seret kotak bergaris ke posisi yang nyaman untuk jempolmu."
	info.theme_type_variation = "MutedLabel"
	info.add_theme_font_size_override("font_size", 22)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(info)
	_edit_slider(v, "Ukuran", 0.6, 1.6, Settings.control_scale, func(x: float) -> void: Settings.control_scale = x)
	_edit_slider(v, "Kepekatan", 0.25, 1.0, Settings.control_opacity, func(x: float) -> void: Settings.control_opacity = x)
	var presets := HBoxContainer.new()
	presets.add_theme_constant_override("separation", 8)
	v.add_child(presets)
	for pair: Array in [["kiri", "Kidal"], ["tengah", "Tengah"], ["kanan", "Kanan"]]:
		var b := Button.new()
		b.text = pair[1]
		b.custom_minimum_size = Vector2(0, 64)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 24)
		b.pressed.connect(func() -> void:
			Sfx.play("click")
			Settings.apply_preset(pair[0])
			rebuild())
		presets.add_child(b)
	var mode := OptionButton.new()
	for it: String in ["Tombol + geser", "Geser saja", "Tombol saja"]:
		mode.add_item(it)
	mode.selected = Settings.control_mode
	mode.custom_minimum_size = Vector2(0, 64)
	mode.add_theme_font_size_override("font_size", 24)
	mode.item_selected.connect(func(i: int) -> void:
		Settings.control_mode = i
		Settings.set_and_save())
	v.add_child(mode)
	var done := Button.new()
	done.text = "Selesai"
	done.theme_type_variation = "PrimaryButton"
	done.custom_minimum_size = Vector2(0, 76)
	done.pressed.connect(func() -> void:
		Sfx.play("click")
		Settings.save()
		main.go("settings"))
	v.add_child(done)
	return p


func _edit_slider(parent: Control, label: String, lo: float, hi: float, value: float, setter: Callable) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	parent.add_child(h)
	var l := Label.new()
	l.text = label
	l.custom_minimum_size = Vector2(170, 0)
	l.add_theme_font_size_override("font_size", 26)
	h.add_child(l)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = 0.05
	s.value = value
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.custom_minimum_size = Vector2(0, 48)
	h.add_child(s)
	s.value_changed.connect(func(x: float) -> void:
		setter.call(x)
		Settings.changed.emit())
	s.drag_ended.connect(func(_c: bool) -> void: Settings.save())


func _relayout_deferred() -> void:
	_relayout.call_deferred()


func _relayout() -> void:
	if not is_instance_valid(_header) or game.width == 0:
		return
	var w := size.x
	var top := _header.get_global_rect().end.y - global_position.y + 12.0
	var bottom := controls.top_of_bottom_group() - 8.0
	var ins := main.safe_insets()
	bottom = minf(bottom, size.y - ins.w - 12.0)
	var msg_h := 72.0
	_msg.position = Vector2(24, bottom - msg_h)
	_msg.size = Vector2(w - 48, msg_h)
	var rect := Rect2(Vector2(16, top), Vector2(w - 32, maxf(120.0, bottom - msg_h - top - 4)))
	board.fit(rect)


# ---------------- Alur level ----------------

func load_level(n: int, intro := true) -> void:
	_stop_walk()
	if controls:
		controls.stop_hold()
	level = clampi(n, 0, Levels.count() - 1)
	Settings.current_level = level
	Settings.save()
	game.load_map(Levels.get_map(level))
	board.setup(game, intro)
	_won = false
	_hint = ""
	_close_overlay()
	_relayout_deferred()
	_update_ui()


func _update_ui() -> void:
	if _level_lbl:
		_level_lbl.text = "Level %d" % (level + 1)
		_moves_lbl.text = str(game.moves)
		_count_lbl.text = "%d/%d" % [game.on_goal_count(), game.boxes.size()]
		var par := Levels.get_par(level)
		_par_lbl.text = str(par) if par > 0 else "-"
		_prev.disabled = level <= 0
		_next.disabled = level >= mini(Settings.unlocked, Levels.count() - 1)
	if is_instance_valid(_undo_btn):
		_undo_btn.disabled = game.history.is_empty()
		_hint_btn.disabled = _won or _thread != null
		_hint_btn.text = "Petunjuk" if _hint_free() else "Petunjuk  %d" % Settings.hint_tokens
	var warn := not _won and game.stuck()
	if Time.get_ticks_msec() < _status_until:
		_msg.text = _status
	elif warn:
		_msg.text = "Ada kotak tersangkut di sudut. Tekan Mundur."
	elif edit_layout:
		_msg.text = "Seret tombol panah ke tempat yang paling nyaman, lalu tekan Selesai."
	elif level < FREE_HINT_LEVELS or not Settings.tutorial_done:
		_msg.text = HELP
	else:
		_msg.text = ""
	_msg.theme_type_variation = &"" if warn else &"MutedLabel"


func _say(text: String, sec := 3.0) -> void:
	_status = text
	_status_until = Time.get_ticks_msec() + int(sec * 1000)
	_update_ui()
	get_tree().create_timer(sec + 0.05).timeout.connect(func() -> void:
		if is_instance_valid(self):
			_update_ui())


func _do_move(d: Vector2i) -> bool:
	if _won or edit_layout or _overlay != null:
		return false
	var res := game.try_move(d)
	board.animate_move(res)
	_last_pushed = bool(res["ok"]) and int(res["box"]) >= 0
	if bool(res["ok"]):
		_advance_hint(d)
		if game.moves == 1 and _status_until > 0:
			_status_until = 0
	_update_ui()
	if game.is_won():
		_on_win()
	return bool(res["ok"])


func _undo() -> void:
	_stop_walk()
	if _overlay and not _won:
		return
	if game.undo():
		_close_overlay()
		_won = false
		_hint = ""
		board.clear_hint()
		board.animate_undo()
		_update_ui()


func _reset() -> void:
	Sfx.play("undo", 0.0, 0.8)
	load_level(level, true)


func _on_dir(d: Vector2i) -> void:
	_stop_walk()
	_do_move(d)


# ---------------- Sentuh, geser, keyboard ----------------

func _on_area_input(e: InputEvent) -> void:
	if edit_layout or _overlay != null:
		return
	var swipe_ok := Settings.control_mode != Settings.ControlMode.BUTTONS_ONLY
	# Satu geseran = satu langkah. Angkat jari, lalu geser lagi untuk langkah berikutnya.
	if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var mb := e as InputEventMouseButton
		if mb.pressed:
			_pressing = true
			_press_pos = mb.position
		elif _pressing:
			_pressing = false
			var delta := mb.position - _press_pos
			if delta.length() >= 28.0:
				if swipe_ok:
					_stop_walk()
					_do_move(_dir_of(delta))
			else:
				_tap(board.cell_at(mb.global_position))


func _dir_of(delta: Vector2) -> Vector2i:
	if absf(delta.x) > absf(delta.y):
		return Vector2i(signi(int(delta.x)), 0)
	return Vector2i(0, signi(int(delta.y)))


func _tap(cell: Vector2i) -> void:
	_stop_walk()
	var diff := cell - game.player
	if absi(diff.x) + absi(diff.y) == 1:
		_do_move(diff)
		return
	_walk = game.walk_path(cell)
	if not _walk.is_empty():
		var mul := Settings.anim_mul()
		_walk_timer.start(0.05 if mul <= 0.0 else 0.09 * maxf(mul, 0.6))


func _walk_step() -> void:
	if _walk.is_empty() or _won:
		_stop_walk()
		return
	var d: Vector2i = _walk.pop_front()
	if not _do_move(d):
		_stop_walk()



func _stop_walk() -> void:
	_walk.clear()
	_walk_timer.stop()


func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventKey) or not (e as InputEventKey).pressed:
		return
	var k := (e as InputEventKey).keycode
	var dirs := {KEY_UP: Vector2i.UP, KEY_W: Vector2i.UP, KEY_DOWN: Vector2i.DOWN, KEY_S: Vector2i.DOWN,
		KEY_LEFT: Vector2i.LEFT, KEY_A: Vector2i.LEFT, KEY_RIGHT: Vector2i.RIGHT, KEY_D: Vector2i.RIGHT}
	if dirs.has(k):
		_stop_walk()
		_do_move(dirs[k])
	elif k == KEY_Z or k == KEY_BACKSPACE:
		_undo()
	elif k == KEY_R and not (e as InputEventKey).echo:
		_reset()
	elif k == KEY_H and not (e as InputEventKey).echo:
		_request_hint()
	elif (k == KEY_ENTER or k == KEY_SPACE) and _won:
		_next_level()
	else:
		return
	get_viewport().set_input_as_handled()


# ---------------- Menang ----------------

func _on_win() -> void:
	_won = true
	_stop_walk()
	controls.stop_hold()
	board.clear_hint()
	var par := Levels.get_par(level)
	var rw := Settings.record_win(level, game.moves, par)
	var star := int(rw["stars"])
	if level >= FREE_HINT_LEVELS - 1 and not Settings.tutorial_done:
		Settings.tutorial_done = true
		Settings.save()
	Ads.level_completed(level)
	_update_ui()
	var mul := Settings.anim_mul()
	await get_tree().create_timer(0.15 * mul + 0.05).timeout
	if not _won or not is_inside_tree():
		return
	board.celebrate()
	await get_tree().create_timer(0.55 * mul + 0.05).timeout
	if not _won or not is_inside_tree():
		return
	_show_win(star, par, int(rw["coins"]))


func _show_win(star: int, par: int, coins_gain := 0) -> void:
	var last := level >= Levels.count() - 1
	var card := _open_overlay()
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 14)
	card.add_child(v)
	var t := Label.new()
	t.text = "Rapi!" if not last else "Semua beres!"
	t.add_theme_font_size_override("font_size", 76)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var row := StarRow.new()
	row.got = star
	row.custom_minimum_size = Vector2(420, 120)
	v.add_child(row)
	var info := Label.new()
	info.text = "Level %d selesai dalam %d langkah" % [level + 1, game.moves]
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(info)
	if coins_gain > 0:
		var cr := HBoxContainer.new()
		cr.alignment = BoxContainer.ALIGNMENT_CENTER
		cr.add_theme_constant_override("separation", 8)
		var ic := IconButton.make("coin", "+%d koin" % coins_gain, Vector2(0, 56), false)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic.flat = true
		ic.focus_mode = Control.FOCUS_NONE
		cr.add_child(ic)
		v.add_child(cr)
		Sfx.play("goal", 0.0, 1.3)
	var sub := Label.new()
	var best := int(Settings.best_moves.get(str(level), game.moves))
	sub.text = ("Target %d  ·  Terbaik %d" % [par, best]) if par > 0 else "Terbaik %d" % best
	if star < 3 and par > 0:
		sub.text += "\nSelesaikan dalam %d langkah untuk 3 bintang" % par
	sub.theme_type_variation = "MutedLabel"
	sub.add_theme_font_size_override("font_size", 24)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	v.add_child(h)
	var again := IconButton.make("reset", "Ulangi", Vector2(0, 92))
	again.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	again.pressed.connect(func() -> void: load_level(level))
	h.add_child(again)
	var go := Button.new()
	go.text = "Lanjut" if not last else "Menu"
	go.theme_type_variation = "PrimaryButton"
	go.custom_minimum_size = Vector2(0, 92)
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go.pressed.connect(_next_level)
	h.add_child(go)
	go.grab_focus()
	row.play()


func _next_level() -> void:
	if not _won:
		return
	Sfx.play("click")
	if level >= Levels.count() - 1:
		main.go("menu")
		return
	if Ads.should_show_interstitial():
		_close_overlay()
		Ads.show_interstitial()
		await Ads.interstitial_done
		if not is_inside_tree():
			return
	load_level(level + 1)


# ---------------- Petunjuk ----------------

func _request_hint() -> void:
	if _won or edit_layout or _thread != null or _overlay != null:
		return
	_stop_walk()
	Sfx.play("click")
	if not _hint_free() and Settings.hint_tokens <= 0:
		_offer_shop()
		return
	var data := Solver.pack(game)
	_solve_path = game.path_letters
	_thread = Thread.new()
	_thread.start(func() -> String:
		return Solver.solve(int(data["w"]), int(data["h"]), data["blocked"], data["goals"], data["boxes"], int(data["player"]), SOLVER_CAP))
	_status = "Mencari petunjuk…"
	_status_until = Time.get_ticks_msec() + 60_000
	_update_ui()


func _process(_delta: float) -> void:
	if _thread and _thread.is_started() and not _thread.is_alive():
		var r: String = _thread.wait_to_finish()
		_thread = null
		_status_until = 0
		_on_solved(r)


func _on_solved(r: String) -> void:
	if game.path_letters != _solve_path or _won:
		_update_ui()
		return
	var letters := r
	if r == "?":
		# Terlalu rumit dihitung di HP: pakai solusi bawaan jika langkahmu masih sejalan dengannya.
		var sol := Levels.get_solution(level)
		if sol.begins_with(game.path_letters):
			letters = sol.substr(game.path_letters.length())
		else:
			_say("Petunjuk untuk posisi ini terlalu rumit. Tekan Ulangi, lalu Petunjuk.", 4.0)
			return
	if letters == "":
		Sfx.play("bump")
		_say("Posisi ini sudah buntu. Tekan Mundur beberapa kali.", 4.0)
		return
	letters = _until_first_push(letters)
	if not _hint_free():
		Settings.hint_tokens -= 1
		Settings.save()
	_apply_hint(letters)
	_update_ui()


func _hint_free() -> bool:
	return level < FREE_HINT_LEVELS


## Petunjuk berhenti tepat setelah langkah yang pertama kali mendorong kotak.
func _until_first_push(letters: String) -> String:
	var sim := game.clone()
	for i in mini(letters.length(), HINT_MAX_STEPS):
		var res := sim.try_move(Sokoban.DIRS[letters[i]])
		if not bool(res["ok"]):
			return letters.substr(0, i)
		if int(res["box"]) >= 0:
			return letters.substr(0, i + 1)
	return letters.substr(0, HINT_MAX_STEPS)


func _offer_shop() -> void:
	var card := _open_overlay()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	card.add_child(v)
	var t := Label.new()
	t.text = "Token habis"
	t.add_theme_font_size_override("font_size", 52)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var b := Label.new()
	b.text = "Dapatkan token petunjuk di Toko dengan koin atau nonton iklan."
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.theme_type_variation = "MutedLabel"
	b.custom_minimum_size = Vector2(440, 0)
	v.add_child(b)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	v.add_child(h)
	var no := Button.new()
	no.text = "Nanti"
	no.custom_minimum_size = Vector2(0, 84)
	no.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	no.pressed.connect(func() -> void:
		Sfx.play("click")
		_close_overlay())
	h.add_child(no)
	var yes := IconButton.make("shop", "Ke Toko", Vector2(0, 84))
	yes.theme_type_variation = "PrimaryButton"
	yes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	yes.pressed.connect(func() -> void:
		Sfx.play("click")
		main.go("shop"))
	h.add_child(yes)
	yes.grab_focus()


func _apply_hint(letters: String) -> void:
	_hint = letters
	board.show_hint(_hint)
	Sfx.play("hint")
	_say("Ikuti panah biru.", 2.5)


func _advance_hint(d: Vector2i) -> void:
	if _hint == "":
		return
	if Sokoban.DIRS[_hint[0]] == d:
		_hint = _hint.substr(1)
	else:
		_hint = ""
	board.show_hint(_hint)


# ---------------- Lapisan dialog ----------------

func _open_overlay() -> PanelContainer:
	_close_overlay()
	_overlay = ColorRect.new()
	(_overlay as ColorRect).color = Color(0.04, 0.12, 0.14, 0.0)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(minf(size.x - 60, 560), 0)
	card.add_theme_stylebox_override("panel", UiTheme.card(28, 32))
	center.add_child(card)
	var mul := Settings.anim_mul()
	var t := _overlay.create_tween()
	t.tween_property(_overlay, "color:a", 0.72, 0.2 * mul + 0.001)
	card.pivot_offset = Vector2(card.custom_minimum_size.x / 2, 200)
	if mul > 0.0:
		card.scale = Vector2(0.85, 0.85)
		card.modulate.a = 0.0
		var ct := card.create_tween().set_parallel(true)
		ct.tween_property(card, "scale", Vector2.ONE, 0.3 * mul).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		ct.tween_property(card, "modulate:a", 1.0, 0.2 * mul)
	controls.stop_hold()
	return card


func _close_overlay() -> void:
	if _overlay:
		_overlay.queue_free()
		_overlay = null


func on_back() -> bool:
	if _overlay and not _won:
		_close_overlay()
		return true
	if edit_layout:
		Settings.save()
		main.go("settings")
		return true
	return false


class StarRow extends Control:
	var got := 0
	var _shown: Array[float] = [0.0, 0.0, 0.0]

	func play() -> void:
		var mul := Settings.anim_mul()
		if mul <= 0.0:
			_shown = [1.0, 1.0, 1.0]
			queue_redraw()
			return
		var t := create_tween()
		for i in 3:
			t.tween_method(func(x: float) -> void:
				_shown[i] = x
				queue_redraw(), 0.0, 1.0, 0.28 * mul).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			if i < got:
				t.tween_callback(func() -> void: Sfx.play("goal", 0.0, 1.0 + i * 0.15))

	func _draw() -> void:
		var r := minf(size.y * 0.42, 48.0)
		for i in 3:
			var c := Vector2(size.x / 2 + (i - 1) * r * 2.4, size.y / 2 + (-10.0 if i == 1 else 6.0))
			IconButton.draw_star(self, c, r, Pal.col("line"))
			if i < got and _shown[i] > 0.0:
				IconButton.draw_star(self, c, r * _shown[i], Pal.col("star"))
