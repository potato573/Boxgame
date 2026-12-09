class_name LevelSelectScreen
extends Control
## Daftar level: angka, bintang yang diraih, dan gembok untuk level yang belum terbuka.

var main: Main


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rebuild()


func rebuild() -> void:
	for c in get_children():
		c.queue_free()
	var m := main.make_margin(self, 24)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	m.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	v.add_child(head)
	var back := IconButton.make("back", "", Vector2(84, 80))
	back.pressed.connect(func() -> void: main.go("menu"))
	head.add_child(back)
	var t := Label.new()
	t.text = "Pilih Level"
	t.add_theme_font_size_override("font_size", 44)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	var stars := MenuScreen.StarCount.new()
	stars.custom_minimum_size = Vector2(200, 80)
	head.add_child(stars)

	var scroll := DragScroll.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(grid)
	var focus_btn: Button = null
	for i in Levels.count():
		var b := LevelCell.new()
		b.index = i
		b.locked = i > Settings.unlocked
		b.disabled = b.locked
		b.custom_minimum_size = Vector2(0, 124)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			Sfx.play("click")
			main.go("game", i))
		grid.add_child(b)
		if i == Settings.current_level:
			focus_btn = b
	if focus_btn:
		focus_btn.grab_focus.call_deferred()
		(func() -> void: scroll.ensure_control_visible(focus_btn)).call_deferred()


class LevelCell extends Button:
	var index := 0
	var locked := false

	func _draw() -> void:
		var fg := get_theme_color("font_color")
		var font := get_theme_font("font")
		var c := size / 2.0
		if locked:
			IconButton.draw_icon_shape(self, "lock", c + Vector2(0, -6), 26, Color(fg, 0.35))
			return
		var txt := str(index + 1)
		var fs := 38
		var ts := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		var dy := 2.0 if is_pressed() else 0.0
		draw_string(font, Vector2(c.x - ts.x / 2, c.y - 2 + dy), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, fg)
		var got := int(Settings.stars.get(str(index), 0))
		for k in 3:
			var col := Pal.col("star") if k < got else Color(Pal.col("line"), 1.0)
			IconButton.draw_star(self, Vector2(c.x + (k - 1) * 24, c.y + 30 + dy), 10, col)
