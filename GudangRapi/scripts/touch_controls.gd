class_name TouchControls
extends Control
## Tombol panah bulat ala gamepad (susunan berlian) yang posisinya bisa diatur sendiri.
## Mode edit: seret ke mana saja; ukuran & kepekatan diatur dari panel. Posisi disimpan sebagai pecahan layar.

signal direction(d: Vector2i)
signal layout_changed

const ITEMS := ["pad"]
const LABELS := {"pad": "Panah"}
const PAD_BASE := 104.0   # diameter satu tombol pada ukuran 1.0
const SPREAD := 0.9       # jarak tombol ke pusat pad, dalam diameter tombol

var edit_mode := false:
	set(v):
		edit_mode = v
		_refresh()
var _items: Dictionary = {}
var _handles: Dictionary = {}
var _buttons: Dictionary = {}
var _hold_dir := Vector2i.ZERO
var _hold_timer := Timer.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hold_timer.one_shot = false
	_hold_timer.timeout.connect(_on_hold_tick)
	add_child(_hold_timer)
	_build()
	resized.connect(_place_all)
	Settings.changed.connect(_refresh)
	_refresh()


func _build() -> void:
	var pad := Control.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for d: String in ["up", "left", "down", "right"]:
		var b := PadButton.new()
		b.kind = d
		b.button_down.connect(_dir_down.bind(_vec(d)))
		b.button_up.connect(_dir_up)
		pad.add_child(b)
		_buttons[d] = b
	var wrap := Control.new()
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(pad)
	add_child(wrap)
	var h := EditHandle.new()
	h.key = "pad"
	h.label = LABELS["pad"]
	h.owner_controls = self
	wrap.add_child(h)
	_items["pad"] = wrap
	_handles["pad"] = h


func _vec(d: String) -> Vector2i:
	return {"up": Vector2i.UP, "down": Vector2i.DOWN, "left": Vector2i.LEFT, "right": Vector2i.RIGHT}[d]


func _dir_down(d: Vector2i) -> void:
	_hold_dir = d
	direction.emit(d)
	_hold_timer.start(0.3)


func _dir_up() -> void:
	_hold_dir = Vector2i.ZERO
	_hold_timer.stop()


func _on_hold_tick() -> void:
	if _hold_dir == Vector2i.ZERO:
		_hold_timer.stop()
		return
	direction.emit(_hold_dir)
	_hold_timer.start(0.13)


func stop_hold() -> void:
	_dir_up()


func _refresh() -> void:
	if _items.is_empty():
		return
	var b := PAD_BASE * Settings.control_scale
	var spread := b * SPREAD
	var total := spread * 2.0 + b
	var wrap: Control = _items["pad"]
	var pad: Control = wrap.get_child(0)
	pad.size = Vector2(total, total)
	var dirs := {"up": Vector2(0, -1), "down": Vector2(0, 1), "left": Vector2(-1, 0), "right": Vector2(1, 0)}
	for d: String in dirs:
		var btn: PadButton = _buttons[d]
		btn.custom_minimum_size = Vector2(b, b)
		btn.size = Vector2(b, b)
		btn.position = Vector2(total, total) / 2.0 + (dirs[d] as Vector2) * spread - Vector2(b, b) / 2.0
	wrap.size = pad.size
	var h: EditHandle = _handles["pad"]
	h.size = wrap.size
	h.visible = edit_mode
	var hidden := Settings.control_mode == Settings.ControlMode.SWIPE_ONLY
	wrap.visible = (not hidden) or edit_mode
	pad.modulate.a = 0.3 if (edit_mode and hidden) else Settings.control_opacity
	_place_all()


func _place_all() -> void:
	for k: String in ITEMS:
		_place(k)
	layout_changed.emit()


func _place(k: String) -> void:
	var wrap: Control = _items[k]
	var frac: Vector2 = Settings.layout.get(k, Vector2(0.5, 0.84))
	var center := frac * size
	var pos := center - wrap.size / 2.0
	pos.x = clampf(pos.x, 6.0, maxf(6.0, size.x - wrap.size.x - 6.0))
	pos.y = clampf(pos.y, 6.0, maxf(6.0, size.y - wrap.size.y - 6.0))
	wrap.position = pos


func move_item(k: String, delta: Vector2) -> void:
	var wrap: Control = _items[k]
	var center := wrap.position + wrap.size / 2.0 + delta
	Settings.layout[k] = (center / size).clamp(Vector2.ZERO, Vector2.ONE)
	_place(k)
	layout_changed.emit()


## Batas atas tombol yang ada di bagian bawah layar (dipakai untuk menentukan luas papan).
func top_of_bottom_group() -> float:
	var top := size.y
	for k: String in ITEMS:
		var wrap: Control = _items[k]
		if not wrap.visible:
			continue
		var r := wrap.get_rect()
		if r.get_center().y > size.y * 0.5:
			top = minf(top, r.position.y)
	return top


class EditHandle extends Control:
	var key := ""
	var label := ""
	var owner_controls: TouchControls
	var _drag := false
	var _t := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_MOVE

	func _process(delta: float) -> void:
		if visible:
			_t += delta
			queue_redraw()

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			_drag = (e as InputEventMouseButton).pressed
			if _drag:
				Sfx.play("click")
			else:
				Settings.save()
			accept_event()
		elif e is InputEventMouseMotion and _drag:
			owner_controls.move_item(key, (e as InputEventMouseMotion).relative)
			accept_event()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size).grow(4)
		draw_rect(r, Color(Pal.col("accent"), 0.12 if not _drag else 0.22))
		var col := Pal.col("accent")
		var dash := 14.0
		var off := fmod(_t * 30.0, dash * 2)
		var edges := [[r.position, Vector2(r.end.x, r.position.y)], [Vector2(r.end.x, r.position.y), r.end], [r.end, Vector2(r.position.x, r.end.y)], [Vector2(r.position.x, r.end.y), r.position]]
		for e: Array in edges:
			var a: Vector2 = e[0]
			var b: Vector2 = e[1]
			var length := a.distance_to(b)
			var dir := (b - a).normalized()
			var s := -off
			while s < length:
				var s0 := maxf(s, 0.0)
				var s1 := minf(s + dash, length)
				if s1 > s0:
					draw_line(a + dir * s0, a + dir * s1, col, 3.0)
				s += dash * 2
		var font := get_theme_default_font()
		var fs := 22
		var ts := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		var tag := Rect2(Vector2(0, -ts.y - 12), ts + Vector2(16, 8))
		draw_rect(tag, col)
		draw_string(font, tag.position + Vector2(8, ts.y - 1), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
