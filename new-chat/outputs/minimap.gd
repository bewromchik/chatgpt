extends Control

var world
var map_tex: ImageTexture
var dungeon_tex: ImageTexture
var point = Vector2.ZERO
var heading = 0.0
var stage = 0
var claimed: Array = []
var event_point = Vector2(999, 999)
var underground = false

func setup(w) -> void:
	world = w
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var img = Image.create(160, 160, false, Image.FORMAT_RGBA8)
	var cave = Image.create(160, 160, false, Image.FORMAT_RGBA8)
	for y in range(160):
		for x in range(160):
			var q = Vector2(x - 80, y - 80)
			if q.length() > 79:
				img.set_pixel(x, y, Color.TRANSPARENT)
				cave.set_pixel(x, y, Color.TRANSPARENT)
				continue
			var p = q / 1.52
			var c = Color("#387581")
			if world.island(p.x, p.y):
				c = Color("#c5a77c") if world.road(p.x, p.y) else (Color("#82938c") if p.y < -17 else Color("#80aa70"))
			img.set_pixel(x, y, c)
			var cc = Color("#26394c")
			if x > 17 and x < 143 and y > 10 and y < 150:
				cc = Color("#63728a")
			cave.set_pixel(x, y, cc)
	map_tex = ImageTexture.create_from_image(img)
	dungeon_tex = ImageTexture.create_from_image(cave)
	queue_redraw()

func update_map(p: Vector2, dir: float, st: int, flags: Array, ev: Vector2) -> void:
	point = p
	heading = dir
	stage = st
	claimed = flags
	event_point = ev
	underground = p.y < -53
	queue_redraw()

func map_pos(p: Vector2) -> Vector2:
	if underground:
		return Vector2(80 + p.x * 5.2, 150 - (-p.y - 58) * 4.3)
	return Vector2(80, 80) + p * 1.52

func _draw() -> void:
	if map_tex == null:
		return
	var tex = dungeon_tex if underground else map_tex
	draw_texture_rect(tex, Rect2(Vector2.ZERO, size), false)
	var sc = size / Vector2(160, 160)
	if underground:
		for p in world.RUNES:
			draw_circle(map_pos(p) * sc, 3.2, Color("#ffda91"))
	elif stage == 1:
		for i in range(3):
			if i >= claimed.size() or not claimed[i]:
				draw_circle(map_pos(world.CAMPS[i]) * sc, 3.5, Color("#ffda91"))
	elif stage == 0:
		draw_circle(map_pos(Vector2(-3, 20)) * sc, 3.5, Color("#ffda91"))
	elif not underground:
		draw_circle(map_pos(world.GATE) * sc, 3.5, Color("#ffda91"))
	if not underground and event_point.x < 100:
		draw_circle(map_pos(event_point) * sc, 4, Color("#f0a3f4"))
	var at = map_pos(point) * sc
	draw_set_transform(at, PI - heading, Vector2.ONE)
	draw_colored_polygon(PackedVector2Array([Vector2(0, -6), Vector2(5, 5), Vector2(0, 2), Vector2(-5, 5)]), Color("#fff1c4"))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	draw_arc(size * 0.5, minf(size.x, size.y) * 0.5 - 1, 0, TAU, 96, Color("#d7bc83"), 2, true)
