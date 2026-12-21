extends Node3D

const CAMPS = [Vector2(-25, 2), Vector2(25, -5), Vector2(-12, -24)]
const COLORS = [0x69e2aa, 0xffad63, 0xa39aff]
const GATE = Vector2(0, -36)
const RUNES = [Vector2(-8, -77), Vector2(0, -83), Vector2(8, -77)]
var obstacles: Array = []
var batches: Dictionary = {}
var mats: Dictionary = {}
var rng = RandomNumberGenerator.new()
var cube = BoxMesh.new()
var sun: DirectionalLight3D
var env: Environment
var rotor: Node3D
var gate_glow: Node3D
var portal: MeshInstance3D
var portal_ring: MeshInstance3D
var clouds: Node3D
var rain: MultiMeshInstance3D
var rain_seeds: Array = []
var rain_clock = 0.0
var rune_nodes: Array = []
var weather_root: Node3D
var rain_nodes: Array = []
var last_light = -10.0

func col(h: int) -> Color:
	return Color8((h >> 16) & 255, (h >> 8) & 255, h & 255)

func mat(h: int, glow = 0.0) -> StandardMaterial3D:
	var key = str(h) + ":" + str(glow)
	if mats.has(key):
		return mats[key]
	var m = StandardMaterial3D.new()
	m.albedo_color = col(h)
	m.roughness = 0.84
	if glow > 0:
		m.emission_enabled = true
		m.emission = col(h)
		m.emission_energy_multiplier = glow
	mats[key] = m
	return m

func block(parent: Node3D, at: Vector3, size: Vector3, h: int, glow = 0.0) -> MeshInstance3D:
	var o = MeshInstance3D.new()
	o.mesh = cube
	o.material_override = mat(h, glow)
	o.position = at
	o.scale = size
	parent.add_child(o)
	return o

func gem(parent: Node3D, at: Vector3, size: float, h: int) -> Node3D:
	var root = Node3D.new()
	parent.add_child(root)
	root.position = at
	var o = block(root, Vector3.ZERO, Vector3(size, size * 1.65, size), h, 0.7)
	o.rotation.y = PI / 4
	return root

func stamp(at: Vector3, size: Vector3, h: int, glow = 0.0) -> void:
	var key = str(h) + ":" + str(glow)
	if not batches.has(key):
		batches[key] = {"color": h, "glow": glow, "transforms": []}
	batches[key].transforms.append(Transform3D(Basis.IDENTITY.scaled(size), at))

func solid(p: Vector2, half_size: Vector2) -> void:
	obstacles.append({"p": p, "half": half_size})

func island(x: float, z: float) -> bool:
	return Vector2(x / 1.06, z / 0.98).length() < 47.0 + 1.6 * sin(x * 0.31) * cos(z * 0.27)

func raw_height(x: float, z: float) -> float:
	if z < -53:
		return 0.0
	var h = 1.05 * sin(x * 0.16) * cos(z * 0.14) + 0.65 * sin(z * 0.19 + x * 0.08)
	if z < -16:
		h += minf(3.0, (-z - 16.0) * 0.2)
	if absf(x) < 15 and z > 8:
		h = 0.0
	for i in range(CAMPS.size()):
		var blend = clampf((10.0 - Vector2(x, z).distance_to(CAMPS[i])) / 4.0, 0.0, 1.0)
		h = lerpf(h, 3.0 if i == 2 else 0.0, blend)
	return roundf(h / 0.6) * 0.6

func height_at(x: float, z: float) -> float:
	return raw_height(roundf(x / 2.0) * 2.0, roundf(z / 2.0) * 2.0)

