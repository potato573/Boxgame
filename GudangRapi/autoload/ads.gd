extends Node
## Pengelola iklan.
## - Jika addon AdMob Poing Studios terpasang (res://addons/admob) dan berjalan di Android/iOS,
##   iklan asli dimuat lewat res://scripts/ads_admob.src.
## - Jika tidak, pada build debug muncul iklan CONTOH supaya alurnya bisa dites;
##   pada build rilis tanpa addon tidak ada iklan dan hadiah langsung diberikan.
##
## Aturan frekuensi (supaya pemain tidak kesal): iklan selingan hanya setelah level 4,
## tiap 3 level selesai, dan minimal 120 detik sejak iklan terakhir. Iklan berhadiah hanya jika pemain memilihnya.

signal interstitial_done
signal rewarded_done(earned: bool)

const FIRST_AD_LEVEL := 4
const EVERY_N_LEVELS := 3
const MIN_GAP_MSEC := 120_000

var backend: Node = null
var _wins_since_ad := 0
var _last_ad_msec := -MIN_GAP_MSEC


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.get_name() in ["Android", "iOS"] and _addon_ada():
		# Dimuat dari teks saat runtime supaya editor tidak error ketika addon AdMob belum dipasang.
		var script := GDScript.new()
		script.source_code = FileAccess.get_file_as_string("res://scripts/ads_admob.src")
		if script.reload() == OK:
			backend = script.new()
			add_child(backend)
			backend.connect("interstitial_closed", _on_interstitial_closed)
			backend.connect("rewarded_closed", _on_rewarded_closed)


## plugin.cfg tidak ikut ke APK, jadi cek lewat daftar kelas global (MobileAds dari addon).
func _addon_ada() -> bool:
	# Plugin native hanya ada di APK hasil Gradle build; saat game dijalankan dari editor di HP tidak ada.
	if not Engine.has_singleton("PoingGodotAdMob"):
		return false
	for c in ProjectSettings.get_global_class_list():
		if c.get("class", "") == "MobileAds":
			return true
	return false


func mode() -> String:
	if backend:
		return "admob"
	return "contoh" if OS.is_debug_build() else "mati"


func level_completed(level: int) -> void:
	if level + 1 >= FIRST_AD_LEVEL:
		_wins_since_ad += 1


func should_show_interstitial() -> bool:
	if mode() == "mati" or _wins_since_ad < EVERY_N_LEVELS:
		return false
	if Time.get_ticks_msec() - _last_ad_msec < MIN_GAP_MSEC:
		return false
	return mode() == "contoh" or bool(backend.call("has_interstitial"))


## Tampilkan iklan selingan. Tunggu sinyal interstitial_done.
func show_interstitial() -> void:
	_wins_since_ad = 0
	_last_ad_msec = Time.get_ticks_msec()
	Sfx.duck(true)
	if backend:
		backend.call("show_interstitial")
	else:
		_mock(false)


## Alasan terakhir iklan belum siap (kosong bila tidak ada / bukan mode admob).
func last_error() -> String:
	if backend:
		return String(backend.get("last_error"))
	return ""


## Minta muat ulang iklan berhadiah (dipakai saat pemain menekan Tonton tapi belum siap).
func retry_rewarded() -> void:
	if backend and backend.has_method("retry"):
		backend.call("retry")


## Apakah iklan berhadiah bisa ditampilkan sekarang (mode "mati" = rilis tanpa addon: tidak siap, tidak ada hadiah gratis).
func rewarded_ready() -> bool:
	if mode() == "admob":
		return bool(backend.call("has_rewarded"))
	return mode() == "contoh"


## Tampilkan iklan berhadiah. Tunggu sinyal rewarded_done(earned).
func show_rewarded() -> void:
	match mode():
		"mati":
			# Rilis tanpa addon AdMob: jangan beri hadiah gratis.
			rewarded_done.emit.call_deferred(false)
		"admob":
			if bool(backend.call("has_rewarded")):
				Sfx.duck(true)
				backend.call("show_rewarded")
			else:
				# Iklan belum siap (offline dsb.): tidak ada hadiah; pemanggil menampilkan pesan.
				rewarded_done.emit.call_deferred(false)
		_:
			Sfx.duck(true)
			_mock(true)


func _on_interstitial_closed() -> void:
	Sfx.duck(false)
	interstitial_done.emit()


func _on_rewarded_closed(earned: bool) -> void:
	Sfx.duck(false)
	_last_ad_msec = Time.get_ticks_msec()
	rewarded_done.emit(earned)


# ---------- Iklan contoh (hanya build debug tanpa AdMob) ----------

func _mock(rewarded: bool) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.1, 0.12, 0.94)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(bg)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 18)
	bg.add_child(box)
	var title := Label.new()
	title.text = "IKLAN CONTOH"
	title.add_theme_font_size_override("font_size", 44)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var info := Label.new()
	info.text = ("Tonton sampai habis untuk dapat hadiah" if rewarded else "Iklan selingan") + "\n(muncul di build debug tanpa AdMob)"
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_theme_font_size_override("font_size", 24)
	info.modulate = Color(1, 1, 1, 0.75)
	box.add_child(info)
	var count := Label.new()
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count.add_theme_font_size_override("font_size", 64)
	box.add_child(count)
	var close := Button.new()
	close.text = "Tutup"
	close.custom_minimum_size = Vector2(260, 72)
	close.visible = false
	box.add_child(close)
	var skip := Button.new()
	skip.text = "Lewati (tanpa hadiah)"
	skip.custom_minimum_size = Vector2(260, 64)
	skip.visible = rewarded
	box.add_child(skip)
	var finish := func(earned: bool) -> void:
		layer.queue_free()
		if rewarded:
			_on_rewarded_closed(earned)
		else:
			_on_interstitial_closed()
	close.pressed.connect(finish.bind(true))
	skip.pressed.connect(finish.bind(false))
	for i in range(5 if rewarded else 3, 0, -1):
		if not is_instance_valid(layer):
			return
		count.text = str(i)
		await get_tree().create_timer(1.0).timeout
	if is_instance_valid(layer):
		count.text = "✓" if rewarded else ""
		close.visible = true
		skip.visible = false
		close.grab_focus()
