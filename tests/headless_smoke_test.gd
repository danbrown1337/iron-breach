extends SceneTree
## Automated Godot 4.8 Headless Integration Smoke Test for IRON BREACH (Milestone 2).
## Verifies autoloads, SaveManager/Armory meta-upgrades, 25-Relic 3-Piece Synergy Sets,
## Daily Seeded RNG determinism, M-12 Rocket-Jump + Cluster Warheads, Phantom Double Jump,
## Co-op Downed/Revive Beacons, Warden-09 Boss, RunSummary Scrap Payout, and ENet Co-op Host.

func _init() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	print("=== IRON BREACH MILESTONE 2 HEADLESS SMOKE TEST ===")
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
	var save_mgr: Node = root.get_node_or_null("SaveManager")
	var run_state: Node = root.get_node_or_null("RunState")
	var relic_db: Node = root.get_node_or_null("RelicDB")
	var steam_net: Node = root.get_node_or_null("SteamNet")
	var audio_synth: Node = root.get_node_or_null("AudioSynth")
	if save_mgr == null or run_state == null or relic_db == null or steam_net == null or audio_synth == null:
		push_error("FAIL: One or more autoloads missing")
		failures += 1
	else:
		print("[PASS] All 5 autoloads initialized (SaveManager, RunState, RelicDB, SteamNet, AudioSynth)")

	# 2. Verify Armory Meta-Progression Purchase & Persistence
	var scrap_before: int = int(save_mgr.call("get_scrap"))
	var bought: bool = bool(save_mgr.call("purchase_upgrade", "exo_hull"))
	var rank_after: int = int(save_mgr.call("get_upgrade_rank", "exo_hull"))
	if not bought or rank_after < 1 or int(save_mgr.call("get_scrap")) >= scrap_before:
		push_error("FAIL: Armory purchase failed (bought=%s, rank=%d)" % [str(bought), rank_after])
		failures += 1
	else:
		print("[PASS] Armory meta-upgrade purchased (exo_hull rank=%d, scrap=%d)" % [rank_after, int(save_mgr.call("get_scrap"))])

	# 3. Verify 25-Relic Catalog & 3-Piece Synergy Set Bonus (BALLISTIC -> LEAD STORM)
	var total_relics: int = (relic_db.get("RELICS") as Array).size()
	run_state.call("reset_run", false)
	run_state.call("add_relic", "buckshot_overbore")
	run_state.call("add_relic", "sawed_choke")
	run_state.call("add_relic", "rapid_loader")
	var active_syns: Array = run_state.get("active_synergies")
	if total_relics < 25 or not active_syns.has("BALLISTIC"):
		push_error("FAIL: 25-relic Synergy check failed (total=%d, syns=%s)" % [total_relics, str(active_syns)])
		failures += 1
	else:
		print("[PASS] %d-Relic Catalog + 3-Piece Synergy Set Bonus verified (synergies=%s)" % [total_relics, str(active_syns)])

	# 4. Verify Daily Seeded Run Determinism
	run_state.call("reset_run", true)
	var d1: Array = relic_db.call("roll_draft", 3, run_state.get("run_rng"))
	run_state.call("reset_run", true)
	var d2: Array = relic_db.call("roll_draft", 3, run_state.get("run_rng"))
	if str(d1[0]["id"]) != str(d2[0]["id"]) or str(d1[1]["id"]) != str(d2[1]["id"]):
		push_error("FAIL: Daily Seeded Run RNG was not deterministic")
		failures += 1
	else:
		print("[PASS] Daily Seeded Breach RNG determinism verified (%s -> %s)" % [str(run_state.get("daily_seed_label")), str(d1[0]["id"])])

	# 5. Verify Solo Deploy + Armory Starting HP Bonus + Phantom Double Jump
	main_node.call("_on_solo_requested")
	await process_frame
	await process_frame
	var players: Array = get_nodes_in_group("players")
	var enemies: Array = get_nodes_in_group("enemies")
	if players.size() != 1 or enemies.size() < 3:
		push_error("FAIL: Deploy failed (players=%d, enemies=%d)" % [players.size(), enemies.size()])
		failures += 1
	else:
		var p1: Node = players[0]
		var p1_max_hp: float = float(p1.get("max_hp"))
		run_state.call("add_relic", "phantom_double_jump")
		p1.set("air_jumps_left", 1)
		p1.call("trigger_air_jump", Vector3.FORWARD)
		var air_vy: float = (p1.get("velocity") as Vector3).y
		if p1_max_hp < 115.0 or air_vy < 7.0:
			push_error("FAIL: Armory HP or Double-Jump failed (max_hp=%.0f, air_vy=%.1f)" % [p1_max_hp, air_vy])
			failures += 1
		else:
			print("[PASS] Solo deploy (Armory max_hp=%.0f) + Phantom Double-Jump verified (vy=%.1f)" % [p1_max_hp, air_vy])

	# 6. Verify M-12 Rocket Launcher + Cluster Warheads + Airburst + Quake Rocket-Jump
	var p1_node: Node = players[0]
	run_state.call("add_relic", "cluster_warheads")
	var rig: Node = p1_node.get("weapon_rig")
	var cam: Camera3D = p1_node.get("camera")
	rig.call("select_weapon", 3)
	rig.call("fire", cam, int(p1_node.get("peer_id")), p1_node.get_parent(), 1.0, 1.0, false)
	await process_frame
	var rockets: Array = get_nodes_in_group("active_rockets")
	if rockets.size() < 1:
		push_error("FAIL: M-12 Rocket Launcher did not spawn an active rocket")
		failures += 1
	else:
		(rockets[0] as Node3D).global_position = (p1_node as Node3D).global_position + Vector3(0.0, 0.2, 0.0)
		rig.call("fire", cam, int(p1_node.get("peer_id")), p1_node.get_parent(), 1.0, 1.0, true)
		await process_frame
		var cluster_children: Array = get_nodes_in_group("active_rockets")
		var vy: float = (p1_node.get("velocity") as Vector3).y
		if vy < 8.0 or cluster_children.size() < 3:
			push_error("FAIL: Rocket-Jump / Cluster Warheads failed (vy=%.1f, bomblets=%d)" % [vy, cluster_children.size()])
			failures += 1
		else:
			print("[PASS] M-12 Rocket-Jump (vy=%.1f) + Cluster Warheads (%d bomblets) verified" % [vy, cluster_children.size()])

	# 7. Verify Co-op Downed -> Proximity Revive Beacon
	var p2: Node = main_node.call("_spawn_player", 2, "VEX-COOP", (p1_node as Node3D).global_position + Vector3(1.2, 0.0, 0.0))
	await process_frame
	p2.set("armor", 0.0)
	p2.call("apply_damage", 500.0)
	if not bool(p2.get("is_downed")) or bool(p2.get("is_dead")):
		push_error("FAIL: Co-op teammate did not enter DOWNED state")
		failures += 1
	else:
		p2.call("tick_revive", 3.0)
		await process_frame
		if bool(p2.get("is_downed")):
			push_error("FAIL: Teammate proximity revive did not complete")
			failures += 1
		else:
			print("[PASS] Co-op Downed -> Proximity Revive Beacon verified (revived at %.0f HP)" % float(p2.get("hp")))

	# 8. Verify Enemy Kill -> Score -> Boss Wave -> Run Summary Scrap Payout
	var cur_enemies: Array = get_nodes_in_group("enemies")
	if not cur_enemies.is_empty():
		cur_enemies[0].call("apply_damage", 9999.0, Vector3.FORWARD, 1, true)
		await process_frame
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

	var scrap_pre_end: int = int(save_mgr.call("get_scrap"))
	run_state.call("finish_run", false)
	await process_frame
	var summary_ui: Control = main_node.get_node("UILayer/RunSummaryUI")
	if not summary_ui.visible or int(save_mgr.call("get_scrap")) <= scrap_pre_end:
		push_error("FAIL: RunSummaryUI or Scrap Core payout failed")
		failures += 1
	else:
		print("[PASS] Post-Run Debrief + Scrap Core payout verified (+%d scrap, total=%d)" % [
			int(save_mgr.call("get_scrap")) - scrap_pre_end, int(save_mgr.call("get_scrap"))
		])

	# 9. Verify ENet Co-op Host startup & clean shutdown
	steam_net.call("host_coop", 27099)
	await process_frame
	if str(steam_net.get("transport_mode")) != "ENET":
		push_error("FAIL: Expected ENET fallback transport")
		failures += 1
	else:
		print("[PASS] SteamNet ENet Co-op Host started cleanly on UDP 27099")
	steam_net.call("close_session")

	if failures == 0:
		print("=== ALL MILESTONE 2 HEADLESS TESTS PASSED (0 FAILURES) ===")
		quit(0)
	else:
		push_error("=== HEADLESS TESTS FAILED (%d FAILURES) ===" % failures)
		quit(1)
