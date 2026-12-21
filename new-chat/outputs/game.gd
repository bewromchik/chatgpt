extends Node3D

const WorldScript = preload("res://world.gd")
const ActorScript = preload("res://actor.gd")
const HudScript = preload("res://hud.gd")
const CLASSES = {
	"mage": {"name": "Маг", "color": 0x369bc5, "hp": 100, "speed": 5.1, "attack": 18, "spell": 30, "cd": 1.05},
	"rogue": {"name": "Ловкач", "color": 0x62a76e, "hp": 90, "speed": 5.9, "attack": 24, "spell": 22, "cd": 2.1},
	"guard": {"name": "Хранитель", "color": 0xb98748, "hp": 135, "speed": 4.7, "attack": 21, "spell": 24, "cd": 3.2}
}
const RELICS = [
	{"id": "leaf", "name": "Сердце рощи", "slot": "heart", "desc": "+25 здоровья"},
	{"id": "ember", "name": "Янтарное ядро", "slot": "core", "desc": "+6 к атаке"},
	{"id": "mirror", "name": "Зеркальная призма", "slot": "prism", "desc": "−20% перезарядки класса"},
	{"id": "wind", "name": "Перо ветра", "slot": "heart", "desc": "+12% к скорости"},
	{"id": "sun", "name": "Солнечная печать", "slot": "core", "desc": "+8 к магии"}
]
const ORDER = [1, 0, 2]
const FRONTIERS = [Vector2(0, -120), Vector2(0, -155)]
const PORTALS = [Vector2(7, -87), Vector2(7, -128)]
const ELDER = Vector2(-3, 20)
const SAVE_PATH = "user://dawn_save.json"

var world
var hud
var hero
var elder
var camera: Camera3D
var enemies: Array = []
var wardens: Array = []
var boss: Dictionary = {}
var drops: Array = []
var bolts: Array = []
var event_node: Node3D
var event_pos = Vector2(999, 999)
var event_timer = 38.0
var event_life = 0.0
var rng = RandomNumberGenerator.new()
var selected = "mage"
var stage = 0
var found = [false, false, false]
var claimed = [false, false, false]
var rune_step = 0
var unlocked = false
var points = 0
var ranks = {"power": 0, "focus": 0, "vigor": 0, "agility": 0, "fortune": 0, "renewal": 0}
var frontiers: Array = []
var nova_cd = 0.0
var pose = 0.0
var inventory: Array = []
var equipped: Dictionary = {}
var muted = false
var started = false
var paused = true
var modal = ""
var snapshot: Dictionary = {}
var pos = Vector2(0, 27)
var velocity = Vector2.ZERO
var direction = PI
var jump_height = 0.0
var vertical_speed = 0.0
var hp = 100.0
var max_hp = 100
var stamina = 100.0
var energy = 0.0
var level = 1
var xp = 0
var coins = 0
var potions = 3
var inv = 0.0
var parry_time = 0.0
var parry_cd = 0.0
var dash_time = 0.0
var dash_cd = 0.0
var dash_dir = Vector2.ZERO
var attack_cd = 0.0
var class_cd = 0.0
var swing = 0.0
var yaw = 0.0
var pitch = 0.43
var zoom = 12.0
var cam_ready = false
var cam_aim = Vector3.ZERO
var clock = 0.0
var world_time = 0.0
var save_clock = 0.0
var ui_clock = 0.0
var toast_end = 0.0
var dialogue_end = 0.0
var mouse_attack = false
var audio_players: Array[AudioStreamPlayer] = []
var sounds: Dictionary = {}
var audio_index = 0

func _ready() -> void:
	rng.seed = 7341
	world = WorldScript.new()
	add_child(world)
	camera = Camera3D.new()
	camera.fov = 54
	camera.near = 0.1
	camera.far = 180
	add_child(camera)
	camera.current = true
	hero = make_actor(0x369bc5, "hero")
	elder = make_actor(0x7955a8, "npc")
	elder.position = at(ELDER)
	elder.rotation.y = 0.3
	for i in range(3):
		var e = make_enemy(WorldScript.CAMPS[i], "warden", i, WorldScript.COLORS[i])
		wardens.append(e)
	var spots = [Vector2(-17, 11), Vector2(-33, -7), Vector2(17, 5), Vector2(31, -14), Vector2(-4, -13), Vector2(9, -22)]
	for i in range(spots.size()):
		make_enemy(spots[i], "mote", i + 3, 0x7868aa)
	boss = make_enemy(Vector2(0, -87), "boss", 9, 0x79599e)
	for i in range(2):
		var foe = make_enemy(FRONTIERS[i], "elite", i + 10, [0x568b9e, 0x9b5948][i])
		foe.max = 180 + i * 50
		foe.hp = foe.max
		frontiers.append(foe)
	hud = HudScript.new()
	add_child(hud)
	hud.command.connect(on_command)
	hud.set_map_world(world)
	load_snapshot()
	hud.show_menu(not snapshot.is_empty())
	setup_audio()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	update_camera(1)

func at(p: Vector2, y = 0.0) -> Vector3:
	return Vector3(p.x, world.height_at(p.x, p.y) + y, p.y)

func make_actor(color: int, kind: String):
	var a = ActorScript.new()
	add_child(a)
	a.setup(world, color, kind)
	return a

