class_name IconButton
extends Button
## Tombol dengan ikon yang digambar sendiri (tanpa font simbol, jadi tampil sama di semua HP).

var kind := ""
var icon_scale := 1.0
var stacked := false          # ikon di atas, tulisan di bawah (untuk kartu menu)
var caption := ""


## Kartu bertumpuk: ikon besar di atas, tulisan di bawah.
static func tile(icon_kind: String, label: String, min_size: Vector2) -> IconButton:
	var b := make(icon_kind, "", min_size)
	b.stacked = true
	b.caption = label
	return b


static func make(icon_kind: String, label := "", min_size := Vector2(84, 76), click := true) -> IconButton:
	var b := IconButton.new()
	b.kind = icon_kind
	b.text = label
	b.custom_minimum_size = min_size
	if click:
		b.pressed.connect(func() -> void: Sfx.play("click"))
	return b


func _ready() -> void:
	# Teks digambar sendiri oleh _draw() (satu grup dengan ikon), jadi teks bawaan Button disembunyikan.
	if kind != "" and not stacked:
		for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "font_disabled_color"]:
			_keep[k] = get_theme_color(k)
			add_theme_color_override(k, Color(0, 0, 0, 0))


var _keep := {}


func _draw() -> void:
	if kind == "":
		return
	var col: Color = _keep.get("font_color", get_theme_color("font_color"))
	if is_disabled():
		col = _keep.get("font_disabled_color", get_theme_color("font_disabled_color"))
	if stacked:
		var big := minf(size.y * 0.2, 34.0) * icon_scale
		draw_icon_shape(self, kind, Vector2(size.x / 2.0, size.y * 0.38), big, col)
		var font := get_theme_font("font")
		var fs := get_theme_font_size("font_size")
		var tw := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, Vector2((size.x - tw) / 2.0, size.y * 0.8), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
		return
	var s := minf(size.y, 76.0) * 0.27 * icon_scale
	var c := size / 2.0
	var press_off := 2.0 if (is_pressed() or get_draw_mode() == DRAW_PRESSED) else 0.0
	if text == "":
		draw_icon_shape(self, kind, c + Vector2(0, press_off), s, col)
		return
	# Ikon + tulisan digambar sebagai satu grup yang selalu di tengah dan tidak keluar tombol.
	var font := get_theme_font("font")
	var fs := get_theme_font_size("font_size")
	var icon_w := s * 1.5
	var gap := 10.0
	var avail := size.x - 24.0
	var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if icon_w + gap + tw > avail:
		fs = maxi(14, int(fs * (avail - icon_w - gap) / maxf(tw, 1.0)))
		tw = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var x0 := (size.x - (icon_w + gap + tw)) / 2.0
	draw_icon_shape(self, kind, Vector2(x0 + icon_w / 2.0, size.y / 2.0 + press_off), s, col)
	var base := size.y / 2.0 + (font.get_ascent(fs) - font.get_descent(fs)) / 2.0 + press_off
	draw_string(font, Vector2(x0 + icon_w + gap, base), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


static func draw_icon_shape(ci: CanvasItem, k: String, c: Vector2, s: float, col: Color) -> void:
	var w := maxf(2.5, s * 0.22)
	match k:
		"up", "down", "left", "right", "play":
			var dir := {"up": Vector2.UP, "down": Vector2.DOWN, "left": Vector2.LEFT, "right": Vector2.RIGHT, "play": Vector2.RIGHT}[k] as Vector2
			var side := Vector2(-dir.y, dir.x)
			var pts := PackedVector2Array([c + dir * s * 0.75, c - dir * s * 0.5 + side * s * 0.75, c - dir * s * 0.5 - side * s * 0.75])
			ci.draw_colored_polygon(pts, col)
		"back", "next":
			var d := -1.0 if k == "back" else 1.0
			ci.draw_polyline(PackedVector2Array([c + Vector2(-d * s * 0.3, -s * 0.6), c + Vector2(d * s * 0.3, 0), c + Vector2(-d * s * 0.3, s * 0.6)]), col, w, true)
		"undo":
			ci.draw_arc(c + Vector2(s * 0.1, s * 0.1), s * 0.55, -PI * 0.95, PI * 0.5, 16, col, w, true)
			var tip := c + Vector2(-s * 0.45, -s * 0.05)
			ci.draw_colored_polygon(PackedVector2Array([tip + Vector2(-s * 0.35, -s * 0.05), tip + Vector2(s * 0.3, -s * 0.1), tip + Vector2(-s * 0.05, s * 0.4)]), col)
		"reset":
			ci.draw_arc(c, s * 0.6, -PI * 0.3, PI * 1.45, 18, col, w, true)
			var tip := c + Vector2(cos(-PI * 0.3), sin(-PI * 0.3)) * s * 0.6
			ci.draw_colored_polygon(PackedVector2Array([tip + Vector2(-s * 0.35, -s * 0.12), tip + Vector2(s * 0.25, -s * 0.35), tip + Vector2(s * 0.2, s * 0.3)]), col)
		"hint":
			var bc := c + Vector2(0, -s * 0.22)
			ci.draw_arc(bc, s * 0.55, PI * 0.78, PI * 2.22, 24, col, w * 0.8, true)
			ci.draw_line(bc + Vector2(-s * 0.34, s * 0.4), bc + Vector2(-s * 0.24, s * 0.82), col, w * 0.8, true)
			ci.draw_line(bc + Vector2(s * 0.34, s * 0.4), bc + Vector2(s * 0.24, s * 0.82), col, w * 0.8, true)
			ci.draw_line(c + Vector2(-s * 0.26, s * 0.74), c + Vector2(s * 0.26, s * 0.74), col, w * 0.8, true)
			ci.draw_line(c + Vector2(-s * 0.16, s * 0.98), c + Vector2(s * 0.16, s * 0.98), col, w * 0.8, true)
		"gear":
			for i in 8:
				var a := TAU * i / 8.0
				ci.draw_line(c + Vector2(cos(a), sin(a)) * s * 0.45, c + Vector2(cos(a), sin(a)) * s * 0.78, col, w * 1.4, true)
			ci.draw_circle(c, s * 0.5, col, false, w, true)
			ci.draw_circle(c, s * 0.16, col, true, -1.0, true)
		"menu":
			for i in 3:
				var y := (i - 1) * s * 0.45
				ci.draw_line(c + Vector2(-s * 0.6, y), c + Vector2(s * 0.6, y), col, w, true)
		"grid":
			for i in 4:
				var o := Vector2((i % 2) - 0.5, (i / 2) - 0.5) * s * 0.75
				ci.draw_rect(Rect2(c + o - Vector2(s, s) * 0.28, Vector2(s, s) * 0.56), col)
		"lock":
			ci.draw_rect(Rect2(c + Vector2(-s * 0.5, -s * 0.05), Vector2(s, s * 0.75)), col)
			ci.draw_arc(c + Vector2(0, -s * 0.1), s * 0.32, PI, TAU, 10, col, w, true)
		"star":
			draw_star(ci, c, s * 0.8, col)
		"coin":
			ci.draw_circle(c, s * 0.9, Color("#c98a0f"), true, -1.0, true)
			ci.draw_circle(c, s * 0.76, Color("#f5c53a"), true, -1.0, true)
			ci.draw_arc(c, s * 0.5, 0.0, TAU, 24, Color("#d89a12"), maxf(2.0, s * 0.13), true)
		"shop":
			ci.draw_rect(Rect2(c + Vector2(-s * 0.78, -s * 0.2), Vector2(s * 1.56, s * 1.15)), col)
			ci.draw_arc(c + Vector2(0, -s * 0.2), s * 0.42, PI, TAU, 12, col, w, true)
		"layout":
			ci.draw_rect(Rect2(c - Vector2(s * 0.7, s * 0.7), Vector2(s * 1.4, s * 1.4)), col, false, w)
			ci.draw_rect(Rect2(c + Vector2(-s * 0.45, s * 0.1), Vector2(s * 0.35, s * 0.35)), col)
			ci.draw_rect(Rect2(c + Vector2(s * 0.1, s * 0.1), Vector2(s * 0.35, s * 0.35)), col)


static func draw_star(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2 + TAU * i / 10.0
		var rr := r if i % 2 == 0 else r * 0.45
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	ci.draw_colored_polygon(pts, col)
