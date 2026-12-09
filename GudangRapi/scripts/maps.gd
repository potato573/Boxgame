class_name MapThemes
## Tema peta (tampilan papan). Tiga bawaan gratis; hutan, salju, dan gurun dibuka dengan koin atau 2 iklan.
## Warna di OVERLAY menimpa palet dasar (terang). Untuk mode gelap warnanya digelapkan otomatis.

const ORDER: PackedStringArray = ["gudang", "kayu", "pastel", "hutan", "salju", "gurun"]

const INFO := {
	"gudang": {"name": "Gudang", "price": 0, "deco": "none"},
	"kayu": {"name": "Kayu", "price": 0, "deco": "plank"},
	"pastel": {"name": "Pastel", "price": 0, "deco": "none"},
	"hutan": {"name": "Hutan", "price": 300, "deco": "forest"},
	"salju": {"name": "Salju", "price": 300, "deco": "snow"},
	"gurun": {"name": "Gurun", "price": 300, "deco": "desert"},
}

const OVERLAY := {
	"kayu": {"bg": Color("#efe5d6"), "floor": Color("#e6d3b3"), "floor2": Color("#dfcaa6"), "wall": Color("#7b4e2c"), "walltop": Color("#9b6a3e")},
	"pastel": {"bg": Color("#f4ecf4"), "floor": Color("#e9dce9"), "floor2": Color("#e2d3e3"), "wall": Color("#8b6bab"), "walltop": Color("#a78bc4")},
	"hutan": {"bg": Color("#e3efdc"), "floor": Color("#c3dcaa"), "floor2": Color("#b8d49e"), "wall": Color("#2f6b3a"), "walltop": Color("#58a05f"), "box": Color("#c98a3d"), "boxd": Color("#7a4a1a")},
	"salju": {"bg": Color("#e8f1f8"), "floor": Color("#f4f8fc"), "floor2": Color("#e6eef6"), "wall": Color("#9fc4de"), "walltop": Color("#ffffff")},
	"gurun": {"bg": Color("#f5e6c8"), "floor": Color("#ecd5a4"), "floor2": Color("#e5cb96"), "wall": Color("#b8723a"), "walltop": Color("#d4915a"), "box": Color("#8b5a2b"), "boxd": Color("#4e2f12")},
}


static func title_of(id: String) -> String:
	return str((INFO.get(id, INFO["gudang"]) as Dictionary)["name"])


static func price(id: String) -> int:
	return int((INFO.get(id, INFO["gudang"]) as Dictionary)["price"])


static func deco(id: String) -> String:
	return str((INFO.get(id, INFO["gudang"]) as Dictionary)["deco"])


## Palet lengkap (UI + papan) untuk peta tertentu.
static func palette(id: String, dark: bool) -> Dictionary:
	var pal: Dictionary = (Pal.DARK if dark else Pal.LIGHT).duplicate()
	var o: Dictionary = OVERLAY.get(id, {})
	for k: String in o.keys():
		var col: Color = o[k]
		if dark:
			col = _dim(k, col)
		pal[k] = col
	return pal


static func _dim(key: String, col: Color) -> Color:
	match key:
		"bg":
			return col.darkened(0.82)
		"floor":
			return col.darkened(0.6)
		"floor2":
			return col.darkened(0.66)
		"wall":
			return col.darkened(0.3)
		"walltop":
			return col.darkened(0.22)
	return col