func make_enemy(p: Vector2, kind: String, id: int, color: int) -> Dictionary:
	var a = make_actor(color, kind)
	var maximum = 340 if kind == "boss" else (100 if kind == "warden" else 38)
	var e = {"actor": a, "p": p, "home": p, "type": kind, "id": id, "hp": maximum, "max": maximum,
		"alive": true, "dir": 0.0, "wind": 0.0, "recover": 1.0, "stun": 0.0, "respawn": 0.0, "phase": 1, "warnings": []}
	enemies.append(e)
	a.visible = false
	return e

func is_active(e: Dictionary) -> bool:
	if not started or not e.alive:
		return false
	match e.type:
		"elite": return (e.id == 10 and stage == 6 and pos.y < -100 and pos.y > -140) or (e.id == 11 and stage == 7 and pos.y < -140)
		"warden": return stage == 1
		"boss": return stage == 4 and pos.y < -53
		_: return pos.y > -53

func near_enemies(radius: float) -> Array:
	var result: Array = []
	for e in enemies:
		if is_active(e) and pos.distance_to(e.p) < radius:
			result.append(e)
	result.sort_custom(func(a, b): return pos.distance_to(a.p) < pos.distance_to(b.p))
	return result

func stats() -> Dictionary:
	var c: Dictionary = CLASSES[selected]
	var eq = equipped.values()
	return {
		"max": c.hp + (level - 1) * 12 + (25 if eq.has("leaf") else 0) + ranks.vigor * 10,
		"speed": c.speed * (1.12 if eq.has("wind") else 1.0) + ranks.vigor * 0.12 + ranks.agility * 0.18,
		"attack": c.attack + (level - 1) * 2 + (6 if eq.has("ember") else 0) + ranks.power * 3,
		"spell": c.spell + (level - 1) * 2 + (8 if eq.has("sun") else 0) + ranks.focus * 3,
		"cd": c.cd * (0.8 if eq.has("mirror") else 1.0) * (1.0 - ranks.focus * 0.06)
	}

func refresh_stats(full := false) -> void:
	var old = max_hp
	max_hp = stats().max
	hp = max_hp if full else clampf(hp + maxf(0, max_hp - old), 0, max_hp)

func gain_xp(amount: int) -> void:
	xp += amount
	while xp >= level * 65:
		xp -= level * 65
		level += 1
		points += 1
		refresh_stats(true)
		potions = mini(5, potions + 1)
		notify("Уровень " + str(level) + " · очко навыка")
		play_tone(820, 0.25)

func load_snapshot() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var data = JSON.parse_string(f.get_as_text())
	if data is Dictionary:
		snapshot = data

func save_game() -> void:
	if not started:
		return
	var data = {"class": selected, "stage": stage, "found": found, "claimed": claimed, "rune_step": rune_step,
		"unlocked": unlocked, "points": points, "ranks": ranks, "inventory": inventory, "equipped": equipped,
		"muted": muted, "x": pos.x, "z": pos.y, "hp": hp, "level": level, "xp": xp, "coins": coins,
		"potions": potions, "energy": energy, "boss_hp": boss.hp, "time": world_time,
		"frontier_hp": frontiers.map(func(e): return e.hp)}
	var f = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data))
		snapshot = data

func start_game(resume: bool) -> void:
	if resume and not snapshot.is_empty():
		selected = snapshot.get("class", "mage")
		if not CLASSES.has(selected):
			selected = "mage"
		stage = clampi(int(snapshot.get("stage", 0)), 0, 8)
		found = snapshot.get("found", [false, false, false])
		claimed = snapshot.get("claimed", [false, false, false])
		rune_step = clampi(int(snapshot.get("rune_step", 0)), 0, 3)
		unlocked = bool(snapshot.get("unlocked", false))
		points = maxi(0, int(snapshot.get("points", 0)))
		ranks.merge(snapshot.get("ranks", {}), true)
		var saved_foes = snapshot.get("frontier_hp", [])
		for i in range(2):
			frontiers[i].alive = stage < 7 + i
			if i < saved_foes.size():
				frontiers[i].hp = clampi(int(saved_foes[i]), 0, frontiers[i].max)
		inventory = snapshot.get("inventory", [])
		equipped = snapshot.get("equipped", {})
		muted = bool(snapshot.get("muted", false))
		pos = Vector2(float(snapshot.get("x", 0)), float(snapshot.get("z", 27)))
		level = maxi(1, int(snapshot.get("level", 1)))
		xp = maxi(0, int(snapshot.get("xp", 0)))
		coins = maxi(0, int(snapshot.get("coins", 0)))
		potions = clampi(int(snapshot.get("potions", 3)), 0, 5)
		energy = clampf(float(snapshot.get("energy", 0)), 0, 100)
		world_time = float(snapshot.get("time", 0))
		boss.hp = clampf(float(snapshot.get("boss_hp", 340)), 1, 340)
		for i in range(3):
			if found[i] or claimed[i]:
				wardens[i].alive = false
				if not claimed[i] and stage == 1:
					make_drop(i, WorldScript.CAMPS[i])
		refresh_stats()
		hp = clampf(float(snapshot.get("hp", max_hp)), 1, max_hp)
	else:
		refresh_stats(true)
	hero.queue_free()
	hero = make_actor(CLASSES[selected].color, "hero")
	started = true
	paused = false
	modal = ""
	cam_ready = false
	hud.show_game()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	notify("Добро пожаловать в долину")
	play_tone(580, 0.2)
	save_game()

