class_name Pal
## Warna tema terang dan gelap (diambil dari versi HTML Gudang Rapi).

const LIGHT := {
	"bg": Color("#e6eef0"), "panel": Color("#ffffff"), "fg": Color("#173038"), "muted": Color("#557078"),
	"floor": Color("#cfdcde"), "floor2": Color("#c6d5d8"), "wall": Color("#35606b"), "walltop": Color("#4d7f8b"),
	"box": Color("#f0ab2e"), "boxd": Color("#9a6408"), "ok": Color("#3fae72"), "okd": Color("#1f6e45"),
	"accent": Color("#d9533c"), "accentd": Color("#9e3524"), "line": Color("#bfd0d4"), "star": Color("#f5b82e"),
}
const DARK := {
	"bg": Color("#0e191d"), "panel": Color("#18282e"), "fg": Color("#e8f3f4"), "muted": Color("#93adb3"),
	"floor": Color("#203238"), "floor2": Color("#1c2c32"), "wall": Color("#42707b"), "walltop": Color("#5b929e"),
	"box": Color("#f0ab2e"), "boxd": Color("#9a6408"), "ok": Color("#3fae72"), "okd": Color("#1f6e45"),
	"accent": Color("#d9533c"), "accentd": Color("#9e3524"), "line": Color("#2d444b"), "star": Color("#f5b82e"),
}

static var c: Dictionary = LIGHT


static func use(dark: bool, map_id := "gudang") -> void:
	c = MapThemes.palette(map_id, dark)


static func col(key: String) -> Color:
	return c[key]
