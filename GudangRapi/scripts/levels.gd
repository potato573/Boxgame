class_name Levels
## Data level dari assets/levels.json: 5 level buatan tangan + 150 level acak yang pasti bisa diselesaikan
## (dibuat oleh tools/make_levels.py, port dari generator versi HTML). Tiap level punya par dan satu solusi.

static var _data: Array = []


static func _ensure() -> void:
	if not _data.is_empty():
		return
	var f := FileAccess.open("res://assets/levels.json", FileAccess.READ)
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Array:
		_data = parsed


static func count() -> int:
	_ensure()
	return _data.size()


static func get_map(i: int) -> PackedStringArray:
	_ensure()
	var d: Dictionary = _data[i]
	return PackedStringArray(d["map"] as Array)


static func get_par(i: int) -> int:
	_ensure()
	return int((_data[i] as Dictionary)["par"])


static func get_solution(i: int) -> String:
	_ensure()
	return str((_data[i] as Dictionary)["sol"])