func open_modal(kind: String) -> void:
	modal = kind
	paused = true
	mouse_attack = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var data = {"muted": muted, "points": points, "ranks": ranks, "coins": coins, "potions": potions, "items": []}
	for r in RELICS:
		if inventory.has(r.id):
			var item: Dictionary = r.duplicate()
			item.equipped = equipped.get(r.slot, "") == r.id
			data.items.append(item)
	hud.show_modal(kind, data)

func close_modal() -> void:
	modal = ""
	paused = not started
	hud.hide_modal()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if started else Input.MOUSE_MODE_VISIBLE

func on_command(action: String, value: Variant) -> void:
	match action:
		"class":
			selected = str(value)
			hud.highlight_class(selected)
		"new":
			if not snapshot.is_empty():
				open_modal("confirm")
			else:
				start_game(false)
		"confirm_new": start_game(false)
		"continue": start_game(true)
		"close": close_modal()
		"help", "bag", "skills", "pause": open_modal(action)
		"mute":
			muted = not muted
			save_game()
			open_modal("pause")
		"menu":
			save_game()
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			get_tree().reload_current_scene()
		"equip":
			for r in RELICS:
				if r.id == value and inventory.has(value):
					if equipped.get(r.slot, "") == value:
						equipped.erase(r.slot)
					else:
						equipped[r.slot] = value
					refresh_stats()
					save_game()
					open_modal("bag")
					break
		"skill":
			if ranks.has(value) and points > 0 and ranks[value] < 3:
				ranks[value] += 1
				points -= 1
				refresh_stats()
				save_game()
				open_modal("skills")
		"buy":
			if coins >= 20 and potions < 5:
				coins -= 20
				potions += 1
				save_game()
				open_modal("shop")
			else:
				notify("Недостаточно монет или сумка полна")
		"explore":
			if stage == 8:
				pos = Vector2(0, -32)
			cam_ready = false
			close_modal()
			save_game()

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and started and not paused and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw = wrapf(yaw - event.relative.x * 0.0028, -PI, PI)
		pitch = clampf(pitch + event.relative.y * 0.0028, 0.15, 1.05)
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			mouse_attack = event.pressed and started and not paused
			if mouse_attack:
				attack()
		if event.pressed and not paused:
			if event.button_index == MOUSE_BUTTON_WHEEL_UP:
				zoom = maxf(7, zoom - 0.8)
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				zoom = minf(18, zoom + 0.8)
	if event is InputEventKey and event.pressed and not event.echo:
		var k = event.keycode
		if k == KEY_ESCAPE:
			if modal != "":
				close_modal()
			elif started:
				open_modal("pause")
			return
		if not started or paused:
			return
		match k:
			KEY_I: open_modal("bag")
			KEY_K: open_modal("skills")
			KEY_E: interact()
			KEY_Q: cast_class()
			KEY_F: parry()
			KEY_R: ultimate()
			KEY_T: nova()
			KEY_1: heal()
			KEY_SHIFT: dash()
			KEY_SPACE: jump()
			KEY_J: attack()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and started and not paused and hud != null:
		open_modal("pause")
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()

func notify(txt: String) -> void:
	if hud != null:
		hud.message(txt)
		hud.toast_label.visible = true
		toast_end = clock + 3.2

func say(who: String, txt: String) -> void:
	hud.dialogue(who, txt)
	dialogue_end = clock + 8