func blocked(p: Vector2, unlocked: bool) -> bool:
	if p.y < -100:
		return absf(p.x) > 10 or not ((p.y >= -131 and p.y <= -109) or (p.y >= -166 and p.y <= -144))
	if p.y < -53:
		return absf(p.x) > 12 or p.y < -90 or p.y > -58 or (not unlocked and p.y < -86)
	if not island(p.x, p.y) or Vector2(p.x / 1.06, p.y / 0.98).length() > 45.5:
		return true
	for o in obstacles:
		var d: Vector2 = (p - o.p).abs()
		if d.x < o.half.x + 0.3 and d.y < o.half.y + 0.3:
			return true
	return false

func road(x: float, z: float) -> bool:
	return (absf(x) < 2.8 and z > -40 and z < 34) or (absf(z - 17) < 2.5 and absf(x) < 15) or (absf(z - (8 if x < 0 else 4)) < 2.1 and absf(x) < 28)

func _ready() -> void:
	rng.seed = 145372
	cube.size = Vector3.ONE
	setup_light()
	build_land()
	build_dungeon()
	build_frontiers()
	flush_batches()
	build_details()

func build_frontiers() -> void:
	for region in range(2):
		var center = -120 - region * 35
		var stone = [0x52667a, 0x684d50][region]
		var accent = [0x70b6c4, 0xc47a52][region]
		for x in range(-12, 13, 2):
			for z in range(center - 12, center + 13, 2):
				stamp(Vector3(x, -0.28, z), Vector3(1.98, 0.54, 1.98), stone if (x + z) % 4 == 0 else accent)
		for z in range(center - 11, center + 12, 3):
			for x in [-12, 12]:
				stamp(Vector3(x, 1.4, z), Vector3(1.4, 3, 2.8), stone)
				stamp(Vector3(x, 3.1, z), Vector3(0.7, 0.7, 0.7), accent, 0.35)
		for x in range(-10, 11, 4):
			stamp(Vector3(x, 1.8, center - 12), Vector3(1.1, 3.6, 1.1), stone)
			stamp(Vector3(x, 3.7, center - 12), Vector3(0.7, 0.7, 0.7), accent, 0.4)
		for z in range(center - 7, center + 8, 4):
			for x in [-8, 8]:
				for h in range(3 + abs(z % 3)):
					stamp(Vector3(x, 0.4 + h * 0.7, z), Vector3(1.1, 0.68, 1.1) * (1.0 - h * 0.09), accent, 0.2)

func setup_light() -> void:
	var we = WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky = Sky.new()
	var sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#477eaa")
	sky_mat.sky_horizon_color = Color("#efd3a7")
	sky_mat.ground_horizon_color = Color("#efd3a7")
	sky_mat.ground_bottom_color = Color("#528995")
	sky.sky_material = sky_mat
	we.environment = env
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#c4d9e3")
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_density = 0.006
	env.fog_light_color = Color("#d4d7bf")
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -35, 0)
	sun.light_color = Color("#ffe1b3")
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70
	add_child(sun)
	var sea = MeshInstance3D.new()
	var plane = PlaneMesh.new()
	plane.size = Vector2(500, 500)
	sea.mesh = plane
	sea.position.y = -10
	var water = mat(0x489eaa)
	water.roughness = 0.28
	water.metallic = 0.12
	sea.material_override = water
	add_child(sea)

