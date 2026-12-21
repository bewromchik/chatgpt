extends Node3D

const World = preload("res://echo_world.gd")
const Actor = preload("res://echo_actor.gd")
const UI = preload("res://echo_ui.gd")
const SAVE = "user://echo_expedition.json"
const ROLES = [
	{"name":"Страж","color":0xa98056,"hp":145,"speed":5.0,"damage":23},
	{"name":"Искатель","color":0x548c79,"hp":105,"speed":6.2,"damage":19},
	{"name":"Хранитель","color":0x638da7,"hp":115,"speed":5.5,"damage":21}]
const PERKS = [
	{"id":"damage","name":"Закалка","desc":"+4 к урону удара"},
	{"id":"hp","name":"Живучесть","desc":"+20 к здоровью"},
	{"id":"speed","name":"Лёгкий шаг","desc":"+0,45 к скорости"},
	{"id":"crit","name":"Точный удар","desc":"+8% к шансу критического удара"},
	{"id":"skill","name":"Резонанс","desc":"+5 к урону импульса"},
	{"id":"heal","name":"Восстановление","desc":"+9 к лечению"},
	{"id":"stamina","name":"Выносливость","desc":"Быстрее восстанавливается энергия рывка"},
	{"id":"guard","name":"Контроль","desc":"Больше времени на парирование"}]
const LORE = [
	"Террасы хранят следы первой экспедиции.",
	"В стеклянных скалах отзывается каждый шаг.",
	"Пепельный сад вырос вокруг старой кузницы.",
	"В обсерватории ждёт источник эха."]
var audio: AudioStreamPlayer
var tones: Dictionary = {}
var world
var ui
var hero
var cam: Camera3D
var foes: Array = []
var effects: Array = []
var rng = RandomNumberGenerator.new()
var role = 0
var zone = 0
var wave = 0
var perks: Dictionary = {}
var choices: Array = []
var pos = Vector2.ZERO
var vel = Vector2.ZERO
var facing = 0.0
var yaw = 0.0
var pitch = 0.42
var air = 0.0
var vy = 0.0
var dash = 0.0
var dash_dir = Vector2.ZERO
var block = 0.0
var inv = 0.0
var attack_cd = 0.0
var skill_cd = 0.0
var ult_cd = 0.0
var action_time = 0.0
var hp = 100.0
var stamina = 100.0
var xp = 0
var level = 1
var coins = 0
var charge = 0.0
var t = 0.0
var toast = ""
var toast_t = 0.0
var playing = false
var mouse_down = false
var spawn_delay = 0.0
var ui_tick = 0.0
var preview = true

func _ready() -> void:
	rng.seed = 82741
	cam = Camera3D.new()
	cam.fov = 52
	cam.far = 150
	add_child(cam)
	cam.current = true
	ui = UI.new()
	add_child(ui)
	ui.action.connect(on_action)
	audio = AudioStreamPlayer.new()
	audio.volume_db = -22
	add_child(audio)
	build_zone(0)
	ui.title()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func build_zone(n: int) -> void:
	if world != null:
		remove_child(world)
		world.free()
	zone = n
	world = World.new()
	add_child(world)
	world.build(n)
	foes.clear()
	effects.clear()
	hero = Actor.new()
	world.add_child(hero)
	hero.setup(world, ROLES[role].color, "hero")
	pos = Vector2(0, 7)
	vel = Vector2.ZERO
	yaw = 0
	facing = PI
	air = 0
	vy = 0
	wave = 0

func rank(id: String) -> int:
	return int(perks.get(id, 0))

func max_hp() -> float:
	return ROLES[role].hp + rank("hp") * 20 + (level - 1) * 5

func begin() -> void:
	preview = false
	playing = true
	hp = max_hp()
	stamina = 100
	charge = 0
	build_zone(0)
	ui.close()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	spawn_wave()
	save_checkpoint()

func spawn_wave() -> void:
	wave += 1
	var count = (1 if wave == 3 else 3 + zone + wave)
	for i in range(count):
		var a = TAU * i / count + rng.randf_range(-0.15, 0.15)
		var p = Vector2(cos(a), sin(a)) * (10 if wave == 3 else 15)
		var kind = "boss" if wave == 3 else ("caster" if i % 3 == 2 else "hunter")
		var actor = Actor.new()
		world.add_child(actor)
		actor.setup(world, 0xa87a70 if kind == "hunter" else (0x9686ae if kind == "caster" else 0x9b695e), kind)
		var life = (180 + zone * 65) if kind == "boss" else (35 + zone * 12 + (12 if kind == "caster" else 0))
		foes.append({"node":actor,"p":p,"kind":kind,"hp":float(life),"max":float(life),"cd":1.1 + i * 0.15,"wind":0.0,"target":Vector2.ZERO,"mark":null,"face":0.0,"stun":0.0})
	spawn_delay = 0.7
	message("Страж предела" if wave == 3 else "Волна " + str(wave) + " / 3")