func burst(p: Vector2, h: int, count := 12) -> void:
	var root = Node3D.new()
	add_child(root)
	root.position = at(p, 1.1)
	var tween = create_tween().set_parallel(true)
	for i in range(count):
		var s = rng.randf_range(0.07, 0.19)
		var piece = world.block(root, Vector3.ZERO, Vector3.ONE * s, h, 0.7)
		var target = Vector3(rng.randf_range(-2.2, 2.2), rng.randf_range(-0.2, 2.8), rng.randf_range(-2.2, 2.2))
		tween.tween_property(piece, "position", target, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(piece, "scale", Vector3.ONE * 0.001, 0.6)
	tween.chain().tween_callback(root.queue_free)

func shock(p: Vector2, radius: float, h: int) -> void:
	var r = world.ring(self, at(p, 0.12), radius, h)
	r.scale = Vector3(0.25, 1, 0.25)
	var tween = create_tween()
	tween.tween_property(r, "scale", Vector3(1.15, 1, 1.15), 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(r.queue_free)

func float_text(p: Vector2, txt: String) -> void:
	var screen = camera.unproject_position(at(p, 3.2))
	var l = Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", 23)
	l.add_theme_color_override("font_color", Color("#fff1b7"))
	l.add_theme_color_override("font_outline_color", Color("#583c30"))
	l.add_theme_constant_override("outline_size", 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.marker_layer.add_child(l)
	l.position = screen - Vector2(18, 12)
	var t = create_tween().set_parallel(true)
	t.tween_property(l, "position:y", screen.y - 65, 0.8)
	t.tween_property(l, "modulate:a", 0.0, 0.8)
	t.chain().tween_callback(l.queue_free)

func move_player(delta: Vector2) -> void:
	var a = pos + Vector2(delta.x, 0)
	if not world.blocked(a, unlocked):
		pos.x = a.x
	var b = pos + Vector2(0, delta.y)
	if not world.blocked(b, unlocked):
		pos.y = b.y

func attack() -> void:
	if not started or paused or attack_cd > 0:
		return
	attack_cd = 0.34 if selected == "rogue" else 0.46
	swing = 0.3
	play_tone(330, 0.11)
	var near = near_enemies(3.3)
	if not near.is_empty():
		var d: Vector2 = near[0].p - pos
		if d.length() > 0.1:
			direction = atan2(d.x, d.y)
	shock(pos, 2.1, 0x8fffee)
	for e in near:
		var d: Vector2 = e.p - pos
		var forward = d.normalized().dot(Vector2(sin(direction), cos(direction)))
		if d.length() < 0.8 or forward > -0.1:
			damage(e, stats().attack)

func damage(e: Dictionary, amount: int) -> void:
	if not is_active(e):
		return
	var critical = rng.randf() < ranks.fortune * 0.06
	var n = roundi(amount * (1.5 if e.stun > 0 else 1.0) * (1.7 if critical else 1.0))
	e.hp = maxi(0, e.hp - n)
	energy = minf(100, energy + 8)
	float_text(e.p, ("КРИТ " if critical else "−") + str(n))
	burst(e.p, 0x8fffee, 4)
	if e.hp > 0:
		return
	e.alive = false
	e.actor.visible = false
	clear_warnings(e)
	burst(e.p, 0xffd476, 20)
	shock(e.p, 2.4, 0xffd476)
	match e.type:
		"elite":
			stage = 7 if e.id == 10 else 8
			coins += 80
			gain_xp(110)
			notify("Испытание завершено")
			if stage == 8:
				open_modal("victory")
		"warden":
			found[e.id] = true
			make_drop(e.id, e.p)
			coins += 25
			gain_xp(55)
			notify("Хранитель повержен · забери печать")
		"boss":
			stage = 5
			coins += 120
			gain_xp(150)
			save_game()
			open_modal("victory")
		_:
			e.respawn = 45.0
			coins += 6
			gain_xp(14)
	save_game()

func make_drop(i: int, p: Vector2) -> void:
	var root = world.gem(self, at(p, 1.2), 0.52, WorldScript.COLORS[i])
	drops.append({"id": i, "p": p, "node": root})

func collect_drop(i: int) -> void:
	var d: Dictionary = drops[i]
	claimed[d.id] = true
	var relic = ["leaf", "ember", "mirror"][d.id]
	if not inventory.has(relic):
		inventory.append(relic)
	points += 1
	d.node.queue_free()
	drops.remove_at(i)
	burst(pos, WorldScript.COLORS[d.id], 18)
	play_tone(790, 0.23)
	notify("Печать и реликвия получены · очко навыка")
	if claimed.all(func(v): return v):
		stage = 2
		say("Лира", "Все печати собраны. Открой северные врата. Реликвии можно надеть в сумке.")
	save_game()

func cast_class() -> void:
	if paused or class_cd > 0:
		return
	var s = stats()
	class_cd = s.cd
	pose = 0.45
	play_tone(580, 0.17)
	if selected == "mage":
		var targets = near_enemies(16)
		var target: Dictionary = {} if targets.is_empty() else targets[0]
		var o = world.gem(self, at(pos, 1.35), 0.22, 0x74ffe0)
		bolts.append({"node": o, "target": target, "dir": Vector2(sin(direction), cos(direction)), "life": 1.6})
	elif selected == "rogue":
		var targets = near_enemies(8)
		if not targets.is_empty():
			var e = targets[0]
			var d: Vector2 = (e.p - pos).normalized()
			direction = atan2(d.x, d.y)
			for i in range(8):
				move_player(d * 0.45)
			damage(e, s.spell)
			inv = 0.35
		else:
			dash()
		shock(pos, 2, 0x9be5ad)
	else:
		inv = 0.65
		shock(pos, 5, 0xffcf77)
		for e in near_enemies(5):
			damage(e, s.spell)

func parry() -> void:
	if paused or parry_cd > 0:
		return
	parry_time = 0.34
	pose = 0.34
	parry_cd = 0.85
	shock(pos, 1.4, 0x8fffee)
	play_tone(480, 0.12)

func dash() -> void:
	if paused or stamina < 28 or dash_cd > 0:
		return
	var d = movement_input()
	dash_dir = d.normalized() if d.length() > 0 else Vector2(sin(direction), cos(direction))
	stamina -= 28
	dash_time = 0.22
	pose = 0.22
	dash_cd = 0.5
	inv = 0.44
	burst(pos, 0x8fffee, 7)
	play_tone(200, 0.1)

func heal() -> void:
	if paused or potions <= 0 or hp >= max_hp:
		return
	potions -= 1
	hp = minf(max_hp, hp + 55 + ranks.renewal * 8)
	burst(pos, 0x9cf7a3, 18)
	notify("Здоровье восстановлено")
	play_tone(720, 0.2)
	save_game()

func ultimate() -> void:
	if paused or energy < 100:
		return
	energy = 0
	shock(pos, 7, 0xffd476)
	burst(pos, 0xffd476, 28)
	for e in near_enemies(7):
		damage(e, stats().spell * 2 + 10)
	play_tone(880, 0.4)

func nova() -> void:
	if paused or nova_cd > 0 or stamina < 35:
		return
	stamina -= 35
	nova_cd = 6.0
	pose = 0.45
	shock(pos, 5, 0x8db7d0)
	burst(pos, 0x8db7d0, 10)
	for e in near_enemies(5):
		damage(e, roundi(stats().spell * 0.85))
		e.stun = maxf(e.stun, 0.8)
	play_tone(440, 0.18)

func hit_player(e: Dictionary, n: int) -> void:
	if inv > 0 or jump_height > 0.8:
		return
	if parry_time > 0:
		e.stun = 2.1
		energy = minf(100, energy + 26)
		inv = 0.25
		notify("Идеальное парирование")
		shock(pos, 2.4, 0x9affdd)
		play_tone(900, 0.2)
		return
	hp = maxf(0, hp - n)
	inv = 0.75
	play_tone(120, 0.18)
	if hp <= 0:
		pos = Vector2(0, -61) if stage == 3 or stage == 4 else Vector2(0, 27)
		hp = max_hp
		stamina = 100
		inv = 2
		jump_height = 0
		vertical_speed = 0
		cam_ready = false
		for t in enemies:
			clear_warnings(t)
			if is_active(t):
				t.p = t.home
				t.recover = 1.5
		notify("Возрождение · прогресс сохранён")
		save_game()

func interact() -> void:
	if not started or paused:
		return
	if stage >= 5 and pos.distance_to(PORTALS[0]) < 3 and pos.y > -100:
		if stage == 5:
			stage = 6
		pos = FRONTIERS[0] + Vector2(0, 8)
		cam_ready = false
		save_game()
		return
	if stage >= 7 and pos.distance_to(PORTALS[1]) < 3:
		pos = FRONTIERS[1] + Vector2(0, 8)
		cam_ready = false
		save_game()
		return
	if pos.distance_to(Vector2(0, -110)) < 2.5 or pos.distance_to(Vector2(0, -145)) < 2.5:
		pos = Vector2(0, -32) if pos.y > -140 else FRONTIERS[0] + Vector2(0, 8)
		cam_ready = false
		save_game()
		return
	if pos.y > -53 and pos.distance_to(ELDER) < 3.3:
		if stage == 0:
			stage = 1
			say("Лира", "Три хранителя несут печати. Собери их, открой северные врата и прочти порядок рун в святилище.")
			play_tone(660, 0.25)
			save_game()
		else:
			open_modal("shop")
		return
	if event_node != null and pos.distance_to(event_pos) < 2.7:
		coins += 30
		gain_xp(25)
		var options = ["wind", "sun", "mirror"].filter(func(id): return not inventory.has(id))
		if not options.is_empty():
			inventory.append(options[rng.randi_range(0, options.size() - 1)])
		event_node.queue_free()
		event_node = null
		event_pos = Vector2(999, 999)
		event_timer = 55
		notify("Звёздный осколок · награда получена")
		burst(pos, 0xffd476, 20)
		save_game()
		return
	for i in range(drops.size()):
		if pos.distance_to(drops[i].p) < 2.2:
			collect_drop(i)
			return
	if stage >= 2 and pos.distance_to(WorldScript.GATE) < 5:
		var first = stage == 2
		if first:
			stage = 3
		pos = Vector2(0, -61)
		velocity = Vector2.ZERO
		jump_height = 0
		vertical_speed = 0
		cam_ready = false
		if first:
			say("Голос святилища", "Активируй руны по порядку. Сначала центр, затем левая и правая.")
		play_tone(240, 0.35)
		save_game()
		return
	if pos.y < -53:
		if pos.distance_to(Vector2(0, -59)) < 2.8:
			pos = Vector2(0, -32)
			velocity = Vector2.ZERO
			cam_ready = false
			notify("Возвращение в долину")
			save_game()
			return
		if stage == 3:
			for i in range(3):
				if pos.distance_to(WorldScript.RUNES[i]) < 2.3:
					if i == ORDER[rune_step]:
						rune_step += 1
						shock(WorldScript.RUNES[i], 1.6, 0x8fffee)
						play_tone(520 + rune_step * 90, 0.2)
						if rune_step == 3:
							unlocked = true
							stage = 4
							say("Голос святилища", "Буря обрела форму. Берегись ударов Стража.")
							notify("Печать снята · Страж пробудился")
						else:
							notify("Руна принята · " + str(rune_step) + "/3")
					else:
						rune_step = 0
						notify("Порядок нарушен · начни с центральной руны")
						play_tone(180, 0.2)
					save_game()
					return
	notify("Подойди ближе к цели")

func warning(p: Vector2, radius: float) -> Dictionary:
	var root = Node3D.new()
	add_child(root)
	root.position = at(p, 0.07)
	var disk = MeshInstance3D.new()
	var shape = CylinderMesh.new()
	shape.top_radius = radius
	shape.bottom_radius = radius
	shape.height = 0.035
	shape.radial_segments = 48
	disk.mesh = shape
	var m = StandardMaterial3D.new()
	m.albedo_color = Color(1, 0.25, 0.19, 0.32)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	disk.material_override = m
	root.add_child(disk)
	world.ring(root, Vector3(0, 0.04, 0), radius, 0xff7862)
	return {"p": p, "radius": radius, "node": root, "mat": m}

func clear_warnings(e: Dictionary) -> void:
	for w in e.warnings:
		if is_instance_valid(w.node):
			w.node.queue_free()
	e.warnings = []
	e.wind = 0

func begin_wind(e: Dictionary) -> void:
	var is_boss = e.type == "boss"
	if is_boss:
		var next_phase = 3 if e.hp < e.max * 0.3 else (2 if e.hp < e.max * 0.65 else 1)
		if next_phase > e.phase:
			e.phase = next_phase
			notify("Страж Бездны · фаза " + str(e.phase))
			play_tone(160, 0.35)
	e.wind = 1.4 - e.phase * 0.19 if is_boss else (0.85 if e.type == "mote" else 1.12)
	var radius = 4.3 + e.phase * 0.6 if is_boss else (1.7 if e.type == "mote" else 2.4)
	e.warnings = [warning(pos, radius)]
	if e.type == "elite":
		e.warnings.append(warning(e.p, 3.2))
		if e.id == 11:
			e.warnings.append(warning(pos + Vector2(sin(direction), cos(direction)) * 3, 2.4))
	if is_boss and e.phase >= 2:
		e.warnings.append(warning(e.p, 3.1))
	if is_boss and e.phase == 3:
		e.warnings.append(warning(pos + Vector2(sin(direction), cos(direction)) * 4, 2.8))
	play_tone(190, 0.14)

func update_enemy(e: Dictionary, dt: float) -> void:
	if not e.alive:
		if e.type == "mote" and e.respawn > 0:
			e.respawn -= dt
			if e.respawn <= 0:
				e.alive = true
				e.hp = e.max
				e.p = e.home
		return
	if not is_active(e):
		return
	if e.stun > 0:
		e.stun = maxf(0, e.stun - dt)
		return
	if e.wind > 0:
		e.wind -= dt
		for w in e.warnings:
			w.mat.albedo_color.a = 0.22 + 0.2 * (1 - clampf(e.wind / 1.2, 0, 1))
		if e.wind <= 0:
			for w in e.warnings:
				shock(w.p, w.radius, 0xff8068)
				if pos.distance_to(w.p) < w.radius + 0.3:
					hit_player(e, 25 if e.type == "boss" else (21 if e.type == "elite" else (10 if e.type == "mote" else 16)))
			clear_warnings(e)
			e.recover = 1.1 - e.phase * 0.17 if e.type == "boss" else 1.35
		return
	e.recover = maxf(0, e.recover - dt)
	var d: float = pos.distance_to(e.p)
	var home_dist: float = e.p.distance_to(e.home)
	var is_boss = e.type == "boss"
	if d < (17 if is_boss else 10) and home_dist < 16:
		var toward: Vector2 = pos - e.p
		e.dir = atan2(toward.x, toward.y)
		if d < (6.5 if is_boss else 3.8) and e.recover <= 0:
			begin_wind(e)
			return
		if d > (4 if is_boss else 2.2) and d > 0:
			var speed = 1.9 + e.phase * 0.22 if is_boss else (2.7 if e.type == "mote" else 2.1)
			var next: Vector2 = e.p + toward.normalized() * speed * dt
			if not world.blocked(next, unlocked):
				e.p = next
	elif home_dist > 0.3:
		e.p = e.p.move_toward(e.home, dt * 2)
		var d2: Vector2 = e.home - e.p
		e.dir = atan2(d2.x, d2.y)

func update_bolts(dt: float) -> void:
	for i in range(bolts.size() - 1, -1, -1):
		var b: Dictionary = bolts[i]
		b.life -= dt
		var n: Node3D = b.node
		if not b.target.is_empty() and b.target.alive:
			var delta: Vector2 = b.target.p - Vector2(n.position.x, n.position.z)
			if delta.length() < 0.85:
				damage(b.target, stats().spell)
				b.life = 0
			else:
				b.dir = delta.normalized()
		var d: Vector2 = b.dir * dt * 16
		n.position.x += d.x
		n.position.z += d.y
		n.rotation.y += dt * 8
		if b.life <= 0:
			n.queue_free()
			bolts.remove_at(i)

func update_event(dt: float) -> void:
	if pos.y < -53:
		return
	if event_node != null:
		event_life -= dt
		event_node.rotation.y += dt * 0.8
		if event_life <= 0:
			event_node.queue_free()
			event_node = null
			event_pos = Vector2(999, 999)
			event_timer = 55
	else:
		event_timer -= dt
		if event_timer <= 0:
			var spots = [Vector2(-15, 12), Vector2(13, 7), Vector2(7, -19), Vector2(-22, -13)]
			event_pos = spots[rng.randi_range(0, spots.size() - 1)]
			event_node = world.gem(self, at(event_pos, 1.4), 0.65, 0xffd476)
			event_life = 32
			notify("Звёздный осколок упал в долине")

func movement_input() -> Vector2:
	var x = float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT))
	var f = float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)) - float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))
	return Vector2(x * cos(yaw) - f * sin(yaw), -x * sin(yaw) - f * cos(yaw)).normalized()

