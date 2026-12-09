class_name Fx
## Tekstur kecil buatan kode (partikel) dan animasi UI ringan untuk grafik menengah/tinggi.

static var _dot: ImageTexture
static var _leaf: ImageTexture


static func dot() -> ImageTexture:
	if _dot == null:
		var n := 16
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var d := Vector2(x + 0.5, y + 0.5).distance_to(Vector2(n / 2.0, n / 2.0)) / (n / 2.0)
				img.set_pixel(x, y, Color(1, 1, 1, clampf(1.8 * (1.0 - d), 0.0, 1.0)))
		_dot = ImageTexture.create_from_image(img)
	return _dot


static func leaf() -> ImageTexture:
	if _leaf == null:
		var w := 24
		var h := 12
		var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
		for y in h:
			for x in w:
				var nx := (x + 0.5 - w / 2.0) / (w / 2.0)
				var ny := (y + 0.5 - h / 2.0) / (h / 2.0)
				img.set_pixel(x, y, Color(1, 1, 1, clampf((1.0 - nx * nx - ny * ny) * 4.0, 0.0, 1.0)))
		_leaf = ImageTexture.create_from_image(img)
	return _leaf


## Munculkan kontrol satu per satu (pudar + membesar). Dipanggil hanya di grafik menengah/tinggi.
static func pop_in(nodes: Array, step := 0.06) -> void:
	for i in nodes.size():
		var n := nodes[i] as Control
		if n == null:
			continue
		n.modulate.a = 0.0
		var t := n.create_tween()
		t.tween_interval(i * step)
		t.tween_callback(func() -> void:
			n.pivot_offset = n.size / 2.0
			n.scale = Vector2(0.9, 0.9))
		t.tween_property(n, "modulate:a", 1.0, 0.22)
		var t2 := n.create_tween()
		t2.tween_interval(i * step + 0.02)
		t2.tween_property(n, "scale", Vector2.ONE, 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