func build_land() -> void:
	var grass = [0x86b871, 0x90bc77, 0x83b36c, 0x8bb971]
	for x in range(-50, 51, 2):
		for z in range(-50, 51, 2):
			if not island(x, z):
				continue
			var y = raw_height(x, z)
			var top = [0xd6b583, 0xddbd8b, 0xd1ae7c][rng.randi_range(0, 2)] if road(x, z) else grass[rng.randi_range(0, 3)]
			stamp(Vector3(x, y - 0.22, z), Vector3(1.995, 0.44, 1.995), top)
			stamp(Vector3(x, y - 2.1, z), Vector3(2, 3.35, 2), 0x9b785e)
			if Vector2(x / 1.06, z / 0.98).length() > 37:
				stamp(Vector3(x, y - 6.1, z), Vector3(1.99, rng.randf_range(5.4, 8.4), 1.99), [0x687d86, 0x748a92, 0x80969a][rng.randi_range(0, 2)])
			if road(x, z) and rng.randf() < 0.18:
				stamp(Vector3(x + rng.randf_range(-0.5, 0.5), y + 0.015, z + rng.randf_range(-0.5, 0.5)), Vector3(0.44, 0.035, 0.28), 0xbfa079)
	for p in [Vector2(-10, 23), Vector2(10, 23), Vector2(-10, 11), Vector2(10, 10)]:
		house(p)
	solid(Vector2(-20, 24), Vector2(3.5, 3.5))
	for i in range(420):
		var p = Vector2(rng.randf_range(-43, 43), rng.randf_range(-43, 43))
		if not island(p.x, p.y) or road(p.x, p.y) or (absf(p.x) < 16 and p.y > 6) or p.distance_to(Vector2(-20, 24)) < 7 or p.distance_to(GATE) < 12:
			continue
		var crowded = false
		for c in CAMPS:
			if p.distance_to(c) < 10:
				crowded = true
		for o in obstacles:
			if p.distance_to(o.p) < 3.8:
				crowded = true
				break
		if not crowded:
			tree(p)
	for i in range(1500):
		var p = Vector2(rng.randf_range(-44, 44), rng.randf_range(-44, 44))
		if not island(p.x, p.y) or road(p.x, p.y):
			continue
		var y = height_at(p.x, p.y)
		stamp(Vector3(p.x, y + 0.12, p.y), Vector3(0.15, 0.25, 0.16), 0x6da85c)
		if rng.randf() < 0.55:
			stamp(Vector3(p.x, y + 0.27, p.y), Vector3(0.23, 0.17, 0.23), [0xffdc83, 0xf3a4b7, 0xb6a5ed, 0xeee7c1][rng.randi_range(0, 3)])
	for i in range(CAMPS.size()):
		shrine(CAMPS[i] + Vector2(0, -3), 3, 4, COLORS[i])
	shrine(Vector2(0, -39), 5, 7, 0x75e5e2)
	for z in range(-30, 30, 10):
		for x in [-3.7, 3.7]:
			var y = height_at(x, z)
			stamp(Vector3(x, y + 0.8, z), Vector3(0.18, 1.6, 0.18), 0x745343)
			stamp(Vector3(x, y + 1.65, z), Vector3(0.55, 0.65, 0.55), 0xffcf78, 0.7)
			stamp(Vector3(x, y + 2, z), Vector3(0.72, 0.16, 0.72), 0x795946)

func house(p: Vector2) -> void:
	var x = p.x
	var z = p.y
	var y = height_at(x, z)
	stamp(Vector3(x, y + 0.15, z), Vector3(6.1, 0.3, 5.4), 0x948574)
	stamp(Vector3(x, y + 1.6, z), Vector3(5.5, 2.8, 4.7), 0xf0cd91)
	for dx in [-2.6, 2.6]:
		for dz in [-2.2, 2.2]:
			stamp(Vector3(x + dx, y + 1.6, z + dz), Vector3(0.26, 3, 0.26), 0x80563c)
	stamp(Vector3(x, y + 1, z + 2.4), Vector3(1.2, 2, 0.15), 0x79533c)
	for dx in [-1.8, 1.8]:
		stamp(Vector3(x + dx, y + 1.85, z + 2.4), Vector3(1.05, 1.05, 0.14), 0x77583e)
		stamp(Vector3(x + dx, y + 1.85, z + 2.5), Vector3(0.83, 0.83, 0.1), 0x83cbd2)
		stamp(Vector3(x + dx, y + 1.85, z + 2.57), Vector3(0.09, 0.85, 0.05), 0xf2c986)
	for j in range(5):
		stamp(Vector3(x, y + 3.05 + j * 0.38, z), Vector3(6.15 - j * 0.98, 0.43, 5.3), 0xb85c47 if j % 2 == 0 else 0xc56b4d)
	stamp(Vector3(x + 1.7, y + 3.9, z - 1.3), Vector3(0.65, 1.7, 0.65), 0x8e7463)
	solid(p, Vector2(3.1, 2.8))

