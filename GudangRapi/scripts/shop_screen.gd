class_name ShopScreen
extends Control
## Toko: token petunjuk (koin atau 2 iklan) dan tema peta (3 bawaan + 3 berbayar: koin atau 2 iklan).

const TOKEN_PACK_COINS := 120
const TOKEN_PACK_AMOUNT := 10
const TOKEN_AD_AMOUNT := 12
const ADS_NEEDED := 2

var main: Main
var _scroll: DragScroll
var _toast_lbl: Label
var _busy := false
var _keep_scroll := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rebuild()


func _exit_tree() -> void:
	Settings.save()


func rebuild() -> void:
	if _scroll:
		_keep_scroll = _scroll.scroll_vertical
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
	t.text = "Toko"
	t.add_theme_font_size_override("font_size", 46)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	var coin := IconButton.make("coin", str(Settings.coins), Vector2(176, 68), false)
	coin.add_theme_font_size_override("font_size", 30)
	coin.disabled = true
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(coin)
	var tok := IconButton.make("hint", str(Settings.hint_tokens), Vector2(140, 68), false)
	tok.add_theme_font_size_override("font_size", 30)
	tok.disabled = true
	tok.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(tok)

	_scroll = DragScroll.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(_scroll)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 14)
	_scroll.add_child(v)

	_section(v, "Token petunjuk")
	_token_card(v, "%d token" % TOKEN_PACK_AMOUNT, "Beli dengan koin",
		IconButton.make("coin", str(TOKEN_PACK_COINS), Vector2(190, 84)), func() -> void: _buy_tokens())
	var ads_done := Settings.ad_count("tokens")
	_token_card(v, "%d token" % TOKEN_AD_AMOUNT, "Tonton %d iklan  ·  %d/%d" % [ADS_NEEDED, ads_done, ADS_NEEDED],
		IconButton.make("play", "Tonton", Vector2(190, 84)), func() -> void: _watch("tokens", func() -> void:
			Settings.add_tokens(TOKEN_AD_AMOUNT)
			_toast("+%d token petunjuk" % TOKEN_AD_AMOUNT)))
	var note := Label.new()
	note.theme_type_variation = "MutedLabel"
	note.add_theme_font_size_override("font_size", 21)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.text = "1 token = 1 petunjuk (sampai satu kali dorong kotak). Level 1-3 gratis. Koin didapat dari menyelesaikan level."
	v.add_child(note)

	_section(v, "Peta")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	v.add_child(grid)
	for id in MapThemes.ORDER:
		_map_card(grid, id)

	_toast_lbl = Label.new()
	_toast_lbl.theme_type_variation = "TitleLabel"
	_toast_lbl.add_theme_font_size_override("font_size", 30)
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.modulate.a = 0.0
	_toast_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_lbl.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_toast_lbl.offset_top = -170
	_toast_lbl.offset_bottom = -90
	add_child(_toast_lbl)
	var kept := _keep_scroll
	(func() -> void:
		if is_instance_valid(_scroll):
			_scroll.scroll_vertical = kept).call_deferred()


func _section(parent: Control, text: String) -> void:
	var l := Label.new()
	l.text = text.to_upper()
	l.theme_type_variation = "MutedLabel"
	l.add_theme_font_size_override("font_size", 24)
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_top", 10)
	pad.add_theme_constant_override("margin_left", 8)
	pad.add_child(l)
	parent.add_child(pad)


func _token_card(parent: Control, title: String, sub: String, btn: IconButton, cb: Callable) -> void:
	var p := PanelContainer.new()
	parent.add_child(p)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	p.add_child(h)
	var ic := HintBadge.new()
	ic.custom_minimum_size = Vector2(84, 84)
	h.add_child(ic)
	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	tv.add_theme_constant_override("separation", -2)
	h.add_child(tv)
	var a := Label.new()
	a.text = title
	a.add_theme_font_size_override("font_size", 38)
	tv.add_child(a)
	var b := Label.new()
	b.text = sub
	b.theme_type_variation = "MutedLabel"
	b.add_theme_font_size_override("font_size", 22)
	tv.add_child(b)
	btn.theme_type_variation = "PrimaryButton"
	btn.add_theme_font_size_override("font_size", 28)
	btn.pressed.connect(cb)
	h.add_child(btn)


