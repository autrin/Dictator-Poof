extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL: " + message)
	else:
		print("PASS: ", message)

func run() -> void:
	var game: Node = load("res://scenes/main.tscn").instantiate()
	game.guest_only = true
	root.add_child(game)
	game.sound_enabled = false
	await process_frame
	check(not game.hud.name_input.is_visible_in_tree() and game.profiles.entries.is_empty(), "guest skips profiles")
	game.hud.square_button.pressed.emit()
	await physics_frame
	await physics_frame
	var market: Node = game.world.square
	check(game.player.position.x < -22 and game.profile_id == "", "walk in from the gate with no save ID")
	for i in 4:
		var at: Vector3 = market.destination()
		game.world.teleport(at + Vector3(0,.05,2 if i%2 else -2), at)
		await physics_frame
		await physics_frame
		check(market.action() == market.task_key(), "approach stall %d on foot" % i)
		game.interact()
		check(market.progress == i+1, "errand step %d" % i)
	check(market.soup.visible and market.soup.get_parent() == market.stalls[0] and not market.mint.visible, "Saman gets lunch")
	game.return_to_title()
	game.hud.hokm_button.pressed.emit()
	var panel: Node = game.world.cards
	check(panel.partners and panel.hand.get_child_count() == 5, "local partners start with five cards")
	panel.choose(0)
	var hidden := true
	var played := [0,0]
	for step in 80:
		if panel.rules.finished():
			break
		if panel.rules.trick.size() == 4:
			panel.next_trick()
		elif panel.human_turn():
			var seat: int = panel.rules.turn
			hidden = hidden and panel.hand.get_child_count() == 0 and panel.reveal_button.visible
			panel.reveal_button.pressed.emit()
			hidden = hidden and panel.hand.get_child_count() == panel.rules.hands[seat].size()
			panel.play(panel.rules.legal_cards(seat)[0])
			played[seat/2] += 1
		else:
			panel._process(1.0)
	check(hidden and played[0] == played[1] and played[0] >= 7, "hands hidden between partners for a full game")
	check(panel.rules.finished(), "partners finish the hand")
	panel.next_trick()
	await process_frame
	await process_frame
	check(not game.started and game.hud.menu.visible, "quick match returns to title")
	game.hud.night_button.pressed.emit()
	check(game.active and not game.story_mode and game.profile_id == "", "guest night mission")
	print("RESULT: ", failures, " failure(s)")
	quit(0 if failures == 0 else 1)