func message(s: String) -> void:
	toast = s
	toast_t = 2.5

func tone(note: int) -> void:
	if DisplayServer.get_name() == "headless": return
	if not tones.has(note):
		var rate = 22050
		var count = 2205
		var bytes = PackedByteArray()
		bytes.resize(count * 2)
		for i in range(count):
			var t0 = i / float(rate)
			var envelope = minf(1,t0*100) * (1-i/float(count))
			bytes.encode_s16(i*2,int(sin(TAU*note*t0)*envelope*18000))
		var wav = AudioStreamWAV.new()
		wav.format = AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate = rate
		wav.data = bytes
		tones[note] = wav
	audio.stream = tones[note]
	audio.play()

func save_checkpoint() -> void:
	var f = FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"zone":zone,"role":role,"perks":perks,"level":level,"xp":xp,"coins":coins}))

func on_action(id: String) -> void:
	if id.begins_with("class"):
		role = int(id.trim_prefix("class"))
		begin()
	elif id.begins_with("perk"):
		var i = int(id.trim_prefix("perk"))
		if i >= 0 and i < choices.size():
			var p = PERKS[choices[i]]
			perks[p.id] = rank(p.id) + 1
			hp = minf(max_hp(), hp + 25)
			ui.close()
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			spawn_wave()
	elif id == "next":
		if zone == 3:
			ui.modal("end","Экспедиция завершена","Все четыре предела пройдены.",[["Новая экспедиция","restart"]])
		else:
			build_zone(zone + 1)
			hp = minf(max_hp(), hp + 45)
			ui.close()
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			spawn_wave()
			save_checkpoint()
	elif id == "resume":
		ui.close()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif id == "restart":
		get_tree().reload_current_scene()
	elif id == "load":
		load_checkpoint()

func load_checkpoint() -> void:
	if not FileAccess.file_exists(SAVE):
		return
	var f = FileAccess.open(SAVE, FileAccess.READ)
	var d = JSON.parse_string(f.get_as_text())
	if not d is Dictionary:
		return
	role = clampi(int(d.get("role",0)),0,2)
	zone = clampi(int(d.get("zone",0)),0,3)
	perks = d.get("perks",{})
	level = maxi(1,int(d.get("level",1)))
	xp = int(d.get("xp",0))
	coins = int(d.get("coins",0))
	playing = true
	preview = false
	build_zone(zone)
	hp = max_hp()
	stamina = 100
	ui.close()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	spawn_wave()

func move_vec() -> Vector2:
	var x = float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
	var z = float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	return Vector2(x*cos(yaw)+z*sin(yaw), -x*sin(yaw)+z*cos(yaw)).normalized()

func move_by(d: Vector2) -> void:
	var p = pos + Vector2(d.x,0)
	if not world.blocked(p): pos.x = p.x
	p = pos + Vector2(0,d.y)
	if not world.blocked(p): pos.y = p.y

func effect(p: Vector2, radius: float, color: int) -> void:
	var n = world.ring(world, Vector3(p.x,0.12,p.y), radius, color)
	effects.append({"node":n,"life":0.38})

func hurt_foe(f: Dictionary, amount: float) -> void:
	var crit = rng.randf() < rank("crit") * 0.08
	f.hp -= amount * (1.7 if crit else 1.0)
	charge = minf(100, charge + 9)
	f.stun = 0.16
	tone(520 if crit else 370)
	if f.hp <= 0:
		if is_instance_valid(f.mark): f.mark.queue_free()
		for n in f.get("extra",[]):
			if is_instance_valid(n): n.queue_free()
		effect(f.p,2,0xd4ad79)
		f.node.queue_free()
		coins += 12 if f.kind == "boss" else 3
		if f.kind == "caster":
			charge = minf(100,charge + 12)
			hp = minf(max_hp(),hp + 4)
		xp += 35 if f.kind == "boss" else 12
		while xp >= level * 45:
			xp -= level * 45
			level += 1
			hp = minf(max_hp(), hp + 15)
		foes.erase(f)

func strike() -> void:
	if attack_cd > 0: return
	attack_cd = 0.43 if role != 1 else 0.32
	action_time = 0.3
	var target: Dictionary = {}
	var best = 3.3
	for f in foes:
		var d: Vector2 = f.p - pos
		if d.length() < best and (d.length() < 1 or d.normalized().dot(Vector2(sin(facing),cos(facing))) > -0.15):
			best = d.length()
			target = f
	if not target.is_empty():
		var d: Vector2 = target.p - pos
		facing = atan2(d.x,d.y)
		hurt_foe(target, ROLES[role].damage + rank("damage") * 4 + (level - 1) * 2)
	effect(pos + Vector2(sin(facing),cos(facing))*1.4,1.1,0x9ac4b9)