func jump() -> void:
	if not paused and jump_height <= 0:
		jump_height = 0.02
		vertical_speed = 7.1
		play_tone(430, 0.08)

func _physics_process(dt: float) -> void:
	if not started or paused:
		return
	world_time += dt
	attack_cd = maxf(0, attack_cd - dt)
	class_cd = maxf(0, class_cd - dt)
	parry_cd = maxf(0, parry_cd - dt)
	dash_cd = maxf(0, dash_cd - dt)
	swing = maxf(0, swing - dt)
	inv = maxf(0, inv - dt)
	parry_time = maxf(0, parry_time - dt)
	stamina = minf(100, stamina + dt * 19)
	var d = movement_input()
	if dash_time > 0:
		dash_time -= dt
		move_player(dash_dir * 19 * dt)
		if rng.randf() < dt * 30:
			burst(pos, 0x7ca9b9, 2)
	else:
		var speed = float(stats().speed)
		if Input.is_physical_key_pressed(KEY_CTRL) and d.length() > 0 and stamina > 2:
			speed *= 1.47
			stamina = maxf(0, stamina - dt * 28)
		velocity = velocity.lerp(d * speed, 1 - exp(-dt * 15))
		move_player(velocity * dt)
		if d.length() > 0:
			direction = lerp_angle(direction, atan2(d.x, d.y), 1 - exp(-dt * 17))
	if jump_height > 0 or vertical_speed != 0:
		vertical_speed -= 20 * dt
		jump_height = maxf(0, jump_height + vertical_speed * dt)
		if jump_height <= 0:
			vertical_speed = 0
	if mouse_attack or Input.is_physical_key_pressed(KEY_J):
		attack()
	nova_cd = maxf(0, nova_cd - dt)
	pose = maxf(0, pose - dt)
	for e in enemies:
		update_enemy(e, dt)
	update_bolts(dt)
	for i in range(drops.size() - 1, -1, -1):
		var drop: Dictionary = drops[i]
		if pos.distance_to(drop.p) < 1.5:
			collect_drop(i)
	update_event(dt)
	save_clock += dt
	if save_clock > 6:
		save_clock = 0
		save_game()