func tree(p: Vector2) -> void:
	var y = height_at(p.x, p.y)
	var palette = [0x3e9865, 0x4ca66b, 0x62ad6c]
	if p.x < -18:
		palette = [0x589f7c, 0x68b08c, 0x81b88c]
	elif p.y < -17:
		palette = [0x7184aa, 0x8292bb, 0x6c80a5]
	var c = palette[rng.randi_range(0, 2)]
	stamp(Vector3(p.x, y + 1, p.y), Vector3(0.66, 2, 0.66), 0x79553e)
	stamp(Vector3(p.x, y + 2.35, p.y), Vector3(2.7, 1.55, 2.7), c)
	stamp(Vector3(p.x, y + 3.45, p.y), Vector3(2.05, 1, 2.05), c)
	stamp(Vector3(p.x - 0.12, y + 4.1, p.y), Vector3(1.1, 0.5, 1.1), 0x79bc79)
	solid(p, Vector2(0.58, 0.58))

func shrine(p: Vector2, width: int, count: int, glow: int) -> void:
	var y = height_at(p.x, p.y)
	for dx in [-width, width]:
		stamp(Vector3(p.x + dx, y + 0.25, p.y), Vector3(2.1, 0.5, 2.1), 0x677c83)
		for j in range(count):
			stamp(Vector3(p.x + dx, y + 0.8 + j * 0.9, p.y), Vector3(1.45, 0.86, 1.65), [0x687d86, 0x748a92, 0x80969a][j % 3])
		solid(p + Vector2(dx, 0), Vector2(0.85, 1))
	for j in range(2 * width + 1):
		stamp(Vector3(p.x - width + j, y + count * 0.9 + 0.55, p.y), Vector3(1.05, 1.1, 1.7), 0x748a92)
	for j in range(8):
		var a = j * TAU / 8.0
		var q = p + Vector2(cos(a), sin(a)) * 5.3
		var h = height_at(q.x, q.y)
		stamp(Vector3(q.x, h + 0.15, q.y), Vector3(0.85, 0.3, 0.85), 0x748588)
		if j % 2 == 0:
			stamp(Vector3(q.x, h + 0.7, q.y), Vector3(0.4, 1.1, 0.4), 0x748588)
			stamp(Vector3(q.x, h + 1.3, q.y), Vector3(0.35, 0.4, 0.35), glow, 0.7)

func build_dungeon() -> void:
	for x in range(-13, 14, 2):
		for z in range(-91, -56, 2):
			stamp(Vector3(x, -0.22, z), Vector3(1.995, 0.44, 1.995), [0x495770, 0x52617a, 0x56647b][rng.randi_range(0, 2)])
			if (x + z) % 6 == 0:
				stamp(Vector3(x, 0.015, z), Vector3(0.38, 0.03, 0.38), 0x8293ad, 0.5)
	for z in range(-91, -56, 2):
		for x in [-14, 14]:
			for y in range(6):
				stamp(Vector3(x, 0.8 + y * 1.2, z), Vector3(1.95, 1.15, 1.98), 0x465269 if y % 2 == 0 else 0x505c73)
	for x in range(-14, 15, 2):
		for z in [-92, -56]:
			if z == -56 and absf(x) < 3:
				continue
			for y in range(6):
				stamp(Vector3(x, 0.8 + y * 1.2, z), Vector3(1.98, 1.15, 1.95), 0x465269 if y % 2 == 0 else 0x505c73)
	for x in [-11, 11]:
		for z in range(-87, -60, 5):
			stamp(Vector3(x, 1.8, z), Vector3(0.8, 3.6, 0.8), 0x66758b)
			stamp(Vector3(x, 3.8, z), Vector3(0.55, 0.55, 0.55), 0x91bcff, 0.8)
	for p in RUNES:
		stamp(Vector3(p.x, 0.06, p.y), Vector3(2.4, 0.12, 2.4), 0x7387a0)
		stamp(Vector3(p.x, 0.17, p.y), Vector3(1.9, 0.12, 1.9), 0x3e516b)
	for i in range(3):
		stamp(Vector3((i - 1) * 2.1, 4.5, -90.8), Vector3(0.65, 1.0, 0.65), [0xffce84, 0x80e5c1, 0xaaa1ff][i], 0.8)

