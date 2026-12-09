extends Node
## Pengaturan, tata letak kontrol, dan progres pemain. Disimpan di user://gudang_rapi.cfg.

signal changed

const PATH := "user://gudang_rapi.cfg"

enum ThemeMode { AUTO, LIGHT, DARK }
enum Speed { OFF, NORMAL, FAST }
enum Gfx { LOW, MID, HIGH }
enum ControlMode { BUTTONS_AND_SWIPE, SWIPE_ONLY, BUTTONS_ONLY }

## Posisi tengah tiap tombol sebagai pecahan layar (0..1), jadi tetap pas di semua ukuran HP.
const PRESETS := {
	"tengah": {"pad": Vector2(0.5, 0.84)},
	"kanan": {"pad": Vector2(0.7, 0.84)},
	"kiri": {"pad": Vector2(0.3, 0.84)},
}

var music_volume := 0.5
var sfx_volume := 0.9
var vibrate := true
var theme_mode: int = ThemeMode.AUTO
var anim_speed: int = Speed.NORMAL
var graphics: int = Gfx.MID
var control_mode: int = ControlMode.BUTTONS_AND_SWIPE
var control_scale := 1.0
var control_opacity := 0.95
var layout: Dictionary = {}

var current_level := 0
var unlocked := 0
var best_moves: Dictionary = {}   # "indeks" -> langkah terbaik
var stars: Dictionary = {}        # "indeks" -> 1..3
var tutorial_done := false

# Toko
var coins := 0
var hint_tokens := 5
var owned_maps: Array = ["gudang", "kayu", "pastel"]
var map_id := "gudang"
var ad_progress: Dictionary = {}   # "tokens" / "map_hutan" -> jumlah iklan yang sudah ditonton


func _ready() -> void:
	layout = (PRESETS["tengah"] as Dictionary).duplicate()
	load_all()


func load_all() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	music_volume = clampf(float(cfg.get_value("audio", "music", music_volume)), 0.0, 1.0)
	sfx_volume = clampf(float(cfg.get_value("audio", "sfx", sfx_volume)), 0.0, 1.0)
	vibrate = bool(cfg.get_value("main", "vibrate", vibrate))
	theme_mode = int(cfg.get_value("main", "theme", theme_mode))
	anim_speed = int(cfg.get_value("main", "anim_speed", anim_speed))
	graphics = clampi(int(cfg.get_value("main", "graphics", graphics)), 0, 2)
	control_mode = int(cfg.get_value("controls", "mode", control_mode))
	control_scale = clampf(float(cfg.get_value("controls", "scale", control_scale)), 0.6, 1.6)
	control_opacity = clampf(float(cfg.get_value("controls", "opacity", control_opacity)), 0.25, 1.0)
	var saved: Variant = cfg.get_value("controls", "layout", {})
	if saved is Dictionary:
		for k: String in layout.keys():
			var v: Variant = (saved as Dictionary).get(k)
			if v is Vector2:
				layout[k] = (v as Vector2).clamp(Vector2.ZERO, Vector2.ONE)
	current_level = maxi(0, int(cfg.get_value("progress", "current", 0)))
	unlocked = maxi(0, int(cfg.get_value("progress", "unlocked", 0)))
	var b: Variant = cfg.get_value("progress", "best", {})
	if b is Dictionary:
		best_moves = b
	var s: Variant = cfg.get_value("progress", "stars", {})
	if s is Dictionary:
		stars = s
	tutorial_done = bool(cfg.get_value("progress", "tutorial", false))
	coins = maxi(0, int(cfg.get_value("shop", "coins", 0)))
	hint_tokens = maxi(0, int(cfg.get_value("shop", "tokens", 5)))
	var om: Variant = cfg.get_value("shop", "owned", owned_maps)
	if om is Array:
		owned_maps = om
	for free_id: String in ["gudang", "kayu", "pastel"]:
		if not owned_maps.has(free_id):
			owned_maps.append(free_id)
	map_id = str(cfg.get_value("shop", "map", "gudang"))
	if not owned_maps.has(map_id):
		map_id = "gudang"
	var ap: Variant = cfg.get_value("shop", "ads", {})
	if ap is Dictionary:
		ad_progress = ap


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("main", "vibrate", vibrate)
	cfg.set_value("main", "theme", theme_mode)
	cfg.set_value("main", "anim_speed", anim_speed)
	cfg.set_value("main", "graphics", graphics)
	cfg.set_value("controls", "mode", control_mode)
	cfg.set_value("controls", "scale", control_scale)
	cfg.set_value("controls", "opacity", control_opacity)
	cfg.set_value("controls", "layout", layout)
	cfg.set_value("progress", "current", current_level)
	cfg.set_value("progress", "unlocked", unlocked)
	cfg.set_value("progress", "best", best_moves)
	cfg.set_value("progress", "stars", stars)
	cfg.set_value("progress", "tutorial", tutorial_done)
	cfg.set_value("shop", "coins", coins)
	cfg.set_value("shop", "tokens", hint_tokens)
	cfg.set_value("shop", "owned", owned_maps)
	cfg.set_value("shop", "map", map_id)
	cfg.set_value("shop", "ads", ad_progress)
	cfg.save(PATH)


