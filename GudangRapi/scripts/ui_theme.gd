class_name UiTheme
## Tema antarmuka dibuat dari palet: tombol tebal dengan "bayangan" bawah seperti versi HTML.

static func build() -> Theme:
	var t := Theme.new()
	t.default_font = load("res://assets/fonts/Fredoka-SemiBold.woff2")
	t.default_font_size = 30
	var panel := Pal.col("panel")
	var line := Pal.col("line")
	var fg := Pal.col("fg")

	t.set_stylebox("normal", "Button", _btn(panel, line, 6))
	t.set_stylebox("hover", "Button", _btn(panel, line, 6))
	t.set_stylebox("pressed", "Button", _btn(panel.darkened(0.04), line, 2, 4))
	t.set_stylebox("hover_pressed", "Button", _btn(panel.darkened(0.04), line, 2, 4))
	t.set_stylebox("disabled", "Button", _btn(Color(panel, 0.45), Color(line, 0.45), 6))
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.set_border_width_all(4)
	focus.border_color = Pal.col("accent")
	focus.set_corner_radius_all(20)
	focus.set_expand_margin_all(3)
	t.set_stylebox("focus", "Button", focus)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(k, "Button", fg)
	t.set_color("font_disabled_color", "Button", Color(fg, 0.35))

	t.add_type("PrimaryButton")
	t.set_type_variation("PrimaryButton", "Button")
	var acc := Pal.col("accent")
	var accd := Pal.col("accentd")
	t.set_stylebox("normal", "PrimaryButton", _btn(acc, accd, 6))
	t.set_stylebox("hover", "PrimaryButton", _btn(acc.lightened(0.05), accd, 6))
	t.set_stylebox("pressed", "PrimaryButton", _btn(acc, accd, 2, 4))
	t.set_stylebox("hover_pressed", "PrimaryButton", _btn(acc, accd, 2, 4))
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(k, "PrimaryButton", Color.WHITE)
	t.set_font_size("font_size", "PrimaryButton", 36)

	t.set_color("font_color", "Label", fg)
	t.add_type("MutedLabel")
	t.set_type_variation("MutedLabel", "Label")
	t.set_color("font_color", "MutedLabel", Pal.col("muted"))
	t.add_type("TitleLabel")
	t.set_type_variation("TitleLabel", "Label")
	t.set_font_size("font_size", "TitleLabel", 52)

	var card := StyleBoxFlat.new()
	card.bg_color = panel
	card.set_corner_radius_all(22)
	card.set_content_margin_all(18)
	t.set_stylebox("panel", "PanelContainer", card)
	t.set_stylebox("panel", "Panel", card)

	var track := StyleBoxFlat.new()
	track.bg_color = line
	track.set_corner_radius_all(8)
	track.content_margin_top = 8
	track.content_margin_bottom = 8
	t.set_stylebox("slider", "HSlider", track)
	var fill := track.duplicate() as StyleBoxFlat
	fill.bg_color = acc
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	t.set_icon("grabber", "HSlider", _dot(34, acc, Color.WHITE))
	t.set_icon("grabber_highlight", "HSlider", _dot(38, acc, Color.WHITE))

	var popup := StyleBoxFlat.new()
	popup.bg_color = panel
	popup.set_corner_radius_all(16)
	popup.set_border_width_all(2)
	popup.border_color = line
	popup.set_content_margin_all(10)
	t.set_stylebox("panel", "PopupMenu", popup)
	t.set_color("font_color", "PopupMenu", fg)
	t.set_color("font_hover_color", "PopupMenu", acc)
	t.set_font_size("font_size", "PopupMenu", 30)
	t.set_constant("v_separation", "PopupMenu", 18)
	var hov := StyleBoxFlat.new()
	hov.bg_color = Color(acc, 0.12)
	hov.set_corner_radius_all(10)
	t.set_stylebox("hover", "PopupMenu", hov)

	t.set_color("font_color", "CheckButton", fg)
	t.set_color("font_pressed_color", "CheckButton", fg)
	t.set_color("font_hover_color", "CheckButton", fg)
	t.set_color("font_hover_pressed_color", "CheckButton", fg)
	t.set_color("font_focus_color", "CheckButton", fg)
	var empty := StyleBoxEmpty.new()
	for st in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		t.set_stylebox(st, "CheckButton", empty)
	t.set_icon("checked", "CheckButton", _switch(true))
	t.set_icon("unchecked", "CheckButton", _switch(false))
	t.set_icon("checked_disabled", "CheckButton", _switch(true))
	t.set_icon("unchecked_disabled", "CheckButton", _switch(false))

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(line, 0.9)
	sb.set_corner_radius_all(6)
	t.set_stylebox("scroll", "VScrollBar", StyleBoxEmpty.new())
	t.set_stylebox("grabber", "VScrollBar", sb)
	t.set_stylebox("grabber_highlight", "VScrollBar", sb)
	t.set_stylebox("grabber_pressed", "VScrollBar", sb)
	return t


## Kartu polos dengan warna panel tema aktif.
static func card(radius: int, margin: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Pal.col("panel")
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(margin)
	sb.anti_aliasing = true
	return sb


static func _btn(bg: Color, edge: Color, bottom: int, sink := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = edge
	s.border_width_bottom = bottom
	s.set_corner_radius_all(18)
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 8 + sink
	s.content_margin_bottom = 8
	s.expand_margin_top = -sink
	s.anti_aliasing = true
	return s


static func _dot(size: int, fill: Color, ring: Color) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := Vector2(size, size) / 2.0 - Vector2(0.5, 0.5)
	for y in size:
		for x in size:
			var d := Vector2(x, y).distance_to(c)
			var r := size / 2.0 - 1.0
			var col := Color(0, 0, 0, 0)
			if d <= r:
				col = fill if d < r - 5 else ring
				col.a = clampf(r - d + 0.5, 0.0, 1.0)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


static func _switch(on: bool) -> ImageTexture:
	var w := 84
	var h := 46
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var track := Pal.col("ok") if on else Pal.col("line")
	var r := h / 2.0
	var knob := Vector2(w - r, r) if on else Vector2(r, r)
	for y in h:
		for x in w:
			var p := Vector2(x + 0.5, y + 0.5)
			var cx := clampf(p.x, r, w - r)
			var d := p.distance_to(Vector2(cx, r))
			var col := Color(0, 0, 0, 0)
			if d <= r:
				col = track
				col.a = clampf(r - d, 0.0, 1.0)
			if p.distance_to(knob) <= r - 5:
				col = Color.WHITE
				col.a = clampf(r - 5 - p.distance_to(knob), 0.0, 1.0) if p.distance_to(knob) > r - 6 else 1.0
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)