func flush_batches() -> void:
	for key in batches:
		var b: Dictionary = batches[key]
		var mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = cube
		mm.instance_count = b.transforms.size()
		for i in range(mm.instance_count):
			mm.set_instance_transform(i, b.transforms[i])
		var node = MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = mat(b.color, b.glow)
		add_child(node)
	batches.clear()

func ring(parent: Node3D, at: Vector3, radius: float, h: int, vertical := false) -> MeshInstance3D:
	var mesh = TorusMesh.new()
	mesh.inner_radius = radius - 0.07
	mesh.outer_radius = radius + 0.07
	mesh.rings = 48
	mesh.ring_segments = 8
	var o = MeshInstance3D.new()
	o.mesh = mesh
	o.material_override = mat(h, 0.8)
	o.position = at
	if vertical:
		o.rotation.x = PI / 2
	parent.add_child(o)
	return o

func build_details() -> void:
	for p in [Vector2(7, -87), Vector2(7, -128)]:
		var gateway = Node3D.new()
		add_child(gateway)
		gateway.position = Vector3(p.x, 0, p.y)
		ring(gateway, Vector3(0, 2.2, 0), 1.65, 0x78a9c2 if p.y > -100 else 0xc07b58, true)
		for side in [-1, 1]:
			block(gateway, Vector3(side * 1.8, 1.6, 0), Vector3(0.45, 3.2, 0.6), 0x586579)
		gem(gateway, Vector3(0, 2.2, 0), 0.36, 0x8bcbd2)
	for z in [-110, -145]:
		ring(self, Vector3(0, 0.12, z), 1.2, 0x91aeb8)
	var mill = Node3D.new()
	add_child(mill)
	mill.position = Vector3(-20, height_at(-20, 24), 24)
	block(mill, Vector3(0, 0.2, 0), Vector3(6.6, 0.4, 6.6), 0x92816d)
	for j in range(6):
		block(mill, Vector3(0, 0.85 + j * 0.92, 0), Vector3(5.7 - j * 0.42, 0.94, 5.7 - j * 0.42), 0xe5c188 if j % 2 else 0xeacb95)
	for j in range(4):
		block(mill, Vector3(0, 6.05 + j * 0.38, 0), Vector3(4.7 - j * 1.1, 0.42, 4.7 - j * 1.1), 0xb85e49)
	block(mill, Vector3(0, 1.05, 2.9), Vector3(1.3, 2, 0.15), 0x78513a)
	rotor = Node3D.new()
	mill.add_child(rotor)
	rotor.position = Vector3(0, 4.25, 3.05)
	block(rotor, Vector3.ZERO, Vector3(0.65, 0.65, 0.55), 0x83573d)
	for j in range(4):
		var arm = Node3D.new()
		rotor.add_child(arm)
		arm.rotation.z = j * PI / 2
		block(arm, Vector3(0, 1.85, 0), Vector3(0.18, 3.5, 0.18), 0x81573d)
		block(arm, Vector3(0.44, 2.25, 0), Vector3(0.75, 2.35, 0.13), 0xe9d9a8)
		for k in range(4):
			block(arm, Vector3(0.44, 1.25 + k * 0.64, 0.09), Vector3(0.83, 0.09, 0.09), 0x8e6949)
	for i in range(3):
		var p = CAMPS[i]
		for j in range(7):
			var a = j * TAU / 7
			var q: Vector2 = p + Vector2(cos(a), sin(a)) * 7
			gem(self, Vector3(q.x, height_at(q.x, q.y) + 0.45, q.y), 0.3 + rng.randf() * 0.2, COLORS[i])
	gate_glow = Node3D.new()
	add_child(gate_glow)
	gate_glow.position = Vector3(0, height_at(0, -39), -39)
	portal_ring = ring(gate_glow, Vector3(0, 3.8, 0), 2.7, 0x72e8d6, true)
	var quad = QuadMesh.new()
	quad.size = Vector2(7.5, 6.5)
	portal = MeshInstance3D.new()
	portal.mesh = quad
	var pm = StandardMaterial3D.new()
	pm.albedo_color = Color(0.25, 0.9, 0.8, 0.22)
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.cull_mode = BaseMaterial3D.CULL_DISABLED
	portal.material_override = pm
	portal.position = Vector3(0, 3.8, 0)
	gate_glow.add_child(portal)
	for i in range(3):
		var p = RUNES[i]
		var r = Node3D.new()
		add_child(r)
		r.position = Vector3(p.x, 0, p.y)
		ring(r, Vector3(0, 0.25, 0), 1.05, [0x80e5c1, 0xffce84, 0xaaa1ff][i])
		var g = gem(r, Vector3(0, 1.25, 0), 0.48, [0x80e5c1, 0xffce84, 0xaaa1ff][i])
		rune_nodes.append(g)
	clouds = Node3D.new()
	add_child(clouds)
	for i in range(24):
		var a = rng.randf() * TAU
		var r = rng.randf_range(62, 90)
		var p = Vector3(cos(a) * r, rng.randf_range(7, 25), sin(a) * r)
		for j in range(3):
			block(clouds, p + Vector3(j * 2, 1.0 if j == 1 else 0, 0), Vector3(5, 2, 4), 0xffe6c6)
	var rain_mm = MultiMesh.new()
	rain_mm.transform_format = MultiMesh.TRANSFORM_3D
	rain_mm.mesh = cube
	rain_mm.instance_count = 120
	rain = MultiMeshInstance3D.new()
	rain.multimesh = rain_mm
	rain.material_override = mat(0xa6d7e1, 0.5)
	add_child(rain)
	rain.visible = false
	for i in range(120):
		rain_seeds.append(Vector3(rng.randf_range(-18, 18), rng.randf_range(0, 15), rng.randf_range(-18, 18)))

func animate_world(t: float, dt: float, player: Vector3, wet: bool, dungeon: bool) -> void:
	rotor.rotation.z = t * 0.18
	clouds.position.x = sin(t * 0.035) * 3
	portal_ring.rotation.z = sin(t * 0.5) * 0.12
	for g in rune_nodes:
		g.rotation.y = t * 0.8
	if t - last_light > 0.5 or last_light < 0:
		last_light = t
		var dark = clampf(((1 - cos(t / 150 * TAU)) * 0.5 - 0.32) / 0.68, 0, 1)
		sun.light_energy = (0.88 - dark * 0.45 - (0.15 if wet else 0)) * (0.7 if dungeon else 1)
		env.ambient_light_energy = 0.55 - dark * 0.18
		env.fog_density = 0.015 if wet else 0.006
		env.fog_light_color = Color("#d4d7bf").lerp(Color("#364863"), dark)
	rain.visible = wet and not dungeon
	if rain.visible:
		rain_clock += dt
		for i in range(rain_seeds.size()):
			var s: Vector3 = rain_seeds[i]
			var p = player + Vector3(s.x, fposmod(s.y - rain_clock * 12, 15), s.z)
			rain.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(0.025, 0.55, 0.025)), p))