func update_camera(dt: float) -> void:
	var desired: Vector3
	var target: Vector3
	if not started:
		desired = Vector3(8 + sin(clock * 0.15) * 1.2, 8.2, 39)
		target = Vector3(0, 1.35, 20)
	else:
		var y = world.height_at(pos.x, pos.y) + jump_height
		desired = Vector3(pos.x + sin(yaw) * cos(pitch) * zoom, y + 1.7 + sin(pitch) * zoom, pos.y + cos(yaw) * cos(pitch) * zoom)
		target = Vector3(pos.x - sin(yaw) * 1.1, y + 1.35, pos.y - cos(yaw) * 1.1)
		if pos.y > -53:
			for k in range(2, 10):
				var t = k / 10.0
				var q = target.lerp(desired, t)
				var hit = false
				for o in world.obstacles:
					if absf(q.x - o.p.x) < o.half.x and absf(q.z - o.p.y) < o.half.y and q.y < world.height_at(o.p.x, o.p.y) + 4.5:
						hit = true
						break
				if hit:
					desired = target.lerp(desired, maxf(0.22, t - 0.12))
					break
	var a = 1 - exp(-dt * 10) if cam_ready else 1.0
	camera.position = camera.position.lerp(desired, a)
	cam_aim = cam_aim.lerp(target, a) if cam_ready else target
	camera.look_at(cam_aim, Vector3.UP)
	cam_ready = true

