extends Node3D

const ZONES = [
	{"name":"Янтарные террасы","sky":0xb7c9c5,"floor":0x9a7958,"tile":0xb29269,"rock":0x665344,"accent":0x71b59a,"light":0xffda9b},
	{"name":"Стеклянный разлом","sky":0x9aafbf,"floor":0x586e83,"tile":0x71879a,"rock":0x394b60,"accent":0x76b7c7,"light":0xb0dbe0},
	{"name":"Пепельный сад","sky":0xb29b98,"floor":0x695352,"tile":0x80625b,"rock":0x483e42,"accent":0xb8805d,"light":0xe2b28a},
	{"name":"Обсерватория Ночи","sky":0x79849e,"floor":0x484e69,"tile":0x5b617c,"rock":0x343a53,"accent":0x9a91c4,"light":0xc1b6df}]
var cube = BoxMesh.new()
var materials: Dictionary = {}
var obstacles: Array = []
var motes: Array = []
var sun: DirectionalLight3D
var rng = RandomNumberGenerator.new()
var zone = 0

func material(h: int, glow := false) -> StandardMaterial3D:
	var key = str(h) + str(glow)
	if not materials.has(key):
		var m = StandardMaterial3D.new()
		m.albedo_color = Color.hex((h << 8) | 255)
		m.roughness = 0.88
		if glow:
			m.emission_enabled = true
			m.emission = m.albedo_color
			m.emission_energy_multiplier = 0.35
		materials[key] = m
	return materials[key]

func box(parent: Node3D, p: Vector3, size: Vector3, h: int, glow := false) -> MeshInstance3D:
	var b = MeshInstance3D.new()
	b.mesh = cube
	b.material_override = material(h, glow)
	b.position = p
	b.scale = size
	parent.add_child(b)
	return b

func ring(parent: Node3D, p: Vector3, radius: float, h: int) -> MeshInstance3D:
	var m = TorusMesh.new()
	m.inner_radius = maxf(0.02, radius - 0.045)
	m.outer_radius = radius + 0.045
	m.rings = 48
	m.ring_segments = 6
	var n = MeshInstance3D.new()
	n.mesh = m
	n.material_override = material(h, true)
	n.position = p
	parent.add_child(n)
	return n

func blocked(p: Vector2) -> bool:
	if p.length() > 23:
		return true
	for o in obstacles:
		if p.distance_to(o.p) < o.r + 0.4:
			return true
	return false

func build(index: int) -> void:
	zone = index
	rng.seed = 8120 + index * 941
	var c: Dictionary = ZONES[index]
	var env = WorldEnvironment.new()
	var e = Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color.hex((c.sky << 8) | 255).darkened(0.22)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#d0d5df")
	e.ambient_light_energy = 0.52
	e.fog_enabled = true
	e.fog_light_color = e.background_color
	e.fog_density = 0.008
	env.environment = e
	add_child(env)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -32, 0)
	sun.light_color = Color.hex((c.light << 8) | 255)
	sun.light_energy = 0.78
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 55
	add_child(sun)
	var tiles: Array = []
	for x in range(-12, 13):
		for z in range(-12, 13):
			var p = Vector2(x * 2, z * 2)
			if p.length() < 25:
				tiles.append(Vector3(p.x, -0.22, p.y))
	# Batch the floor by color.
	for shade in range(2):
		var points: Array = []
		for p in tiles:
			if (roundi(p.x / 2) + roundi(p.z / 2)) % 3 == shade:
				points.append(p)
			elif shade == 1 and (roundi(p.x / 2) + roundi(p.z / 2)) % 3 != 0 and (roundi(p.x / 2) + roundi(p.z / 2)) % 3 != 1:
				points.append(p)
		var mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = cube
		mm.instance_count = points.size()
		for i in range(points.size()):
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(1.98, 0.42, 1.98)), points[i]))
		var batch = MultiMeshInstance3D.new()
		batch.multimesh = mm
		batch.material_override = material(c.floor if shade == 0 else c.tile)
		add_child(batch)
	box(self, Vector3(0, -2.0, 0), Vector3(38, 2.8, 38), c.rock)
	ring(self, Vector3(0, 0.04, 0), 21.8, c.accent)
	ring(self, Vector3(0, 0.04, 0), 5, c.accent)
	for i in range(28):
		var a = TAU * i / 28
		var p = Vector2(cos(a), sin(a)) * 25
		var height = rng.randf_range(1.5, 5.5)
		box(self, Vector3(p.x, height * 0.5 - 1, p.y), Vector3(1.7, height, 1.7), c.rock)
		box(self, Vector3(p.x, height - 0.9, p.y), Vector3(1.15, 0.45, 1.15), c.accent)
	for i in range(10):
		var a = TAU * i / 10 + index * 0.12
		var p = Vector2(cos(a), sin(a)) * (13 if i % 2 == 0 else 18)
		obstacles.append({"p":p, "r":1.1})
		box(self, Vector3(p.x, 0.22, p.y), Vector3(2.1, 0.44, 2.1), c.rock)
		for j in range(2 + index % 3):
			var b = box(self, Vector3(p.x, 0.8 + j * 0.68, p.y), Vector3(1.25, 0.65, 1.25) * (1 - j * 0.12), c.accent, j == 2)
			b.rotation.y = index * 0.2
	for i in range(32):
		var a = rng.randf() * TAU
		var r = rng.randf_range(19, 24)
		var b = box(self, Vector3(cos(a)*r, rng.randf_range(0.5, 3.5), sin(a)*r), Vector3.ONE * 0.12, c.light, true)
		motes.append({"node":b, "y":b.position.y})
	build_landmarks(index, c)

func build_landmarks(index: int, c: Dictionary) -> void:
	for i in range(12):
		var a = TAU * i / 12 + index * 0.1
		var p = Vector3(cos(a)*32,0,sin(a)*32)
		if index == 0:
			box(self,p+Vector3(0,1.8,0),Vector3(0.7,4,0.7),c.rock)
			for j in range(3):
				box(self,p+Vector3(0,3+j*0.9,0),Vector3.ONE*(3.8-j*0.85),c.accent)
		elif index == 1:
			for j in range(3):
				var shard = box(self,p+Vector3((j-1)*0.8,1.5+j*0.8,0),Vector3(0.9,3+j*1.3,0.9),c.accent,true)
				shard.rotation.z = (j-1)*0.2
		elif index == 2:
			box(self,p+Vector3(0,1,0),Vector3(3,2,3),c.rock)
			for j in range(4):
				var branch = box(self,p+Vector3(sin(j*2.1)*1.3,3+j*0.65,cos(j*2.1)*1.3),Vector3(1.4,1.1,1.4),c.accent)
				branch.rotation.y = j
		else:
			box(self,p+Vector3(0,2.4,0),Vector3(1.5,5,1.5),c.rock)
			var crown = box(self,p+Vector3(0,5.4,0),Vector3(2.4,2.4,2.4),c.accent,true)
			crown.rotation = Vector3(0.45,0.5,0.6)

func tick(t: float) -> void:
	for i in range(motes.size()):
		var m = motes[i]
		m.node.position.y = m.y + sin(t * 0.8 + i) * 0.3