func _map_card(parent: Control, id: String) -> void:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := UiTheme.card(24, 12)
	if Settings.map_id == id:
		sb.border_color = Pal.col("accent")
		sb.set_border_width_all(4)
	p.add_theme_stylebox_override("panel", sb)
	parent.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	var pv := MapPreview.new()
	pv.map_id = id
	pv.custom_minimum_size = Vector2(0, 150)
	v.add_child(pv)
	var name_lbl := Label.new()
	name_lbl.text = MapThemes.title_of(id)
	name_lbl.add_theme_font_size_override("font_size", 32)
	v.add_child(name_lbl)
	if Settings.owns_map(id):
		var use := Button.new()
		use.custom_minimum_size = Vector2(0, 76)
		if Settings.map_id == id:
			use.text = "Dipakai"
			use.disabled = true
		else:
			use.text = "Pakai"
			use.theme_type_variation = "PrimaryButton"
			use.pressed.connect(func() -> void:
				Sfx.play("click")
				Settings.map_id = id
				Settings.set_and_save()
				rebuild())
		v.add_child(use)
	else:
		var price := MapThemes.price(id)
		var buy := IconButton.make("coin", str(price), Vector2(0, 76))
		buy.theme_type_variation = "PrimaryButton"
		buy.add_theme_font_size_override("font_size", 28)
		buy.pressed.connect(func() -> void: _buy_map(id, price))
		v.add_child(buy)
		var ad := IconButton.make("play", "Iklan %d/%d" % [Settings.ad_count("map_" + id), ADS_NEEDED], Vector2(0, 76))
		ad.add_theme_font_size_override("font_size", 26)
		ad.pressed.connect(func() -> void: _watch("map_" + id, func() -> void:
			Settings.unlock_map(id)
			Sfx.play("win")
			_toast("Peta %s terbuka!" % MapThemes.title_of(id))))
		v.add_child(ad)


func _buy_tokens() -> void:
	if not Settings.spend_coins(TOKEN_PACK_COINS):
		Sfx.play("bump")
		_toast("Koin belum cukup")
		return
	Settings.add_tokens(TOKEN_PACK_AMOUNT)
	Sfx.play("goal")
	_toast("+%d token petunjuk" % TOKEN_PACK_AMOUNT)
	rebuild()


func _buy_map(id: String, price: int) -> void:
	if not Settings.spend_coins(price):
		Sfx.play("bump")
		_toast("Koin belum cukup")
		return
	Settings.unlock_map(id)
	Sfx.play("win")
	_toast("Peta %s terbuka!" % MapThemes.title_of(id))
	rebuild()


## Tonton satu iklan berhadiah. Setelah ADS_NEEDED iklan selesai, `reward` dijalankan.
func _watch(key: String, reward: Callable) -> void:
	if _busy:
		return
	if not Ads.rewarded_ready():
		Sfx.play("bump")
		Ads.retry_rewarded()
		var why := Ads.last_error()
		_toast("Iklan belum siap, coba lagi sebentar" + ((" (" + why + ")") if why != "" else ""))
		return
	_busy = true
	Ads.show_rewarded()
	var earned: bool = await Ads.rewarded_done
	_busy = false
	if not is_inside_tree():
		return
	if not earned:
		_toast("Iklan dilewati, tidak dihitung")
		return
	if Settings.ad_tick(key, ADS_NEEDED):
		reward.call()
	else:
		Sfx.play("goal")
		_toast("Satu iklan lagi")
	rebuild()


func _toast(text: String) -> void:
	if not is_instance_valid(_toast_lbl):
		return
	_toast_lbl.text = text
	var t := _toast_lbl.create_tween()
	t.tween_property(_toast_lbl, "modulate:a", 1.0, 0.12)
	t.tween_interval(1.6)
	t.tween_property(_toast_lbl, "modulate:a", 0.0, 0.3)


class HintBadge extends Control:
	func _draw() -> void:
		draw_circle(size / 2.0, size.x * 0.46, Color(Pal.col("accent"), 0.16), true, -1.0, true)
		IconButton.draw_icon_shape(self, "hint", size / 2.0, size.x * 0.26, Pal.col("accent"))


