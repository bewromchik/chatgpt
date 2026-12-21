extends SceneTree

func _initialize():
	call_deferred("run_test")

func run_test():
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.muted = true
	g.start_game(false)
	g.pos = Vector2(-3, 20)
	g.interact()
	if g.stage != 1:
		push_error("Quest did not start")
		quit(1)
		return
	for i in range(3):
		var e = g.wardens[i]
		g.pos = e.p
		for j in range(30):
			if not e.alive:
				break
			g.attack_cd = 0
			g.attack()
		g.interact()
		if not g.claimed[i]:
			push_error("Warden or seal failed: " + str(i))
			quit(1)
			return
	g.pos = Vector2(0, -36)
	g.interact()
	if g.stage != 3:
		push_error("Gate failed")
		quit(1)
		return
	for p in [Vector2(0, -83), Vector2(-8, -77), Vector2(8, -77)]:
		g.pos = p
		g.interact()
	if g.stage != 4:
		push_error("Rune puzzle failed")
		quit(1)
		return
	g.pos = g.boss.p
	g.parry()
	g.hit_player(g.boss, 25)
	for j in range(100):
		if not g.boss.alive:
			break
		g.attack_cd = 0
		g.attack()
	if g.stage != 5:
		push_error("Boss failed")
		quit(1)
		return
	print("SMOKE PASS: quest, seals, gate, runes, parry, boss, victory")
	await process_frame
	quit(0)
