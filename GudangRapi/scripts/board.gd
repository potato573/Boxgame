class_name Board
extends Node2D
## Papan permainan: menggambar petak dan menjalankan semua animasi (gerak, dorong, masuk target, tabrak, menang).

signal animation_finished

const BASE_STEP := 0.11

var game: Sokoban
var cs := 64.0            # ukuran petak dalam piksel
var quiet := false        # true untuk papan hiasan di menu (tanpa suara/getar)
var box_nodes: Array[BoxPiece] = []
var player_node: PlayerPiece
var _goal_layer: GoalLayer
var _hint_layer: HintLayer
var _pieces: Node2D
var _tweens: Dictionary = {}
var _ambient: CPUParticles2D
var _base_pos := Vector2.ZERO
var shake_off := Vector2.ZERO:
	set(v):
		shake_off = v
		position = _base_pos + v


func _init() -> void:
	_goal_layer = GoalLayer.new()
	_goal_layer.board = self
	add_child(_goal_layer)
	_hint_layer = HintLayer.new()
	_hint_layer.board = self
	_pieces = Node2D.new()
	add_child(_pieces)
	add_child(_hint_layer)
	Settings.changed.connect(_on_settings)


## Kualitas grafik: 0 rendah, 1 menengah, 2 tinggi.
func q() -> int:
	return Settings.graphics


func _on_settings() -> void:
	_rebuild_ambient()
	queue_redraw()
	for n in box_nodes:
		n.queue_redraw()
	if player_node:
		player_node.queue_redraw()


func setup(g: Sokoban, intro := true) -> void:
	game = g
	for n in _pieces.get_children():
		n.queue_free()
	box_nodes.clear()
	_tweens.clear()
	for i in g.boxes.size():
		var b := BoxPiece.new()
		b.board = self
		_pieces.add_child(b)
		box_nodes.append(b)
	player_node = PlayerPiece.new()
	player_node.board = self
	_pieces.add_child(player_node)
	clear_hint()
	sync(true)
	queue_redraw()
	_rebuild_ambient()
	if intro and Settings.anim_mul() > 0.0:
		_intro()


## Muat ulang ukuran: papan dipusatkan di dalam `rect` (koordinat induk).
func fit(rect: Rect2) -> void:
	if game == null or game.width == 0:
		return
	cs = floorf(minf(rect.size.x / game.width, rect.size.y / game.height))
	cs = clampf(cs, 16.0, 120.0)
	var size := Vector2(game.width, game.height) * cs
	_base_pos = (rect.position + (rect.size - size) / 2.0).round()
	position = _base_pos + shake_off
	sync(true)
	queue_redraw()
	_rebuild_ambient()


func cell_center(p: Vector2i) -> Vector2:
	return (Vector2(p) + Vector2(0.5, 0.5)) * cs


func cell_at(global_point: Vector2) -> Vector2i:
	var local := to_local(global_point) / cs
	return Vector2i(floori(local.x), floori(local.y))


func board_size() -> Vector2:
	return Vector2(game.width, game.height) * cs


## Pasang posisi semua bidak tanpa animasi.
func sync(instant := false) -> void:
	if game == null:
		return
	for i in box_nodes.size():
		var b := box_nodes[i]
		_kill(b)
		b.position = cell_center(game.boxes[i])
		b.scale = Vector2.ONE
		b.on_goal = game.goals.has(game.boxes[i])
		b.glow = 1.0 if b.on_goal else 0.0
		b.queue_redraw()
	if player_node:
		_kill(player_node)
		player_node.position = cell_center(game.player)
		player_node.scale = Vector2.ONE
		player_node.queue_redraw()
	if instant:
		_goal_layer.queue_redraw()


func _kill(n: Node) -> void:
	var t: Tween = _tweens.get(n)
	if t and t.is_valid():
		t.kill()
	_tweens.erase(n)


func _tw(n: Node) -> Tween:
	_kill(n)
	var t := n.create_tween()
	_tweens[n] = t
	return t


func _sfx(n: String, vary := 0.0, pitch := 1.0) -> void:
	if not quiet:
		Sfx.play(n, vary, pitch)


func _buzz(ms: int) -> void:
	if not quiet:
		Settings.buzz(ms)


func step_time() -> float:
	return BASE_STEP * Settings.anim_mul()


func _rand(p: Vector2i, salt: float) -> float:
	return fposmod(sin(p.x * 12.9898 + p.y * 78.233 + salt * 37.719) * 43758.5453, 1.0)


