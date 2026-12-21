extends SceneTree

func _initialize():
	call_deferred("test_game")

func test_game():
	var g = load("res://echo_main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.on_action("class2")
	for z in range(4):
		for w in range(3):
			for f in g.foes.duplicate():
				g.hurt_foe(f,10000)
			g.spawn_delay = 0
			g._physics_process(0.02)
			if w < 2:
				if g.ui.mode != "perk":
					push_error("Missing upgrade")
					quit(1)
					return
				g.on_action("perk0")
		if g.ui.mode != "portal":
			push_error("Missing portal")
			quit(1)
			return
		g.on_action("next")
	if g.ui.mode != "end":
		push_error("Missing ending")
		quit(1)
		return
	print("PASS: four zones, twelve waves, upgrades, ending")
	quit(0)
