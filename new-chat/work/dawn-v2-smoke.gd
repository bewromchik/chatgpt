extends SceneTree

func _initialize():
	call_deferred("test_game")

func test_game():
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.muted = true
	g.start_game(false)
	g.pos = Vector2(-3, 20)
	g.interact()
	for i in range(3):
		var e = g.wardens[i]
		g.pos = e.p
		for j in range(30):
			g.attack_cd = 0
			g.attack()
			if not e.alive:
				break
		g.interact()
	g.pos = Vector2(0, -36)
	g.interact()
	for p in [Vector2(0, -83), Vector2(-8, -77), Vector2(8, -77)]:
		g.pos = p
		g.interact()
	g.pos = g.boss.p
	for j in range(100):
		g.attack_cd = 0
		g.attack()
		if not g.boss.alive:
			break
	if g.stage != 5:
		push_error("Original boss failed")
		quit(1)
		return
	g.close_modal()
	g.pos = Vector2(7, -87)
	g.interact()
	if g.stage != 6 or g.pos.y > -100:
		push_error("Crystal portal failed")
		quit(1)
		return
	for i in range(2):
		var e = g.frontiers[i]
		g.pos = e.p
		g.nova_cd = 0
		g.stamina = 100
		g.nova()
		for j in range(100):
			g.attack_cd = 0
			g.attack()
			if not e.alive:
				break
		if i == 0:
			if g.stage != 7:
				push_error("Crystal boss failed")
				quit(1)
				return
			g.pos = Vector2(7, -128)
			g.interact()
	if g.stage != 8:
		push_error("Forge boss failed")
		quit(1)
		return
	print("PASS: all three bosses, portals, nova, progression")
	quit(0)