func _draw() -> void:
	if game == null:
		return
	var deco := MapThemes.deco(Settings.map_id)
	var floor_a := Pal.col("floor")
	var floor_b := Pal.col("floor2")
	for p: Vector2i in game.floor_cells.keys():
		var r := Rect2(Vector2(p) * cs, Vector2(cs, cs))
		draw_rect(r, floor_b if (p.x + p.y) % 2 else floor_a)
		_floor_deco(deco, p, r)
	if q() >= 2:
		_draw_ao()
	# Tembok hanya yang bersebelahan dengan lantai, supaya bentuk gudang terlihat rapi.
	for p: Vector2i in game.walls.keys():
		if not _touches_floor(p):
			continue
		var r := Rect2(Vector2(p) * cs, Vector2(cs, cs)).grow(-cs * 0.02)
		match deco:
			"forest":
				_wall_forest(p, r)
			"snow":
				_wall_snow(p, r)
			"desert":
				_wall_desert(p, r)
			_:
				_wall_plain(r)


func _wall_plain(r: Rect2) -> void:
	_round_rect(r, cs * 0.1, Pal.col("walltop"))
	_round_rect(Rect2(r.position + Vector2(0, cs * 0.08), r.size - Vector2(0, cs * 0.08)), cs * 0.1, Pal.col("wall"))
	if q() >= 1:
		var hl := Color(1, 1, 1, 0.22)
		draw_line(r.position + Vector2(cs * 0.1, cs * 0.04), Vector2(r.end.x - cs * 0.1, r.position.y + cs * 0.04), hl, maxf(1.5, cs * 0.04), true)
		draw_rect(Rect2(r.position.x + cs * 0.05, r.end.y - cs * 0.1, r.size.x - cs * 0.1, cs * 0.06), Color(0, 0, 0, 0.12))


func _wall_forest(p: Vector2i, r: Rect2) -> void:
	var c := r.get_center()
	var wall := Pal.col("wall")
	var top := Pal.col("walltop")
	if q() == 0:
		draw_circle(c + Vector2(0, cs * 0.04), cs * 0.44, wall, true, -1.0, true)
		draw_circle(c - Vector2(cs * 0.05, cs * 0.06), cs * 0.34, top, true, -1.0, true)
		return
	# pohon: bayangan, batang, tajuk berlapis
	_shadow(c + Vector2(0, cs * 0.32), cs * 0.34)
	draw_rect(Rect2(c + Vector2(-cs * 0.06, cs * 0.12), Vector2(cs * 0.12, cs * 0.26)), Color("#6b4423"))
	var tilt := (_rand(p, 1.0) - 0.5) * cs * 0.06
	draw_circle(c + Vector2(tilt, -cs * 0.02), cs * 0.43, wall, true, -1.0, true)
	draw_circle(c + Vector2(-cs * 0.17 + tilt, cs * 0.06), cs * 0.27, wall.darkened(0.08), true, -1.0, true)
	draw_circle(c + Vector2(cs * 0.17 + tilt, cs * 0.07), cs * 0.25, wall.darkened(0.08), true, -1.0, true)
	draw_circle(c + Vector2(-cs * 0.08 + tilt, -cs * 0.1), cs * 0.27, top, true, -1.0, true)
	draw_circle(c + Vector2(-cs * 0.14 + tilt, -cs * 0.16), cs * 0.1, top.lightened(0.25), true, -1.0, true)


func _wall_snow(p: Vector2i, r: Rect2) -> void:
	var c := r.get_center()
	if q() == 0 or _rand(p, 2.0) < 0.45:
		_round_rect(r, cs * 0.14, Pal.col("wall"))
		_round_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.5)), cs * 0.14, Pal.col("walltop"))
		if q() >= 1:
			draw_line(r.position + Vector2(cs * 0.12, cs * 0.55), r.position + Vector2(cs * 0.4, cs * 0.45), Color(1, 1, 1, 0.55), maxf(1.5, cs * 0.04), true)
		return
	# pohon cemara bersalju
	_shadow(c + Vector2(0, cs * 0.34), cs * 0.3)
	draw_rect(Rect2(c + Vector2(-cs * 0.05, cs * 0.2), Vector2(cs * 0.1, cs * 0.16)), Color("#6b4423"))
	var green := Color("#2f6b4f")
	for i in 3:
		var y := c.y + cs * (0.2 - i * 0.22)
		var half := cs * (0.36 - i * 0.07)
		draw_colored_polygon(PackedVector2Array([Vector2(c.x - half, y), Vector2(c.x + half, y), Vector2(c.x, y - cs * 0.3)]), green)
		draw_colored_polygon(PackedVector2Array([Vector2(c.x - half * 0.55, y - cs * 0.16), Vector2(c.x + half * 0.55, y - cs * 0.16), Vector2(c.x, y - cs * 0.3)]), Color("#f4f9ff"))


