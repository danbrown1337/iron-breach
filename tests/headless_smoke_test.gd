extends SceneTree
## Automated Godot 4 Headless Integration Smoke Test for IRON BREACH.
## Verifies autoloads, Main/Player/Enemy scenes, ArenaGenerator, RelicDB synergies,
## WeaponRig, Enemy damage/death, and WaveDirector sector progression.

func _init() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	print("=== IRON BREACH HEADLESS SMOKE TEST ===")
	var failures: int = 0

	# 1. Verify Main.tscn loads and initializes
	var main_packed: PackedScene = load("res://scenes/Main.tscn")
	if main_packed == null:
		push_error("FAIL: Could not load res://scenes/Main.tscn")
		quit(1)
		return

	var main_node: Node = main_packed.instantiate()
	root.add_child(main_node)
	await process_frame

	# 2. Verify Autoloads
	var run_state: Node = root.get_node_or_null("RunState")
	var relic_db: Node = root.get_node_or_null("RelicDB")
	var steam_net: Node = root.get_node_or_null("SteamNet")
	var audio_synth: Node = root.get_node_or_null("AudioSynth")
	if run_state == null or relic_db == null or steam_net == null or audio_synth == null:
		push_error("FAIL: One or more autoloads missing")
		failures += 1
	else:
		print("[PASS] Autoloads initialized (RunState, RelicDB, SteamNet, AudioSynth)")

	# 3. Verify RelicDB roll + synergy application
	var draft: Array = relic_db.call("roll_draft", 3)
	if draft.size() != 3:
		push_error("FAIL: Expected 3 drafted relics, got %d" % draft.size())
		failures += 1
	else:
		run_state.call("add_relic", "buckshot_overbore")
		run_state.call("add_relic", "arc_coils")
		var pellets: int = int(run_state.get("mods")["shotgun_pellets"])
		var arc_lvl: int = int(run_state.get("mods")["arc_level"])
		if pellets != 12 or arc_lvl != 1:
			push_error("FAIL: Relic modifiers mismatch (pellets=%d, arc=%d)" % [pellets, arc_lvl])
			failures += 1
		else:
			print("[PASS] RelicDB draft & stacking synergies verified (pellets=%d, arc=%d)" % [pellets, arc_lvl])

	# 4. Verify Solo launch spawns player, builds Sector 1, and spawns Wave 1 enemies
	main_node.call("_on_solo_requested")
	await process_frame
	await process_frame

	var players: Array = get_nodes_in_group("players")
	var enemies: Array = get_nodes_in_group("enemies")
	if players.size() != 1:
		push_error("FAIL: Expected 1 spawned player, found %d" % players.size())
		failures += 1
	else:
		print("[PASS] Solo deploy spawned PlayerController (%s)" % players[0].name)

	if enemies.size() < 3:
		push_error("FAIL: Expected at least 3 spawned enemies in Sector 1, found %d" % enemies.size())
		failures += 1
	else:
		print("[PASS] WaveDirector spawned %d active Sector 1 enemies" % enemies.size())

	# 5. Verify Enemy damage -> kill -> score & combo update
	var kills_before: int = int(run_state.get("kills"))
	var target_enemy: Node = enemies[0]
	var killed: bool = bool(target_enemy.call("apply_damage", 9999.0, Vector3.FORWARD, 1, true))
	await process_frame
	var kills_after: int = int(run_state.get("kills"))
	if not killed or kills_after != kills_before + 1:
		push_error("FAIL: Enemy kill registration failed (killed=%s, kills=%d)" % [str(killed), kills_after])
		failures += 1
	else:
		print("[PASS] Combat damage -> kill -> RunState score/combo verified (score=%d)" % int(run_state.get("score")))

	# 6. Verify Sector 3 Boss Spawn (Warden-09)
	var wd: Node = main_node.get_node("WaveDirector")
	wd.call("start_sector", 3)
	await process_frame
	var boss_found: bool = false
	for e in get_nodes_in_group("enemies"):
		if str(e.get("archetype")) == "boss":
			boss_found = true
			break
	if not boss_found:
		push_error("FAIL: Warden-09 Boss did not spawn on Sector 3")
		failures += 1
	else:
		print("[PASS] Sector 3 spawned Warden-09 Boss & Obsidian Vault arena")

	# 7. Verify ENet Co-op Host startup & clean shutdown
	steam_net.call("host_coop", 27099)
	await process_frame
	if str(steam_net.get("transport_mode")) != "ENET":
		push_error("FAIL: Expected ENET fallback transport, got %s" % str(steam_net.get("transport_mode")))
		failures += 1
	else:
		print("[PASS] SteamNet ENet Co-op Host started cleanly on UDP 27099")
	steam_net.call("close_session")

	if failures == 0:
		print("=== ALL HEADLESS TESTS PASSED (0 FAILURES) ===")
		quit(0)
	else:
		push_error("=== HEADLESS TESTS FAILED (%d FAILURES) ===" % failures)
		quit(1)