func set_and_save() -> void:
	save()
	changed.emit()


func apply_preset(name: String) -> void:
	layout = (PRESETS[name] as Dictionary).duplicate()
	control_scale = 1.0
	control_opacity = 0.95
	set_and_save()


func is_dark() -> bool:
	if theme_mode == ThemeMode.DARK:
		return true
	if theme_mode == ThemeMode.LIGHT:
		return false
	return DisplayServer.is_dark_mode_supported() and DisplayServer.is_dark_mode()


## Pengali durasi animasi. 0 berarti tanpa animasi.
func anim_mul() -> float:
	match anim_speed:
		Speed.OFF:
			return 0.0
		Speed.FAST:
			return 0.55
	return 1.0


## Mengembalikan {"stars": 1..3, "coins": koin yang didapat}.
## Koin: pertama kali selesai 10 + 5 per bintang; mengulang hanya memberi selisih jika bintangnya naik.
func record_win(level: int, moves: int, par: int) -> Dictionary:
	var key := str(level)
	var star := 1
	if par > 0:
		if moves <= par:
			star = 3
		elif moves <= int(ceil(par * 1.5)):
			star = 2
	var old := int(stars.get(key, 0))
	var gain := 0
	if old == 0:
		gain = 10 + 5 * star
	elif star > old:
		gain = 5 * (star - old)
	coins += gain
	if not best_moves.has(key) or moves < int(best_moves[key]):
		best_moves[key] = moves
	stars[key] = maxi(star, old)
	unlocked = maxi(unlocked, level + 1)
	save()
	return {"stars": star, "coins": gain}


func total_stars() -> int:
	var t := 0
	for v: Variant in stars.values():
		t += int(v)
	return t


func reset_progress() -> void:
	current_level = 0
	unlocked = 0
	best_moves = {}
	stars = {}
	tutorial_done = false
	set_and_save()


func buzz(ms: int) -> void:
	if vibrate and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)


# ---------------- Toko ----------------

func spend_coins(n: int) -> bool:
	if coins < n:
		return false
	coins -= n
	save()
	return true


func add_tokens(n: int) -> void:
	hint_tokens += n
	save()


func owns_map(id: String) -> bool:
	return owned_maps.has(id)


func unlock_map(id: String) -> void:
	if not owned_maps.has(id):
		owned_maps.append(id)
	save()


func ad_count(key: String) -> int:
	return int(ad_progress.get(key, 0))


## Catat satu iklan yang selesai ditonton. True jika sudah cukup `need` iklan (hadiah boleh diberikan).
func ad_tick(key: String, need: int) -> bool:
	var n := ad_count(key) + 1
	if n >= need:
		ad_progress.erase(key)
		save()
		return true
	ad_progress[key] = n
	save()
	return false