func _wall_desert(p: Vector2i, r: Rect2) -> void:
	var c := r.get_center()
	_round_rect(r, cs * 0.1, Pal.col("walltop"))
	_round_rect(Rect2(r.position + Vector2(0, cs * 0.08), r.size - Vector2(0, cs * 0.08)), cs * 0.1, Pal.col("wall"))
	var line := Color(0, 0, 0, 0.14)
	draw_line(r.position + Vector2(cs * 0.08, cs * 0.5), Vector2(r.end.x - cs * 0.08, r.position.y + cs * 0.5), line, maxf(1.0, cs * 0.03), true)
	draw_line(r.position + Vector2(cs * 0.5, cs * 0.1), r.position + Vector2(cs * 0.5, cs * 0.5), line, maxf(1.0, cs * 0.03), true)
	if q() >= 1 and _rand(p, 3.0) > 0.6:
		# kaktus kecil di atas batu
		var g := Color("#4f9a4a")
		var w := cs * 0.1
		draw_line(c + Vector2(0, cs * 0.18), c + Vector2(0, -cs * 0.2), g, w, true)
		draw_line(c + Vector2(0, cs * 0.04), c + Vector2(-cs * 0.16, cs * 0.04), g, w * 0.8, true)
		draw_line(c + Vector2(-cs * 0.16, cs * 0.04), c + Vector2(-cs * 0.16, -cs * 0.08), g, w * 0.8, true)
		draw_line(c + Vector2(0, -cs * 0.02), c + Vector2(cs * 0.15, -cs * 0.02), g, w * 0.8, true)
		draw_line(c + Vector2(cs * 0.15, -cs * 0.02), c + Vector2(cs * 0.15, -cs * 0.14), g, w * 0.8, true)
		draw_circle(c + Vector2(0, -cs * 0.22), w * 0.5, g, true, -1.0, true)


func _floor_deco(deco: String, p: Vector2i, r: Rect2) -> void:
	var u := cs
	match deco:
		"plank":
			var seam := Color(0, 0, 0, 0.1)
			draw_line(r.position, Vector2(r.end.x, r.position.y), seam, maxf(1.0, u * 0.02))
			if int(_rand(p, 4.0) * 3.0) == 0:
				draw_line(r.position + Vector2(u * 0.5, 0), r.position + Vector2(u * 0.5, u), seam, maxf(1.0, u * 0.02))
			if q() >= 1:
				var gr := Color(0, 0, 0, 0.06)
				draw_line(r.position + Vector2(u * 0.12, u * 0.3), r.position + Vector2(u * 0.7, u * 0.34), gr, maxf(1.0, u * 0.02), true)
				draw_line(r.position + Vector2(u * 0.3, u * 0.7), r.position + Vector2(u * 0.88, u * 0.66), gr, maxf(1.0, u * 0.02), true)
		"forest":
			var g := Pal.col("wall").lightened(0.1)
			var n := 2 if q() == 0 else 4
			for i in n:
				if _rand(p, 5.0 + i) < 0.55:
					var o := Vector2(_rand(p, 9.0 + i), _rand(p, 17.0 + i)) * u * 0.8 + Vector2(u, u) * 0.1
					var b := r.position + o
					draw_line(b, b + Vector2(-u * 0.04, -u * 0.12), Color(g, 0.7), maxf(1.2, u * 0.03), true)
					draw_line(b, b + Vector2(u * 0.05, -u * 0.1), Color(g, 0.7), maxf(1.2, u * 0.03), true)
			if q() >= 1 and _rand(p, 6.0) > 0.86:
				var fc: Color = [Color("#ffffff"), Color("#ffd166"), Color("#ff9ebb")][int(_rand(p, 7.0) * 3.0) % 3]
				var fp := r.position + Vector2(_rand(p, 8.0), _rand(p, 10.0)) * u * 0.7 + Vector2(u, u) * 0.15
				draw_circle(fp, u * 0.045, fc, true, -1.0, true)
				draw_circle(fp, u * 0.02, Color("#e6a817"), true, -1.0, true)
		"snow":
			var dim := Color("#bcd3e6")
			if _rand(p, 11.0) > 0.5:
				var sp := r.position + Vector2(_rand(p, 12.0), _rand(p, 13.0)) * u * 0.7 + Vector2(u, u) * 0.15
				draw_circle(sp, u * 0.03, Color(dim, 0.7), true, -1.0, true)
			if q() >= 1:
				draw_set_transform(r.position + Vector2(u * 0.5, u * 0.78), 0.0, Vector2(1.0, 0.35))
				draw_circle(Vector2.ZERO, u * (0.22 + 0.1 * _rand(p, 14.0)), Color(0.75, 0.85, 0.95, 0.28), true, -1.0, true)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"desert":
			var rip := Color(0.55, 0.38, 0.15, 0.16)
			if _rand(p, 15.0) > 0.4:
				var o := Vector2(u * 0.5, u * (0.35 + 0.35 * _rand(p, 16.0)))
				draw_arc(r.position + o, u * 0.3, PI * 1.15, PI * 1.85, 10, rip, maxf(1.2, u * 0.03), true)
			if q() >= 1 and _rand(p, 18.0) > 0.8:
				var st := r.position + Vector2(_rand(p, 19.0), _rand(p, 20.0)) * u * 0.7 + Vector2(u, u) * 0.15
				draw_circle(st, u * 0.05, Color("#b9a27a"), true, -1.0, true)
		_:
			pass


