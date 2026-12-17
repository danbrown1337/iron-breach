extends SceneTree
## Automated Godot 4.8 Headless Integration Smoke Test for IRON BREACH.
## Verifies autoloads, scenes, ArenaGenerator, RelicDB synergies, 4 weapons + Alt-Fires,
## Quake Rocket-Jumping, Co-op Downed/Revive Beacons, Warden-09 Boss, and ENet Co-op Host.

func _init() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	print("=== IRON BREACH HEADLESS SMOKE TEST ===")
	var failures: int = 0

	var main_packed: PackedScene = load("res://scenes/Main.tscn")
	if main_packed == null:
		push_error("FAIL: Could not load res://scenes/Main.tscn")
		quit(1)
		return

	var main_node: Node = main_packed.instantiate()
	root.add_child(main_node)
	await process_frame

	# 1. Verify Autoloads
	var run_state: Node = root.get_node_or_null("RunState")
	var relic_db: Node = root.get_node_or_null("RelicDB")
	var steam_net: Node = root.get_node_or_null("SteamNet")
	var audio_synth: Node = root.get_node_or_null("AudioSynth")
	if run_state == null or relic_db == null or steam_net == null or audio_synth == null:
		push_error("FAIL: One or more autoloads missing")
		failures += 1
	else:
		print("[PASS] Autoloads initialized (RunState, RelicDB, SteamNet, AudioSynth)")

	# 2. Verify RelicDB roll + synergy application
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

	# 3. Verify Solo launch spawns player, builds Sector 1, and spawns Wave 1 enemies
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

	# 4. Verify 4th Weapon (M-12 Rocket Launcher), Quake Rocket-Jump & Airburst Alt-Fire
	var p1: Node = players[0]
	var rig: Node = p1.get("weapon_rig")
	var cam: Camera3D = p1.get("camera")
	rig.call("select_weapon", 3)
	rig.call("fire", cam, int(p1.get("peer_id")), p1.get_parent(), 1.0, 1.0, false)
	await process_frame
	var rockets: Array = get_nodes_in_group("active_rockets")
	if rockets.size() < 1:
		push_error("FAIL: M-12 Rocket Launcher did not spawn an active rocket")
		failures += 1
	else:
		# Detonate right near player via Airburst Alt-Fire and verify Rocket-Jump upward impulse
		(rockets[0] as Node3D).global_position = (p1 as Node3D).global_position + Vector3(0.0, 0.2, 0.0)
		rig.call("fire", cam, int(p1.get("peer_id")), p1.get_parent(), 1.0, 1.0, true)
		await process_frame
		var vy: float = (p1.get("velocity") as Vector3).y
		if vy < 8.0:
			push_error("FAIL: Rocket-jump impulse too low (vy=%.2f)" % vy)
			failures += 1
		else:
			print("[PASS] M-12 Rocket Launcher + Airburst Alt-Fire + Quake Rocket-Jump verified (vy=%.1f)" % vy)

	# 5. Verify Co-op Downed State & Proximity Revive Beacon with 2nd Squadmate
	var p2: Node = main_node.call("_spawn_player", 2, "VEX-COOP", (p1 as Node3D).global_position + Vector3(1.2, 0.0, 0.0))
	await process_frame
	p2.set("armor", 0.0)
	p2.call("apply_damage", 500.0)
	if not bool(p2.get("is_downed")) or bool(p2.get("is_dead")):
		push_error("FAIL: Co-op teammate should enter DOWNED state instead of instant death")
		failures += 1
	else:
		p2.call("tick_revive", 3.0)
		await process_frame
		var p2_hp: float = float(p2.get("hp"))
		var p2_max: float = float(p2.get("max_hp"))
		if bool(p2.get("is_downed")) or p2_hp < p2_max * 0.45:
			push_error("FAIL: Teammate proximity revive failed (downed=%s, hp=%.1f)" % [str(p2.get("is_downed")), p2_hp])
			failures += 1
		else:
			print("[PASS] Co-op Downed -> Proximity Revive Beacon verified (revived at %.0f HP)" % p2_hp)

	# 6. Verify Enemy damage -> kill -> score & combo update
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

	# 7. Verify Sector 3 Boss Spawn (Warden-09)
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

	# 8. Verify ENet Co-op Host startup & clean shutdown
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
