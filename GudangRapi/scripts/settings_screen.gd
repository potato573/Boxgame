class_name SettingsScreen
extends Control
## Pengaturan suara, tampilan, kontrol, dan data. Semua langsung tersimpan.

var main: Main
var _reset_armed := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rebuild()


func _exit_tree() -> void:
	Settings.save()


func rebuild() -> void:
	for c in get_children():
		c.queue_free()
	var m := main.make_margin(self, 24)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 14)
	m.add_child(outer)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	outer.add_child(head)
	var back := IconButton.make("back", "", Vector2(84, 80))
	back.pressed.connect(func() -> void: main.go("menu"))
	head.add_child(back)
	var t := Label.new()
	t.text = "Pengaturan"
	t.add_theme_font_size_override("font_size", 44)
	head.add_child(t)

	var scroll := DragScroll.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 12)
	scroll.add_child(v)

	_section(v, "Suara")
	_slider(v, "Musik", Settings.music_volume, func(x: float) -> void:
		Settings.music_volume = x, "")
	_slider(v, "Efek suara", Settings.sfx_volume, func(x: float) -> void:
		Settings.sfx_volume = x, "goal")

	_section(v, "Tampilan")
	_option(v, "Tema", ["Ikuti HP", "Terang", "Gelap"], Settings.theme_mode, func(i: int) -> void:
		Settings.theme_mode = i
		Settings.set_and_save())
	_option(v, "Animasi", ["Mati", "Normal", "Cepat"], Settings.anim_speed, func(i: int) -> void:
		Settings.anim_speed = i
		Settings.set_and_save())
	_option(v, "Grafik", ["Rendah", "Menengah", "Tinggi"], Settings.graphics, func(i: int) -> void:
		Settings.graphics = i
		Settings.set_and_save())
	var gnote := Label.new()
	gnote.theme_type_variation = "MutedLabel"
	gnote.add_theme_font_size_override("font_size", 21)
	gnote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gnote.text = "Rendah: ringan dan sederhana.  Menengah: bayangan, kilau, dekorasi peta, cincin efek.  Tinggi: tepi halus (MSAA), bayangan sudut, jejak bola, kilatan kotak, partikel suasana, getar layar. Jika HP terasa berat, turunkan."
	v.add_child(gnote)

	_section(v, "Kontrol")
	_option(v, "Cara main", ["Tombol + geser", "Geser saja", "Tombol saja"], Settings.control_mode, func(i: int) -> void:
		Settings.control_mode = i
		Settings.set_and_save())
	_toggle(v, "Getar", Settings.vibrate, func(on: bool) -> void:
		Settings.vibrate = on
		Settings.set_and_save()
		Settings.buzz(30))
	var lay := IconButton.make("layout", "Atur Tata Letak Tombol", Vector2(0, 88))
	lay.pressed.connect(func() -> void: main.go("game", {"level": Settings.current_level, "edit": true}))
	v.add_child(lay)

	_section(v, "Data")
	var reset := Button.new()
	reset.text = "Hapus progres"
	reset.custom_minimum_size = Vector2(0, 84)
	reset.pressed.connect(func() -> void:
		Sfx.play("click")
		if not _reset_armed:
			_reset_armed = true
			reset.text = "Yakin? Ketuk sekali lagi"
			reset.add_theme_color_override("font_color", Pal.col("accent"))
			get_tree().create_timer(3.0).timeout.connect(func() -> void:
				if is_instance_valid(reset):
					_reset_armed = false
					reset.text = "Hapus progres"
					reset.remove_theme_color_override("font_color"))
		else:
			Settings.reset_progress()
			reset.text = "Progres dihapus"
			_reset_armed = false)
	v.add_child(reset)

	var info := Label.new()
	info.theme_type_variation = "MutedLabel"
	info.add_theme_font_size_override("font_size", 22)
	var ad_txt := {"admob": "AdMob aktif", "contoh": "iklan contoh (build debug)", "mati": "tidak ada"}[Ads.mode()] as String
	info.text = "Iklan: %s\nVersi %s" % [ad_txt, ProjectSettings.get_setting("application/config/version", "1.0")]
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(info)


func _section(parent: Control, text: String) -> void:
	var l := Label.new()
	l.text = text.to_upper()
	l.theme_type_variation = "MutedLabel"
	l.add_theme_font_size_override("font_size", 24)
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_top", 12)
	pad.add_theme_constant_override("margin_left", 8)
	pad.add_child(l)
	parent.add_child(pad)


func _card(parent: Control, label: String) -> HBoxContainer:
	var p := PanelContainer.new()
	parent.add_child(p)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	p.add_child(h)
	var l := Label.new()
	l.text = label
	l.custom_minimum_size = Vector2(200, 64)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(l)
	return h


func _slider(parent: Control, label: String, value: float, cb: Callable, preview: String) -> void:
	var h := _card(parent, label)
	var s := HSlider.new()
	s.min_value = 0
	s.max_value = 1
	s.step = 0.05
	s.value = value
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.custom_minimum_size = Vector2(0, 56)
	h.add_child(s)
	var pct := Label.new()
	pct.custom_minimum_size = Vector2(86, 0)
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pct.theme_type_variation = "MutedLabel"
	pct.text = "%d%%" % roundi(value * 100)
	h.add_child(pct)
	# Volume langsung terdengar saat digeser; disimpan saat jari dilepas.
	s.value_changed.connect(func(x: float) -> void:
		pct.text = "%d%%" % roundi(x * 100)
		cb.call(x)
		Sfx.apply_volumes())
	s.drag_ended.connect(func(_changed: bool) -> void:
		Settings.set_and_save()
		if preview != "":
			Sfx.play(preview))


func _option(parent: Control, label: String, items: Array, selected: int, cb: Callable) -> void:
	var h := _card(parent, label)
	var o := OptionButton.new()
	for it: String in items:
		o.add_item(it)
	o.selected = clampi(selected, 0, items.size() - 1)
	o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	o.custom_minimum_size = Vector2(0, 72)
	o.item_selected.connect(func(i: int) -> void:
		Sfx.play("click")
		cb.call(i))
	h.add_child(o)


func _toggle(parent: Control, label: String, on: bool, cb: Callable) -> void:
	var h := _card(parent, label)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(spacer)
	var c := CheckButton.new()
	c.button_pressed = on
	c.toggled.connect(func(x: bool) -> void:
		Sfx.play("click")
		cb.call(x))
	h.add_child(c)