func pulse(ultimate := false) -> void:
	if ultimate:
		if charge < 100: return
		charge = 0
	else:
		if skill_cd > 0: return
		skill_cd = 4
		if role == 0:
			inv = 1.1
		elif role == 1:
			var forward = Vector2(sin(facing),cos(facing))
			for j in range(8):
				move_by(forward * 0.45)
			inv = 0.4
	action_time = 0.3
	var radius = 9.0 if ultimate else 5.2
	tone(660 if ultimate else 480)
	effect(pos,radius,0xc0ad83 if ultimate else 0x83bcb4)
	for f in foes.duplicate():
		if pos.distance_to(f.p) < radius:
			hurt_foe(f,(48 if ultimate else 19) + rank("skill") * 5 + level)

func _input(e: InputEvent) -> void:
	if ui == null: return
	if e is InputEventKey and e.pressed and not e.echo:
		var k = e.keycode
		if ui.mode == "perk" and k in [KEY_1,KEY_2,KEY_3]:
			on_action("perk" + str(k - KEY_1))
			return
		if k == KEY_ESCAPE and playing:
			if ui.mode == "pause":
				on_action("resume")
			elif ui.mode == "":
				ui.modal("pause","Пауза","Экспедиция приостановлена.",[["Продолжить","resume"],["В меню","restart"]])
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			return
		if k == KEY_F1 and playing and ui.mode == "":
			ui.modal("help","Управление","WASD · движение   Мышь · камера   ЛКМ · удар",[["Продолжить","resume"]])
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			return
		if not playing or ui.mode != "": return
		match k:
			KEY_Q: pulse()
			KEY_R: pulse(true)
			KEY_E:
				if stamina >= 20 and hp < max_hp():
					stamina -= 20
					hp = minf(max_hp(),hp + 22 + rank("heal") * 9)
					message("Восстановление")
			KEY_SPACE:
				if air <= 0:
					air = 0.02
					vy = 7
			KEY_SHIFT:
				if stamina >= 25 and dash <= 0:
					dash_dir = move_vec()
					if dash_dir.length() == 0: dash_dir = Vector2(sin(facing),cos(facing))
					dash = 0.22
					stamina -= 25
					inv = 0.35
	if e is InputEventMouseMotion and playing and ui.mode == "" and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw = wrapf(yaw - e.relative.x * 0.0028,-PI,PI)
		pitch = clampf(pitch + e.relative.y * 0.0028,0.18,1.05)
	if e is InputEventMouseButton and playing and ui.mode == "":
		if e.button_index == MOUSE_BUTTON_LEFT: mouse_down = e.pressed
		if e.button_index == MOUSE_BUTTON_RIGHT and e.pressed and stamina >= 12:
			block = 0.22 + rank("guard") * 0.06
			stamina -= 12

func hurt_hero(amount: float, attacker: Dictionary) -> void:
	if inv > 0: return
	if block > 0:
		attacker.stun = 1.4
		charge = minf(100,charge + 20)
		message("Парирование")
		tone(740)
		effect(pos,2.4,0x93c5b7)
		return
	hp -= amount
	tone(180)
	inv = 0.65
	if hp <= 0:
		playing = false
		mouse_down = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		ui.modal("dead","Связь прервана","Можно повторить предел с последней контрольной точки.",[["Повторить","load"],["В меню","restart"]])

func enemy_tick(f: Dictionary, dt: float) -> void:
	f.cd = maxf(0,f.cd - dt)
	f.stun = maxf(0,f.stun - dt)
	if f.stun > 0: return
	var p: Vector2 = f.p
	var d = pos - p
	var dist = d.length()
	if dist > 0.1: f.face = atan2(d.x,d.y)
	if f.wind > 0:
		f.wind -= dt
		if f.wind <= 0:
			if is_instance_valid(f.mark): f.mark.queue_free()
			for n in f.get("extra",[]):
				if is_instance_valid(n): n.queue_free()
			f.extra = []
			var radius = 4.3 if f.kind == "boss" else (2.5 if f.kind == "caster" else 1.8)
			effect(f.target,radius,0xba776b)
			if pos.distance_to(f.target) < radius and air < 0.85:
				hurt_hero(27 if f.kind == "boss" else 13 + zone * 2,f)
			for p2 in f.get("secondary",[]):
				effect(p2,2.4,0xba776b)
				if pos.distance_to(p2) < 2.4 and air < 0.85:
					hurt_hero(18,f)
			f.secondary = []
			f.cd = 0.85 if f.kind == "boss" else 1.15
		return
	var reach = 6.5 if f.kind == "boss" else (10 if f.kind == "caster" else 3.1)
	if dist < reach and f.cd <= 0:
		f.target = pos
		f.wind = 0.9 if f.kind == "boss" else 1.05
		var radius = 4.3 if f.kind == "boss" else (2.5 if f.kind == "caster" else 1.8)
		f.mark = world.ring(world,Vector3(pos.x,0.09,pos.y),radius,0xb47c6d)
		if f.kind == "boss" and f.hp < f.max * 0.6:
			var p2 = pos + Vector2(cos(t*2),sin(t*2))*4
			f.secondary = [p2]
			f.extra = [world.ring(world,Vector3(p2.x,0.09,p2.y),2.4,0xb47c6d)]
		return
	var desired = 7.5 if f.kind == "caster" else (3.4 if f.kind == "boss" else 1.8)
	if dist > desired and dist > 0:
		var q = p + d.normalized() * dt * (2.5 if f.kind == "boss" else 2.0 + zone * 0.12)
		if not world.blocked(q): f.p = q

