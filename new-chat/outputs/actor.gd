extends Node3D

var body: Node3D
var legs: Array[Node3D] = []
var arms: Array[Node3D] = []
var cape: Node3D
var head: Node3D

func joint(parent: Node3D, at: Vector3) -> Node3D:
	var j = Node3D.new()
	parent.add_child(j)
	j.position = at
	return j

func setup(world, color: int, kind := "hero") -> void:
	var monster = kind == "warden" or kind == "mote" or kind == "boss" or kind == "elite"
	var npc = kind == "npc"
	var skin = color if monster else 0xf0b58a
	var hair = 0x493d70 if monster else (0xd9c8ef if npc else 0x483544)
	body = joint(self, Vector3.ZERO)
	for side in [-1, 1]:
		var leg = joint(body, Vector3(side * 0.24, 0.8, 0))
		legs.append(leg)
		world.block(leg, Vector3(0, -0.32, 0), Vector3(0.37, 0.67, 0.42), 0x354362)
		world.block(leg, Vector3(0, -0.67, 0.08), Vector3(0.42, 0.25, 0.6), 0x514050)
	world.block(body, Vector3(0, 1.14, 0), Vector3(0.96, 0.78, 0.55), color)
	world.block(body, Vector3(0, 0.86, 0), Vector3(1, 0.13, 0.58), 0x9c80c4 if monster else 0xffcb71)
	world.block(body, Vector3(0, 1.51, 0), Vector3(1.03, 0.22, 0.62), 0x504374 if monster else 0xffb84f)
	cape = joint(body, Vector3(0, 1.49, -0.29))
	world.block(cape, Vector3(0, -0.47, -0.05), Vector3(0.85, 0.98, 0.12), 0x49376c if monster else 0xe7983e)
	var emblem = world.block(cape, Vector3(0, -0.4, -0.123), Vector3(0.24, 0.24, 0.035), 0xffdb8a, 0.15)
	emblem.rotation.z = PI / 4
	for side in [-1, 1]:
		var arm = joint(body, Vector3(side * 0.62, 1.43, 0))
		arms.append(arm)
		world.block(arm, Vector3(0, -0.31, 0), Vector3(0.32, 0.64, 0.46), color)
		world.block(arm, Vector3(0, -0.68, 0), Vector3(0.3, 0.22, 0.36), skin)
		if side == 1:
			world.block(arm, Vector3(0, -0.55, 0.02), Vector3(0.37, 0.24, 0.46), 0x8fece0, 0.35)
	head = joint(body, Vector3(0, 1.94, 0))
	world.block(head, Vector3.ZERO, Vector3(0.84, 0.75, 0.78), skin)
	world.block(head, Vector3(0, 0.35, -0.03), Vector3(0.91, 0.26, 0.85), hair)
	world.block(head, Vector3(0, 0.08, -0.37), Vector3(0.86, 0.54, 0.17), hair)
	for side in [-1, 1]:
		world.block(head, Vector3(side * 0.19, 0.01, 0.399), Vector3(0.12, 0.17, 0.035), 0xffb07f if monster else 0x27354d, 0.7 if monster else 0.0)
	if monster:
		world.block(body, Vector3(0, 1.2, 0.3), Vector3(0.4, 0.4, 0.12), 0xffb07f, 1.0)
	scale = Vector3.ONE * (1.95 if kind == "boss" else (1.55 if kind == "elite" else (1.35 if kind == "warden" else (0.85 if kind == "mote" else 1.0))))

func animate(walk: float, clock: float, swing: float, wind: float, stun: float, airborne := 0.0, dash := 0.0, cast := 0.0, guard := 0.0) -> void:
	var gait = sin(clock * 12) * walk * 0.63
	legs[0].rotation.x = gait
	legs[1].rotation.x = -gait
	arms[0].rotation.x = -gait * 0.55
	arms[1].rotation.x = -sin(swing / 0.3 * PI) * 2.1 if swing > 0 else gait * 0.55
	if wind > 0:
		arms[1].rotation.x = -1.4
	elif stun > 0:
		arms[1].rotation.x = 0.6
	body.rotation.z = sin(clock * 12) * walk * 0.055
	body.rotation.x = minf(1, dash * 8) * 0.65 + walk * 0.07
	body.position.y = absf(gait) * 0.045
	head.rotation.y = sin(clock * 1.7) * (0.12 if walk < 0.1 else 0.03)
	if airborne > 0:
		legs[0].rotation.x = -0.65
		legs[1].rotation.x = 0.35
		arms[0].rotation.z = -0.3
	else:
		arms[0].rotation.z = 0
	if cast > 0:
		arms[1].rotation.x = -2.0
		arms[0].rotation.x = -0.9
	if guard > 0:
		arms[0].rotation.x = -1.5
		arms[1].rotation.x = -1.5
	cape.rotation.x = 0.12 + absf(gait) * 0.22 + sin(clock * 3) * 0.035