func quest_info() -> Array:
	match stage:
		0: return ["Зов Лиры", "Поговори с хранительницей на площади."]
		1: return ["Три печати · " + str(claimed.count(true)) + "/3", "Победи хранителей в отмеченных святилищах и забери печати."]
		2: return ["Северные врата", "Открой врата на северном плато."]
		3: return ["Порядок рун · " + str(rune_step) + "/3", "Активируй руны по порядку. Подсказка на стене."]
		4: return ["Сердце бури", "Победи Стража Бездны."]
		5: return ["Ледяной предел", "Войди в портал за Стражем."]
		6: return ["Кристальный зал", "Победи ледяного хранителя."]
		7: return ["Пепельная кузница", "Войди во второй портал и победи кузнеца."]
	return ["Все пределы покорены", "Исследуй долину и собирай реликвии."]

func contextual_hint() -> String:
	if stage >= 5 and pos.distance_to(PORTALS[0]) < 3:
		return "E · Ледяной предел"
	if stage >= 7 and pos.distance_to(PORTALS[1]) < 3:
		return "E · Пепельная кузница"
	if pos.distance_to(Vector2(0, -110)) < 2.5 or pos.distance_to(Vector2(0, -145)) < 2.5:
		return "E · Вернуться"
	if pos.y > -53 and pos.distance_to(ELDER) < 3.3:
		return "E · Лира"
	if stage >= 2 and pos.distance_to(WorldScript.GATE) < 5:
		return "E · Открыть врата"
	for d in drops:
		if pos.distance_to(d.p) < 2.2:
			return "E · Забрать печать"
	if event_node != null and pos.distance_to(event_pos) < 2.7:
		return "E · Забрать осколок"
	if pos.y < -53:
		if pos.distance_to(Vector2(0, -59)) < 2.8:
			return "E · Выход"
		if stage == 3:
			for p in WorldScript.RUNES:
				if pos.distance_to(p) < 2.3:
					return "E · Активировать руну"
	return "T · Удар по площади" if nova_cd <= 0 and stamina >= 35 else ""

func marker(p: Vector2, height: float, txt: String, enemy_mark := false) -> Dictionary:
	return {"pos": at(p, height), "text": txt, "enemy": enemy_mark}