func offer_perks() -> void:
	choices.clear()
	var pool = range(PERKS.size())
	pool.shuffle()
	for i in range(3): choices.append(pool[i])
	var options: Array = []
	for i in range(3):
		var p = PERKS[choices[i]]
		options.append([str(i+1) + "  ·  " + p.name + "  —  " + p.desc,"perk" + str(i)])
	ui.modal("perk","Выбор усиления","Выбери одно улучшение для экспедиции.",options)
	mouse_down = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _physics_process(dt: float) -> void:
	if not playing or ui.mode != "": return
	attack_cd = maxf(0,attack_cd-dt)
	skill_cd = maxf(0,skill_cd-dt)
	action_time = maxf(0,action_time-dt)
	block = maxf(0,block-dt)
	inv = maxf(0,inv-dt)
	stamina = minf(100,stamina + dt * (18 + rank("stamina") * 4))
	if dash > 0:
		dash -= dt
		move_by(dash_dir * dt * 19)
	else:
		var d = move_vec()
		vel = vel.lerp(d * (ROLES[role].speed + rank("speed") * 0.45),1-exp(-dt*15))
		move_by(vel * dt)
		if d.length() > 0: facing = lerp_angle(facing,atan2(d.x,d.y),1-exp(-dt*15))
	if air > 0 or vy != 0:
		vy -= dt * 20
		air = maxf(0,air + vy * dt)
		if air <= 0: vy = 0
	if mouse_down: strike()
	for f in foes.duplicate():
		enemy_tick(f,dt)
	if not playing: return
	if foes.is_empty() and spawn_delay > 0:
		spawn_delay -= dt
	elif foes.is_empty():
		if wave < 3:
			offer_perks()
		else:
			ui.modal("portal","Предел пройден",LORE[zone],[["Продолжить экспедицию","next"]])
			mouse_down = false
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _process(dt: float) -> void:
	t += dt
	toast_t = maxf(0,toast_t-dt)
	if world == null: return
	world.tick(t)
	hero.position = Vector3(pos.x,air,pos.y)
	hero.rotation.y = facing
	hero.visible = inv <= 0 or int(t*15)%3 != 0
	hero.tick(t,minf(1,vel.length()/5),action_time/0.3,air,dash,block > 0)
	for f in foes:
		f.node.position = Vector3(f.p.x,0,f.p.y)
		f.node.rotation.y = f.face
		f.node.tick(t,0.45,0,0,0,f.wind > 0)
	for i in range(effects.size()-1,-1,-1):
		effects[i].life -= dt
		if effects[i].life <= 0:
			effects[i].node.queue_free()
			effects.remove_at(i)
	var aim = Vector3(pos.x,1.3+air,pos.y)
	if not playing:
		cam.position = Vector3(sin(t*0.12)*5,8,17)
		cam.look_at(Vector3(0,1,1))
	else:
		var desired = aim + Vector3(sin(yaw)*10*cos(pitch),10*sin(pitch),cos(yaw)*10*cos(pitch))
		cam.position = cam.position.lerp(desired,1-exp(-dt*10))
		cam.look_at(aim - Vector3(sin(yaw)*0.9,0,cos(yaw)*0.9))
	ui_tick += dt
	if ui_tick > 0.1:
		ui_tick = 0
		var dots: Array = []
		var boss_hp = 0.0
		for f in foes:
			dots.append(f.p)
			if f.kind == "boss": boss_hp = f.hp / f.max
		ui.update_view({"zone":World.ZONES[zone].name,"objective":"Волна %s / 3  ·  Врагов %s" % [wave,foes.size()],
			"hp":hp,"max_hp":max_hp(),"stamina":stamina,"level":level,"xp":xp,"coins":coins,
			"pos":pos,"dots":dots,"boss":boss_hp>0,"boss_hp":boss_hp,"charge":charge,"skill_cd":skill_cd,"toast":toast if toast_t>0 else ""})