## Bayangan tepi di lantai yang bersebelahan dengan tembok (grafik tinggi).
func _draw_ao() -> void:
	var d := cs * 0.28
	var dark := Color(0, 0, 0, 0.16)
	var clear := Color(0, 0, 0, 0.0)
	for p: Vector2i in game.floor_cells.keys():
		var o := Vector2(p) * cs
		if game.walls.has(p + Vector2i.UP):
			draw_polygon(PackedVector2Array([o, o + Vector2(cs, 0), o + Vector2(cs, d), o + Vector2(0, d)]), PackedColorArray([dark, dark, clear, clear]))
		if game.walls.has(p + Vector2i.LEFT):
			draw_polygon(PackedVector2Array([o, o + Vector2(d, 0), o + Vector2(d, cs), o + Vector2(0, cs)]), PackedColorArray([dark, clear, clear, dark]))
		if game.walls.has(p + Vector2i.RIGHT):
			draw_polygon(PackedVector2Array([o + Vector2(cs - d, 0), o + Vector2(cs, 0), o + Vector2(cs, cs), o + Vector2(cs - d, cs)]), PackedColorArray([clear, dark, dark, clear]))
		if game.walls.has(p + Vector2i.DOWN):
			draw_polygon(PackedVector2Array([o + Vector2(0, cs - d), o + Vector2(cs, cs - d), o + Vector2(cs, cs), o + Vector2(0, cs)]), PackedColorArray([clear, clear, dark, dark]))


