extends Node3D

var body = Node3D.new()
var arms: Array = []
var legs: Array = []
var head = Node3D.new()
var mantle = Node3D.new()
var halo

func joint(parent: Node3D, p: Vector3) -> Node3D:
	var n = Node3D.new()
	parent.add_child(n)
	n.position = p
	return n

func setup(w, color: int, role: String) -> void:
	add_child(body)
	for s in [-1, 1]:
		var leg = joint(body, Vector3(s * 0.22, 0.79, 0))
		legs.append(leg)
		w.box(leg, Vector3(0,-0.32,0), Vector3(0.35,0.65,0.4), 0x384556)
		w.box(leg, Vector3(0,-0.66,0.08), Vector3(0.38,0.23,0.56), 0x524953)
	w.box(body, Vector3(0,1.12,0), Vector3(0.9,0.73,0.54), color)
	w.box(body, Vector3(0,0.84,0), Vector3(0.94,0.13,0.56), 0x9d8061)
	w.box(body, Vector3(0,1.25,0.29), Vector3(0.28,0.28,0.09), 0xb6d5cb, true).rotation.z = PI/4
	body.add_child(mantle)
	mantle.position = Vector3(0,1.46,-0.29)
	w.box(mantle, Vector3(0,-0.43,-0.07), Vector3(0.82,0.9,0.1), color)
	for s in [-1, 1]:
		var arm = joint(body, Vector3(s * 0.59,1.42,0))
		arms.append(arm)
		w.box(arm, Vector3(0,-0.28,0), Vector3(0.3,0.57,0.43), color)
		w.box(arm, Vector3(0,-0.6,0), Vector3(0.27,0.23,0.32), 0xc49b7e)
		w.box(arm, Vector3(0,-0.48,0), Vector3(0.33,0.17,0.45), 0x8ba9ae)
	body.add_child(head)
	head.position = Vector3(0,1.89,0)
	w.box(head, Vector3.ZERO, Vector3(0.8,0.71,0.75), 0xd5a588)
	w.box(head, Vector3(0,0.34,-0.02), Vector3(0.87,0.23,0.8), 0x404052)
	for s in [-1, 1]:
		w.box(head, Vector3(s*0.18,0.01,0.38), Vector3(0.1,0.14,0.03), 0x344354)
	if role != "hero":
		w.box(head, Vector3(0,0.13,0.39), Vector3(0.7,0.23,0.1), color, true)
		var scale_factor = 1.65 if role == "boss" else 0.87
		scale = Vector3.ONE * scale_factor

func tick(t: float, speed: float, action: float, air: float, dash: float, wind: bool) -> void:
	if legs.is_empty():
		return
	var gait = sin(t * 11) * speed * 0.65
	legs[0].rotation.x = -0.55 if air > 0 else gait
	legs[1].rotation.x = 0.3 if air > 0 else -gait
	arms[0].rotation.x = -1.6 if dash > 0 else -gait * 0.6
	arms[1].rotation.x = -1.8 if wind else (-sin(action * PI) * 2.2 if action > 0 else gait * 0.6)
	body.rotation.x = minf(0.65, dash * 3) + speed * 0.06
	body.rotation.z = gait * 0.09
	body.position.y = absf(gait) * 0.05
	head.rotation.y = sin(t * 1.8) * 0.09
	mantle.rotation.x = 0.12 + speed * 0.24 + absf(gait) * 0.16