func update_hud() -> void:
	var q = quest_info()
	var dirs = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
	var index = posmod(roundi(yaw / (PI / 4)), 8)
	var weather = "Дождь" if fposmod(world_time, 100) > 70 else ("Ночь" if cos(world_time / 150 * TAU) < 0 else "День")
	hud.update_status({"hero": CLASSES[selected].name, "level": level, "hp": hp, "max_hp": max_hp,
		"stamina": stamina, "energy": energy, "xp": xp, "coins": coins, "potions": potions,
		"quest": q[0], "desc": q[1], "compass": dirs[index] + " · ◇ · " + weather,
		"hint": contextual_hint(), "boss_visible": stage == 4 and pos.y < -53,
		"phase": boss.phase, "boss_hp": boss.hp, "pos": pos, "heading": direction,
		"stage": stage, "claimed": claimed, "event_pos": event_pos})
	var entries: Array = []
	if not paused:
		if stage == 0:
			entries.append(marker(ELDER, 3.2, "◇ Лира · " + str(roundi(pos.distance_to(ELDER))) + " м"))
		elif stage == 1:
			for i in range(3):
				if not found[i] and pos.distance_to(WorldScript.CAMPS[i]) > 12:
					entries.append(marker(WorldScript.CAMPS[i], 5, "◇ Святилище · " + str(roundi(pos.distance_to(WorldScript.CAMPS[i]))) + " м"))
			for d in drops:
				entries.append(marker(d.p, 2.2, "◇ Печать"))
		elif stage == 2:
			entries.append(marker(WorldScript.GATE, 7.5, "◇ Северные врата"))
		elif stage == 3:
			for i in range(3):
				entries.append(marker(WorldScript.RUNES[i], 2.2, "Руна " + ["левая", "центр", "правая"][i]))
		elif stage == 5:
			entries.append(marker(PORTALS[0], 3, "◇ Ледяной предел"))
		elif stage == 6:
			entries.append(marker(FRONTIERS[0], 3, "◇ Хранитель льда"))
		elif stage == 7:
			var goal = FRONTIERS[1] if pos.y < -140 else (PORTALS[1] if pos.y < -100 else PORTALS[0])
			entries.append(marker(goal, 3, "◇ Пепельная кузница"))
		if pos.y < -100:
			entries.append(marker(Vector2(0, -110 if pos.y > -140 else -145), 2, "◇ Выход"))
		if pos.y < -53:
			entries.append(marker(Vector2(0, -59), 2.5, "◇ Выход"))
		if event_node != null and pos.y > -53:
			entries.append(marker(event_pos, 2.6, "✦ Звёздный осколок"))
		for e in enemies:
			if is_active(e) and pos.distance_to(e.p) < 15:
				var title = "Страж" if e.type == "boss" else ("Хранитель" if e.type == "warden" else "Тень")
				entries.append(marker(e.p, 5 if e.type == "boss" else 3.4, title + " · " + str(e.hp), true))
	hud.markers(entries, camera)

func _process(dt: float) -> void:
	clock += dt
	if hero == null or world == null:
		return
	var y = world.height_at(pos.x, pos.y) + jump_height
	var smooth = 1 - exp(-dt * 20)
	hero.position = Vector3(pos.x, lerpf(hero.position.y, y, smooth) if cam_ready else y, pos.y)
	hero.rotation.y = direction if started else 0
	hero.visible = inv <= 0 or int(clock * 15) % 3 != 0
	hero.animate(minf(1, velocity.length() / 4), clock, swing, 0, 0, jump_height, dash_time, pose, parry_time)
	for e in enemies:
		var a = e.actor
		a.visible = is_active(e)
		a.position = at(e.p)
		a.rotation.y = e.dir
		a.animate(0.15 if e.wind > 0 else 0.05, clock, 0, e.wind, e.stun)
	for d in drops:
		d.node.position = at(d.p, 1.2 + sin(clock * 3) * 0.14)
		d.node.rotation.y = clock * 1.6
	var wet = fposmod(world_time, 100) > 70
	world.animate_world(world_time, dt if not paused else 0, Vector3(pos.x, world.height_at(pos.x, pos.y), pos.y), wet, pos.y < -53)
	world.rotor.rotation.z = clock * 0.18
	world.clouds.position.x = sin(clock * 0.035) * 3
	update_camera(dt)
	if hud != null:
		hud.toast_label.visible = clock < toast_end
		if clock >= dialogue_end:
			hud.clear_dialogue()
		if started:
			ui_clock += dt
			if ui_clock > 0.1:
				ui_clock = 0
				update_hud()

func setup_audio() -> void:
	for i in range(5):
		var p = AudioStreamPlayer.new()
		p.volume_db = -18
		add_child(p)
		audio_players.append(p)

func play_tone(freq: int, duration: float) -> void:
	if muted or audio_players.is_empty():
		return
	var key = str(freq) + ":" + str(duration)
	if not sounds.has(key):
		var rate = 22050
		var count = int(rate * duration)
		var bytes = PackedByteArray()
		bytes.resize(count * 2)
		for i in range(count):
			var t = i / float(rate)
			var envelope = minf(1, t * 90) * pow(maxf(0, 1 - t / duration), 2)
			var phase = TAU * freq * (t - t * t * 0.12 / duration)
			var sample = (sin(phase) * 0.75 + sin(phase * 2) * 0.2) * envelope
			bytes.encode_s16(i * 2, int(sample * 26000))
		var wav = AudioStreamWAV.new()
		wav.format = AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate = rate
		wav.data = bytes
		sounds[key] = wav
	var player = audio_players[audio_index]
	audio_index = (audio_index + 1) % audio_players.size()
	player.stream = sounds[key]
	player.play()