func _shadow(center: Vector2, radius: float, alpha := 0.2) -> void:
	draw_set_transform(center, 0.0, Vector2(1.0, 0.38))
	draw_circle(Vector2.ZERO, radius, Color(0, 0, 0, alpha), true, -1.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _touches_floor(p: Vector2i) -> bool:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if game.floor_cells.has(p + Vector2i(dx, dy)):
				return true
	return false


func _round_rect(r: Rect2, radius: float, color: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(int(radius))
	sb.anti_aliasing = true
	draw_style_box(sb, r)


## Partikel suasana: salju, daun, debu pasir, atau debu halus (menengah/tinggi).
func _rebuild_ambient() -> void:
	if _ambient and is_instance_valid(_ambient):
		_ambient.queue_free()
	_ambient = null
	if game == null or game.width == 0 or q() == 0:
		return
	var deco := MapThemes.deco(Settings.map_id)
	var hi := q() >= 2
	var bs := board_size()
	var p := CPUParticles2D.new()
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.local_coords = true
	p.texture = Fx.dot()
	var dot_scale := cs * 0.1 / 16.0
	match deco:
		"snow":
			p.amount = 60 if hi else 26
			p.lifetime = 4.5
			p.position = Vector2(bs.x / 2.0, -cs * 0.4)
			p.emission_rect_extents = Vector2(bs.x / 2.0, 2.0)
			p.direction = Vector2.DOWN
			p.spread = 18.0
			p.initial_velocity_min = bs.y / 4.5 * 0.8
			p.initial_velocity_max = bs.y / 4.5 * 1.3
			p.scale_amount_min = dot_scale * 0.5
			p.scale_amount_max = dot_scale * 1.1
			p.color = Color(1, 1, 1, 0.85)
		"forest":
			p.texture = Fx.leaf()
			p.amount = 16 if hi else 7
			p.lifetime = 6.0
			p.position = Vector2(bs.x / 2.0, -cs * 0.4)
			p.emission_rect_extents = Vector2(bs.x / 2.0, 2.0)
			p.direction = Vector2(0.4, 1.0)
			p.spread = 25.0
			p.initial_velocity_min = bs.y / 6.0 * 0.6
			p.initial_velocity_max = bs.y / 6.0 * 1.0
			p.angular_velocity_min = -120.0
			p.angular_velocity_max = 120.0
			p.scale_amount_min = cs * 0.2 / 24.0
			p.scale_amount_max = cs * 0.32 / 24.0
			var cr := Gradient.new()
			cr.colors = PackedColorArray([Color("#6fbf5a"), Color("#e0a63a"), Color("#8cc971")])
			cr.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
			p.color_initial_ramp = cr
		"desert":
			p.amount = 30 if hi else 12
			p.lifetime = 3.5
			p.position = Vector2(-cs * 0.3, bs.y / 2.0)
			p.emission_rect_extents = Vector2(2.0, bs.y / 2.0)
			p.direction = Vector2(1.0, 0.1)
			p.spread = 10.0
			p.initial_velocity_min = bs.x / 3.5 * 0.9
			p.initial_velocity_max = bs.x / 3.5 * 1.5
			p.scale_amount_min = dot_scale * 0.4
			p.scale_amount_max = dot_scale * 0.9
			p.color = Color(0.85, 0.7, 0.45, 0.55)
		_:
			if not hi:
				return
			p.amount = 14
			p.lifetime = 5.0
			p.position = bs / 2.0
			p.emission_rect_extents = bs / 2.0
			p.direction = Vector2.UP
			p.spread = 40.0
			p.gravity = Vector2.ZERO
			p.initial_velocity_min = cs * 0.08
			p.initial_velocity_max = cs * 0.2
			p.scale_amount_min = dot_scale * 0.4
			p.scale_amount_max = dot_scale * 0.9
			p.color = Color(1, 1, 1, 0.35)
	p.preprocess = p.lifetime
	p.gravity = Vector2.ZERO
	add_child(p)
	_ambient = p
	p.emitting = true


# ---------------- Animasi ----------------

func _intro() -> void:
	var mul := Settings.anim_mul()
	modulate.a = 0.0
	var t := create_tween()
	t.tween_property(self, "modulate:a", 1.0, 0.25 * mul)
	var all: Array[Node2D] = []
	for b in box_nodes:
		all.append(b)
	all.append(player_node)
	for i in all.size():
		var n := all[i]
		var target := n.position
		n.position = target - Vector2(0, cs * 0.8)
		n.scale = Vector2(0.6, 0.6)
		var nt := _tw(n)
		nt.tween_interval(0.12 * mul + i * 0.05 * mul)
		nt.set_parallel(true)
		nt.tween_property(n, "position", target, 0.32 * mul).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		nt.tween_property(n, "scale", Vector2.ONE, 0.32 * mul).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func animate_move(res: Dictionary) -> void:
	var d: Vector2i = res["dir"]
	var dur := step_time()
	if not bool(res["ok"]):
		_bump(Vector2(d))
		return
	var pt := _tw(player_node)
	if dur <= 0.0:
		sync()
	else:
		pt.set_parallel(true)
		pt.tween_property(player_node, "position", cell_center(res["to"]), dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		var squash := Vector2(1.1, 0.9) if d.x != 0 else Vector2(0.9, 1.1)
		pt.tween_property(player_node, "scale", squash, dur * 0.5)
		pt.chain().tween_property(player_node, "scale", Vector2.ONE, dur * 0.5)
	var bi: int = res["box"]
	if bi < 0:
		_sfx("step", 0.08)
		return
	var b := box_nodes[bi]
	var was_on := b.on_goal
	var now_on := game.goals.has(game.boxes[bi])
	b.on_goal = now_on
	_sfx("push", 0.06)
	_buzz(12)
	if dur > 0.0:
		var bt := _tw(b)
		bt.set_parallel(true)
		bt.tween_property(b, "position", cell_center(res["box_to"]), dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		var stretch := Vector2(1.08, 0.93) if d.x != 0 else Vector2(0.93, 1.08)
		bt.tween_property(b, "scale", stretch, dur * 0.5)
		bt.chain().tween_property(b, "scale", Vector2.ONE, dur * 0.6)
		_dust(cell_center(res["box_from"]) - Vector2(d) * cs * 0.45, Vector2(d))
	if now_on and not was_on:
		_on_goal_fx(b, dur)
	elif was_on and not now_on:
		_sfx("ungoal")
		b.glow = 0.0
		b.queue_redraw()


func _on_goal_fx(b: BoxPiece, delay: float) -> void:
	var mul := Settings.anim_mul()
	_sfx("goal", 0.0, 1.0 + 0.06 * game.on_goal_count())
	_buzz(25)
	if mul <= 0.0:
		b.glow = 1.0
		b.queue_redraw()
		return
	var t := b.create_tween()
	t.tween_interval(delay)
	t.tween_property(b, "glow", 1.0, 0.18 * mul)
	t.parallel().tween_property(b, "scale", Vector2(1.22, 1.22), 0.1 * mul)
	t.tween_property(b, "scale", Vector2.ONE, 0.25 * mul).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	get_tree().create_timer(delay).timeout.connect(_sparkle.bind(b.position))
	if q() >= 1:
		get_tree().create_timer(delay).timeout.connect(_ring.bind(cell_center(game.boxes[box_nodes.find(b)]), cs * 0.2, cs * (0.75 if q() >= 2 else 0.55), Color(Pal.col("ok"), 0.9)))


func shake(amount: float, dur := 0.25) -> void:
	if q() < 2 or Settings.anim_mul() <= 0.0:
		return
	var t := create_tween()
	var steps := 6
	for i in steps:
		var k := 1.0 - float(i) / steps
		t.tween_property(self, "shake_off", Vector2(randf_range(-1, 1), randf_range(-1, 1)) * amount * k, dur / steps)
	t.tween_property(self, "shake_off", Vector2.ZERO, 0.05)


func _ring(pos: Vector2, r0: float, r1: float, col: Color, dur := 0.5) -> void:
	var rg := RingFx.new()
	rg.position = pos
	rg.r0 = r0
	rg.r1 = r1
	rg.col = col
	rg.width = maxf(2.0, cs * 0.06)
	add_child(rg)
	var t := rg.create_tween()
	t.tween_property(rg, "t", 1.0, dur * maxf(Settings.anim_mul(), 0.3))
	t.tween_callback(rg.queue_free)


func _bump(d: Vector2) -> void:
	_sfx("bump", 0.05)
	_buzz(8)
	var mul := Settings.anim_mul()
	if mul <= 0.0:
		return
	var home := cell_center(game.player)
	var t := _tw(player_node)
	shake(cs * 0.04, 0.12)
	t.tween_property(player_node, "position", home + d * cs * 0.14, 0.05 * mul)
	t.tween_property(player_node, "position", home, 0.12 * mul).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func animate_undo() -> void:
	_sfx("undo")
	var dur := step_time()
	for i in box_nodes.size():
		var b := box_nodes[i]
		var on := game.goals.has(game.boxes[i])
		b.on_goal = on
		b.glow = 1.0 if on else 0.0
		b.queue_redraw()
		var target := cell_center(game.boxes[i])
		if b.position.distance_to(target) > 1.0:
			if dur > 0.0:
				_tw(b).tween_property(b, "position", target, dur)
			else:
				b.position = target
	var pt := cell_center(game.player)
	if dur > 0.0:
		_tw(player_node).tween_property(player_node, "position", pt, dur)
	else:
		player_node.position = pt


func celebrate() -> void:
	var mul := Settings.anim_mul()
	_sfx("win")
	_buzz(60)
	if mul <= 0.0:
		return
	for i in box_nodes.size():
		var b := box_nodes[i]
		var t := _tw(b)
		var home := b.position
		t.tween_interval(i * 0.08)
		t.tween_property(b, "position", home - Vector2(0, cs * 0.3), 0.14).set_ease(Tween.EASE_OUT)
		t.tween_property(b, "position", home, 0.22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	var pt := _tw(player_node)
	pt.tween_property(player_node, "rotation", TAU, 0.5).set_trans(Tween.TRANS_BACK)
	pt.tween_callback(func() -> void: player_node.rotation = 0.0)
	if not quiet:
		_confetti()
		if q() >= 1:
			for b in box_nodes:
				get_tree().create_timer(0.05).timeout.connect(_ring.bind(b.position, cs * 0.2, cs * (1.3 if q() >= 2 else 0.9), Color(Pal.col("star"), 0.9), 0.7))
		shake(cs * 0.1, 0.35)


# ---------------- Partikel ----------------

func _burst(pos: Vector2, amount: int, life: float, colors: Array[Color], spread: float, speed: Vector2, grav: Vector2, size: Vector2) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = amount
	p.lifetime = life
	p.spread = spread
	p.gravity = grav
	p.initial_velocity_min = speed.x
	p.initial_velocity_max = speed.y
	p.scale_amount_min = size.x
	p.scale_amount_max = size.y
	var grad := Gradient.new()
	grad.set_color(0, colors[0])
	grad.set_color(1, Color(colors[colors.size() - 1], 0.0))
	p.color_ramp = grad
	if colors.size() > 2:
		var cr := Gradient.new()
		cr.offsets = PackedFloat32Array()
		cr.colors = PackedColorArray()
		for i in colors.size():
			cr.add_point(float(i) / (colors.size() - 1), colors[i])
		p.color_initial_ramp = cr
		p.color_ramp = null
	add_child(p)
	p.emitting = true
	get_tree().create_timer(life + 0.3).timeout.connect(p.queue_free)


func _dust(pos: Vector2, d: Vector2) -> void:
	var p_dir := -d
	var c := Pal.col("muted")
	_burst(pos, 6, 0.35, [Color(c, 0.6), c], 50.0, Vector2(cs * 0.6, cs * 1.4), Vector2.ZERO, Vector2(cs * 0.05, cs * 0.09))
	var last := get_child(get_child_count() - 1) as CPUParticles2D
	last.direction = p_dir


func _sparkle(pos: Vector2) -> void:
	_burst(pos, 14 if q() == 0 else (22 if q() == 1 else 34), 0.5, [Color.WHITE, Pal.col("ok")], 180.0, Vector2(cs * 1.5, cs * 3.0), Vector2.ZERO, Vector2(cs * 0.05, cs * 0.1))


func _confetti() -> void:
	var cols: Array[Color] = [Pal.col("accent"), Pal.col("box"), Pal.col("ok"), Color("#4aa3df"), Color("#ffffff")]
	var center := board_size() * Vector2(0.5, 0.2)
	var n := 70 if q() == 0 else (110 if q() == 1 else 180)
	_burst(center, n, 1.6, cols, 70.0, Vector2(cs * 4.0, cs * 9.0), Vector2(0, cs * 9.0), Vector2(cs * 0.08, cs * 0.16))
	var last := get_child(get_child_count() - 1) as CPUParticles2D
	last.direction = Vector2.UP


# ---------------- Petunjuk ----------------

func show_hint(letters: String) -> void:
	_hint_layer.show_path(letters)


func clear_hint() -> void:
	if _hint_layer:
		_hint_layer.show_path("")


# ================== Bidak ==================

class BoxPiece extends Node2D:
	var board: Board
	var on_goal := false
	var phase := randf() * 6.0
	var _t := 0.0
	var glow := 0.0:
		set(v):
			glow = v
			queue_redraw()

	func _process(delta: float) -> void:
		if board.q() >= 2:
			_t += delta
			queue_redraw()

	func _draw() -> void:
		var s := board.cs
		var q := board.q()
		var inset := s * 0.08
		var r := Rect2(Vector2(-s / 2 + inset, -s / 2 + inset), Vector2(s - inset * 2, s - inset * 2))
		var face := Pal.col("box").lerp(Pal.col("ok"), glow)
		var edge := Pal.col("boxd").lerp(Pal.col("okd"), glow)
		var radius := s * 0.13
		if q >= 1:
			board._shadow_on(self, Vector2(0, s * 0.4), s * 0.36, 0.22)
		if q >= 2 and glow > 0.0:
			for i in 3:
				draw_circle(Vector2.ZERO, s * (0.5 + 0.09 * i), Color(Pal.col("ok"), 0.07 * glow), true, -1.0, true)
		board._piece_rect(self, Rect2(r.position + Vector2(0, s * 0.05), r.size), radius, edge)
		board._piece_rect(self, r, radius, edge)
		board._piece_rect(self, r.grow(-s * 0.05), radius * 0.7, face)
		if q >= 1:
			# kilau atas dan bayangan bawah supaya terlihat bervolume
			var inner := r.grow(-s * 0.05)
			board._piece_rect(self, Rect2(inner.position + Vector2(s * 0.03, s * 0.03), Vector2(inner.size.x - s * 0.06, inner.size.y * 0.3)), radius * 0.5, Color(1, 1, 1, 0.2))
			board._piece_rect(self, Rect2(inner.position + Vector2(0, inner.size.y * 0.78), Vector2(inner.size.x, inner.size.y * 0.22)), radius * 0.5, Color(0, 0, 0, 0.1))
		var a := r.grow(-s * 0.1)
		var w := s * 0.07
		draw_line(a.position, a.end, edge, w, true)
		draw_line(Vector2(a.end.x, a.position.y), Vector2(a.position.x, a.end.y), Color(edge, 0.35), w * 0.6, true)
		if q >= 2:
			# kilatan berkala
			var k := fposmod(_t * 0.5 + phase, 1.0)
			if k < 0.25:
				var amt := sin(k / 0.25 * PI)
				var c := Vector2(-s * 0.26, -s * 0.26)
				var L := s * 0.16 * amt
				var wd := maxf(1.5, s * 0.03)
				draw_line(c - Vector2(L, 0), c + Vector2(L, 0), Color(1, 1, 1, 0.9 * amt), wd, true)
				draw_line(c - Vector2(0, L), c + Vector2(0, L), Color(1, 1, 1, 0.9 * amt), wd, true)


class PlayerPiece extends Node2D:
	var board: Board
	var _trail: Array = []   # [{p: Vector2, a: float}]
	var _last := Vector2.ZERO
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		if board.q() < 2:
			if not _trail.is_empty():
				_trail.clear()
				queue_redraw()
			return
		if position.distance_to(_last) > board.cs * 0.12:
			_trail.append({"p": position, "a": 1.0})
			_last = position
			if _trail.size() > 7:
				_trail.pop_front()
		for e: Dictionary in _trail:
			e["a"] = float(e["a"]) - delta * 3.2
		while not _trail.is_empty() and float(_trail[0]["a"]) <= 0.0:
			_trail.pop_front()
		queue_redraw()

	func _draw() -> void:
		var s := board.cs
		var q := board.q()
		var rad := s * 0.38
		for e: Dictionary in _trail:
			draw_circle((e["p"] as Vector2) - position, rad * (0.35 + 0.5 * float(e["a"])), Color(Pal.col("accent"), 0.22 * float(e["a"])), true, -1.0, true)
		if q >= 1:
			board._shadow_on(self, Vector2(0, s * 0.36), s * 0.34, 0.24)
		if q >= 2:
			var pulse := 0.5 + 0.5 * sin(_t * 3.0)
			draw_circle(Vector2.ZERO, rad * (1.35 + 0.1 * pulse), Color(Pal.col("accent"), 0.10), true, -1.0, true)
		draw_circle(Vector2(0, s * 0.05), rad, Pal.col("accentd"), true, -1.0, true)
		draw_circle(Vector2.ZERO, rad, Pal.col("accent"), true, -1.0, true)
		if q >= 1:
			draw_circle(Vector2(-rad * 0.3, -rad * 0.34), rad * 0.42, Color(1, 1, 1, 0.16), true, -1.0, true)
			board._shadow_on(self, Vector2(-rad * 0.32, -rad * 0.42), rad * 0.2, 0.0)
			draw_circle(Vector2(-rad * 0.34, -rad * 0.4), rad * 0.16, Color(1, 1, 1, 0.55), true, -1.0, true)


class RingFx extends Node2D:
	var r0 := 10.0
	var r1 := 40.0
	var col := Color.WHITE
	var width := 3.0
	var t := 0.0:
		set(v):
			t = v
			queue_redraw()

	func _draw() -> void:
		draw_arc(Vector2.ZERO, lerpf(r0, r1, t), 0.0, TAU, 40, Color(col, col.a * (1.0 - t)), width * (1.0 - 0.6 * t), true)


## Bayangan elips di bawah bidak (digambar pada CanvasItem `n`).
func _shadow_on(n: CanvasItem, center: Vector2, radius: float, alpha: float) -> void:
	if alpha <= 0.0:
		return
	n.draw_set_transform(center, 0.0, Vector2(1.0, 0.38))
	n.draw_circle(Vector2.ZERO, radius, Color(0, 0, 0, alpha), true, -1.0, true)
	n.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _piece_rect(n: CanvasItem, r: Rect2, radius: float, color: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(int(radius))
	sb.anti_aliasing = true
	n.draw_style_box(sb, r)


class GoalLayer extends Node2D:
	var board: Board
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		if board.game == null:
			return
		var s := board.cs
		var col := Pal.col("accent")
		var pulse := 1.0 + 0.05 * sin(_t * 3.0)
		var spin := _t * 0.6 if Settings.anim_mul() > 0.0 else 0.0
		var qq := board.q()
		for g: Vector2i in board.game.goals.keys():
			var c := board.cell_center(g)
			var rad := s * 0.2 * pulse
			if qq >= 1:
				draw_circle(c, s * 0.3 * pulse, Color(col, 0.10), true, -1.0, true)
			if qq >= 2:
				draw_circle(c, s * 0.42 * pulse, Color(col, 0.06), true, -1.0, true)
			var seg := 10
			for i in seg:
				var a0 := spin + TAU * i / seg
				draw_arc(c, rad, a0, a0 + TAU / seg * 0.55, 6, col, maxf(2.0, s * 0.05), true)


class HintLayer extends Node2D:
	var board: Board
	var letters := ""

	func show_path(l: String) -> void:
		letters = l
		modulate.a = 1.0
		queue_redraw()
		if l != "":
			var t := create_tween().set_loops(3)
			t.tween_property(self, "modulate:a", 0.45, 0.4)
			t.tween_property(self, "modulate:a", 1.0, 0.4)

	func _draw() -> void:
		if letters == "" or board.game == null:
			return
		var s := board.cs
		var p := board.game.player
		var col := Color("#4aa3df")
		for i in letters.length():
			var d: Vector2i = Sokoban.DIRS[letters[i]]
			var a := board.cell_center(p)
			var b := board.cell_center(p + d)
			var alpha := 1.0 - float(i) / (letters.length() + 1)
			var c := Color(col, alpha)
			draw_line(a, b, c, s * 0.08, true)
			var dir := Vector2(d)
			var tip := b - dir * s * 0.12
			var side := Vector2(-dir.y, dir.x)
			draw_colored_polygon(PackedVector2Array([tip + dir * s * 0.12, tip - dir * s * 0.08 + side * s * 0.13, tip - dir * s * 0.08 - side * s * 0.13]), c)
			p += d