## Pratinjau mini papan dengan palet dan dekorasi tiap peta.
class MapPreview extends Control:
	var map_id := "gudang"

	func _draw() -> void:
		var pal := MapThemes.palette(map_id, Settings.is_dark())
		var deco := MapThemes.deco(map_id)
		var bg := StyleBoxFlat.new()
		bg.bg_color = pal["bg"]
		bg.set_corner_radius_all(18)
		bg.anti_aliasing = true
		draw_style_box(bg, Rect2(Vector2.ZERO, size))
		var cols := 6
		var rows := 4
		var cs := floorf(minf((size.x - 16.0) / cols, (size.y - 16.0) / rows))
		var o := (size - Vector2(cols, rows) * cs) / 2.0
		for y in rows:
			for x in cols:
				var r := Rect2(o + Vector2(x, y) * cs, Vector2(cs, cs))
				var wall := x == 0 or y == 0 or x == cols - 1 or y == rows - 1
				if wall:
					_wall(deco, r, pal, x + y * 7)
				else:
					draw_rect(r, pal["floor2"] if (x + y) % 2 else pal["floor"])
					if deco == "plank":
						draw_line(r.position, Vector2(r.end.x, r.position.y), Color(0, 0, 0, 0.1), 1.5)
		var bx := Rect2(o + Vector2(3, 1) * cs, Vector2(cs, cs)).grow(-cs * 0.1)
		var sbx := StyleBoxFlat.new()
		sbx.bg_color = pal["box"]
		sbx.set_corner_radius_all(int(cs * 0.14))
		sbx.border_color = pal["boxd"]
		sbx.set_border_width_all(maxi(2, int(cs * 0.07)))
		draw_style_box(sbx, bx)
		draw_circle(o + Vector2(1.5, 2.5) * cs, cs * 0.34, pal["accent"], true, -1.0, true)
		draw_arc(o + Vector2(4.5, 2.5) * cs, cs * 0.2, 0.0, TAU, 14, pal["accent"], maxf(2.0, cs * 0.06), true)

	func _wall(deco: String, r: Rect2, pal: Dictionary, seed_i: int) -> void:
		var c := r.get_center()
		var u := r.size.x
		match deco:
			"forest":
				draw_circle(c, u * 0.42, pal["wall"], true, -1.0, true)
				draw_circle(c - Vector2(u * 0.08, u * 0.1), u * 0.26, pal["walltop"], true, -1.0, true)
			"snow":
				if seed_i % 2 == 0:
					draw_colored_polygon(PackedVector2Array([c + Vector2(-u * 0.4, u * 0.3), c + Vector2(u * 0.4, u * 0.3), c + Vector2(0, -u * 0.42)]), Color("#2f6b4f"))
					draw_colored_polygon(PackedVector2Array([c + Vector2(-u * 0.2, -u * 0.1), c + Vector2(u * 0.2, -u * 0.1), c + Vector2(0, -u * 0.42)]), Color("#f4f9ff"))
				else:
					var sb := StyleBoxFlat.new()
					sb.bg_color = pal["wall"]
					sb.set_corner_radius_all(int(u * 0.14))
					draw_style_box(sb, r.grow(-u * 0.03))
					var cap := StyleBoxFlat.new()
					cap.bg_color = pal["walltop"]
					cap.set_corner_radius_all(int(u * 0.14))
					draw_style_box(cap, Rect2(r.position + Vector2(u * 0.03, u * 0.03), Vector2(u * 0.94, u * 0.45)))
			_:
				var sb2 := StyleBoxFlat.new()
				sb2.bg_color = pal["wall"]
				sb2.set_corner_radius_all(int(u * 0.12))
				draw_style_box(sb2, r.grow(-u * 0.03))
				var cap2 := StyleBoxFlat.new()
				cap2.bg_color = pal["walltop"]
				cap2.set_corner_radius_all(int(u * 0.12))
				draw_style_box(cap2, Rect2(r.position + Vector2(u * 0.03, u * 0.03), Vector2(u * 0.94, u * 0.3)))
				if deco == "desert" and seed_i % 3 == 0:
					draw_line(c + Vector2(0, u * 0.2), c + Vector2(0, -u * 0.2), Color("#4f9a4a"), u * 0.1, true)
