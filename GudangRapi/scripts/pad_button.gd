class_name PadButton
extends Button
## Tombol bulat bercincin ganda berisi anak panah (gaya tombol gamepad).
## Area sentuhnya bulat, jadi tombol yang berdekatan di susunan berlian tidak saling menimpa.

var kind := "up"


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	var empty := StyleBoxEmpty.new()
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(st, empty)


func _has_point(point: Vector2) -> bool:
	return point.distance_to(size / 2.0) <= minf(size.x, size.y) / 2.0


func _draw() -> void:
	var mode := get_draw_mode()
	var down := mode == BaseButton.DRAW_PRESSED or mode == BaseButton.DRAW_HOVER_PRESSED
	var c := size / 2.0
	var r := minf(size.x, size.y) / 2.0 * (0.94 if down else 1.0)
	draw_circle(c, r, Color("#2c3234") if down else Color("#0b0e0f"), true, -1.0, true)
	draw_arc(c, r - 1.5, 0.0, TAU, 56, Color(1, 1, 1, 0.3), 2.0, true)       # tepi tipis supaya terlihat di tema gelap
	draw_arc(c, r * 0.84, 0.0, TAU, 56, Color(1, 1, 1, 0.95), maxf(2.5, r * 0.05), true)  # cincin putih
	IconButton.draw_icon_shape(self, kind, c, r * 0.52, Color.WHITE)
