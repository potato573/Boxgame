class_name MenuScreen
extends Control
## Layar utama: koin dan token di atas, papan contoh yang mendorong kotak sendiri, tombol Main, kartu Level / Toko.

var main: Main
var _demo: Board
var _demo_game := Sokoban.new()
var _art: Control
var _step := 0
var _timer: Timer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rebuild()


func rebuild() -> void:
	for c in get_children():
		c.queue_free()
	var deco := BgDeco.new()
	deco.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	deco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(deco)
	var m := main.make_margin(self, 36)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 20)
	m.add_child(v)
	var pops: Array = []

	# --- baris atas: koin, token, pengaturan ---
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	v.add_child(top)
	var coin := IconButton.make("coin", str(Settings.coins), Vector2(176, 68))
	coin.add_theme_font_size_override("font_size", 30)
	coin.pressed.connect(func() -> void: main.go("shop"))
	top.add_child(coin)
	var tok := IconButton.make("hint", str(Settings.hint_tokens), Vector2(150, 68))
	tok.add_theme_font_size_override("font_size", 30)
	tok.pressed.connect(func() -> void: main.go("shop"))
	top.add_child(tok)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	var gear := IconButton.make("gear", "", Vector2(80, 68))
	gear.pressed.connect(func() -> void: main.go("settings"))
	top.add_child(gear)
	pops.append(top)

	# --- judul ---
	var tb := VBoxContainer.new()
	tb.add_theme_constant_override("separation", -4)
	v.add_child(tb)
	var title := Label.new()
	title.text = "Push Box Puzzle"
	title.theme_type_variation = "TitleLabel"
	title.add_theme_font_size_override("font_size", 84)
	title.add_theme_color_override("font_color", Pal.col("accent"))
	tb.add_child(title)
	var sub := Label.new()
	sub.text = "Dorong semua kotak ke lingkaran merah"
	sub.theme_type_variation = "MutedLabel"
	sub.add_theme_font_size_override("font_size", 28)
	tb.add_child(sub)
	pops.append(tb)

	# --- papan contoh dalam kartu ---
	var card := PanelContainer.new()
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0, 300)
	card.add_theme_stylebox_override("panel", UiTheme.card(32, 14))
	v.add_child(card)
	_art = Control.new()
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.clip_contents = true
	card.add_child(_art)
	_demo = Board.new()
	_demo.quiet = true
	_art.add_child(_demo)
	_art.resized.connect(_fit_demo)
	_demo_reset()
	_timer = Timer.new()
	_timer.wait_time = 0.55
	_timer.autostart = true
	_timer.timeout.connect(_demo_tick)
	add_child(_timer)
	pops.append(card)

	# --- tombol utama ---
	var lvl := clampi(Settings.current_level, 0, Levels.count() - 1)
	var play := IconButton.make("play", "Main  ·  Level %d" % (lvl + 1), Vector2(0, 118))
	play.theme_type_variation = "PrimaryButton"
	play.add_theme_font_size_override("font_size", 42)
	play.pressed.connect(func() -> void: main.go("game", lvl))
	v.add_child(play)
	pops.append(play)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	var pick := IconButton.tile("grid", "Level", Vector2(0, 148))
	pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pick.pressed.connect(func() -> void: main.go("levels"))
	row.add_child(pick)
	var shop := IconButton.tile("shop", "Toko", Vector2(0, 148))
	shop.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shop.pressed.connect(func() -> void: main.go("shop"))
	row.add_child(shop)
	pops.append(row)

	var strip := ProgressStrip.new()
	strip.custom_minimum_size = Vector2(0, 64)
	v.add_child(strip)
	pops.append(strip)

	if Settings.graphics >= Settings.Gfx.MID and Settings.anim_mul() > 0.0:
		Fx.pop_in.call_deferred(pops, 0.07)
	play.grab_focus()


func _fit_demo() -> void:
	_demo.fit(Rect2(Vector2.ZERO, _art.size))


func _demo_reset() -> void:
	_demo_game.load_map(PackedStringArray(["######", "#@   #", "# $. #", "######"]))
	_step = 0
	_demo.setup(_demo_game, true)
	if _art.size.x > 0:
		_fit_demo()


func _demo_tick() -> void:
	_step += 1
	if _step == 1:
		_demo.animate_move(_demo_game.try_move(Vector2i.DOWN))
	elif _step == 2:
		_demo.animate_move(_demo_game.try_move(Vector2i.RIGHT))
	elif _step == 4:
		_demo.celebrate()
	elif _step >= 7:
		_demo_reset()


## Lingkaran lembut di latar; bergerak pelan hanya di grafik tinggi.
class BgDeco extends Control:
	var _t := 0.0

	func _process(delta: float) -> void:
		if Settings.graphics >= Settings.Gfx.HIGH:
			_t += delta
			queue_redraw()

	func _draw() -> void:
		if Settings.graphics == Settings.Gfx.LOW:
			return
		var w := size.x
		var h := size.y
		var acc := Pal.col("accent")
		var k := 0.0 if Settings.graphics < Settings.Gfx.HIGH else 1.0
		draw_circle(Vector2(w * 0.9 + sin(_t * 0.4) * 24.0 * k, h * 0.08 + cos(_t * 0.3) * 18.0 * k), w * 0.42, Color(acc, 0.07), true, -1.0, true)
		draw_circle(Vector2(w * 0.05 + cos(_t * 0.35) * 20.0 * k, h * 0.62 + sin(_t * 0.45) * 22.0 * k), w * 0.5, Color(Pal.col("box"), 0.07), true, -1.0, true)


class ProgressStrip extends Control:
	func _draw() -> void:
		var total := Settings.total_stars()
		var max_s := maxi(1, Levels.count() * 3)
		var font := get_theme_default_font()
		var txt := "%d / %d" % [total, max_s]
		var fs := 28
		var tw := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		IconButton.draw_star(self, Vector2(18, size.y / 2), 16, Pal.col("star"))
		var bx := 46.0
		var bw := size.x - bx - tw - 18.0
		var by := size.y / 2.0 - 8.0
		var track := StyleBoxFlat.new()
		track.bg_color = Pal.col("line")
		track.set_corner_radius_all(8)
		draw_style_box(track, Rect2(bx, by, bw, 16))
		var fill := StyleBoxFlat.new()
		fill.bg_color = Pal.col("star")
		fill.set_corner_radius_all(8)
		var fw := maxf(16.0, bw * float(total) / max_s)
		draw_style_box(fill, Rect2(bx, by, fw, 16))
		draw_string(font, Vector2(size.x - tw, size.y / 2.0 + 10), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Pal.col("muted"))


class StarCount extends Control:
	func _draw() -> void:
		var total := Settings.total_stars()
		var max_s := Levels.count() * 3
		var font := get_theme_default_font()
		var txt := "%d / %d" % [total, max_s]
		var fs := 32
		var tw := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var x := (size.x - tw - 44) / 2.0
		IconButton.draw_star(self, Vector2(x + 16, size.y / 2), 18, Pal.col("star"))
		draw_string(font, Vector2(x + 44, size.y / 2 + 11), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Pal.col("muted"))
