class_name DragScroll
extends ScrollContainer
## ScrollContainer yang bisa digulir dengan seret jari, walau jari mulai di atas tombol.
## Jika jari bergeser lebih dari ambang, tombol yang tertekan dibatalkan supaya tidak ikut terklik.

const THRESHOLD := 16.0

var _down := false
var _drag := false
var _start := Vector2.ZERO
var _last_y := 0.0


func _input(e: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var mb := e as InputEventMouseButton
		if mb.pressed:
			_down = get_global_rect().has_point(mb.global_position)
			if _down:
				var h := get_viewport().gui_get_hovered_control()
				if h is Slider:
					_down = false
			_drag = false
			_start = mb.global_position
			_last_y = mb.global_position.y
		else:
			_down = false
			_drag = false
	elif e is InputEventMouseMotion and _down:
		var mm := e as InputEventMouseMotion
		if not _drag and absf(mm.global_position.y - _start.y) > THRESHOLD:
			_drag = true
			_last_y = mm.global_position.y
			get_viewport().gui_release_focus()   # membatalkan tekanan tombol di bawah jari
		if _drag:
			scroll_vertical -= int(mm.global_position.y - _last_y)
			_last_y = mm.global_position.y
